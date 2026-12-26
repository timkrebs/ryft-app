import Foundation

struct WeekMove: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var kind: String
    var muscle: String
    var load: String
    var equipment = ""
    var custom = false
    var unilateral = false
    var aliases: [String] = []
}

struct WeekRow: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var line = 0
    var original = ""
    var equipment = ""
    var day: String
    var sets = "3"
    var reps = "10"
    var rest = "60"
    var move: WeekMove?
    var suggestion: UUID?
    var target = "kg"
    var value = ""
    var remember = false

    var range: ClosedRange<Int>? {
        let pieces = reps.replacingOccurrences(of: "–", with: "-").split(separator: "-", omittingEmptySubsequences: false)
        guard (1...2).contains(pieces.count), let min = Int(pieces[0].trimmingCharacters(in: .whitespaces)),
              let max = Int(pieces[pieces.count - 1].trimmingCharacters(in: .whitespaces)),
              min >= 1, max <= 100, min <= max else { return nil }
        return min...max
    }

    var problem: String? {
        if day.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "day" }
        if !(1...20).contains(Int(sets) ?? 0) { return "bad_sets" }
        if range == nil { return "bad_reps" }
        if !(0...900).contains(Int(rest) ?? -1) { return "bad_rest" }
        return move == nil ? "match" : nil
    }

    var amount: Double? { Double(value.replacingOccurrences(of: ",", with: ".")) }

    var targetValid: Bool {
        guard let move else { return false }
        if target == "bodyweight" && move.load == "bodyweight" {
            return value.isEmpty || (0...500).contains(amount ?? -1)
        }
        guard let amount, amount.isFinite else { return false }
        switch target {
        case "kg": return move.load == "weight" && amount > 0 && amount <= 500
        case "rpe": return (1...10).contains(amount)
        case "pct_1rm": return move.load == "weight" && (30...110).contains(amount)
        default: return false
        }
    }

    mutating func select(_ exercise: WeekMove, rememberChoice: Bool = false) {
        if exercise.id != move?.id {
            target = exercise.load == "bodyweight" ? "bodyweight" : "kg"
            value = ""
        }
        move = exercise
        remember = rememberChoice
    }
}

struct PlanWeek: Codable, Identifiable, Sendable {
    var id = UUID()
    var name = ""
    var goal = "general"
    var days: [String] = []
    var dayIDs: [String: UUID] = [:]
    var rows: [WeekRow] = []

    var ready: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && (1...7).contains(days.count)
            && Set(days) == Set(rows.map(\.day)) && Set(days).count == days.count
            && rows.allSatisfy { $0.problem == nil && $0.targetValid }
    }

    mutating func addDay(_ day: String) {
        guard !day.isEmpty, !days.contains(day) else { return }
        days.append(day)
        dayIDs[day] = UUID()
    }

    mutating func put(_ row: WeekRow) {
        addDay(row.day)
        if let index = rows.firstIndex(where: { $0.id == row.id }) { rows[index] = row } else { rows.append(row) }
    }

    mutating func shift(_ row: WeekRow, by offset: Int) {
        let indices = rows.indices.filter { rows[$0].day == row.day }
        guard let from = indices.firstIndex(where: { rows[$0].id == row.id }), indices.indices.contains(from + offset) else { return }
        rows.swapAt(indices[from], indices[from + offset])
    }

    static func day(_ raw: String, locale: Locale) -> String {
        let names = [["mo", "montag", "mon", "monday"], ["di", "dienstag", "tue", "tuesday"],
                     ["mi", "mittwoch", "wed", "wednesday"], ["do", "donnerstag", "thu", "thursday"],
                     ["fr", "freitag", "fri", "friday"], ["sa", "samstag", "sat", "saturday"], ["so", "sonntag", "sun", "sunday"]]
        let key = PlanCSV.key(raw)
        guard let index = names.firstIndex(where: { $0.contains(key) }) else { return raw }
        return weekday(index, locale: locale)
    }

    static func weekday(_ index: Int, locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar.weekdaySymbols[(index + 1) % 7]
    }

    static func mapped(_ table: PlanCSV, locale: Locale, fallback: String, match: (String, String) -> (WeekMove?, UUID?)) throws -> Self {
        guard table.valid else { throw PlanCSV.Failure.mapping }
        var result = Self()
        let equipment = table.header.indices.first { !table.columns.contains($0) &&
            ["equipment", "gerat", "ausstattung"].contains(PlanCSV.key(table.header[$0])) }
        for item in table.records {
            func cell(_ field: PlanCSV.Field, _ missing: String) -> String {
                let col = table.columns[field.rawValue]
                return col < 0 ? missing : item.cells[col]
            }
            let name = cell(.exercise, "")
            let gear = equipment.map { item.cells[$0] } ?? ""
            let hit = match(name, gear)
            var row = WeekRow(line: item.line, original: name, equipment: gear,
                              day: day(cell(.day, fallback), locale: locale), sets: cell(.sets, "3"),
                              reps: cell(.reps, "10"), rest: cell(.rest, "60"), suggestion: hit.1)
            if let move = hit.0 { row.select(move) }
            result.put(row)
        }
        return result
    }
}

/// A pending operation belongs to one presentation. Dismissing an offer never commits or recreates the draft.
struct WeekIntent: Equatable {
    enum Action: Equatable { case generate, review, alternative(UUID), adapt }
    var operation = UUID()
    let session: UUID
    let draft: UUID
    let revision: Int
    let action: Action

    static func take(_ pending: inout Self?, current: Self, authorized: Bool) -> Action? {
        guard pending == current else { pending = nil; return nil }
        guard authorized else { return nil }
        pending = nil
        return current.action
    }
}

struct WeekCheckpoint: Codable {
    let week: PlanWeek
    let goal: Int
    let gear: Int
    let chosen: Set<Int>
    let selected: String
    let missed: String
    let page: String
    let editing: WeekRow?
}

struct WeekInputs {
    var session = UUID()
    var moves: [WeekMove]
    var names: [String] = []
    var match: (String, String) -> (WeekMove?, UUID?)
    var read: @Sendable (Data, Character?) async throws -> PlanCSV
    var load: @Sendable (URL) async throws -> Data
    var save: (PlanWeek) async -> String?
    var activate: (UUID) async -> Bool
    var current: () -> Bool
    var start: ((UUID, UUID) -> Bool)?
    var stored: WeekCheckpoint?
    var checkpoint: ((WeekCheckpoint) -> Bool)?
    var discard: (() -> Void)?
    var checkout: WeekCheckout?
    var preview = false
    var plus = false
}

extension WeekCheckpoint {
    /// Keep only the interpreted fields. A changed mapping must not overwrite edits without the editor's remap prompt.
    func reviewing(_ table: PlanCSV, previous: [Int]?, locale: Locale, fallback: String, title: String,
                   match: (String, String) -> (WeekMove?, UUID?)) throws -> Self {
        guard table.valid else { throw PlanCSV.Failure.mapping }
        var result = week
        if previous != table.columns {
            guard week.rows.isEmpty else { throw PlanCSV.Failure.mapping }
            result = try PlanWeek.mapped(table, locale: locale, fallback: fallback, match: match)
            result.name = title
        }
        guard !result.rows.isEmpty else { throw PlanCSV.Failure.mapping }
        let day = result.days.contains(selected) ? selected : result.days.first ?? ""
        return Self(week: result, goal: goal, gear: gear, chosen: chosen, selected: day, missed: missed,
                    page: "review", editing: nil)
    }
}
