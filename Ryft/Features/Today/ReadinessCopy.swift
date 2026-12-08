import Foundation

enum ReadinessCopy {
    static var firstSyncedNight: String {
        String(localized: "Your scores appear after the first synced night.")
    }

    static var noReadiness: String {
        String(localized: "Readiness is unavailable from the data received.",
               comment: "Note under Today's orbit when the day was scored without a readiness score.")
    }
}
