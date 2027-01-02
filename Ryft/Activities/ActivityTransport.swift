import Foundation

struct ActivityWriteRefusal: Error, ActivityContractPayload {
    let data: Data
}

enum ActivityTransferError: Error, Equatable {
    case unavailable, malformed, reset, storage, invalidWindow, denied
}

/// A server copy only. Local edits and tombstones remain in LocalActivity until independently acknowledged.
struct ActivityMirror: Codable, Sendable, ActivityContractPayload {
    private enum CodingKeys: String, CodingKey { case cursor, rows }
    /// Exact persisted bytes for compare-and-swap. Never included in the replacement document.
    var version: Data?
    private(set) var cursor: String?
    private(set) var rows: [UUID: ActivityContract.Activity] = [:]

    mutating func apply(_ page: ActivityContract.ActivityChanges) throws -> Set<String> {
        guard !page.nextCursor.isEmpty, !page.hasMore || !page.activities.isEmpty,
              page.nextCursor != cursor || (page.activities.isEmpty && !page.hasMore) else { throw ActivityTransferError.malformed }
        var touched = Set<String>()
        var seen = Set<UUID>()
        for item in page.activities {
            guard item.revision > 0, seen.insert(item.id).inserted else { throw ActivityTransferError.malformed }
            if let old = rows[item.id] {
                guard old.revision <= item.revision else { throw ActivityTransferError.malformed }
                touched.formUnion(old.days?.map(\.day) ?? [])
            }
            if item.deletedAt != nil {
                rows.removeValue(forKey: item.id)
            } else {
                guard item.isLiveSummary else { throw ActivityTransferError.malformed }
                rows[item.id] = item
                touched.formUnion(item.days?.map(\.day) ?? [])
            }
        }
        cursor = page.nextCursor
        return touched
    }
}

/// Only immutable snapshots cross the actor boundary. Keep full-history JSON work away from SwiftData's main context.
actor ActivityMirrorCodec {
    static let shared = ActivityMirrorCodec()

    func decode(_ data: Data) throws -> ActivityMirror {
        var result = try JSONDecoder().decode(ActivityMirror.self, from: data)
        result.version = data
        return result
    }

    func encode(_ mirror: ActivityMirror) throws -> Data {
        try JSONEncoder().encode(mirror)
    }
}

private extension ActivityContract.Activity {
    var isLiveSummary: Bool {
        deletedAt == nil && revision > 0 && sport != nil && input != nil && timezone != nil && start != nil && end != nil
            && activeSec != nil && elapsedSec != nil && days?.isEmpty == false && scoring != nil && link != nil
            && createdAt != nil && updatedAt != nil && clientCreatedAt != nil && clientUpdatedAt != nil
    }
}

/// One authenticated session. There is deliberately no launch hook until P2, privacy and pilot acceptance.
/// The access closure checks account readiness for reads (nil) and the separate write/erasure gates for mutations.
@MainActor
final class ActivityTransport {
    private let api: APIClient
    private let store: ActivityStore
    private let flags: FeatureFlagProvider
    private let owner: String
    private let session: UUID
    private let access: (UploadWrite?) -> Bool
    private let locationAuthorized: () -> Bool
    private var probed = false
    private var sending = Set<UUID>()

    init?(api: APIClient, store: ActivityStore, flags: FeatureFlagProvider,
          locationAuthorized: @escaping () -> Bool = { false }, access: @escaping (UploadWrite?) -> Bool) {
        guard api.allowsActivityTransport, let owner = store.account, !owner.isEmpty,
              owner != ActivityStore.demoAccount else { return nil }
        self.api = api
        self.store = store
        self.flags = flags
        self.owner = owner
        session = store.summarySession
        self.access = access
        self.locationAuthorized = locationAuthorized
    }

