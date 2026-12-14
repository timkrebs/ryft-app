// What the detail pages show. Plain values: the screens choose the labels and format everything in their locale.
// The producers build these in other files, so each keeps an explicit init (ci-quality trap 12: memberwise inits differ
// across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

/// A band and a needle on a ruler gauge of `DirectionDetailMetrics.movedGaugeWidth`.
struct DirectionGaugeMarks {
    let band: ClosedRange<CGFloat>
    let needle: CGFloat

    init(band: ClosedRange<CGFloat>, needle: CGFloat) {
        self.band = band
        self.needle = needle
    }
}

struct DirectionRecoveryData {
    let day: Date
    let recovery: Int
    /// The briefing: what the score means today.
    let briefingTitle: String
    let briefingSubtitle: String
    let scoreState: String
    let increase: Int
    let days: Int
    /// Heights of the recovery bars in their plot.
    let bars: [CGFloat]
    let hrv: Int
    let hrvGauge: DirectionGaugeMarks
    let restingHeartRate: Int
    let restingGauge: DirectionGaugeMarks
    let sleepScore: Int
    let sleepGauge: DirectionGaugeMarks
    let strainYesterday: Double
    let strainGauge: DirectionGaugeMarks
    let respiratoryRate: Double
    let respiratoryStatus: String?
    let skinTemperatureDelta: Double
    let skinTemperatureStatus: String?

    init(day: Date, recovery: Int, briefingTitle: String, briefingSubtitle: String, scoreState: String, increase: Int, days: Int,
         bars: [CGFloat], hrv: Int, hrvGauge: DirectionGaugeMarks, restingHeartRate: Int, restingGauge: DirectionGaugeMarks,
         sleepScore: Int, sleepGauge: DirectionGaugeMarks, strainYesterday: Double, strainGauge: DirectionGaugeMarks,
         respiratoryRate: Double, respiratoryStatus: String?, skinTemperatureDelta: Double, skinTemperatureStatus: String?) {
        self.day = day
        self.recovery = recovery
        self.briefingTitle = briefingTitle
        self.briefingSubtitle = briefingSubtitle
        self.scoreState = scoreState
        self.increase = increase
        self.days = days
        self.bars = bars
        self.hrv = hrv
        self.hrvGauge = hrvGauge
        self.restingHeartRate = restingHeartRate
        self.restingGauge = restingGauge
        self.sleepScore = sleepScore
        self.sleepGauge = sleepGauge
        self.strainYesterday = strainYesterday
        self.strainGauge = strainGauge
        self.respiratoryRate = respiratoryRate
        self.respiratoryStatus = respiratoryStatus
        self.skinTemperatureDelta = skinTemperatureDelta
        self.skinTemperatureStatus = skinTemperatureStatus
    }
}

/// One sleep stage's share of the night.
struct DirectionStageShare {
    let stage: DirectionSleepStage
    let minutes: Int
    let percent: Int
    /// The bar's length, the longest stage being 1.
    let bar: CGFloat

    init(stage: DirectionSleepStage, minutes: Int, percent: Int, bar: CGFloat) {
        self.stage = stage
        self.minutes = minutes
        self.percent = percent
        self.bar = bar
    }
}

struct DirectionSleepDetailData {
    let day: Date
    let night: DirectionNightData
    let stages: [DirectionStageShare]
    let efficiency: Int
    let efficiencyChange: Int
    let hrv: Int
    let hrvDelta: Int
    let respiratoryRate: Double
    let respiratoryStatus: String?
    let debtMinutes: Int
    let debtChange: Int
    let comparisonDays: Int

    init(day: Date, night: DirectionNightData, stages: [DirectionStageShare], efficiency: Int, efficiencyChange: Int, hrv: Int,
         hrvDelta: Int, respiratoryRate: Double, respiratoryStatus: String?, debtMinutes: Int, debtChange: Int, comparisonDays: Int) {
        self.day = day
        self.night = night
        self.stages = stages
        self.efficiency = efficiency
        self.efficiencyChange = efficiencyChange
        self.hrv = hrv
        self.hrvDelta = hrvDelta
        self.respiratoryRate = respiratoryRate
        self.respiratoryStatus = respiratoryStatus
        self.debtMinutes = debtMinutes
        self.debtChange = debtChange
        self.comparisonDays = comparisonDays
    }
}

