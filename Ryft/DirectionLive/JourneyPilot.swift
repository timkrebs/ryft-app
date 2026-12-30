#if DEBUG
import SwiftUI

/// Synthetic session state. The signed-out simulation has no reference to a user or auth service.
@Observable @MainActor private final class JourneyDemoSession {
    var state: JourneySandbox?
    var failed = false
    var dropNext = false
    var greeting = JourneyGreeting()
}

/// DirectionLiveTabs retains ownership of the session check, including A → B → A.
struct JourneyPilot: ViewModifier {
    let allowed: () -> Bool
    @Environment(\.scenePhase) private var phase
    @State private var model = JourneyDemoSession()
    @State private var presented = false

    private var enabled: Bool {
        allowed() && ProcessInfo.processInfo.arguments.contains("-RyftCompanionJourney")
    }

    private var file: URL {
        let test = UserDefaults.standard.string(forKey: "RyftJourneyTestID").flatMap(UUID.init(uuidString:))
        let name = test.map { "companion-journey-test-" + $0.uuidString } ?? "companion-journey-demo-v1"
        return URL.applicationSupportDirectory.appending(path: name + ".json")
    }

    func body(content: Content) -> some View {
        if enabled {
            content
                .environment(\.journeyInput, display)
                .task {
                    restore()
                    presented = ProcessInfo.processInfo.arguments.contains("-RyftJourneyOpen")
                }
                .onChange(of: phase) { _, value in
                    if value == .active { refresh() }
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refresh() }
                .sheet(isPresented: $presented) {
                    if enabled {
                        JourneyPage(input: display).directionPresented().presentedRoot()
                    }
                }
        } else {
            content
        }
    }

    private func restore() {
        guard enabled else { return }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: file.path) {
                model.state = try JourneySandbox.load(from: file)
            } else {
                model.state = JourneySandbox(now: .now, zone: .current)
            }
            model.failed = false
            refresh()
        } catch { model.failed = true }
    }

    private func refresh() {
        guard enabled, var value = model.state else { return }
        value.advance(to: .now)
        do {
            if !value.queue.isEmpty { try value.flush() }
            if value.confirmed != nil { try commit(value) } else { model.state = value }
        } catch { model.failed = true }
    }

    private func commit(_ value: JourneySandbox) throws {
        guard enabled, model.state?.owner == value.owner else { throw JourneyIssue.wrongOwner }
        try value.save(to: file)
        model.state = value
        model.failed = false
    }

    private func send(_ event: JourneyInput.Event) {
        guard enabled else { return }
        guard var value = model.state else { restore(); return }
        value.advance(to: .now)
        do {
            switch event {
            case let .begin(kind, plan):
                let attempt = model.greeting.begin(kind, permitted: enabled)
                let choice = model.greeting.consume(attempt, newAccount: value.confirmed == nil, permitted: enabled, existing: value.confirmed?.kind)
                try value.start(plan: plan, choice: choice)
            case let .select(kind, mode):
                try value.configure { $0.select(kind, mode: mode) }
            case let .schedule(plan):
                try value.configure { $0.scheduled = plan }
            case let .pause(paused):
                try value.configure { $0.pause(paused) }
            case let .mark(date, task):
                guard let book = value.confirmed else { return }
                let week = date >= book.week.monday ? book.week : book.previous
                guard let week else { return }
                let day = week.index(date)
                guard week.editable(day, at: value.now) else { return }
                let action = JourneyCommand.Action.mark(monday: week.monday, day: day, expected: week.days[day].revision, task: task, imported: nil)
                try value.enqueue(.init(id: UUID(), owner: value.owner, action: action))
                try commit(value)
            case let .visit(id, choice):
                guard let kind = value.confirmed?.kind else { return }
                try value.enqueue(.init(id: id, owner: value.owner, action: .visit(kind, choice)))
                try commit(value)
            case .offline(let offline): value.setOffline(offline)
            case .loseNextReply: model.dropNext.toggle(); return
            case .retry: break
            case .nextDay:
                if let week = value.confirmed?.week {
                    value.advance(to: week.date(week.index(value.now) + 1))
                }
            case .acknowledge: value.acknowledgeAscent()
            case .dismissIssue: value.acknowledgeRejected()
            }
            if !value.offline, !value.queue.isEmpty {
                try value.flush(loseReply: model.dropNext)
                model.dropNext = false
            }
            try commit(value)
        } catch { model.failed = true }
    }

    private var display: JourneyInput {
        var input = JourneyInput()
        input.open = { presented = true }
        input.send = send
        input.saveFailed = model.failed
        guard let state = model.state else { return input }
        input.zone = state.zone
        input.offline = state.offline
        input.pending = !state.queue.isEmpty
        input.loseNextReply = model.dropNext
        input.rejected = !state.rejected.isEmpty
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = state.zone
        input.remainingDays = 7 - (calendar.component(.weekday, from: state.now) + 5) % 7
        guard let book = state.confirmed else { return input }
        input.kind = book.kind
        input.mode = book.mode
        input.level = book.level
        input.xp = Double(book.units) / Double(JourneyWeek.unit)
        input.paused = book.onBreak
        input.regular = book.week.plan
        input.scheduled = book.scheduled
        input.current = weekInput(book.week, state)
        input.previous = book.previous.map { weekInput($0, state) }
        if let kind = input.illustrated {
            input.lastVisit = book.visitHistory(kind).last?.choice
            input.habit = book.habit(kind)
            input.lakePending = state.queue.contains { if case .visit = $0.action { return true }; return false }
            if let from = state.celebrationFrom { input.ascent = CrewAscent(kind, from: from, to: book.level) }
        }
        return input
    }

    private func weekInput(_ week: JourneyWeek, _ state: JourneySandbox) -> JourneyWeekInput {
        let matches = week.matched
        let days = week.days.enumerated().map { index, evidence in
            let pending = state.queue.contains {
                guard case let .mark(monday, day, _, _, _) = $0.action else { return false }
                return monday == week.monday && day == index
            }
            return JourneyDay(date: week.date(index), manual: evidence.manual, matched: matches[index],
                              pending: pending, editable: week.editable(index, at: state.now) && !pending,
                              paused: week.paused.contains(index), today: index == week.index(state.now))
        }
        return JourneyWeekInput(days: days, tasks: week.slots, paid: week.paidDays)
    }
}
#endif
