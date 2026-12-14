// What Today shows: the day's scores, the HRV bars and last night. Plain values; a producer fills them (the Debug
// fixtures today, the live app in F2) and the screens format them. Each keeps an explicit init, since other files build it
// (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

enum DirectionSleepStage: Int, CaseIterable {
    case awake, rem, light, deep
}

/// One stage change in the hypnogram: where it starts on the 284 pt-wide drawing, and the stage.
struct DirectionStageStart {
    let start: CGFloat
    let stage: DirectionSleepStage

    init(start: CGFloat, stage: DirectionSleepStage) {
        self.start = start
        self.stage = stage
    }
}

/// Last night as the sleep card draws it.
struct DirectionNightData {
    let score: Int
    let duration: Duration
    let bedBy: DateComponents
    /// The clock times under the hypnogram: asleep, the middle of the night, awake.
    let ticks: [DateComponents]
    let stages: [DirectionStageStart]

    init(score: Int, duration: Duration, bedBy: DateComponents, ticks: [DateComponents], stages: [DirectionStageStart]) {
        self.score = score
        self.duration = duration
        self.bedBy = bedBy
        self.ticks = ticks
        self.stages = stages
    }
}

struct DirectionTodayData {
    /// The calendar day shown, at 00:00 UTC.
    let day: Date
    let briefingSubtitle: String
    let recovery: Int
    let strain: Int
    let optimalRange: ClosedRange<Int>
    let hrv: Int
    /// The HRV change in percent against the comparison period.
    let hrvDelta: Int
    let comparisonDays: Int
    /// Heights of the HRV bars in the 50 pt plot.
    let hrvBars: [CGFloat]
    let night: DirectionNightData

    init(day: Date, briefingSubtitle: String, recovery: Int, strain: Int, optimalRange: ClosedRange<Int>, hrv: Int, hrvDelta: Int, comparisonDays: Int,
         hrvBars: [CGFloat], night: DirectionNightData) {
        self.day = day
        self.briefingSubtitle = briefingSubtitle
        self.recovery = recovery
        self.strain = strain
        self.optimalRange = optimalRange
        self.hrv = hrv
        self.hrvDelta = hrvDelta
        self.comparisonDays = comparisonDays
        self.hrvBars = hrvBars
        self.night = night
    }
}

/// What Today's actions do. The defaults do nothing.
struct DirectionTodayActions {
    var dismissAnnouncement: () -> Void
    var retry: () -> Void

    init(dismissAnnouncement: @escaping () -> Void = {}, retry: @escaping () -> Void = {}) {
        self.dismissAnnouncement = dismissAnnouncement
        self.retry = retry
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
