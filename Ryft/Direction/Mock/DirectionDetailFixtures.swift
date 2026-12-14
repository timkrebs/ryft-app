// The detail frames' frozen values (133:841 and the other detail frames), and the view data built from them.
#if DEBUG
import SwiftUI

/// 133:841 and 125:761 share the frozen Today measurements.
struct DirectionRecoveryFixture {
    let increase = 6
    let days = 14
    let bars: [CGFloat] = [27, 32, 29, 38, 35, 45, 33, 42, 47, 38, 45, 51, 46, 58]
    let respiratoryRate = 14.2
    var respiratoryStatus: String { DirectionDetailFormat.text("stable") }
    // Bands and needles in the 107 pt gauges of 133:841.
    let hrvGauge = DirectionGaugeMarks(band: 59...98, needle: 107)
    let restingGauge = DirectionGaugeMarks(band: 46...85, needle: 55)
    let sleepGauge = DirectionGaugeMarks(band: 65...104, needle: 117)
    let strainGauge = DirectionGaugeMarks(band: 39...91, needle: 81)

    func data(_ device: DirectionDeviceFixtures) -> DirectionRecoveryData {
        DirectionRecoveryData(day: device.day, recovery: device.recovery, briefingTitle: DirectionDetailFormat.text("recovery_is_high"),
                              briefingSubtitle: DirectionDetailFormat.text("a_good_day_for_a_hard_session"),
                              scoreState: DirectionDetailFormat.text("high"), increase: increase, days: days, bars: bars, hrv: device.hrv,
                              hrvGauge: hrvGauge, restingHeartRate: device.health.restingHeartRate, restingGauge: restingGauge,
                              sleepScore: device.sleepScore, sleepGauge: sleepGauge, strainYesterday: device.train.performance,
                              strainGauge: strainGauge, respiratoryRate: respiratoryRate, respiratoryStatus: respiratoryStatus,
                              skinTemperatureDelta: device.health.temperatureDelta, skinTemperatureStatus: DirectionDetailFormat.text("in_range"))
    }
}

struct DirectionSleepFixture {
    let stages: [DirectionStageShare] = [
        .init(stage: .awake, minutes: 14, percent: 3, bar: 0.06), .init(stage: .rem, minutes: 104, percent: 23, bar: 0.46),
        .init(stage: .light, minutes: 226, percent: 50, bar: 1), .init(stage: .deep, minutes: 108, percent: 24, bar: 0.48),
    ]
    let efficiency = 97
    let efficiencyChange = 2
    let debtMinutes = 20
    let debtChange = -25

    func data(_ device: DirectionDeviceFixtures) -> DirectionSleepDetailData {
        let recovery = DirectionRecoveryFixture()
        return DirectionSleepDetailData(day: device.day, night: device.night, stages: stages, efficiency: efficiency,
                                        efficiencyChange: efficiencyChange, hrv: device.hrv, hrvDelta: device.delta,
                                        respiratoryRate: recovery.respiratoryRate, respiratoryStatus: recovery.respiratoryStatus,
                                        debtMinutes: debtMinutes, debtChange: debtChange, comparisonDays: device.comparisonDays)
    }
}

/// 133:988 and 133:1000 draw the arc ends at 55%, 33%, and the two bands below.
struct DirectionLoadFixture {
    let cardio = DirectionLoadDialData(title: "cardio", state: "peaking", value: 17, optimal: 14...22, position: 0.55,
                                       band: 0.45...0.71, tint: DirectionColor.strain)
    let muscular = DirectionLoadDialData(title: "muscular", state: "building", value: 18, optimal: 17...38, position: 0.33,
                                         band: 0.31...0.7, tint: DirectionColor.recovery)
    let activeTime = Duration.seconds((12 * 60 + 56) * 60)
    let activeEnergy = 4316
    let vo2 = 48
    let hrRecovery = 32
    let sets = 46
    let volume = 8420
    let timeDelta = 8
    let energyDelta = 5
    let hrDelta = 2
    let volumeDelta = 6
    let freshness: [DirectionFreshness] = [
        .init(title: "chest", percent: 100, tint: DirectionColor.recovery), .init(title: "lats", percent: 90, tint: DirectionColor.recovery),
        .init(title: "quads", percent: 40, tint: DirectionColor.strain), .init(title: "glutes", percent: 55, tint: DirectionColor.sleep),
    ]

