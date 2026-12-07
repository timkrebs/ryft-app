import Foundation

enum ReadinessCopy {
    static var firstSyncedNight: String {
        String(localized: "Your scores appear after the first synced night.")
    }

    static var noReadiness: String {
        String(localized: "No readiness yet today. It appears once last night has synced.")
    }
}
