// What Today shows: the day's scores, the HRV bars and last night. Plain values; a producer fills them (the Debug
// fixtures today, the live app in F2) and the screens format them. Each keeps an explicit init, since other files build it
// (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

enum DirectionSleepStage: Int, CaseIterable {
    case awake, rem, light, deep
}

/// One stage change in the hypnogram: where it starts on the 284 pt-wide drawing, and the stage.
struct DirectionStageStart: Equatable {
    let start: CGFloat
    let stage: DirectionSleepStage
    let end: CGFloat?

    init(start: CGFloat, stage: DirectionSleepStage, end: CGFloat? = nil) {
        self.start = start
        self.stage = stage
        self.end = end
    }
}

/// The total can be available without a complete breakdown.
struct DirectionSleepNeed: Equatable {
    let minutes: Int
    let parts: Parts?

    struct Parts: Equatable {
        let base, strain, debt, napCredit: Int
    }
}

struct DirectionNightData {
    /// Quality in points out of 100. Coverage is the percentage of sleep need met.
    let coverage: Int?
    let need: DirectionSleepNeed?
    let score: Int?
    let duration: Duration?
    let bedBy: DateComponents?
    let wakeGoal: DateComponents?
    /// The clock times under the hypnogram: asleep, the middle of the night, awake.
    let ticks: [DateComponents]
    let stages: [DirectionStageStart]

    let estimated: Bool
    let awakeMinutes: Int?

    var hasMeasurements: Bool { score != nil || coverage != nil || duration != nil || !stages.isEmpty }

    init(score: Int?, duration: Duration?, bedBy: DateComponents?, ticks: [DateComponents], stages: [DirectionStageStart],
         estimated: Bool = false, wakeGoal: DateComponents? = nil,
         coverage: Int? = nil, need: DirectionSleepNeed? = nil, awakeMinutes: Int? = nil) {
        self.coverage = coverage
        self.need = need
        self.score = score
        self.duration = duration
        self.bedBy = bedBy
        self.wakeGoal = wakeGoal
        self.ticks = ticks
        self.stages = stages
        self.estimated = estimated
        self.awakeMinutes = awakeMinutes
    }
}

enum DirectionTodayNoNight: Equatable {
    /// `checkInSkipped`: the day's offer was skipped. Add sleep stays; the check-in isn't offered again that day.
    case wearDevice, checkInOffered, checkInSkipped

    var helperKey: String {
        switch self {
        case .wearDevice, .checkInSkipped: "wear_your_device_tonight"
        case .checkInOffered: "wear_your_device_or_check_in"
        }
    }

    /// The sleep card's "Add sleep", which comes with the day's offer and stays after a skip.
    var offersAddSleep: Bool { self != .wearDevice }
}

struct DirectionTodayFocus {
    let metric: DirectionFocusMetric
    let reading: DirectionHealthReading
    let basedOnGoals: Bool
    /// Relative percent for HRV, absolute beats per minute for resting heart rate.
    let delta: Int?
    let comparisonDays: Int?
    let observationCount: Int?
    let hrvMetric: String?
    let pulseCarried: Bool
    /// Percentage of sleep need met. Health's reading.change describes quality in points.
    let sleepCoverage: Int?
    let sleepEstimated: Bool
    let sleepDuration: Duration?

    init(metric: DirectionFocusMetric, reading: DirectionHealthReading, basedOnGoals: Bool,
         delta: Int? = nil, comparisonDays: Int? = nil, sleepCoverage: Int? = nil, sleepEstimated: Bool = false,
         sleepDuration: Duration? = nil, observationCount: Int? = nil, pulseCarried: Bool = false, hrvMetric: String? = nil) {
        self.hrvMetric = metric == .hrv ? hrvMetric : nil
        self.metric = metric
        self.reading = reading
        self.basedOnGoals = basedOnGoals
        self.delta = delta
        self.comparisonDays = comparisonDays
        self.observationCount = observationCount
        self.pulseCarried = pulseCarried
        self.sleepCoverage = sleepCoverage
        self.sleepEstimated = sleepEstimated
        self.sleepDuration = sleepDuration
    }
}

