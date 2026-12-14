#if DEBUG
import SwiftUI

/// The state frames' frozen values: the request ID, the sync time, the calibration night, the busy wait, the empty
/// search and the last recorded night.
enum DirectionStateFixtures {
    static let requestID = "a81f…c2"
    static let emptyCount = 0
    static let previousNight = Date(timeIntervalSince1970: 1_796_860_800)
    static let previousSleepMinutes = 432
    static let previousSleepPercent = 88

    static let night: Int64 = 3
    static let nights: Int64 = 7
    static let lastSync = DateComponents(hour: 7, minute: 12)

    static var data: DirectionStateData {
        DirectionStateData(day: DirectionDeviceFixtures.device.day, requestID: requestID, lastSync: lastSync, calibrationNight: night,
                           calibrationNights: nights, busySeconds: DirectionTimingFixtures.busySeconds, emptyCount: emptyCount,
                           searchQuery: DirectionDetailFormat.text("activity_search_sample"), previousNight: previousNight,
                           previousSleepMinutes: previousSleepMinutes, previousSleepPercent: previousSleepPercent)
    }
}
#endif
