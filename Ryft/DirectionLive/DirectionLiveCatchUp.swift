import Foundation

enum DirectionLiveCatchUp {
    static func derive(screen: DirectionScreenState, hasUploadWork: Bool, status: SyncStatus?, day: String,
                       scoringLedger: [String: ScoringWord], importProgress: ImportProgress?) -> DirectionCatchUpData? {
        guard screen != .offline, screen != .syncError, screen != .busy, screen != .pageError else { return nil }
        let pending = status.map { status in
            // A scored push can answer a day before the next status read does.
            status.pendingDays.contains { scoringLedger[$0]?.kind != .scored }
                || (status.today.day == day && status.today.state == .pending && scoringLedger[day]?.kind != .scored)
        } ?? false
        guard hasUploadWork || pending else { return nil }
        return DirectionCatchUpData(syncedTo: status?.latest.values.max(), fraction: importProgress?.fraction)
    }
}