    private func check(_ write: UploadWrite? = nil) throws {
        try Task.checkCancellation()
        guard store.account == owner, store.summarySession == session else { throw CancellationError() }
        guard !store.activityRoutesMissing else { throw ActivityTransferError.unavailable }
        guard access(write) else { throw ActivityTransferError.denied }
    }

    private func permits(_ put: ActivityContract.ActivityPut) -> Bool {
        guard access(.data) else { return false }
        if let source = flags as? FlagStore, source.demo || source.account != owner { return false }
        switch put.input {
        case .manual: return flags.remoteValue(.activitiesManual) == true
        case .timer: return flags.remoteValue(.activitiesRecording) == true
        case .gps:
            guard locationAuthorized(), put.variant == nil, let sport = Sport(rawValue: put.sport),
                  sport == .walking || sport == .running else { return false }
            let key: FeatureFlag = sport == .walking ? .activitiesGPSWalking : .activitiesGPSRunning
            return flags.remoteValue(.activitiesRecording) == true && flags.remoteValue(key) == true
                && flags.permitsRecordingGPS(sport, account: owner, startingAt: .now)
        }
    }

    private func authorize(_ request: ActivitySummaryRequest) throws {
        try check(request.body == nil ? .erasure : .data)
        guard store.ownsSummary(request) else { throw CancellationError() }
        if let body = request.body {
            guard let put = try? APIClient.jsonDecoder.decode(ActivityContract.ActivityPut.self, from: body),
                  permits(put) else { throw ActivityTransferError.denied }
        }
    }

    /// The caller owns backoff. The shared exchange retains token refresh, App Attest and Retry-After.
    func send(_ id: UUID, freshConfig: Bool = false) async throws -> ActivitySummaryRequest.Result {
        try check()
        guard sending.insert(id).inserted else { return .ignored }
        defer { sending.remove(id) }
        try await probe()
        try check()
        guard let row = store.snapshot(id: id), row.needsUpload else { return .ignored }
        if store.needsConflictLookup(id) { return try await resolveMissingCopy(id) }
        try check(row.isTombstone ? .erasure : .data)
        guard let request = store.prepareSummary(id, owner: owner, freshConfig: freshConfig, permits: permits) else {
            if row.isTombstone, row.serverRevision == nil, row.sentAt != nil {
                return try await resolveMissingCopy(id)
            }
            return .ignored
        }
        let reply: APIClient.Answer
        do {
            reply = try await api.exchange(request.method, path: request.path, encodedBody: request.body,
                                           accepting: [404, 409, 410, 422], unavailableRetries: 0, retriesRateLimit: false,
                                           beforeAttempt: { try await self.authorize(request) })
        } catch let refusal as ActivityWriteRefusal {
            reply = (403, refusal.data, nil)
        }
        try check()
        let result = store.applySummary(request, status: reply.status, data: reply.data)
        if case .conflict(nil) = result { return try await resolveMissingCopy(id) }
        return result
    }

    private func resolveMissingCopy(_ id: UUID) async throws -> ActivitySummaryRequest.Result {
        let current = try await lookup(id)
        try check()
        if let current { return store.finishConflictLookup(current, owner: owner, session: session) }
        return store.removeGoneSummary(id, owner: owner, session: session)
    }

    /// No flag or consent is required to read. A code-less 404 stops all activity routes for the launch.
    private func get(_ path: String) async throws -> APIClient.Answer {
        try check()
        let answer = try await api.exchange("GET", path: path, encodedBody: nil, accepting: [404, 409, 410],
                                            beforeAttempt: { try await self.check() })
        try check()
        if answer.status == 200 { return answer }
        let body = try? APIClient.jsonDecoder.decode(APIErrorBody.self, from: answer.data)
        if answer.status == 404, body?.rawCode == nil {
            store.markActivityRoutesMissing()
            throw ActivityTransferError.unavailable
        }
        if let body {
            switch ActivityContract.Failure(status: answer.status, body: body) {
            case .syncReset: throw ActivityTransferError.reset
            case .deleted: return answer
            default: break
            }
        }
        throw ActivityTransferError.malformed
    }

