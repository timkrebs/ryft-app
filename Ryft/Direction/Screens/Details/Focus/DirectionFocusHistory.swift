import Foundation

/// Raw daily values. The previous window excludes today, the plotted week includes it.
struct DirectionFocusHistory: Equatable {
    let sleepMinutes, oxygen: [Double?]
    let sleepEstimates: [Bool]
    let coverage, recovery, hrvMean, pulseMean: Int?

    init(sleepMinutes: [Double?] = [], sleepEstimates: [Bool] = [], oxygen: [Double?] = [], coverage: Int? = nil, recovery: Int? = nil,
         hrvMean: Int? = nil, pulseMean: Int? = nil) {
        self.sleepMinutes = sleepMinutes
        self.sleepEstimates = sleepEstimates
        self.oxygen = oxygen
        self.coverage = coverage.flatMap { (0...100).contains($0) ? $0 : nil }
        self.recovery = recovery.flatMap { (0...100).contains($0) ? $0 : nil }
        self.hrvMean = hrvMean
        self.pulseMean = pulseMean
    }
}

extension DirectionHealthData {
    func focusSeries(_ metric: DirectionFocusMetric) -> DirectionTrendSeries? {
        guard let trendDays, trendDays.dates.count == 7 else { return nil }
        // Seven readings can still span more than one week. Never connect non-adjacent local dates.
        let calendar = trendDays.calendar
        for (day, following) in zip(trendDays.dates, trendDays.dates.dropFirst()) {
            guard let next = calendar.date(byAdding: .day, value: 1, to: day),
                  calendar.isDate(next, inSameDayAs: following) else { return nil }
        }
        let values: [Double?] = switch metric {
        case .hrv: hrvTrend
        case .rhr: heartRateTrend
        case .sleep: focus.sleepMinutes
        case .spo2: focus.oxygen
        }
        let clean = values.map { raw -> Double? in
            guard let raw, raw.isFinite, raw >= 0, Int(exactly: raw.rounded()) != nil else { return nil }
            if metric == .spo2 && (raw.rounded() < 1 || raw > 100) { return nil }
            if metric == .sleep && Int(exactly: (raw * 60).rounded()) == nil { return nil }
            return raw
        }
        return DirectionTrendSeries(days: trendDays, values: clean, estimates: metric == .sleep ? focus.sleepEstimates : [])
    }

    func detailFocus(_ metric: DirectionFocusMetric, locale: Locale) -> DirectionTodayFocus {
        let reading = reading(for: metric, locale: locale)
        let delta: Int? = switch metric {
        case .hrv: hrvDelta
        case .rhr: pulseCarried ? nil : heartRateDelta
        default: nil
        }
        return DirectionTodayFocus(metric: metric, reading: reading, basedOnGoals: false,
                                   delta: comparisonDays > 0 && reading.value != nil ? delta : nil, comparisonDays: comparisonDays,
                                   sleepCoverage: metric == .sleep ? focus.coverage : nil,
                                   sleepEstimated: metric == .sleep && sleepEstimated, sleepDuration: metric == .sleep ? sleepDuration : nil,
                                   observationCount: metric == .hrv ? hrvComparisonCount : (metric == .rhr ? pulseComparisonCount : nil),
                                   pulseCarried: metric == .rhr && pulseCarried, hrvMetric: hrvMetric)
    }
}
