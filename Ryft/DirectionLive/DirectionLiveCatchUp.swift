import Foundation

enum DirectionLiveCatchUp {
    static func derive(screen: DirectionScreenState, firstImport: Bool, status: SyncStatus?, importProgress: ImportProgress?) -> DirectionCatchUpData? {
        guard firstImport, screen != .offline, screen != .syncError, screen != .busy, screen != .pageError else { return nil }
        return DirectionCatchUpData(syncedTo: status?.latest.values.max(), fraction: importProgress?.fraction)
    }
}
