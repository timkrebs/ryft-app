import SwiftUI

struct DirectionTrainActivity: Identifiable {
    let id: String
    let title: String
    let detail: String
    let icon: DirectionIcon
    let strength: Bool
    /// The row's own effort editor, opened through the shell's cover. A row with a page of its own says so with `canOpen`.
    var destination: Destination?

    var measurement: String?
    var startTime: String?
    var durationText: String?
    var activityState: String?
    var completed = true
    var canOpen = false

    enum Destination {
        case effort(DirectionEffortInput)
        case preview(DirectionEffortData)
    }

    init(id: String, title: String, detail: String, icon: DirectionIcon, strength: Bool, destination: Destination? = nil) {
        self.id = id
        self.title = title
        self.detail = detail
        self.icon = icon
        self.strength = strength
        self.destination = destination
    }
}

struct DirectionTrainData {
    let steps: Int?
    let stepGoal: Int
    let stepPercent: Int?
    let activeMinutes: Int?
    let minuteGoal: Int
    let activePercent: Int?
    let activities: [DirectionTrainActivity]
    let activitiesUnavailable: Bool
    let performance: Double?
    let performanceDelta: Int?
    let comparisonDays: Int
    let week: [LocalizedStringKey]
    let trend: [CGPoint]
    let dailyStrain: [Double?]
    let dailyMinutes: [Int?]
    let live: Bool
    var dailySteps: [Int?] = []
    var weekDates: [Date] = []
    var calendar = DirectionDetailFormat.utcCalendar
    var scoreActivities: [DirectionTrainBrowserRow] = []
    var planInputs: (() async -> WeekInputs?)?
    var activitySection: (() -> AnyView)?

    init(steps: Int?, stepGoal: Int, stepPercent: Int?, activeMinutes: Int?, minuteGoal: Int, activePercent: Int?,
         activities: [DirectionTrainActivity], performance: Double?, performanceDelta: Int?, comparisonDays: Int,
         week: [LocalizedStringKey], trend: [CGPoint] = [], dailyStrain: [Double?] = [], dailyMinutes: [Int?] = [],
         live: Bool = false, activitiesUnavailable: Bool = false) {
        self.steps = steps
        self.stepGoal = stepGoal
        self.stepPercent = stepPercent
        self.activeMinutes = activeMinutes
        self.minuteGoal = minuteGoal
        self.activePercent = activePercent
        self.activities = activities
        self.activitiesUnavailable = activitiesUnavailable
        self.performance = performance
        self.performanceDelta = performanceDelta
        self.comparisonDays = comparisonDays
        self.week = week
        self.trend = trend
        self.dailyStrain = dailyStrain
        self.dailyMinutes = dailyMinutes
        self.live = live
    }
}

struct DirectionTrainInput {
    enum Status: Equatable { case loading, empty, loaded, failed }

    let day: Date
    let calendar: Calendar
    let data: DirectionTrainData
    let status: Status
    let load: DirectionLoadData
    let muscles: DirectionMuscleData
    let catalog: ((String, String?, Bool) -> DirectionActivityData?)?
    let choose: (String, Bool) -> Void
    let resume: (() -> Void)?
    let retry: () -> Void

    init(day: Date, calendar: Calendar, data: DirectionTrainData, status: Status, load: DirectionLoadData,
         muscles: DirectionMuscleData, catalog: ((String, String?, Bool) -> DirectionActivityData?)?,
         choose: @escaping (String, Bool) -> Void, resume: (() -> Void)?, retry: @escaping () -> Void) {
        self.day = day
        self.calendar = calendar
        self.data = data
        self.status = status
        self.load = load
        self.muscles = muscles
        self.catalog = catalog
        self.choose = choose
        self.resume = resume
        self.retry = retry
    }
}
