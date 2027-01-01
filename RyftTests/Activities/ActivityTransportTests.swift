import Foundation
import SwiftData
import Testing
@testable import Ryft

/// This URLProtocol owns its script so it cannot consume a response from another client suite.
private final class ActivityHTTP: URLProtocol {
    struct Reply {
        let status: Int
        let data: Data
        init(_ status: Int, _ data: Data = Data()) {
            self.status = status
            self.data = data
        }
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var responses: [Reply] = []
    nonisolated(unsafe) private static var requests: [URLRequest] = []

    static var seen: [URLRequest] { lock.withLock { requests } }
    static func script(_ replies: [Reply]) {
        lock.withLock {
            requests = []
            responses = replies
        }
    }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        let reply = Self.lock.withLock {
            Self.requests.append(request)
            return Self.responses.isEmpty ? Reply(500) : Self.responses.removeFirst()
        }
        if reply.status == 0 {
            client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
            return
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: nil,
                                       headerFields: reply.status == 429 ? ["Retry-After": "45"] : nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.data)
        client?.urlProtocolDidFinishLoading(self)
    }
}

@MainActor
private final class ActivityRig {
    let store: ActivityStore
    let disk: TrainStore
    let client: APIClient
    let flags = StaticFlags([.activitiesManual: true])
    let now = Date(timeIntervalSince1970: 1_798_800_000)
    var mayWrite = true
    var hasLocation = false
    let status = APIStatus()

    init(disk existing: TrainStore? = nil, tokens: AccessTokenProvider = FakeTokens()) {
        let disk = existing ?? TrainStore(inMemory: true)
        self.disk = disk
        store = ActivityStore(store: disk, clock: TestClock(now: now), account: { "test" })
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ActivityHTTP.self]
        client = APIClient(session: URLSession(configuration: config), tokens: tokens, sleep: { _ in },
                           baseURL: URL(string: "https://api.test"), status: status)
    }

    func transport() throws -> ActivityTransport {
        let result = ActivityTransport(api: client, store: store, flags: flags,
                                       locationAuthorized: { [weak self] in self?.hasLocation == true }) { [weak self] write in
            if case .data? = write { return self?.mayWrite == true }
            return self != nil
        }
        return try #require(result)
    }

    func insert(_ activity: ActivityContract.Activity) throws -> LocalActivity {
        let row = LocalActivity(id: activity.id, account: "test", sport: .padel, origin: .manual,
                                start: try #require(activity.start), end: activity.end, movingSec: 2700,
                                perceivedEffort: 6, notes: "Doppel", localRevision: 3, createdAt: try #require(activity.clientCreatedAt))
        row.inputRaw = "manual"
        row.timezone = activity.timezone
        row.pausesData = Data("[]".utf8)
        row.createdWithUploadSupport = true
        disk.context.insert(row)
        try disk.context.save()
        return row
    }
}

