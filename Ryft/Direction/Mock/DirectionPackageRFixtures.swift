#if DEBUG
import SwiftUI

enum DirectionPackageRFixtures {
    static let calendar = DirectionDetailFormat.utcCalendar
    static let day = DirectionDeviceFixtures.device.day
    static let importCounts = (sleepNights: 22, workouts: 18, heartRateDays: 28)

    static func today(basedOnGoals: Bool, locale: Locale) -> DirectionTodayData {
        let device = DirectionDeviceFixtures.device
        let health = device.healthData
        let metric: DirectionFocusMetric = basedOnGoals ? .rhr : .hrv
        let focus = DirectionTodayFocus(metric: metric, reading: health.reading(for: metric, locale: locale), basedOnGoals: basedOnGoals,
                                        delta: basedOnGoals ? health.heartRateDelta : health.hrvDelta, comparisonDays: health.comparisonDays)
        return DirectionTodayData(
            day: day, briefingSubtitle: DirectionDetailFormat.text("recovery_is_high_great_day_for_a_workout", locale: locale),
            recovery: device.recovery, strain: Double(device.strain), strainTarget: 12...15,
            hrv: health.hrv, hrvDelta: health.hrvDelta, comparisonDays: health.comparisonDays, hrvBars: device.barHeights,
            night: device.night, recoveryBand: DirectionDetailFormat.text("high", locale: locale), hrvMetric: "SDNN", focus: focus
        )
    }

    static func recovery(withDrivers: Bool, locale: Locale) -> DirectionRecoveryData {
        let device = DirectionDeviceFixtures.device
        let fixture = DirectionRecoveryFixture()
        return DirectionRecoveryData(
            day: day, recovery: device.recovery, briefingTitle: DirectionDetailFormat.text("recovery_is_high", locale: locale),
            briefingSubtitle: DirectionDetailFormat.text("a_good_day_for_a_hard_session", locale: locale),
            scoreState: DirectionDetailFormat.text("high", locale: locale), change: fixture.increase, days: fixture.days, bars: fixture.bars,
            hrv: 68, hrvMetric: "SDNN", hrvDelta: 6, restingHeartRate: 53, restingDelta: -2, respiratoryRate: fixture.respiratoryRate,
            respiratoryStable: withDrivers, drivers: withDrivers ? recoveryDrivers : nil
        )
    }

    private static let recoveryDrivers: [DirectionRecoveryDriver] = [
        .init(metric: .hrv, value: 68, range: .init(bounds: 52...71, position: .within), hrvMetric: "SDNN"),
        .init(metric: .rhr, value: 49, range: .init(bounds: 50...55, position: .below)),
        .init(metric: .sleep, value: 94, range: .init(bounds: 78...92, position: .above)),
        .init(metric: .strain, value: 13.4, range: nil),
    ]
}
#endif
