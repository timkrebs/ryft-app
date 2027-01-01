import Foundation

/// A single P1 operation. The uploader must recheck account, consent and capabilities before dispatch.
/// No transport is enabled here. The exact encoded bytes are part of the persisted retry state.
struct ActivitySummaryRequest: Sendable, ActivityContractPayload {
    let session: UUID
    let attempt: UUID
    let owner: String
    let id: UUID
    let localRevision: Int
    let baseRevision: Int
    let body: Data?

    var method: String { body == nil ? "DELETE" : "PUT" }
    var path: String {
        let path = "/v1/activities/\(id.uuidString.lowercased())"
        return body == nil ? path + "?revision=\(baseRevision)" : path
    }

    enum Result: ActivityContractPayload {
        case confirmed(Int), removed, retry, unavailable, refreshConfig, access, localOnly, invalid
        case conflict(ActivityContract.Activity?)
        case reconcile, ignored, storageFailure
    }

    // Optional on the Swift model for tombstones. A live PUT response has all keys, including explicit nulls.
    private static let nullableKeys: Set<String> = [
        "variant", "format", "pauses", "distance_m", "distance_source", "avg_pace_sec_per_km", "rpe", "note", "deleted_at"
    ]

    /// Classify before the generic HTTP error conversion loses the conflict copy or unknown code.
    func result(status: Int, data: Data) -> Result {
        let decoder = APIClient.jsonDecoder
        if status == 204, body == nil, data.isEmpty { return .removed }
        if status == 200 || status == 201 {
            guard let body, let put = try? decoder.decode(ActivityContract.ActivityPut.self, from: body),
                  let answer = try? decoder.decode(ActivityContract.Activity.self, from: data),
                  let fields = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  Self.nullableKeys.isSubset(of: fields.keys),
                  answer.id == id, answer.revision > 0, answer.revision >= baseRevision,
                  baseRevision == 0 || answer.revision - baseRevision <= 1,
                  status != 201 || (baseRevision == 0 && answer.revision == 1),
                  put.baseRevision == baseRevision, answer.matches(put) else { return .reconcile }
            return .confirmed(answer.revision)
        }
        let error = try? decoder.decode(APIErrorBody.self, from: data)
        if status == 404, error?.rawCode == nil { return .unavailable }
        if status == 422 { return .invalid }
        if status == 403, error?.rawCode == "consent_required" { return .localOnly }
        switch error.flatMap({ ActivityContract.Failure(status: status, body: $0) }) {
        case .predatesConsent: return .localOnly
        case .notEnabled: return .refreshConfig
        case .deleted:
            guard body != nil, (try? decoder.decode(ActivityContract.ActivityGone.self, from: data)) != nil else { return .reconcile }
            return .removed
        case .conflict:
            guard let conflict = try? decoder.decode(ActivityContract.ActivityConflict.self, from: data) else { return .reconcile }
            if let current = conflict.current, current.id != id || current.revision < 1 || current.deletedAt != nil { return .reconcile }
            return .conflict(conflict.current)
        default:
            if status == 429 || (500...599).contains(status) { return .retry }
            return .access
        }
    }
}

private extension ActivityContract.Activity {
    func matches(_ put: ActivityContract.ActivityPut) -> Bool {
        guard deletedAt == nil, createdAt != nil, updatedAt != nil, days?.isEmpty == false,
              scoring != nil, link != nil, elapsedSec == Int(put.end.timeIntervalSince(put.start)),
              sport == put.sport, variant == put.variant, input == put.input.rawValue, format == put.format?.rawValue,
              start == put.start, end == put.end, timezone == put.timezone, activeSec == put.activeSec,
              pauses == put.pauses, distanceM == put.distanceM, distanceSource == put.distanceSource?.rawValue,
              note == put.note, rpe == put.rpe else { return false }
        return clientCreatedAt == put.clientCreatedAt && clientUpdatedAt == put.clientUpdatedAt
    }
}

extension LocalActivitySnapshot {
    /// Pure projection. Only the store may promote this into a pending write.
    func summary(base: Int, now: Date) -> ActivityContract.ActivityPut? {
        guard isSaved, !isTombstone, let timezone, let end,
              let inputRaw, let input = ActivityContract.ActivityPut.Input(rawValue: inputRaw),
              (origin == .manual) == (input == .manual),
              let times = SummaryTimes(start: start, end: end, moving: movingSec, intervals: pauses) else { return nil }
        let format = formatRaw.flatMap(ActivityContract.ActivityPut.Format.init(rawValue:))
        guard formatRaw == format?.rawValue else { return nil }
        let source: ActivityContract.ActivityPut.DistanceSource?
        if distanceM == nil {
            source = nil
        } else if input == .gps {
            source = partialGPS ? .gpsPartial : .gps
        } else {
            source = .entered
        }
        let put = ActivityContract.ActivityPut(
            baseRevision: base, sport: unknownSport ?? sport.rawValue, variant: variant, input: input, format: format,
            start: times.start, end: times.end, timezone: timezone, activeSec: times.active, pauses: times.pauses,
            distanceM: distanceM, distanceSource: source, rpe: rpe, note: notes.isEmpty ? nil : notes,
            clientCreatedAt: createdAt.wholeActivitySecond, clientUpdatedAt: updatedAt.wholeActivitySecond
        )
        return put.invalidField(now: now) == nil ? put : nil
    }
}

private extension Date {
    var wholeActivitySecond: Date { Date(timeIntervalSince1970: timeIntervalSince1970.rounded(.down)) }
}

/// Quantize accumulated active and paused time separately so many short pauses cannot cause cumulative drift.
private struct SummaryTimes {
    let start: Date
    let end: Date
    let active: Int
    let pauses: [ActivityContract.ActivityPause]?

    init?(start rawStart: Date, end rawEnd: Date, moving: Double, intervals: [DateInterval]?) {
        let duration = rawEnd.timeIntervalSince(rawStart)
        guard duration > 0, duration <= 86_400, moving > 0, moving <= duration else { return nil }
        start = rawStart.wholeActivitySecond
        end = rawEnd.wholeActivitySecond
        let elapsed = Int(end.timeIntervalSince(start))
        guard elapsed > 0 else { return nil }
        active = moving == duration ? elapsed : min(elapsed, Int(moving.rounded()))
        guard active > 0 else { return nil }
        guard let intervals else {
            pauses = nil
            return
        }
        guard intervals.count <= 200 else { return nil }
        var previous = rawStart
        var total = 0.0
        var written = 0
        var result: [ActivityContract.ActivityPause] = []
        let budget = elapsed - active
        for (index, interval) in intervals.enumerated() {
            guard interval.start >= previous, interval.duration > 0, interval.end <= rawEnd else { return nil }
            let before = min(active, max(0, Int((interval.start.timeIntervalSince(rawStart) - total).rounded())))
            total += interval.duration
            previous = interval.end
            let through = index == intervals.count - 1 ? budget : min(budget, Int(total.rounded()))
            if through > written {
                result.append(.init(start: start.addingTimeInterval(Double(before + written)),
                                    end: start.addingTimeInterval(Double(before + through))))
            }
            written = through
        }
        guard abs(duration - total - moving) < 0.001 else { return nil }
        pauses = result
    }
}