@MainActor
@Suite(.serialized)
struct ActivityTransportTests {
    private typealias Object = [String: Any]
    private var empty: Data { Data(#"{"activities":[],"has_more":false,"next_cursor":"start"}"#.utf8) }
    private func live() throws -> Data { try Fixture.data("activity_changes_live") }
    private func example() throws -> Object {
        let page = try #require(JSONSerialization.jsonObject(with: live()) as? Object)
        return try #require((page["activities"] as? [Object])?.first)
    }

    @Test func unpublishedAndMissingRoutesNeverFallThroughToWrites() async throws {
        let h = ActivityRig()
        #expect(ActivityTransport(api: .shared, store: h.store, flags: h.flags, access: { _ in true }) == nil)
        let sync = try h.transport()
        ActivityHTTP.script([.init(404)])
        await #expect(throws: ActivityTransferError.unavailable) { try await sync.probe() }
        await #expect(throws: ActivityTransferError.unavailable) { _ = try await sync.send(UUID()) }
        #expect(h.store.activityRoutesMissing && ActivityHTTP.seen.count == 1)
        #expect(ActivityHTTP.seen.first?.url?.path == "/v1/activities/changes")
        #expect(ActivityHTTP.seen.first?.url?.query == nil)
    }

    @Test func pagesAndCursorCommitTogetherAndResetLeavesLocalEditsAlone() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let id: UUID
        do {
            let h = ActivityRig(disk: TrainStore(url: url))
            try #require(h.disk.isDurable)
            let sync = try h.transport()
            let data = try live()
            let cursor = "a+/=&?#%"
            var first = try #require(JSONSerialization.jsonObject(with: data) as? Object)
            first["next_cursor"] = cursor
            first["has_more"] = true
            let next = Data(#"{"activities":[],"has_more":false,"next_cursor":"stored"}"#.utf8)
            ActivityHTTP.script([.init(200, try JSONSerialization.data(withJSONObject: first)), .init(200, next)])
            let days = try await sync.refresh()
            #expect(days == ["2026-12-28"])
            #expect(ActivityHTTP.seen.last?.url?.query == "since=a%2B%2F%3D%26%3F%23%25")
            let mirror = try await h.store.activityMirror(owner: "test")
            #expect(mirror.rows.count == 1 && mirror.cursor == "stored")
            let activity = try #require(mirror.rows.values.first)
            id = activity.id
            _ = try h.insert(activity)
            await #expect(throws: CancellationError.self) { _ = try await h.store.activityMirror(owner: "someone-else") }
        }
        let h = ActivityRig(disk: TrainStore(url: url))
        let sync = try h.transport()
        let reset = try Fixture.data("activity_sync_reset")
        ActivityHTTP.script([.init(200, empty), .init(409, reset), .init(200, Data("{}".utf8))])
        await #expect(throws: (any Error).self) { _ = try await sync.refresh() }
        #expect(ActivityHTTP.seen.map { $0.url?.query } == [nil, "since=stored", nil])
        let old = try await h.store.activityMirror(owner: "test")
        #expect(old.cursor == "stored" && old.rows[id] != nil)
        ActivityHTTP.script([.init(409, reset), .init(200, empty)])
        let touched = try await sync.refresh()
        #expect(touched == ["2026-12-28"])
        let rebuilt = try await h.store.activityMirror(owner: "test")
        #expect(rebuilt.cursor == "start" && rebuilt.rows.isEmpty)
        #expect(h.store.snapshot(id: id)?.localRevision == 3)
    }

    @Test func movedAndDeletedRowsInvalidateBothDaysAndRejectCycles() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let data = try live()
        ActivityHTTP.script([.init(200, data)])
        _ = try await sync.refresh()
        var row = try example()
        row["days"] = [["day": "2026-12-29", "active_sec": 2700]]
        row["revision"] = 2
        let moved: Object = ["activities": [row], "next_cursor": "moved", "has_more": false]
        ActivityHTTP.script([.init(200, try JSONSerialization.data(withJSONObject: moved))])
        let days = try await sync.refresh()
        #expect(days == ["2026-12-28", "2026-12-29"])
        let repeated: Object = ["activities": [row], "next_cursor": "moved", "has_more": true]
        ActivityHTTP.script([.init(200, try JSONSerialization.data(withJSONObject: repeated))])
        await #expect(throws: ActivityTransferError.malformed) { _ = try await sync.refresh() }
        let saved = try await h.store.activityMirror(owner: "test")
        #expect(saved.cursor == "moved")
        let deleted: Object = ["id": try #require(row["id"]), "revision": 3, "deleted_at": "2026-12-29T14:00:00Z"]
        let page: Object = ["activities": [deleted], "has_more": false, "next_cursor": "last"]
        ActivityHTTP.script([.init(200, try JSONSerialization.data(withJSONObject: page))])
        let removed = try await sync.refresh()
        #expect(removed == ["2026-12-29"])
        let final = try await h.store.activityMirror(owner: "test")
        #expect(final.rows.isEmpty)
    }

    @Test func listsRequireRealInclusiveCalendarDaysAndFollowEveryPage() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let page: Object = ["activities": [try example()], "next_cursor": "opaque+&="]
        let end = Data(#"{"activities":[],"next_cursor":null}"#.utf8)
        ActivityHTTP.script([.init(200, empty), .init(200, try JSONSerialization.data(withJSONObject: page)), .init(200, end)])
        await #expect(throws: ActivityTransferError.invalidWindow) { _ = try await sync.list(from: "2026-09-30", to: "2026-12-31") }
        await #expect(throws: ActivityTransferError.invalidWindow) { _ = try await sync.list(from: "2026-02-29", to: "2026-03-01") }
        #expect(ActivityHTTP.seen.isEmpty)
        let rows = try await sync.list(from: "2026-10-01", to: "2026-12-31")
        #expect(rows.count == 1)
        #expect(ActivityHTTP.seen.last?.url?.query == "from=2026-10-01&to=2026-12-31&limit=100&cursor=opaque%2B%26%3D")
        ActivityHTTP.script([.init(200, Data(#"{"activities":[]}"#.utf8))])
        await #expect(throws: (any Error).self) { _ = try await sync.list(from: "2026-12-28", to: "2026-12-28") }
    }
}

private final class ActivityRefreshTokens: AccessTokenProvider {
    let hold = RequestHold()
    func accessToken() async throws -> String { "initial" }
    func refreshedAccessToken() async throws -> String {
        await hold.wait()
        return "renewed"
    }
    func rejectedAfterRefresh() async {}
}

extension ActivityTransportTests {
    private func pending(_ h: ActivityRig) throws -> (LocalActivity, Data) {
        let reply = try JSONSerialization.data(withJSONObject: example())
        let item = try APIClient.jsonDecoder.decode(ActivityContract.Activity.self, from: reply)
        return try (h.insert(item), reply)
    }

    @Test func renewsTokenAndDeletesByAcknowledgedRevisionWithoutRecordingGrants() async throws {
        let tokens = FakeTokens()
        let h = ActivityRig(tokens: tokens)
        let sync = try h.transport()
        let (row, reply) = try pending(h)
        let id = row.id
        ActivityHTTP.script([.init(200, empty), .init(401), .init(201, reply), .init(204)])
        guard case .confirmed(1) = try await sync.send(id) else { Issue.record("Missing create confirmation"); return }
        #expect(tokens.refreshes == 1 && row.serverRevision == 1 && row.summaryBody == nil)
        h.mayWrite = false
        h.flags.overrides = [:]
        try #require(h.store.tombstone(id))
        guard case .removed = try await sync.send(id) else { Issue.record("Missing deletion"); return }
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT", "PUT", "DELETE"])
        #expect(ActivityHTTP.seen.last?.url?.query == "revision=1")
        #expect(h.store.snapshot(id: id) == nil)
    }

    @Test func refusalsRespectFreshConfigAndConsentNeverReplaysAutomatically() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let (row, _) = try pending(h)
        let disabled = Data(#"{"error":"disabled","code":"activities_not_enabled"}"#.utf8)
        let consent = Data(#"{"error":"consent","code":"consent_required"}"#.utf8)
        ActivityHTTP.script([.init(200, empty), .init(403, disabled), .init(403, consent)])
        guard case .refreshConfig = try await sync.send(row.id) else { Issue.record("Expected a config hold"); return }
        #expect(row.summaryBody != nil)
        _ = try await sync.send(row.id)
        #expect(ActivityHTTP.seen.count == 2)
        guard case .localOnly = try await sync.send(row.id, freshConfig: true) else { Issue.record("Expected consent hold"); return }
        _ = try await sync.send(row.id, freshConfig: true)
        #expect(ActivityHTTP.seen.count == 3 && row.summaryBody == nil && row.summaryHold == "localOnly")
    }

    @Test func nullConflictFetchesCurrentCopyWithoutOverwritingLocalData() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let (row, reply) = try pending(h)
        row.notes = "Local"
        let conflict = Data(#"{"error":"changed","code":"activity_conflict","current":null}"#.utf8)
        ActivityHTTP.script([.init(200, empty), .init(409, conflict), .init(200, reply)])
        guard case .conflict(let current) = try await sync.send(row.id) else { Issue.record("Missing conflict"); return }
        #expect(current?.note == "Doppel" && row.notes == "Local" && row.summaryHold == "conflict")
        _ = try await sync.send(row.id)
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT", "GET"])
        #expect(ActivityHTTP.seen.last?.url?.lastPathComponent == row.id.uuidString.lowercased())
    }

    @Test func changedAccountDuringAuthenticationCancelsReadBeforeDispatch() async throws {
        let tokens = HeldCredentials()
        let h = ActivityRig(tokens: tokens)
        let sync = try h.transport()
        ActivityHTTP.script([.init(200, empty)])
        let task = Task { try await sync.probe() }
        #expect(await eventually { tokens.hold.waiting == 1 })
        h.store.accountChanged()
        tokens.hold.release()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(ActivityHTTP.seen.isEmpty)
    }

    @Test func revokedFlagDuringTokenRenewalBlocksSecondAttempt() async throws {
        let tokens = ActivityRefreshTokens()
        let h = ActivityRig(tokens: tokens)
        let sync = try h.transport()
        let (row, reply) = try pending(h)
        ActivityHTTP.script([.init(200, empty), .init(401), .init(201, reply)])
        let task = Task { try await sync.send(row.id) }
        #expect(await eventually { tokens.hold.waiting == 1 })
        h.flags.overrides = [:]
        tokens.hold.release()
        await #expect(throws: ActivityTransferError.denied) { _ = try await task.value }
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT"])
        #expect(row.serverRevision == nil && row.summaryBody != nil)
    }

    @Test func gpsRequiresBothRecordingAndMatchingSportGrant() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let (row, _) = try pending(h)
        row.originRaw = "recorded"
        row.inputRaw = "gps"
        row.sportRaw = "walking"
        row.distanceM = 2400
        ActivityHTTP.script([.init(200, empty), .init(422)])
        h.hasLocation = true
        for grants: [FeatureFlag: Bool] in [
            [.activitiesManual: true], [.activitiesGPSWalking: true], [.activitiesRecording: true, .activitiesGPSRunning: true]
        ] {
            h.flags.overrides = grants
            _ = try await sync.send(row.id)
        }
        #expect(row.sentAt == nil && ActivityHTTP.seen.count == 1)
        h.flags.overrides = [.activitiesRecording: true, .activitiesGPSWalking: true]
        h.hasLocation = false
        _ = try await sync.send(row.id)
        #expect(row.sentAt == nil && ActivityHTTP.seen.count == 1)
        h.hasLocation = true
        _ = try await sync.send(row.id)
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT"])
        #expect(row.summaryHold == "invalid")
    }

    @Test func exportPreservesHalfStepsAndPausesWithoutRetryData() throws {
        let h = ActivityRig()
        let (row, _) = try pending(h)
        row.rpe = 6.5
        row.summaryBody = Data("private".utf8)
        row.pausesData = try JSONEncoder().encode([DateInterval(start: row.start.addingTimeInterval(60), duration: 35)])
        let value = try #require(DataExport.UnconfirmedActivity(row.snapshot))
        let encoded = try APIClient.jsonEncoder.encode(value)
        let object = try #require(JSONSerialization.jsonObject(with: encoded) as? Object)
        #expect(value.rpe == 6.5 && value.input == "manual" && value.timezone == "Europe/Berlin")
        #expect(value.pauses?.count == 1 && object["summary_body"] == nil && object["summary_attempt"] == nil)
    }
}

extension ActivityTransportTests {
    @Test func deletedConflictCanNeverBeResentUnderTheSameID() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let (row, _) = try pending(h)
        let id = row.id
        let conflict = Data(#"{"error":"changed","code":"activity_conflict","current":null}"#.utf8)
        let gone = Data(#"{"error":"gone","code":"activity_deleted","deleted_at":"2026-12-29T09:15:00Z"}"#.utf8)
        ActivityHTTP.script([.init(200, empty), .init(409, conflict), .init(410, gone)])
        guard case .removed = try await sync.send(id) else { Issue.record("Expected a final deletion"); return }
        _ = try await sync.send(id)
        #expect(h.store.snapshot(id: id) == nil)
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT", "GET"])
    }

    @Test func maintenanceSeparatesTrainingWritesFromReadsAndSleep() {
        let path = "/v1/activities/" + UUID().uuidString
        #expect(LaunchControls.scope("PUT", path) == .training)
        #expect(LaunchControls.scope("DELETE", path) == .training)
        #expect(LaunchControls.scope("GET", path) == nil)
        #expect(LaunchControls.scope("PUT", "/v1/sleep/manual/2026-12-30") == .sync)
    }
}

extension ActivityTransportTests {
    @Test func timerUsesRecordingGrantAndLeavesBackoffToCaller() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let (row, _) = try pending(h)
        row.originRaw = "recorded"
        row.inputRaw = "timer"
        ActivityHTTP.script([.init(200, empty), .init(429), .init(404)])
        _ = try await sync.send(row.id)
        #expect(row.sentAt == nil && ActivityHTTP.seen.count == 1)
        h.flags.overrides = [.activitiesRecording: true]
        do {
            _ = try await sync.send(row.id)
            Issue.record("Expected rate limiting")
        } catch let error as APIError {
            #expect(error.retryAfter == 45)
        }
        let body = try #require(row.summaryBody)
        #expect(ActivityHTTP.seen.count == 2)
        guard case .unavailable = try await sync.send(row.id) else { Issue.record("Missing route not detected"); return }
        #expect(h.store.activityRoutesMissing && row.summaryBody == body)
        await #expect(throws: ActivityTransferError.unavailable) { _ = try await sync.refresh() }
        #expect(ActivityHTTP.seen.count == 3)
    }

    @Test func lateRefreshCannotRewindAnotherReadersCursor() async throws {
        let h = ActivityRig()
        let sync = try h.transport()
        let old = try await h.store.activityMirror(owner: "test")
        ActivityHTTP.script([.init(200, try live())])
        _ = try await sync.refresh()
        let data = try await ActivityMirrorCodec.shared.encode(old)
        #expect(throws: CancellationError.self) {
            try h.store.saveMirror(data, replacing: old.version, owner: "test", session: h.store.summarySession)
        }
        let latest = try await h.store.activityMirror(owner: "test")
        #expect(latest.cursor != nil && latest.rows.count == 1)
    }
}

extension ActivityTransportTests {
    @Test func missingConflictCopyRetriesOnlyReadAfterTimeoutAndRelaunch() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let id: UUID
        do {
            let h = ActivityRig(disk: TrainStore(url: url))
            try #require(h.disk.isDurable)
            let sync = try h.transport()
            let (row, _) = try pending(h)
            id = row.id
            row.notes = "Pending edit"
            let conflict = Data(#"{"error":"conflict","code":"activity_conflict","current":null}"#.utf8)
            ActivityHTTP.script([.init(200, empty), .init(409, conflict), .init(0)])
            await #expect(throws: (any Error).self) { _ = try await sync.send(id) }
            #expect(h.store.needsConflictLookup(id) && row.summaryBody == nil)
            #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "PUT", "GET"])
        }
        let h = ActivityRig(disk: TrainStore(url: url))
        let sync = try h.transport()
        h.mayWrite = false
        h.flags.overrides = [:]
        #expect(h.store.needsConflictLookup(id))
        ActivityHTTP.script([.init(200, empty), .init(200, try JSONSerialization.data(withJSONObject: example()))])
        guard case .conflict(let current?) = try await sync.send(id) else { Issue.record("Lost pending read"); return }
        #expect(current.id == id && current.note == "Doppel")
        #expect(!h.store.needsConflictLookup(id) && h.store.snapshot(id: id)?.notes == "Pending edit")
        h.mayWrite = true
        h.flags.overrides = [.activitiesManual: true]
        _ = try await sync.send(id)
        #expect(ActivityHTTP.seen.map(\.httpMethod) == ["GET", "GET"])
        #expect(ActivityHTTP.seen.last?.url?.lastPathComponent == id.uuidString.lowercased())
    }
}
