// What the detail pages show. Plain values: the screens choose the labels and format everything in their locale.
// The producers build these in other files, so each keeps an explicit init (ci-quality trap 12: memberwise inits differ
// across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

struct DirectionRecoveryData {
    let day: Date
    let recovery: Int?
    let briefingTitle: String?
    let briefingSubtitle: String?
    let scoreState: String?
    let change: Int?
    let days: Int
    let bars: [CGFloat]
    let hrv: Int?
    let hrvMetric: String?
    let hrvDelta: Int?
    let restingHeartRate: Int?
    let restingDelta: Int?
    let respiratoryRate: Double?
    let respiratoryStable: Bool
    let drivers: [DirectionRecoveryDriver]?

    init(day: Date, recovery: Int?, briefingTitle: String? = nil, briefingSubtitle: String? = nil, scoreState: String?,
         change: Int?, days: Int, bars: [CGFloat], hrv: Int?, hrvMetric: String? = nil, hrvDelta: Int?,
         restingHeartRate: Int?, restingDelta: Int?, respiratoryRate: Double?, respiratoryStable: Bool = false,
         drivers: [DirectionRecoveryDriver]? = nil) {
        self.day = day
        self.recovery = recovery
        self.briefingTitle = briefingTitle
        self.briefingSubtitle = briefingSubtitle
        self.scoreState = scoreState
        self.change = change
        self.days = days
        self.bars = bars
        self.hrv = hrv
        self.hrvMetric = hrvMetric
        self.hrvDelta = hrvDelta
        self.restingHeartRate = restingHeartRate
        self.restingDelta = restingDelta
        self.respiratoryRate = respiratoryRate
        self.respiratoryStable = respiratoryStable
        self.drivers = drivers
    }
}

/// One sleep stage's share of the night.
struct DirectionStageShare {
    let stage: DirectionSleepStage
    let minutes: Int
    let percent: Int?
    /// The bar's length, the longest stage being 1.
    let bar: CGFloat

    init(stage: DirectionSleepStage, minutes: Int, percent: Int?, bar: CGFloat) {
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
    let efficiency: Int?
    let efficiencyChange: Int?
    let hrv: Int?
    let hrvMetric: String?
    let hrvDelta: Int?
    let respiratoryRate: Double?
    let debtMinutes: Int?
    let debtChange: Int?
    let comparisonDays: Int

    init(day: Date, night: DirectionNightData, stages: [DirectionStageShare], efficiency: Int?, efficiencyChange: Int?, hrv: Int?,
         hrvDelta: Int?, hrvMetric: String? = nil, respiratoryRate: Double?, debtMinutes: Int?, debtChange: Int?, comparisonDays: Int) {
        self.day = day
        self.night = night
        self.stages = stages
        self.efficiency = efficiency
        self.efficiencyChange = efficiencyChange
        self.hrv = hrv
        self.hrvMetric = hrvMetric
        self.hrvDelta = hrvDelta
        self.respiratoryRate = respiratoryRate
        self.debtMinutes = debtMinutes
        self.debtChange = debtChange
        self.comparisonDays = comparisonDays
    }
}

/// A load dial: the value, its optimal range, and where the needle and the band sit on the arc (0…1).
struct DirectionLoadDialData {
    let title: LocalizedStringKey
    let state: String.LocalizationValue
    let value: Double?
    let optimal: ClosedRange<Double>?
    let position: Double
    let band: ClosedRange<Double>
    let tint: Color
    let status: String?

    init(title: LocalizedStringKey, state: String.LocalizationValue, value: Double?, optimal: ClosedRange<Double>?, position: Double,
         band: ClosedRange<Double>, tint: Color, status: String? = nil) {
        self.title = title
        self.state = state
        self.value = value
        self.optimal = optimal
        self.position = position
        self.band = band
        self.tint = tint
        self.status = status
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
    let activeTime: Duration?
    let activeEnergy: Int?
    let vo2: Double?
    let hrRecovery: Int?
    let sets: Int?
    let volume: Double?
    let timeDelta: Int?
    let energyDelta: Int?
    let hrDelta: Int?
    let volumeDelta: Int?
    let comparisonDays: Int
    /// Four muscles, two by two.
    let freshness: [DirectionFreshness]
    let timeCoverage: String
    let energyCoverage: String
    let volumeCoverage: String
    let vo2Change: String?

    init(cardio: DirectionLoadDialData, muscular: DirectionLoadDialData, activeTime: Duration?, activeEnergy: Int?, vo2: Double?, hrRecovery: Int?,
         sets: Int?, volume: Double?, timeDelta: Int?, energyDelta: Int?, hrDelta: Int?, volumeDelta: Int?, comparisonDays: Int,
         freshness: [DirectionFreshness], timeCoverage: String = "", energyCoverage: String = "",
         volumeCoverage: String = "", vo2Change: String? = nil) {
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
        self.timeCoverage = timeCoverage
        self.energyCoverage = energyCoverage
        self.volumeCoverage = volumeCoverage
        self.vo2Change = vo2Change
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
    let freshness: Int?
    let filter: Int
    let regions: [String]
    let id: String

    init(title: LocalizedStringKey, state: String.LocalizationValue, format: String.LocalizationValue, sets: Int, length: CGFloat, tint: Color,
         freshness: Int? = nil, filter: Int = 0, regions: [String] = [], id: String = "") {
        self.title = title
        self.state = state
        self.format = format
        self.sets = sets
        self.length = length
        self.tint = tint
        self.freshness = freshness
        self.filter = filter
        self.regions = regions
        self.id = id
    }
}

struct DirectionMuscleData {
    let day: Date
    let comparisonDays: Int
    let rows: [DirectionMuscleRow]
    let live: Bool

    init(day: Date, comparisonDays: Int, rows: [DirectionMuscleRow], live: Bool = false) {
        self.day = day
        self.comparisonDays = comparisonDays
        self.rows = rows
        self.live = live
    }
}

struct DirectionActivityChip {
    let title: LocalizedStringKey
    let width: CGFloat
    let id: String?

    init(title: LocalizedStringKey, width: CGFloat, id: String? = nil) {
        self.title = title
        self.width = width
        self.id = id
    }
}

struct DirectionActivity {
    let title: LocalizedStringKey
    let id: String?
    let formattedTitle: String?
    let icon: DirectionIcon
    let tint: Color

    init(title: LocalizedStringKey, icon: DirectionIcon, tint: Color, id: String? = nil, formattedTitle: String? = nil) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.id = id
        self.formattedTitle = formattedTitle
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
    let available: Bool
    let offersOther: Bool

    init(chips: [DirectionActivityChip], groups: [DirectionActivityGroup], available: Bool = true, offersOther: Bool = true) {
        self.chips = chips
        self.groups = groups
        self.available = available
        self.offersOther = offersOther
    }
}

/// How hard a session was: the scale, the value it opens on and the session it rates.
struct DirectionEffortData {
    let range: ClosedRange<Int>
    let initial: Double?
    let workoutTitle: String
    let workoutMinutes: Int

    init(range: ClosedRange<Int>, initial: Double?, workoutTitle: String, workoutMinutes: Int) {
        self.range = range
        self.initial = initial
        self.workoutTitle = workoutTitle
        self.workoutMinutes = workoutMinutes
    }
}

// swiftlint:enable unneeded_synthesized_initializer