/// A load dial: the value, its optimal range, and where the needle and the band sit on the arc (0…1).
struct DirectionLoadDialData {
    let title: LocalizedStringKey
    let state: String.LocalizationValue
    let value: Int
    let optimal: ClosedRange<Int>
    let position: Double
    let band: ClosedRange<Double>
    let tint: Color

    init(title: LocalizedStringKey, state: String.LocalizationValue, value: Int, optimal: ClosedRange<Int>, position: Double,
         band: ClosedRange<Double>, tint: Color) {
        self.title = title
        self.state = state
        self.value = value
        self.optimal = optimal
        self.position = position
        self.band = band
        self.tint = tint
    }
}

struct DirectionFreshness {
    let title: LocalizedStringKey
    let percent: Int
    let tint: Color

    init(title: LocalizedStringKey, percent: Int, tint: Color) {
        self.title = title
        self.percent = percent
        self.tint = tint
    }
}

struct DirectionLoadData {
    let cardio: DirectionLoadDialData
    let muscular: DirectionLoadDialData
    let activeTime: Duration
    let activeEnergy: Int
    let vo2: Int
    let hrRecovery: Int
    let sets: Int
    let volume: Int
    let timeDelta: Int
    let energyDelta: Int
    let hrDelta: Int
    let volumeDelta: Int
    let comparisonDays: Int
    /// Four muscles, two by two.
    let freshness: [DirectionFreshness]

    init(cardio: DirectionLoadDialData, muscular: DirectionLoadDialData, activeTime: Duration, activeEnergy: Int, vo2: Int, hrRecovery: Int,
         sets: Int, volume: Int, timeDelta: Int, energyDelta: Int, hrDelta: Int, volumeDelta: Int, comparisonDays: Int,
         freshness: [DirectionFreshness]) {
        self.cardio = cardio
        self.muscular = muscular
        self.activeTime = activeTime
        self.activeEnergy = activeEnergy
        self.vo2 = vo2
        self.hrRecovery = hrRecovery
        self.sets = sets
        self.volume = volume
        self.timeDelta = timeDelta
        self.energyDelta = energyDelta
        self.hrDelta = hrDelta
        self.volumeDelta = volumeDelta
        self.comparisonDays = comparisonDays
        self.freshness = freshness
    }
}

struct DirectionAgeData {
    let day: Date
    let age: Double
    let younger: Double
    let calendarAge: Int
    let range: ClosedRange<Int>
    let nextUpdate: Int
    /// The needle, the calendar-age mark and the band on the ruler (0…1).
    let gauge: CGFloat
    let calendarMark: CGFloat
    let band: ClosedRange<CGFloat>
    /// What shapes it: each factor's measurement and its effect in years.
    let restingHeartRate: Int
    let restingEffect: Double
    let sleepDuration: Duration
    let sleepEffect: Double
    let activityHours: Double
    let activityEffect: Double
    let vo2: Int
    let vo2Effect: Double

    init(day: Date, age: Double, younger: Double, calendarAge: Int, range: ClosedRange<Int>, nextUpdate: Int, gauge: CGFloat,
         calendarMark: CGFloat, band: ClosedRange<CGFloat>, restingHeartRate: Int, restingEffect: Double, sleepDuration: Duration,
         sleepEffect: Double, activityHours: Double, activityEffect: Double, vo2: Int, vo2Effect: Double) {
        self.day = day
        self.age = age
        self.younger = younger
        self.calendarAge = calendarAge
        self.range = range
        self.nextUpdate = nextUpdate
        self.gauge = gauge
        self.calendarMark = calendarMark
        self.band = band
        self.restingHeartRate = restingHeartRate
        self.restingEffect = restingEffect
        self.sleepDuration = sleepDuration
        self.sleepEffect = sleepEffect
        self.activityHours = activityHours
        self.activityEffect = activityEffect
        self.vo2 = vo2
        self.vo2Effect = vo2Effect
    }
}

struct DirectionContributor {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let fraction: CGFloat
    let delta: Int

    init(title: LocalizedStringKey, icon: DirectionIcon, fraction: CGFloat, delta: Int) {
        self.title = title
        self.icon = icon
        self.fraction = fraction
        self.delta = delta
    }
}

