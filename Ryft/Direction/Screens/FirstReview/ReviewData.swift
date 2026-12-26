import Foundation

enum ReviewMetric: Int, CaseIterable {
    case sleep, workouts, steps
    var suffix: String { ["_sleep", "_training", "_steps"][rawValue] }
}

struct ReviewSample: Equatable {
    let count: Int
    let sum: Double
    let value: Double?

    init(_ values: [Double], total: Bool) {
        count = values.count
        sum = values.reduce(0, +)
        value = values.isEmpty ? nil : total ? sum : sum / Double(count)
    }
}

/// All series are chronological. Only a complete workout read can yield a zero on an otherwise empty date.
struct ReviewData: Equatable {
    var trail: TrailSnapshot
    let dates: [Date]
    let zone: TimeZone
    var firstName: String?
    var sleep: [Int: Double] = [:]
    var steps: [Int: Double] = [:]
    var workouts: [Int: Int]?
    var failures: Set<ReviewMetric> = []
    var refreshing: Set<ReviewMetric> = []
    var asOf: Date?

    func sample(_ metric: ReviewMetric, _ part: Int? = nil) -> ReviewSample {
        let start = (part ?? 0) * 30
        let range = start..<(start + (part == nil ? 90 : 30))
        let values = range.compactMap { index -> Double? in
            switch metric {
            case .sleep: return sleep[index]
            case .steps: return steps[index]
            case .workouts: return workouts.map { Double($0[index] ?? 0) }
            }
        }.filter { $0.isFinite && $0 >= 0 }
        return ReviewSample(values, total: metric == .workouts)
    }

    var highlight: ReviewMetric? {
        let available = ReviewMetric.allCases.filter { sample($0).value != nil }
        // Prefer a comparison with observations in both periods. Never impose a clinical quality threshold.
        return available.first { sample($0, 0).count > 1 && sample($0, 2).count > 1 &&
            ($0 != .workouts || sample($0).sum > 0) } ?? available.first
    }

    func difference(_ metric: ReviewMetric, _ part: Int) -> Double? {
        guard let a = sample(metric, 0).value, let b = sample(metric, part == 0 ? 2 : part).value else { return nil }
        return b - a
    }
}

struct ReviewSession: Equatable {
    enum Page: Int { case intro, analysis, chat, focus, today }
    var page = Page.intro
    var origin = Page.analysis
    var metric = ReviewMetric.sleep
    var period = 2
    var history: [Int] = []
    var draft = ReviewMetric.sleep
    var saved: ReviewMetric?
    var failed = false

    mutating func select(_ next: ReviewMetric, part: Int? = nil) {
        let slot = part ?? (metric == next ? period : 2)
        guard next != metric || slot != period else { return }
        metric = next
        period = slot
        history.removeAll()
    }

    mutating func ask(_ question: Int) {
        if !history.contains(question) { history.append(question) }
    }

    mutating func choose() {
        origin = page
        draft = page == .today ? saved ?? metric : metric
        failed = false
        page = .focus
    }

    mutating func confirm(success: Bool) {
        guard page == .focus else { return }
        failed = !success
        guard success else { return }
        saved = draft
        page = .today
    }
}
