import Foundation

/// P1 (D480). Pure checks for a future summary writer. No network, persistence or capability changes.
extension ActivityContract.ActivityPut {
    /// Returns only a contract field name, never a user's value. The server owns revision and access decisions.
    func invalidField(now: Date, current: ActivityContract.Activity? = nil) -> String? {
        guard baseRevision >= 0 else { return "base_revision" }
        guard Self.validToken(sport) else { return "sport" }
        if let variant, !Self.validToken(variant) { return "variant" }
        let latest = now.addingTimeInterval(300)
        guard Self.wholeSecond(start), start >= now.addingTimeInterval(-400 * 86400) else { return "start" }
        let elapsed = end.timeIntervalSince(start)
        guard Self.wholeSecond(end), end <= latest, elapsed > 0, elapsed <= 86400 else { return "end" }
        guard !timezone.isEmpty, timezone != "Local", TimeZone(identifier: timezone) != nil else { return "timezone" }
        guard activeSec >= 1, Double(activeSec) <= elapsed else { return "active_sec" }
        if let field = invalidPauseField(elapsed: elapsed) { return field }
        guard (distanceM == nil) == (distanceSource == nil) else { return "distance_m" }
        if let distanceM, !(distanceM > 0 && distanceM <= 1_000_000) { return "distance_m" }
        switch distanceSource {
        case .entered where input == .gps: return "distance_source"
        case .gps, .gpsPartial:
            guard input == .gps else { return "distance_source" }
        default: break
        }
        if let rpe, !((1...10).contains(rpe) && (rpe * 2).rounded() == rpe * 2) { return "rpe" }
        if let note, note.isEmpty || note.unicodeScalars.count > 500 || note.utf8.contains(0) { return "note" }
        // The Go contract treats 0001-01-01T00:00:00Z as a missing timestamp.
        let zero = Date(timeIntervalSince1970: -62_135_596_800)
        guard clientCreatedAt != zero, clientCreatedAt <= latest else { return "client_created_at" }
        guard clientUpdatedAt != zero, clientUpdatedAt >= clientCreatedAt, clientUpdatedAt <= latest else { return "client_updated_at" }
        if let current, current.deletedAt == nil, current.revision == baseRevision {
            guard current.input == input.rawValue else { return "input" }
            if input == .gps, current.distanceM != distanceM || current.distanceSource != distanceSource?.rawValue {
                return "distance_m"
            }
        }
        return nil
    }

    private func invalidPauseField(elapsed: TimeInterval) -> String? {
        guard let pauses else { return nil }
        guard pauses.count <= 200 else { return "pauses" }
        var previous = start
        var active = elapsed
        for pause in pauses {
            guard Self.wholeSecond(pause.start), Self.wholeSecond(pause.end),
                  pause.start >= previous, pause.start < pause.end, pause.end <= end else { return "pauses" }
            active -= pause.end.timeIntervalSince(pause.start)
            previous = pause.end
        }
        if abs(active - Double(activeSec)) <= 1 { return nil }
        return pauses.isEmpty ? "active_sec" : "pauses"
    }

    private static func wholeSecond(_ date: Date) -> Bool {
        let seconds = date.timeIntervalSince1970
        return seconds.isFinite && seconds.rounded() == seconds
    }

    private static func validToken(_ token: String) -> Bool {
        let bytes = token.utf8
        guard let first = bytes.first, (97...122).contains(first), bytes.count <= 32 else { return false }
        return bytes.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 95 }
    }
}

extension ActivityContract {
    /// The five planned activity codes remain outside the shared APIErrorCode table until P2.
    enum Failure: String, Sendable {
        case notEnabled = "activities_not_enabled"
        case conflict = "activity_conflict"
        case predatesConsent = "activity_predates_consent"
        case deleted = "activity_deleted"
        case syncReset = "activity_sync_reset"

        init?(status: Int, body: APIErrorBody) {
            guard let code = body.rawCode, let failure = Self(rawValue: code) else { return nil }
            switch (status, failure) {
            case (403, .notEnabled), (409, .conflict), (409, .predatesConsent), (409, .syncReset), (410, .deleted):
                self = failure
            default: return nil
            }
        }
    }
}
