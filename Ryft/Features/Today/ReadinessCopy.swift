import Foundation

enum ReadinessCopy {
    static var firstSyncedNight: String {
        String(localized: "You’ll see your scores once your first night’s sleep data has synced.")
    }

    static var noReadiness: String {
        String(localized: "Not enough data to calculate your readiness yet.",
               comment: "Note under Today's orbit when the day was scored without a readiness score.")
    }
}
