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

    /// What the entry forms open with.
    static var entry: DirectionNoDeviceEntry {
        DirectionNoDeviceEntry(sleep: sleepRating, rested: restedRating, soreness: soreness, quality: quality, bedtime: bedtime, wake: wake)
    }

    static var data: DirectionNoDeviceData { data(locale: .current) }

    static func data(locale: Locale) -> DirectionNoDeviceData {
        let device = DirectionDeviceFixtures.device
        return DirectionNoDeviceData(day: device.day, checkInSeconds: seconds, ratings: ratings, readiness: readiness,
                                     readinessEstimate: DirectionDetailFormat.text("moderate_to_high", locale: locale), range: range,
                                     morningBand: morningBand, checkedBand: checkedBand, needle: needle, consistencyFill: consistencyFill,
                                     bedtime: bedtime, wake: wake, asleep: asleep, quality: quality, need: need, debt: debt,
                                     windowMinutes: windowMinutes, consistentNights: consistentNights, nights: nights, days: days,
                                     sleepBars: sleepBars, healthBars: healthBars, trend: trend,
                                     workoutType: DirectionDetailFormat.text("strength", locale: locale), workoutMinutes: device.workoutMinutes,
                                     exertion: device.exertion)
    }
}
#endif
