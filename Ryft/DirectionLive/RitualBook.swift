#if DEBUG
import Foundation

/// Device-only test journal. IDs and Journey commands never enter an outbox.
struct RitualBook: Codable, Equatable {
    private(set) var progress: JourneyBook
    private(set) var album: [RitualMemory] = []
    private var habits: [CompanionKind: [RitualPart: Bool]] = [:]
    private var discoveries: [CompanionKind: Bool] = [:]
    private var skies: Set<CompanionKind> = []
    private var unread: Set<UUID> = []
    private var paused = false
    var kind: CompanionKind { progress.kind ?? .pli }

    init(now: Date, zone: TimeZone, initialXP: Int = 0) throws {
        guard let plan = JourneyPlan([.move, .move, .move]) else { throw JourneyIssue.invalid }
        progress = JourneyBook(owner: UUID(), start: now, zone: zone, plan: plan, kind: .pli, initialXP: initialXP)
    }

    private func today(_ now: Date) -> [RitualPart: RitualMemory] {
        let calendar = progress.week.calendar
        var moments: [RitualPart: RitualMemory] = [:]
        for item in album where item.kind == kind && calendar.isDate(now, inSameDayAs: item.date) {
            moments[item.part] = item
        }
        return moments
    }

    func input(now: Date, covered: Bool, open: @escaping (RitualPage) -> Void,
               send: @escaping @MainActor (RitualAction) async -> Bool) -> RitualInput {
        var current = progress
        current.advance(to: now)
        let week = current.week
        let day = week.index(now)
        let confirmed = week.days.indices.contains(day) && week.days[day].manual != nil
        return RitualInput(kind: kind, level: current.level, xp: current.units / JourneyWeek.unit,
                           period: .at(hour: Calendar.current.component(.hour, from: now)),
                           album: album, today: today(now), preferences: habits[kind] ?? [:], discovery: discoveries[kind],
                           constellation: skies.contains(kind), confirmed: confirmed, weekCount: min(week.matched.count, week.target),
                           goal: week.target, unread: !unread.isEmpty, paused: paused, covered: covered, present: open, send: send)
    }

    mutating func apply(_ action: RitualAction, now: Date) throws {
        progress.advance(to: now)
        switch action {
        case let .choose(value):
            progress.select(value, mode: .illustrated)
        case let .complete(part, second):
            try record(part, second: second, now: now)
        case let .favorite(id):
            guard let index = album.firstIndex(where: { $0.id == id }) else { return }
            album[index].favorite.toggle()
        case let .undoWater(id):
            guard today(now)[.water]?.id == id else { throw JourneyIssue.closed }
            remove(id)
        case let .delete(id):
            remove(id)
        case .read:
            unread.removeAll()
        case .forget:
            habits[kind] = nil
        case .toggleMotion:
            paused.toggle()
        }
    }

    private mutating func remove(_ id: UUID) {
        unread.remove(id)
        album.removeAll { $0.id == id }
    }

    private mutating func record(_ part: RitualPart, second: Bool, now: Date) throws {
        let id = UUID()
        guard today(now)[part] == nil else { return }
        switch part {
        case .run:
            let week = progress.week
            let day = week.index(now)
            guard week.days.indices.contains(day), week.days[day].manual == nil else { return }
            let mark = JourneyCommand.Action.mark(monday: week.monday, day: day, expected: week.days[day].revision,
                                                   task: .run, imported: nil)
            try progress.accept(.init(id: id, owner: progress.owner, action: mark), now: now)
        case .discovery:
            guard discoveries[kind] == nil else { return }
            discoveries[kind] = second
        case .stars:
            guard skies.insert(kind).inserted else { return }
        case .morning, .reflection:
            habits[kind, default: [:]][part] = second
        case .water, .breath:
            break
        }
        album.insert(.init(id: id, kind: kind, date: now, part: part, second: second, level: progress.level), at: 0)
        unread.insert(id)
    }
}
#endif