struct DirectionTodayData {
    /// The calendar day shown, at 00:00 UTC.
    let day: Date
    let briefingSubtitle: String
    let recovery: Int?
    let recoveryBand: String?
    let strain: Double?
    let strainTarget: ClosedRange<Double>?
    let hrv: Int?
    let hrvMetric: String?
    let calibration: String?
    /// The displayed measurements' day when they come from before Today.
    let measurementDayCaption: String?
    let recoverySource: String?
    let noNight: DirectionTodayNoNight?
    /// The HRV change in percent against the comparison period.
    let hrvDelta: Int?
    let comparisonDays: Int
    /// Heights of the HRV bars in the 50 pt plot.
    let hrvBars: [CGFloat]
    let night: DirectionNightData
    let focus: DirectionTodayFocus?

    var hasMeasurements: Bool { recovery != nil || strain != nil || hrv != nil || night.hasMeasurements || focus != nil }

    init(day: Date, briefingSubtitle: String = "", recovery: Int?, strain: Double?, strainTarget: ClosedRange<Double>?,
         hrv: Int?, hrvDelta: Int?, comparisonDays: Int, hrvBars: [CGFloat], night: DirectionNightData,
         recoveryBand: String? = nil, hrvMetric: String? = nil, calibration: String? = nil,
         recoverySource: String? = nil, measurementDayCaption: String? = nil, focus: DirectionTodayFocus? = nil,
         noNight: DirectionTodayNoNight? = nil) {
        self.day = day
        self.briefingSubtitle = briefingSubtitle
        self.recovery = recovery
        self.strain = strain
        self.strainTarget = strainTarget
        self.recoveryBand = recoveryBand
        self.hrvMetric = hrvMetric
        self.calibration = calibration
        self.measurementDayCaption = measurementDayCaption
        self.recoverySource = recoverySource
        self.noNight = noNight
        self.hrv = hrv
        self.hrvDelta = hrvDelta
        self.comparisonDays = comparisonDays
        self.hrvBars = hrvBars
        self.night = night
        self.focus = focus
    }
}

enum DirectionTodayPending: Equatable {
    case scoring
    case waitingForSleep
}

/// The status of a connected-device day for which the platform reports no wearable night, as 236:3031 and 238:2528 draw it.
/// The live shell supplies it; `DirectionTodayNoNight` is the day's own offer rule.
struct DirectionNoNightDay: Equatable {
    let checkIn: DirectionNoDeviceReadings.CheckIn
    let estimate: Int?
    var enteredSleep: Duration?

    var offersCheckIn: Bool { checkIn == .due }
}

/// What Today's actions do. The defaults do nothing.
struct DirectionTodayActions {
    var dismissAnnouncement: () -> Void
    var retry: () -> Void
    var claimSleepIntro: (Date) -> Bool

    init(dismissAnnouncement: @escaping () -> Void = {}, retry: @escaping () -> Void = {},
         claimSleepIntro: @escaping (Date) -> Bool = { _ in false }) {
        self.dismissAnnouncement = dismissAnnouncement
        self.retry = retry
        self.claimSleepIntro = claimSleepIntro
    }
}

/// The Quick Add sheet's recent entries.
struct DirectionQuickAddData {
    let workoutTitle: String
    let mealTitle: String
    let mealType: String
    let workoutMinutes: Int
    let exertion: Int
    let mealEnergy: Int

    init(workoutTitle: String, mealTitle: String, mealType: String, workoutMinutes: Int, exertion: Int, mealEnergy: Int) {
        self.workoutTitle = workoutTitle
        self.mealTitle = mealTitle
        self.workoutMinutes = workoutMinutes
        self.exertion = exertion
        self.mealType = mealType
        self.mealEnergy = mealEnergy
    }
}

// swiftlint:enable unneeded_synthesized_initializer
