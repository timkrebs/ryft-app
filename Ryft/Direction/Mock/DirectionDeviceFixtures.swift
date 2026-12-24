// The frozen values of the device frames (116:494 and the detail frames), and the view data the prototype builds from
// them. One producer of the screens' inputs; the live app is the other (F2).
#if DEBUG
import SwiftUI

/// Device content shared by 116:494 and the presenting screen of 125:483.
struct DirectionDeviceFixtures {
    static let device = DirectionDeviceFixtures()
    let train = DirectionTrainFixture()
    let fuel = DirectionFuelFixture()
    let health = DirectionHealthFixture()
    // 2026-12-12 00:00 UTC. Keep the fixture's day and clock independent of the host time zone.
    let day = Date(timeIntervalSince1970: 1_797_033_600)
    let recovery = 82
    let strain = 12
    let optimalRange = 64...91
    let hrv = 68
    let delta = 9
    var comparisonDays = 7
    let sleepScore = 91
    let sleepDuration = Duration.seconds(7 * 3600 + 32 * 60)
    let bedBy = DateComponents(hour: 22, minute: 50)
    let sleepTicks = [DateComponents(hour: 23, minute: 38), DateComponents(hour: 3, minute: 0), DateComponents(hour: 7, minute: 10)]
    let workoutMinutes = 55
    let exertion = 7
    let breakfastEnergy = 420

    // 131:483–497, heights in the 50 pt HRV plot.
    let barHeights: [CGFloat] = [7.5, 12.4, 7.5, 17.3, 12.4, 22.2, 17.3, 12.4, 22.2, 27.1, 22.2, 32, 27.1, 41.8, 46.7]

    // Start of each stage in the 284 pt-wide 116:722 vector.
    let stages: [DirectionStageStart] = [
        .init(start: 0, stage: .light), .init(start: 19.6, stage: .deep), .init(start: 46.4, stage: .light), .init(start: 66.1, stage: .rem),
        .init(start: 85.7, stage: .light), .init(start: 105.4, stage: .deep), .init(start: 130.4, stage: .light), .init(start: 148.3, stage: .rem),
        .init(start: 169.7, stage: .awake), .init(start: 175, stage: .light), .init(start: 198.3, stage: .deep), .init(start: 219.7, stage: .light),
        .init(start: 234, stage: .rem), .init(start: 253.6, stage: .awake), .init(start: 259, stage: .light), .init(start: 271.5, stage: .rem),
    ]

    var night: DirectionNightData {
        DirectionNightData(score: sleepScore, duration: sleepDuration, bedBy: bedBy, ticks: sleepTicks, stages: stages, wakeGoal: sleepTicks.last,
                           coverage: 90, need: .init(minutes: 502, parts: .init(base: 480, strain: 20, debt: 12, napCredit: 10)))
    }

    var today: DirectionTodayData {
        DirectionTodayData(day: day, briefingSubtitle: DirectionDetailFormat.text("recovery_is_high_great_day_for_a_workout"),
                           recovery: recovery, strain: Double(strain), strainTarget: Double(optimalRange.lowerBound)...Double(optimalRange.upperBound),
                           hrv: hrv, hrvDelta: delta,
                           comparisonDays: comparisonDays, hrvBars: barHeights, night: night)
    }

    static var workoutTitle: String { DirectionDetailFormat.text("strength_upper_body") }

    var trainData: DirectionTrainData { trainData(locale: .current) }

