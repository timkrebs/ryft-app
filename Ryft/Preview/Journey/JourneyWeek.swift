#if DEBUG
import Foundation

/// Local reference rules for the isolated simulator. Never awards account XP.
struct JourneyWeek: Codable, Equatable {
    struct Evidence: Codable, Equatable {
        var manual: JourneyTask?
        var imports: [UUID: JourneyTask] = [:]
        var revision = 0

        var tasks: Set<JourneyTask> {
            var result = Set(imports.values)
            if let manual { result.insert(manual) }
            return result
        }
    }

    let monday: Date
    let zone: TimeZone
    let first: Int
    let plan: JourneyPlan
    private(set) var days = Array(repeating: Evidence(), count: 7)
    var paused: Set<Int> = []
    var excluded: Set<Int> = []
    private(set) var paidDays = 0

    init(start: Date, zone: TimeZone, plan: JourneyPlan) {
        self.zone = zone
        self.plan = plan
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = zone
        first = (calendar.component(.weekday, from: start) + 5) % 7
        monday = calendar.date(byAdding: .day, value: -first, to: calendar.startOfDay(for: start)) ?? start
    }

    var calendar: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = zone
        return calendar
    }

    func date(_ index: Int) -> Date {
        calendar.date(byAdding: .day, value: index, to: monday) ?? monday
    }

    func index(_ instant: Date) -> Int {
        calendar.dateComponents([.day], from: monday, to: calendar.startOfDay(for: instant)).day ?? -1
    }

    func editable(_ index: Int, at now: Date) -> Bool {
        (first..<7).contains(index) && date(index) <= now && now < date(14) && !paused.contains(index)
    }

    var slots: [JourneyTask] { Array(plan.slots.prefix(7 - first)) }
    var target: Int { slots.count }
    var matched: [Int: JourneyTask] { match(ignoring: []) }

    /// An augmenting path can move Monday's strength slot to Wednesday when
    /// Monday is also the only day with a run. Stable traversal resolves ties.
    private func match(ignoring excluded: Set<Int>) -> [Int: JourneyTask] {
        let eligible = (first..<7).filter { !paused.contains($0) && !excluded.contains($0) }
        if plan.flexible {
            var result: [Int: JourneyTask] = [:]
            for day in eligible {
                result[day] = JourneyTask.allCases.first { $0 != .rest && days[day].tasks.contains($0) }
            }
            if !result.isEmpty, let rest = eligible.first(where: { result[$0] == nil && days[$0].tasks.contains(.rest) }) {
                result[rest] = .rest
            }
            return result
        }

        let tasks = slots
        var assigned: [Int: Int] = [:]
        func place(_ day: Int, seen: inout Set<Int>) -> Bool {
            let evidence = days[day].tasks
            for (slot, task) in tasks.enumerated() {
                let fits = task == .move ? evidence.contains(where: { $0 != .rest }) : evidence.contains(task)
                guard fits, seen.insert(slot).inserted else { continue }
                if let other = assigned[slot], !place(other, seen: &seen) { continue }
                assigned[slot] = day
                return true
            }
            return false
        }
        for day in eligible {
            var seen = Set<Int>()
            _ = place(day, seen: &seen)
        }
        return Dictionary(uniqueKeysWithValues: assigned.map { ($0.value, tasks[$0.key]) })
    }

    /// 75 * 28 is divisible by every possible target, including six and seven.
    static let unit = 28
    var awardedUnits: Int { paidDays * (75 * Self.unit / target) }

    mutating func record(_ task: JourneyTask?, on day: Int, source: UUID?, expected: Int, now: Date) throws -> Int {
        guard editable(day, at: now) else { throw JourneyIssue.closed }
        if let source {
            guard task != .rest else { throw JourneyIssue.invalid }
            days[day].imports[source] = task
        } else if days[day].manual != task {
            guard days[day].revision == expected else { throw JourneyIssue.conflict }
            days[day].manual = task
            days[day].revision += 1
        }
        let before = awardedUnits
        paidDays = max(paidDays, min(target, match(ignoring: excluded).count))
        return awardedUnits - before
    }
}
#endif
