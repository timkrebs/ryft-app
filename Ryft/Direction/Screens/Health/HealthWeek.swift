import Foundation

/// One stable set of *local days* for all four plots. Focus and Health use the same validated raw series.
struct HealthWeek {
    let dates: [Date]
    let calendar: Calendar
    let values: [Double?]
    let estimatedIndices: Set<Int>

    init(data: DirectionHealthData, metric: DirectionFocusMetric) {
        let series = data.focusSeries(metric)
        let calendar = data.trendDays?.calendar ?? .current
        self.calendar = calendar
        if let anchor = data.trendDays?.dates.last {
            dates = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: anchor) }
        } else {
            dates = []
        }
        values = series?.values ?? Array(repeating: nil, count: dates.count)
        estimatedIndices = series?.estimatedIndices ?? []
    }

    func index(_ selected: Date?) -> Int? {
        guard let selected else { return dates.indices.last }
        return dates.firstIndex { calendar.isDate($0, inSameDayAs: selected) } ?? dates.indices.last
    }

    func explicitSelection(_ date: Date?) -> Date? {
        guard let index = index(date), index != dates.indices.last else { return nil }
        return dates[index]
    }

    var heights: [Double?] {
        let top = values.compactMap { $0 }.max() ?? 0
        return values.map { $0.map { top > 0 ? $0 / top : 0 } }
    }

    /// Keep a gap even for a missing middle observation. Each contiguous run is stroked separately.
    var segments: [[CGPoint]] {
        let numbers = values.compactMap { $0 }
        guard let low = numbers.min(), let high = numbers.max() else { return [] }
        var result: [[CGPoint]] = []
        var run: [CGPoint] = []
        for (index, value) in values.enumerated() {
            if let value {
                let x = Double(index) / Double(max(1, values.count - 1))
                let y = high > low ? (high - value) / (high - low) : 0.5
                run.append(CGPoint(x: x, y: y))
            } else if !run.isEmpty {
                result.append(run)
                run = []
            }
        }
        if !run.isEmpty { result.append(run) }
        return result
    }
}

extension DirectionFocusMetric {
    func healthTitle(_ locale: Locale, spoken: Bool = false) -> String {
        let key = switch self {
        case .rhr: spoken ? "resting_heart_rate" : "health_week_rhr"
        case .sleep where spoken: "health_week_sleep"
        default: rawValue
        }
        return DirectionDetailFormat.text(key, locale: locale)
    }

    func healthValue(_ health: DirectionHealthData) -> Int? {
        switch self {
        case .hrv: health.hrv
        case .rhr: health.restingHeartRate
        case .sleep: health.sleepDuration.map { Int($0.components.seconds / 60) }
        case .spo2: health.oxygenPercent
        }
    }

    func spokenValue(_ number: Int?, locale: Locale) -> String {
        let format = DirectionDetailFormat.self
        guard let number else { return format.text("health_week_gap", locale: locale) }
        switch self {
        case .hrv: return format.text("health_week_spoken_hrv", locale: locale, format.integer(number, locale: locale))
        case .rhr: return format.text("health_week_spoken_rhr", locale: locale, format.integer(number, locale: locale))
        case .spo2: return format.percent(number, locale: locale)
        case .sleep:
            return format.text("health_week_spoken_sleep", locale: locale, format.integer(number / 60, locale: locale),
                               format.integer(number % 60, locale: locale))
        }
    }

    func columnValue(_ number: Int?, locale: Locale) -> String {
        guard let number else { return "–" }
        guard self == .sleep else { return DirectionDetailFormat.integer(number, locale: locale) }
        return String(format: "%d:%02d", locale: locale, number / 60, number % 60)
    }
}

#if DEBUG
enum HealthWeekPreview {
    static var data: DirectionHealthData {
        let calendar = Calendar(identifier: .gregorian)
        let dates = (6...12).compactMap { calendar.date(from: DateComponents(year: 2026, month: 12, day: $0)) }
        return DirectionHealthData(hrv: 68, hrvDelta: 11, restingHeartRate: 52, heartRateDelta: -3, comparisonDays: 7,
                                   sleepScore: 91, sleepDuration: .seconds(452 * 60), oxygenPercent: 98, hrvMetric: "SDNN",
                                   hrvTrend: [64, 59, 65, 58, 66, 61, 68], heartRateTrend: [53, 55, 57, 54, 55, 55, 52],
                                   sleepBars: [], oxygenBars: [], trendDays: DirectionTrendDays(dates: dates, calendar: calendar),
                                   focus: DirectionFocusHistory(sleepMinutes: [453, 407, 472, 430, 409, 428, 452],
                                                                oxygen: [97, 96, 98, 97, 99, 97, 98]),
                                   respiratoryRates: [13, nil, 13.8, 14.1, nil, 14.3, 14.2])
    }
}
#endif