/// Nutrition and its food quality page share these values.
struct DirectionNutritionData {
    let day: Date
    let fuel: DirectionFuelData
    let score: Int
    let scoreState: String
    let scoreDelta: Int
    let quality: Int
    let glucose: CGFloat
    let glucoseState: String
    let glucoseBand: ClosedRange<CGFloat>
    let targetFill: CGFloat
    let energy: Int
    let energyGauge: CGFloat
    let energyBand: ClosedRange<CGFloat>
    let energyTicks: [Int]
    let foods: Int
    let targetGoal: LocalizedStringKey
    let dailyEnergyState: String
    let contributors: [DirectionContributor]
    let protein: Int
    let proteinDelta: Int
    let dailyEnergy: Int
    let mealsPerDay: Double
    let mealTimes: [DateComponents]
    let comparisonDays: Int

    init(day: Date, fuel: DirectionFuelData, score: Int, scoreState: String, scoreDelta: Int, quality: Int, glucose: CGFloat,
         glucoseState: String, glucoseBand: ClosedRange<CGFloat>, targetFill: CGFloat, energy: Int, energyGauge: CGFloat,
         energyBand: ClosedRange<CGFloat>, energyTicks: [Int], foods: Int, targetGoal: LocalizedStringKey, dailyEnergyState: String,
         contributors: [DirectionContributor], protein: Int,
         proteinDelta: Int, dailyEnergy: Int, mealsPerDay: Double, mealTimes: [DateComponents], comparisonDays: Int) {
        self.day = day
        self.fuel = fuel
        self.score = score
        self.scoreState = scoreState
        self.scoreDelta = scoreDelta
        self.quality = quality
        self.glucose = glucose
        self.glucoseState = glucoseState
        self.glucoseBand = glucoseBand
        self.targetFill = targetFill
        self.energy = energy
        self.energyGauge = energyGauge
        self.energyBand = energyBand
        self.energyTicks = energyTicks
        self.foods = foods
        self.targetGoal = targetGoal
        self.dailyEnergyState = dailyEnergyState
        self.contributors = contributors
        self.protein = protein
        self.proteinDelta = proteinDelta
        self.dailyEnergy = dailyEnergy
        self.mealsPerDay = mealsPerDay
        self.mealTimes = mealTimes
        self.comparisonDays = comparisonDays
    }
}

struct DirectionMuscleRow {
    let title: LocalizedStringKey
    let state: String.LocalizationValue
    /// The subtitle's key; it takes the sets, the comparison days and the state.
    let format: String.LocalizationValue
    let sets: Int
    /// The drawn ruler length in `DirectionCoverMetrics.muscleGauge`.
    let length: CGFloat
    let tint: Color

    init(title: LocalizedStringKey, state: String.LocalizationValue, format: String.LocalizationValue, sets: Int, length: CGFloat, tint: Color) {
        self.title = title
        self.state = state
        self.format = format
        self.sets = sets
        self.length = length
        self.tint = tint
    }
}

struct DirectionMuscleData {
    let day: Date
    let comparisonDays: Int
    let rows: [DirectionMuscleRow]

    init(day: Date, comparisonDays: Int, rows: [DirectionMuscleRow]) {
        self.day = day
        self.comparisonDays = comparisonDays
        self.rows = rows
    }
}

struct DirectionActivityChip {
    let title: LocalizedStringKey
    let width: CGFloat

    init(title: LocalizedStringKey, width: CGFloat) {
        self.title = title
        self.width = width
    }
}

struct DirectionActivity {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let tint: Color

    init(title: LocalizedStringKey, icon: DirectionIcon, tint: Color) {
        self.title = title
        self.icon = icon
        self.tint = tint
    }
}

struct DirectionActivityGroup {
    let title: LocalizedStringKey
    let rows: [DirectionActivity]

    init(title: LocalizedStringKey, rows: [DirectionActivity]) {
        self.title = title
        self.rows = rows
    }
}

/// The activity picker: the filter chips and the grouped list (the first group is the one with a destination).
struct DirectionActivityData {
    let chips: [DirectionActivityChip]
    let groups: [DirectionActivityGroup]

    init(chips: [DirectionActivityChip], groups: [DirectionActivityGroup]) {
        self.chips = chips
        self.groups = groups
    }
}

/// How hard a session was: the scale, the value it opens on and the session it rates.
struct DirectionEffortData {
    let range: ClosedRange<Int>
    let initial: Int
    let workoutTitle: String
    let workoutMinutes: Int

    init(range: ClosedRange<Int>, initial: Int, workoutTitle: String, workoutMinutes: Int) {
        self.range = range
        self.initial = initial
        self.workoutTitle = workoutTitle
        self.workoutMinutes = workoutMinutes
    }
}

// swiftlint:enable unneeded_synthesized_initializer