    func lookup(_ id: UUID) async throws -> ActivityContract.Activity? {
        try await probe()
        let answer = try await get("/v1/activities/" + id.uuidString.lowercased())
        if answer.status == 410 {
            _ = try APIClient.decode(ActivityContract.ActivityGone.self, from: answer)
            return nil
        }
        let row = try APIClient.decode(ActivityContract.Activity.self, from: answer)
        guard row.id == id, row.isLiveSummary else { throw ActivityTransferError.malformed }
        return row
    }

    private func cursorValue(_ cursor: String) throws -> String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        guard !cursor.isEmpty, let value = cursor.addingPercentEncoding(withAllowedCharacters: allowed) else {
            throw ActivityTransferError.malformed
        }
        return value
    }

    func list(from: String, to: String) async throws -> [ActivityContract.Activity] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        guard let start = formatter.date(from: from), let end = formatter.date(from: to),
              formatter.string(from: start) == from, formatter.string(from: end) == to,
              (0...91 * 86400).contains(end.timeIntervalSince(start)) else { throw ActivityTransferError.invalidWindow }
        try await probe()
        let path = "/v1/activities?from=\(from)&to=\(to)&limit=100"
        var next = path
        var rows: [ActivityContract.Activity] = []
        var seen = Set<String>()
        var ids = Set<UUID>()
        while true {
            let answer = try await get(next)
            let page = try APIClient.decode(ActivityContract.ActivityList.self, from: answer)
            for item in page.activities {
                guard item.isLiveSummary, ids.insert(item.id).inserted else { throw ActivityTransferError.malformed }
                rows.append(item)
            }
            guard let cursor = page.nextCursor else { return rows }
            guard seen.insert(cursor).inserted else { throw ActivityTransferError.malformed }
            next = path + "&cursor=" + (try cursorValue(cursor))
        }
    }

    private func changes(since cursor: String?) async throws -> ActivityContract.ActivityChanges {
        let suffix = try cursor.map { "?since=" + (try cursorValue($0)) } ?? ""
        let answer = try await get("/v1/activities/changes" + suffix)
        let page = try APIClient.decode(ActivityContract.ActivityChanges.self, from: answer)
        guard !page.nextCursor.isEmpty else { throw ActivityTransferError.malformed }
        return page
    }

    func probe() async throws {
        try check()
        guard !probed else { return }
        var sample = ActivityMirror()
        _ = try sample.apply(try await changes(since: nil))
        probed = true
    }

    /// Stage the entire feed before committing. A cancelled reset leaves the previous complete mirror in place.
    func refresh() async throws -> Set<String> {
        try check()
        var mirror = try await store.activityMirror(owner: owner)
        try check()
        let version = mirror.version
        let initialCursor = mirror.cursor
        if mirror.cursor != nil { try await probe() }
        var touched = Set<String>()
        var seen = Set<String>()
        var reset = false
        while true {
            do {
                let page = try await changes(since: mirror.cursor)
                let oldCursor = mirror.cursor
                touched.formUnion(try mirror.apply(page))
                probed = true
                guard !seen.contains(page.nextCursor) else { throw ActivityTransferError.malformed }
                if !page.hasMore { break }
                if let oldCursor { seen.insert(oldCursor) }
            } catch ActivityTransferError.reset where !reset && mirror.cursor != nil {
                reset = true
                touched.formUnion(mirror.rows.values.flatMap { $0.days?.map(\.day) ?? [] })
                mirror = ActivityMirror()
                seen.removeAll()
            }
        }
        try check()
        if !reset, mirror.cursor == initialCursor, touched.isEmpty { return [] }
        let data = try await ActivityMirrorCodec.shared.encode(mirror)
        try check()
        try store.saveMirror(data, replacing: version, owner: owner, session: session)
        return touched
    }
}
