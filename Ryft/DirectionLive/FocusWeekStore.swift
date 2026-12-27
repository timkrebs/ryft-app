#if DEBUG
import Foundation
import Observation

/// An in-memory rehearsal of the proposed decisions. No transport, disk storage, account
/// credentials, health samples or rewards. A fixture represents one disposable example account.
@Observable @MainActor
final class FocusWeekStore {
    enum Failure: Equatable { case offline, unknown, conflict, invalid }
    enum Simulation { case normal, offline, lostReply, conflict }

    fileprivate struct Snapshot {
        var week: FocusWeek?
        var scheduled: FocusWeek?
        var previous: FocusWeek?
        var revision = 0

        mutating func move(to day: Date, calendar: Calendar) {
            let monday = FocusWeek.monday(day, calendar: calendar)
            if let current = week, current.start < monday {
                previous = current.nextStart == monday ? current : nil
                week = nil
            }
            if previous?.nextStart != monday { previous = nil }
            if let next = scheduled, next.start <= monday {
                if next.start == monday { week = next }
                scheduled = nil
            }
            previous?.today = day
            week?.today = day
            scheduled?.today = day
        }
    }

    fileprivate struct Attempt {
        let id = UUID()
        let revision: Int
        let date: Date
        let result: Snapshot
    }

    @Observable @MainActor final class Fixture {
        fileprivate var latestDay: Date?
        fileprivate var saved = Snapshot()
        fileprivate var accepted: UUID?
        fileprivate var active = true
        fileprivate var unresolved: Attempt?
        fileprivate var draft: FocusDraft?
        fileprivate var failure: Failure?
        fileprivate var calendar: Calendar?
    }

    private let fixture: Fixture
    private var snapshot: Snapshot
    private(set) var today: Date
    let calendar: Calendar
    var simulation = Simulation.normal
    var error: Failure? { fixture.failure }
    var pending: Bool { fixture.unresolved != nil }
    var draft: FocusDraft? { fixture.draft }

    var week: FocusWeek? { fixture.active ? snapshot.week : nil }
    var scheduled: FocusWeek? { fixture.active ? snapshot.scheduled : nil }
    var previous: FocusWeek? { fixture.active ? snapshot.previous : nil }
    var review: FocusWeek? {
        if let week, !week.completed, calendar.component(.weekday, from: today) == 1 { return week }
        if let previous, !previous.completed { return previous }
        return nil
    }

    init(today: Date, calendar: Calendar, fixture: Fixture? = nil) {
        let account = fixture ?? Fixture()
        self.fixture = account
        var fixed = account.calendar ?? calendar
        fixed.timeZone = TimeZone(identifier: fixed.timeZone.identifier) ?? fixed.timeZone
        account.calendar = fixed
        self.calendar = fixed
        self.today = max(account.latestDay ?? .distantPast, fixed.startOfDay(for: today))
        snapshot = account.saved
        advance(to: self.today)
    }

    @discardableResult
    func start(_ metric: ReviewMetric, goal: Int) -> Bool {
        guard canSubmit, week?.answer == nil, (1...7).contains(goal) else { return reject() }
        var result = snapshot
        if result.previous?.answer != nil { result.previous?.completed = true }
        if let week, week.metric == metric {
            result.week?.goal = goal
        } else {
            result.week = FocusWeek(metric: metric, goal: goal, activation: today, today: today, calendar: calendar, paused: week?.paused ?? false)
        }
        return send(result, draft: FocusDraft(metric: metric, goal: goal))
    }

    @discardableResult
    func mark(_ date: Date, as value: FocusMark) -> Bool {
        var result = snapshot
        guard canSubmit, result.week?.record(date, as: value) == true else { return reject() }
        return send(result)
    }

    @discardableResult
    func togglePause() -> Bool {
        guard canSubmit, let week, week.answer == nil else { return reject() }
        var result = snapshot
        result.week?.paused.toggle()
        return send(result)
    }

    @discardableResult
    func finish(_ answer: FocusAnswer) -> Bool {
        guard canSubmit, let review, review.answer == nil else { return reject() }
        var result = snapshot
        if review.start == week?.start {
            result.week?.answer = answer
        } else {
            result.previous?.answer = answer
            // A new plan may already exist when the old week is closed on Monday.
            result.previous?.completed = week != nil
        }
        return send(result)
    }

    @discardableResult
    func follow(_ metric: ReviewMetric, goal: Int, paused: Bool) -> Bool {
        guard canSubmit, let review, review.answer != nil, (1...7).contains(goal), scheduled == nil else { return reject() }
        var result = snapshot
        let next = FocusWeek(metric: metric, goal: goal, activation: max(today, review.nextStart), today: today, calendar: calendar, paused: paused)
        if review.start == week?.start {
            result.week?.completed = true
            result.scheduled = next
        } else {
            guard week == nil else { return reject() }
            result.previous?.completed = true
            result.week = next
        }
        return send(result, draft: FocusDraft(metric: metric, goal: goal))
    }

    func advance(to date: Date) {
        guard fixture.active else { return }
        let day = max(fixture.latestDay ?? .distantPast, calendar.startOfDay(for: date))
        guard day >= today else { return }
        fixture.latestDay = day
        today = day
        snapshot.move(to: day, calendar: calendar)
        fixture.saved.move(to: day, calendar: calendar)
        if let attempt = fixture.unresolved, FocusWeek.monday(attempt.date, calendar: calendar) != FocusWeek.monday(day, calendar: calendar) {
            snapshot = fixture.saved
            settle(attempt.id == fixture.accepted ? nil : .invalid)
        }
    }

    /// Reconcile first. A conflict requires another explicit choice against the fresh state.
    @discardableResult
    func retry() -> Bool {
        guard fixture.active else { return false }
        advance(to: today)
        snapshot = fixture.saved
        guard let attempt = fixture.unresolved else {
            fixture.failure = nil
            return false
        }
        if fixture.accepted == attempt.id {
            settle(nil)
            return true
        }
        return commit(attempt)
    }

    func cancelDraft() {
        guard fixture.active else { return }
        if pending { snapshot = fixture.saved }
        settle(nil)
    }

    func invalidate() {
        fixture.active = false
        fixture.saved = Snapshot()
        fixture.accepted = nil
        snapshot = Snapshot()
        settle(nil)
    }

    private var canSubmit: Bool { fixture.active && !pending && error != .conflict }

    private func reject() -> Bool {
        if canSubmit { fixture.failure = .invalid }
        return false
    }

    private func send(_ result: Snapshot, draft: FocusDraft? = nil) -> Bool {
        guard fixture.latestDay == today else {
            settle(.conflict)
            return false
        }
        fixture.draft = draft
        let attempt = Attempt(revision: snapshot.revision, date: today, result: result)
        fixture.unresolved = attempt
        return commit(attempt)
    }

    private func commit(_ attempt: Attempt) -> Bool {
        let outcome = simulation
        simulation = .normal
        if outcome == .offline {
            settle(.offline)
            return false
        }
        if outcome == .conflict || attempt.revision != fixture.saved.revision {
            settle(.conflict)
            return false
        }
        fixture.saved = attempt.result
        fixture.saved.move(to: today, calendar: calendar)
        fixture.saved.revision += 1
        fixture.accepted = attempt.id
        if outcome == .lostReply {
            settle(.unknown)
            return false
        }
        snapshot = fixture.saved
        settle(nil)
        return true
    }

    private func settle(_ failure: Failure?) {
        fixture.failure = failure
        if failure != .offline && failure != .unknown {
            fixture.unresolved = nil
            if failure != .conflict { fixture.draft = nil }
        }
    }
}
#endif