    func trainData(locale: Locale) -> DirectionTrainData {
        let distance = train.runDistance.formatted(.number.served(digits: 1).locale(locale))
        let rows: [DirectionTrainActivity] = [
            .init(id: "strength", title: DirectionWorkoutFormat.text("strength_upper_body", locale: locale),
                  detail: DirectionWorkoutFormat.text("strength_session_detail", locale: locale, DirectionDetailFormat.clock(train.strengthTime),
                                                      DirectionDetailFormat.integer(workoutMinutes, locale: locale),
                                                      DirectionDetailFormat.integer(exertion, locale: locale)),
                  icon: .dumbbell, strength: true, destination: .preview(effortData(locale: locale))),
            .init(id: "run", title: DirectionWorkoutFormat.text("run_distance", locale: locale, distance),
                  detail: DirectionWorkoutFormat.text("run_session_detail", locale: locale, DirectionDetailFormat.clock(train.runTime),
                                                      DirectionDetailFormat.integer(train.runMinutes, locale: locale),
                                                      train.pace.formatted(.time(pattern: .minuteSecond))),
                  icon: .run, strength: false,
                  destination: .preview(.init(range: 1...10, initial: nil,
                                              workoutTitle: DirectionWorkoutFormat.text("run_distance", locale: locale, distance),
                                              workoutMinutes: train.runMinutes))),
        ]
        return DirectionTrainData(steps: train.steps, stepGoal: train.stepGoal, stepPercent: train.stepPercent, activeMinutes: train.activeMinutes,
                                  minuteGoal: train.minuteGoal, activePercent: train.activePercent, activities: rows, performance: train.performance,
                                  performanceDelta: train.performanceDelta, comparisonDays: comparisonDays, week: train.week, trend: train.trend)
    }

    var fuelData: DirectionFuelData { fuel.data }

    var healthData: DirectionHealthData {
        DirectionHealthData(hrv: hrv, hrvDelta: delta, restingHeartRate: health.restingHeartRate, heartRateDelta: health.heartRateDelta,
                            comparisonDays: comparisonDays, sleepScore: sleepScore, sleepDuration: sleepDuration, oxygenPercent: health.oxygenPercent,
                            hrvTrend: health.hrvTrend.map(Optional.some), heartRateTrend: health.heartRateTrend.map(Optional.some), sleepBars: health.sleepBars,
                            oxygenBars: health.oxygenBars)
    }

    var quickAdd: DirectionQuickAddData {
        DirectionQuickAddData(workoutTitle: Self.workoutTitle, mealTitle: DirectionDetailFormat.text("greek_yogurt_berries_oats"),
                              mealType: DirectionDetailFormat.text("breakfast"), workoutMinutes: workoutMinutes, exertion: exertion,
                              mealEnergy: breakfastEnergy)
    }

    var recoveryData: DirectionRecoveryData { DirectionRecoveryFixture().data(self) }
    var sleepData: DirectionSleepDetailData { DirectionSleepFixture().data(self) }
    var loadData: DirectionLoadData { DirectionLoadFixture().data(comparisonDays: comparisonDays) }
    var ageData: DirectionAgeData { DirectionAgeFixture().data(self) }
    var nutritionData: DirectionNutritionData { DirectionNutritionFixture().data(day: day, comparisonDays: comparisonDays) }
    var muscleData: DirectionMuscleData { DirectionMuscleFixture().data(day: day, comparisonDays: comparisonDays) }
    var activityData: DirectionActivityData { DirectionActivityFixture().data }
    var effortData: DirectionEffortData { effortData(locale: .current) }
    func effortData(locale: Locale) -> DirectionEffortData {
        let baseline = DirectionEffortFixture.data(initial: exertion, workoutMinutes: workoutMinutes)
        return DirectionEffortData(range: baseline.range, initial: baseline.initial,
                                   workoutTitle: DirectionWorkoutFormat.text("strength_upper_body", locale: locale),
                                   workoutMinutes: baseline.workoutMinutes)
    }
}

extension DirectionAppData {
    /// Every screen's values as the prototype's frames draw them.
    static var fixture: DirectionAppData { fixture(locale: .current) }

    static func fixture(locale: Locale) -> DirectionAppData {
        let device = DirectionDeviceFixtures.device
        return DirectionAppData(today: device.today, train: device.trainData(locale: locale), fuel: device.fuelData, health: device.healthData,
                                quickAdd: device.quickAdd, recovery: device.recoveryData, sleep: device.sleepData, load: device.loadData,
                                age: device.ageData, nutrition: device.nutritionData, muscles: device.muscleData,
                                activities: device.activityData, effort: device.effortData(locale: locale), noDevice: DirectionNoDeviceFixtures.data(locale: locale),
                                profile: DirectionProfileFixtures.data, states: DirectionStateFixtures.data)
    }
}
#endif
