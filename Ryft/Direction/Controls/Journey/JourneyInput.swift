#if DEBUG
import SwiftUI

struct JourneyDay: Identifiable {
    let date: Date
    let manual: JourneyTask?
    let matched: JourneyTask?
    let pending: Bool
    let editable: Bool
    let paused: Bool
    let today: Bool
    var id: Date { date }
}

struct JourneyWeekInput {
    let days: [JourneyDay]
    let tasks: [JourneyTask]
    let paid: Int
    var count: Int { days.count { $0.matched != nil } }
    var target: Int { tasks.count }
}

struct JourneyInput {
    enum Event {
        case begin(CompanionKind?, JourneyPlan)
        case schedule(JourneyPlan)
        case select(CompanionKind?, CompanionMode)
        case pause(Bool)
        case mark(Date, JourneyTask?)
        case visit(UUID, LakeChoice)
        case acknowledge, dismissIssue, retry, loseNextReply, nextDay
        case offline(Bool)
    }

    var kind: CompanionKind?
    var mode: CompanionMode = .off
    var level = 1
    var xp = 0.0
    var current: JourneyWeekInput?
    var previous: JourneyWeekInput?
    var regular: JourneyPlan?
    var scheduled: JourneyPlan?
    var zone: TimeZone = .current
    var remainingDays = 7
    var paused = false
    var pending = false
    var offline = false
    var loseNextReply = false
    var rejected = false
    var saveFailed = false
    var lastVisit: LakeChoice?
    var habit: LakeChoice?
    var lakePending = false
    var ascent: CrewAscent?
    var open: () -> Void = {}
    var send: (Event) -> Void = { _ in }

    var illustrated: CompanionKind? { mode == .illustrated ? kind : nil }
    var canConfigure: Bool { !offline && !pending }
    var next: Int? { FocusCardChart.threshold(level + 1) }
    var fraction: Double {
        guard let next, let start = FocusCardChart.threshold(level) else { return 1 }
        return max(0, min(1, (xp - Double(start)) / Double(next - start)))
    }

    func title(_ locale: Locale) -> String {
        if let kind, mode != .off {
            return DirectionDetailFormat.text("journey_together", locale: locale, kind.name)
        }
        return DirectionDetailFormat.text(current == nil ? "journey_start" : "journey_week", locale: locale)
    }
}

extension EnvironmentValues {
    @Entry var journeyInput: JourneyInput?
}
#endif
