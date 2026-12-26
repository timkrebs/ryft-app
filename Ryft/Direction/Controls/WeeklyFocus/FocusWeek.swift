#if DEBUG
import Foundation

enum FocusMark: Equatable, CaseIterable {
    case open, done, paused
}

enum FocusAnswer: Equatable, CaseIterable {
    case keep, less, pause
}

/// A confirmed week has a fixed time zone. Day keys are local midnights, even across DST.
struct FocusWeek: Equatable {
    let metric: ReviewMetric
    var goal: Int
    let calendar: Calendar
    let start: Date
    let activation: Date
    var today: Date
    var paused: Bool
    var answer: FocusAnswer?
    var completed = false
    private var marks: [Date: FocusMark] = [:]

    init(metric: ReviewMetric, goal: Int, activation: Date, today: Date, calendar: Calendar, paused: Bool = false) {
        self.metric = metric
        self.goal = goal
        self.calendar = calendar
        start = Self.monday(activation, calendar: calendar)
        self.activation = calendar.startOfDay(for: activation)
        self.today = calendar.startOfDay(for: today)
        self.paused = paused
    }

    static func monday(_ date: Date, calendar: Calendar) -> Date {
        let day = calendar.startOfDay(for: date)
        let offset = (calendar.component(.weekday, from: day) + 5) % 7
        return calendar.date(byAdding: .day, value: -offset, to: day) ?? day
    }

    var nextStart: Date { calendar.date(byAdding: .day, value: 7, to: start) ?? start }
    var suggestedGoal: Int { answer == .less ? max(1, goal - 1) : goal }
    var count: Int { marks.values.filter { $0 == .done }.count }
    var progress: Double { min(1, Double(count) / Double(max(1, goal))) }

    func mark(_ date: Date) -> FocusMark {
        marks[calendar.startOfDay(for: date)] ?? .open
    }

    func editable(_ date: Date) -> Bool {
        let day = calendar.startOfDay(for: date)
        return !paused && answer == nil && today < nextStart && activation <= day && day <= today
    }

    mutating func record(_ date: Date, as mark: FocusMark) -> Bool {
        guard editable(date) else { return false }
        marks[calendar.startOfDay(for: date)] = mark == .open ? nil : mark
        return true
    }
}
#endif
