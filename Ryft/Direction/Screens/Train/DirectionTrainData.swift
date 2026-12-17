import SwiftUI

/// What the Train tab shows: today's steps and active time, the two sessions and the strain performance trend.
struct DirectionTrainData {
    let steps: Int
    let stepGoal: Int
    let stepPercent: Int
    let activeMinutes: Int
    let minuteGoal: Int
    let activePercent: Int
    let activityCount: Int
    let strengthTitle: String
    let strengthTime: DateComponents
    let workoutMinutes: Int
    let exertion: Int
    let runTime: DateComponents
    let runDistance: Double
    let runMinutes: Int
    let pace: Duration
    let performance: Double
    /// The change in percent against the comparison period.
    let performanceDelta: Int
    let comparisonDays: Int
    /// The weekday labels under the trend, oldest first.
    let week: [LocalizedStringKey]
    /// Knots of the trend in its 334 × 88 drawing.
    let trend: [CGPoint]

    // Explicit, since other files build it (ci-quality trap 12).
    // swiftlint:disable:next unneeded_synthesized_initializer
    init(steps: Int, stepGoal: Int, stepPercent: Int, activeMinutes: Int, minuteGoal: Int, activePercent: Int, activityCount: Int,
         strengthTitle: String, strengthTime: DateComponents, workoutMinutes: Int, exertion: Int, runTime: DateComponents, runDistance: Double, runMinutes: Int,
         pace: Duration, performance: Double, performanceDelta: Int, comparisonDays: Int, week: [LocalizedStringKey], trend: [CGPoint]) {
        self.steps = steps
        self.stepGoal = stepGoal
        self.stepPercent = stepPercent
        self.activeMinutes = activeMinutes
        self.minuteGoal = minuteGoal
        self.activePercent = activePercent
        self.activityCount = activityCount
        self.strengthTitle = strengthTitle
        self.strengthTime = strengthTime
        self.workoutMinutes = workoutMinutes
        self.exertion = exertion
        self.runTime = runTime
        self.runDistance = runDistance
        self.runMinutes = runMinutes
        self.pace = pace
        self.performance = performance
        self.performanceDelta = performanceDelta
        self.comparisonDays = comparisonDays
        self.week = week
        self.trend = trend
    }
}
