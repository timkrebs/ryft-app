#if DEBUG
import SwiftUI

/// The entry controls start at 139:1318 / 1376. Results always come from 139:1468 / 1547 / 1636.
enum DirectionNoDeviceFixtures {
    static let seconds = 20
    static let ratings = 1...5
    static let sleepRating = 4
    static let restedRating = 3
    static let soreness = DirectionSoreness.little
    static let quality = DirectionSleepQuality.good
    static let bedtime = 23 * 60 + 10
    static let wake = 6 * 60 + 50
    static let asleep = 460
    static let readiness = 68
    static let range = 61...75
    // Readiness and consistency tracks span 329 pt. These coordinates are painted in the frames.
    static let morningBand: ClosedRange<CGFloat> = (171 / 329)...(263 / 329)
    static let checkedBand: ClosedRange<CGFloat> = (201 / 329)...(247 / 329)
    static let needle: CGFloat = 224 / 329
    static let consistencyFill: CGFloat = 234 / 329
    static let need = 465
    static let debt = 5
    static let windowMinutes = 35
    static let consistentNights = 5
    static let nights = 7
    static let days: [LocalizedStringKey] = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    static let sleepBars: [CGFloat] = [42, 38, 46, 33, 43, 40, 45]
    static let healthBars: [CGFloat] = [22, 20, 24, 17, 22, 21, 24]
    // 139:1657.svg, ordinates measured upwards from the baseline.
    static let trend: [Double] = [0, 6, 4, 16, 10, 24, 20]

    static var rangeLabel: String { DirectionDetailFormat.text("range_61_75", range.lowerBound, range.upperBound) }
    static var times: String { DirectionDetailFormat.text("sleep_time_range", DirectionProfileFixtures.clock(bedtime), DirectionProfileFixtures.clock(wake)) }
    static var sleepSummary: String {
        DirectionDetailFormat.text("23_10_06_50_good", DirectionProfileFixtures.clock(bedtime), DirectionProfileFixtures.clock(wake),
                                   DirectionDetailFormat.text("good"))
    }

    static var consistency: String { DirectionDetailFormat.text("bedtime_within_35_min_on_5_of_7_nights", windowMinutes.formatted(), consistentNights, nights) }
}

enum DirectionSoreness: String, CaseIterable {
    case none, little = "a_little", lot = "a_lot"
}

enum DirectionSleepQuality: String, CaseIterable {
    case poor, ok = "sleep_quality_ok", good, great
}

struct DirectionNoDeviceEntry {
    var sleep = DirectionNoDeviceFixtures.sleepRating
    var rested = DirectionNoDeviceFixtures.restedRating
    var soreness = DirectionNoDeviceFixtures.soreness
    var quality = DirectionNoDeviceFixtures.quality
    var bedtime = DirectionNoDeviceFixtures.bedtime
    var wake = DirectionNoDeviceFixtures.wake
}
#endif
