#if DEBUG
import SwiftUI

/// A fictional training block, confined to this preview. Weekdays start at Monday.
@Observable final class SummitPlan {
    enum Unit: Equatable {
        case rest, mobility, walk, easy(Int), intervals(Int), long(Int), logged(Int), race

        var repeats: Int? {
            guard case let .intervals(minutes) = self else { return nil }
            return (minutes - 20) / 5
        }

        var minutes: Int? {
            switch self {
            case let .easy(value), let .intervals(value), let .long(value): value
            case .rest: 0
            default: nil
            }
        }

        var run: Bool {
            switch self {
            case .rest, .mobility, .walk: false
            default: true
            }
        }
    }

    enum Metric: Int, CaseIterable {
        case distance, recovery, sleep
        var key: String { ["distance", "recovery", "sleep"][rawValue] }

        func value(_ amount: Int?, locale: Locale) -> String {
            guard let amount else { return DirectionDetailFormat.text("summit_plan_gap", locale: locale) }
            switch self {
            case .distance: return DirectionDetailFormat.text("summit_plan_km", locale: locale, amount)
            case .recovery: return DirectionDetailFormat.text("summit_plan_percent", locale: locale, amount)
            case .sleep: return DirectionDetailFormat.text("summit_plan_time", locale: locale, amount / 60, amount % 60)
            }
        }
    }

    var week = 4
    var day = 1
    var goal = 1 { didSet { if goal != oldValue { revision += 1 } } }
    var adjustment = 0 { didSet { if adjustment != oldValue { revision += 1 } } }
    var shortened = false { didSet { if shortened != oldValue { revision += 1 } } }
    private(set) var revision = 0
    private(set) var chapter = 0
    var metric = Metric.distance
    var reviewDay = 6

    var easy: Int { [20, 30, 40][goal] }
    var tempo: Int { easy + 10 }
    var shortOption: Bool { easy != 20 }
    var distances: [Int] { [0, [4, 6, 8][goal], 0, [5, 8, 10][goal], 0, 0, [6, 10, 14][goal]] }

    func values(_ type: Metric) -> [Int] {
        switch type {
        case .distance: distances
        case .recovery: [78, 80, 71, 82, 74, 79, 80]
        case .sleep: [430, 432, 463, 445, 440, 458, 398]
        }
    }

    func total(_ type: Metric) -> Int {
        let series = values(type)
        let sum = series.reduce(0, +)
        return type == .distance ? sum : Int((Double(sum) / Double(series.count)).rounded())
    }

    func moveChapter(_ offset: Int) {
        let next = chapter + offset
        guard (0...2).contains(next), next != chapter else { return }
        chapter = next
        reviewDay = 6
        metric = [Metric.distance, .sleep, .recovery][next]
    }

    func moveWeek(_ offset: Int) {
        week = min(8, max(1, week + offset))
    }

    func chooseGoal(_ newGoal: Int) {
        guard (0...2).contains(newGoal), goal != newGoal else { return }
        goal = newGoal
        week = 4
        day = 1
        adjustment = 0
        shortened = false
        chapter = 0
        reviewDay = 6
        metric = .distance
    }

    func goalTitle(_ locale: Locale) -> String {
        DirectionDetailFormat.text("summit_plan_goal_\(goal)", locale: locale)
    }

    func unit(_ week: Int, _ day: Int, proposal: Int? = nil) -> Unit {
        let change = proposal.flatMap { (0...3).contains($0) ? $0 : nil } ?? adjustment
        let brief = proposal == 4 || (proposal != 5 && shortened)
        guard (1...8).contains(week), (0...6).contains(day) else { return .rest }
        switch day {
        case 0, 4: return .rest
        case 2: return .mobility
        case 5: return .walk
        default: break
        }
        if week == 3 { return .logged(distances[day]) }
        if day == 1 {
            if week == 4 { return [Unit.intervals(tempo), .easy(easy), .easy(20), .rest][change] }
            if week == 5 && brief { return .easy(20) }
            return .easy(easy + [-5, 0, 0, 0, 5, 5, 0, -5][week - 1])
        }
        if day == 3 {
            if week == 4 && change == 0 { return .easy(easy) }
            return week == 8 ? .easy(15) : .intervals(tempo)
        }
        if week == 8 { return .race }
        return .long([30, 45, 60][goal] + [0, 5, 0, 5, 15, 20, 5, 0][week - 1])
    }

    func session(_ week: Int, _ day: Int, _ locale: Locale, proposal: Int? = nil) -> String {
        func label(_ key: String, _ amount: Int = 0) -> String {
            DirectionDetailFormat.text("summit_plan_" + key, locale: locale, amount)
        }
        switch unit(week, day, proposal: proposal) {
        case .rest: return label("rest")
        case .walk: return label("walk")
        case .mobility: return label("mobility")
        case let .easy(minutes): return label("easy", minutes)
        case let .intervals(minutes): return label("intervals", minutes)
        case let .long(minutes): return label("long", minutes)
        case let .logged(km): return label("logged_\(day)", km)
        case .race: return label("race_\(goal)")
        }
    }

    func delta(_ proposal: Int) -> Int {
        let week = proposal >= 4 ? 5 : 4
        return [1, 3].reduce(0) { total, day in
            let before = unit(week, day).minutes ?? 0
            return total + (unit(week, day, proposal: proposal).minutes ?? 0) - before
        }
    }

    func canApply(_ proposal: Int) -> Bool {
        switch proposal {
        case 0...3: return proposal != adjustment && (proposal != 2 || shortOption)
        case 4: return !shortened
        case 5: return shortened
        default: return false
        }
    }

    /// Synchronous local selection validates the displayed revision. No write to a workout or account.
    func apply(_ proposal: Int, expected: Int) -> Bool {
        guard revision == expected, canApply(proposal) else { return false }
        if proposal < 4 { adjustment = proposal } else { shortened = proposal == 4 }
        week = proposal < 4 ? 4 : 5
        day = 1
        return true
    }
}
#endif
