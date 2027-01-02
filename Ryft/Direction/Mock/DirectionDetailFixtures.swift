// The detail frames' frozen values (133:841 and the other detail frames), and the view data built from them.
#if DEBUG
import SwiftUI

/// 133:841 and 125:761 share the frozen Today measurements.
struct DirectionRecoveryFixture {
    let increase = 6
    let days = 14
    let bars: [CGFloat] = [27, 32, 29, 38, 35, 45, 33, 42, 47, 38, 45, 51, 46, 58]
    let respiratoryRate = 14.2

    func data(_ device: DirectionDeviceFixtures, locale: Locale = .current) -> DirectionRecoveryData {
        DirectionRecoveryData(day: device.day, recovery: device.recovery,
                              briefingTitle: DirectionDetailFormat.text("recovery_is_high", locale: locale),
                              briefingSubtitle: DirectionDetailFormat.text("a_good_day_for_a_hard_session", locale: locale),
                              scoreState: DirectionDetailFormat.text("high", locale: locale), change: increase, days: days, bars: bars, hrv: device.hrv,
                              hrvDelta: 6, restingHeartRate: device.health.restingHeartRate, restingDelta: -2,
                              respiratoryRate: respiratoryRate, scores: scoreContext(device))
    }
    private func scoreContext(_ device: DirectionDeviceFixtures) -> DirectionScoreContext {
        let week: [DirectionScoreDay] = [
            .init(recovery: 61, strain: 8.1, target: 9...12, hrv: 64, pulse: 55),
            .init(recovery: 72, strain: 13.6, target: 11...14, hrv: 58, pulse: 57),
            .init(recovery: 65, strain: 17.0, target: 10...13, hrv: 66, pulse: 54),
            .init(recovery: 84, strain: 10.1, target: 10...15, hrv: 57, pulse: 55),
            .init(recovery: 77, strain: 16.4, target: 12...16, hrv: 67, pulse: 55),
            .init(recovery: device.recovery - increase, strain: 11.2, target: 9.7...13.7, hrv: 61, pulse: 54),
            .init(recovery: device.recovery, strain: device.today.strain, target: device.today.strainTarget,
                  hrv: Double(device.hrv), pulse: Double(device.health.restingHeartRate)),
        ]
        let rows = device.trainData.activities.map { row in
            let link = DirectionTrainBrowserLink { _ in
                let minutes = row.strength ? device.workoutMinutes : device.train.runMinutes
                let duration = DirectionTrainDetail.Metric(id: "duration", label: DirectionDetailFormat.text("workout_duration"),
                                                           value: DirectionDetailFormat.integer(minutes, locale: .current), unit: UnitDuration.minutes.symbol)
                let more = row.strength
                    ? DirectionTrainDetail.Metric(id: "sets", label: DirectionDetailFormat.text("total_sets"), value: "12")
                    : DirectionTrainDetail.Metric(id: "distance", label: DirectionDetailFormat.text("workout_distance"),
                                                  value: DirectionDetailFormat.decimal(device.train.runDistance, locale: .current),
                                                  unit: UnitLength.kilometers.symbol)
                return AnyView(DirectionTrainDetail(prefix: "strainActivity", title: row.title, subtitle: row.detail, metrics: [duration, more]))
            }
            return DirectionTrainBrowserRow(row: row, destination: link)
        }
        return DirectionScoreContext(week: week, night: device.night, activeMinutes: device.train.activeMinutes, energy: 386, activities: rows)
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
        return DirectionSleepDetailData(day: device.day, night: device.night, stages: stages, inBedMinutes: 452, efficiency: efficiency,
                                        efficiencyChange: efficiencyChange, hrv: device.hrv, hrvDelta: device.delta,
                                        respiratoryRate: recovery.respiratoryRate,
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
        DirectionLoadData(cardio: cardio, muscular: muscular, activeTime: activeTime, activeEnergy: activeEnergy, vo2: Double(vo2), hrRecovery: hrRecovery,
                          sets: sets, volume: Double(volume), timeDelta: timeDelta, energyDelta: energyDelta, hrDelta: hrDelta, volumeDelta: volumeDelta,
                          comparisonDays: comparisonDays, freshness: freshness)
    }
}

struct DirectionAgeFixture {
    let age = 28.4
    let delta = -2.6
    let calendarAge = 31
    let range = 21.0...41.0

    func data(_ device: DirectionDeviceFixtures) -> DirectionAgeData {
        DirectionAgeData(day: device.day, age: age, delta: delta, calendarAge: calendarAge, interval: range, components: [
            .init(input: .restingHeartRate, value: Double(device.health.restingHeartRate), unit: "bpm", years: -1.4, state: .ok),
            .init(input: .sleep, value: Double(device.sleepDuration.components.seconds) / 60, unit: "min", years: -0.9, state: .ok),
            .init(input: .heartZones, value: 312, unit: "min_per_week", years: -0.8, state: .ok),
            .init(input: .cardioFitness, value: Double(DirectionLoadFixture().vo2), unit: "ml_kg_min", years: 0.5, state: .ok),
        ])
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
