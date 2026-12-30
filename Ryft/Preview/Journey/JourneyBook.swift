#if DEBUG
import Foundation

extension CompanionKind: Codable {}
extension CompanionMode: Codable {}

enum JourneyIssue: Error { case closed, conflict, invalid, wrongOwner, offline, storage }

/// A new account may consume a transient greeting only once. The existing
/// profile always wins. The isolated demo never attempts real sign-in.
struct JourneyGreeting {
    private var draft: (attempt: UUID, kind: CompanionKind)?

    mutating func begin(_ kind: CompanionKind?, permitted: Bool) -> UUID {
        let attempt = UUID()
        draft = permitted ? kind.map { (attempt, $0) } : nil
        return attempt
    }

    mutating func cancel() { draft = nil }

    mutating func consume(_ attempt: UUID, newAccount: Bool, permitted: Bool, existing: CompanionKind?) -> CompanionKind? {
        guard let choice = draft, choice.attempt == attempt else { return existing }
        draft = nil
        return existing ?? (newAccount && permitted ? choice.kind : nil)
    }
}

/// Synthetic commands only. These are deliberately unrelated to Networking/Models.
struct JourneyCommand: Codable, Equatable, Identifiable {
    enum Action: Codable, Equatable {
        case mark(monday: Date, day: Int, expected: Int, task: JourneyTask?, imported: UUID?)
        case visit(CompanionKind, LakeChoice)
    }

    let id: UUID
    let owner: UUID
    let action: Action
}

struct JourneyBook: Codable, Equatable {
    struct Receipt: Codable, Equatable {
        let action: JourneyCommand.Action
        let increase: Int
    }

    struct Visit: Codable, Equatable {
        let id: UUID
        let kind: CompanionKind
        let choice: LakeChoice
    }

    let owner: UUID
    var kind: CompanionKind?
    var mode: CompanionMode
    var week: JourneyWeek
    private(set) var previous: JourneyWeek?
    var scheduled: JourneyPlan?
    private(set) var units: Int
    private(set) var visits: [Visit] = []
    private(set) var receipts: [UUID: Receipt] = [:]
    private(set) var onBreak = false
    private var cursor: Date
    var level: Int { FocusCardChart.level(units / JourneyWeek.unit) ?? 1 }

    init(owner: UUID, start: Date, zone: TimeZone, plan: JourneyPlan, kind: CompanionKind?, initialXP: Int = 0) {
        self.owner = owner
        self.kind = kind
        mode = kind == nil ? .off : .illustrated
        week = JourneyWeek(start: start, zone: zone, plan: plan)
        cursor = week.calendar.startOfDay(for: start)
        units = min(3000, max(0, initialXP)) * JourneyWeek.unit
        if mode == .off { week.excluded.insert(week.first) }
    }

    mutating func advance(to now: Date) {
        let today = week.calendar.startOfDay(for: now)
        while cursor < today {
            let next = week.index(cursor) + 1
            cursor = week.date(next)
            if next == 7 {
                previous = week
                week = JourneyWeek(start: cursor, zone: week.zone, plan: scheduled ?? week.plan)
                scheduled = nil
            }
            let day = week.index(cursor)
            if onBreak { week.paused.insert(day) }
            if mode == .off { week.excluded.insert(day) }
        }
    }

    mutating func pause(_ value: Bool) {
        onBreak = value
        let day = week.index(cursor)
        if value {
            // Starting a break after completion never removes a credited day.
            if week.days[day].tasks.isEmpty { week.paused.insert(day) }
        } else {
            week.paused.remove(day)
        }
    }

    mutating func select(_ kind: CompanionKind?, mode: CompanionMode) {
        if let kind { self.kind = kind }
        self.mode = self.kind == nil ? .off : mode
        let day = week.index(cursor)
        if self.mode == .off {
            if week.days[day].tasks.isEmpty { week.excluded.insert(day) }
        } else if week.days[day].tasks.isEmpty {
            week.excluded.remove(day)
        }
    }

    func visitHistory(_ kind: CompanionKind) -> [Visit] { visits.filter { $0.kind == kind } }

    func habit(_ kind: CompanionKind) -> LakeChoice? {
        let recent = visitHistory(kind).suffix(2)
        return recent.count == 2 && recent.first?.choice == recent.last?.choice ? recent.last?.choice : nil
    }

    /// Retrying an accepted operation must still work after its week closes.
    /// The caller refreshes the latest snapshot independently of the receipt.
    @discardableResult
    mutating func accept(_ command: JourneyCommand, now: Date) throws -> Receipt {
        guard owner == command.owner else { throw JourneyIssue.wrongOwner }
        if let existing = receipts[command.id] {
            guard existing.action == command.action else { throw JourneyIssue.conflict }
            return existing
        }
        advance(to: now)
        let before = units
        switch command.action {
        case let .mark(monday, day, expected, task, source):
            var target: JourneyWeek
            if monday == week.monday {
                target = week
            } else if let previous, monday == previous.monday {
                target = previous
            } else {
                throw JourneyIssue.closed
            }
            let delta = try target.record(task, on: day, source: source, expected: expected, now: now)
            if target.monday == week.monday { week = target } else { previous = target }
            units = min(3000 * JourneyWeek.unit, units + delta)
        case let .visit(character, choice):
            guard kind == character, mode == .illustrated else { throw JourneyIssue.invalid }
            visits.append(Visit(id: command.id, kind: character, choice: choice))
        }
        let receipt = Receipt(action: command.action, increase: units - before)
        receipts[command.id] = receipt
        return receipt
    }
}
#endif