    func data(comparisonDays: Int) -> DirectionLoadData {
        DirectionLoadData(cardio: cardio, muscular: muscular, activeTime: activeTime, activeEnergy: activeEnergy, vo2: vo2, hrRecovery: hrRecovery,
                          sets: sets, volume: volume, timeDelta: timeDelta, energyDelta: energyDelta, hrDelta: hrDelta, volumeDelta: volumeDelta,
                          comparisonDays: comparisonDays, freshness: freshness)
    }
}

struct DirectionAgeFixture {
    let age = 28.4
    let younger = 2.6
    let calendarAge = 31
    let range = 21...41
    let nextUpdate = 6
    let activityHours = 5.2
    let gauge: CGFloat = 122 / 329
    let calendarMark: CGFloat = 165 / 329
    let band: ClosedRange<CGFloat> = 0...(165 / 329)

    func data(_ device: DirectionDeviceFixtures) -> DirectionAgeData {
        DirectionAgeData(day: device.day, age: age, younger: younger, calendarAge: calendarAge, range: range, nextUpdate: nextUpdate, gauge: gauge,
                         calendarMark: calendarMark, band: band, restingHeartRate: device.health.restingHeartRate, restingEffect: -1.4,
                         sleepDuration: device.sleepDuration, sleepEffect: -0.9, activityHours: activityHours, activityEffect: -0.8,
                         vo2: DirectionLoadFixture().vo2, vo2Effect: 0.5)
    }
}

struct DirectionNutritionFixture {
    let fuel = DirectionFuelFixture(fatTint: DirectionColor.inactive)
    let score = 78
    let quality = 74
    let glucose: CGFloat = 43 / 197
    let glucoseBand: ClosedRange<CGFloat> = 0...(79 / 197)
    let targetFill: CGFloat = 255 / 329
    let energy = -537
    let energyGauge: CGFloat = 76 / 329
    let energyBand: ClosedRange<CGFloat> = (123 / 329)...(205 / 329)
    let energyTicks = [-1000, 0, 1000]
    let foods = 18
    let contributors: [DirectionContributor] = [
        .init(title: "vegetables", icon: .leaf, fraction: 0.8, delta: 3), .init(title: "whole_grains", icon: .grain, fraction: 0.35, delta: 1),
        .init(title: "healthy_oils", icon: .drop, fraction: 0.6, delta: 2), .init(title: "fruit", icon: .fruit, fraction: 0.6, delta: 2),
        .init(title: "nuts_and_legumes", icon: .dot, fraction: 0.06, delta: 0), .init(title: "omega_3", icon: .fish, fraction: 0.3, delta: 1),
    ]
    let scoreDelta = 4
    let protein = 118
    let proteinDelta = 6
    let dailyEnergy = -320
    let mealsPerDay = 3.2
    let mealTimes = [DateComponents(hour: 7, minute: 30), DateComponents(hour: 12, minute: 45), DateComponents(hour: 19, minute: 10)]

    func data(day: Date, comparisonDays: Int) -> DirectionNutritionData {
        DirectionNutritionData(day: day, fuel: fuel.data, score: score, scoreState: DirectionDetailFormat.text("good"), scoreDelta: scoreDelta,
                               quality: quality, glucose: glucose, glucoseState: DirectionDetailFormat.text("low"), glucoseBand: glucoseBand,
                               targetFill: targetFill, energy: energy, energyGauge: energyGauge, energyBand: energyBand, energyTicks: energyTicks,
                               foods: foods, targetGoal: "maintain", dailyEnergyState: DirectionDetailFormat.text("deficit"),
                               contributors: contributors, protein: protein, proteinDelta: proteinDelta, dailyEnergy: dailyEnergy,
                               mealsPerDay: mealsPerDay, mealTimes: mealTimes, comparisonDays: comparisonDays)
    }
}
#endif
