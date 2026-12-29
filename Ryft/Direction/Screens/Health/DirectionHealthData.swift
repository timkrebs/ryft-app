import SwiftUI

struct DirectionHealthReading {
    let value: String?
    let unit: String?
    let change: String?
    let changeLabel: String?

    init(value: String?, unit: String? = nil, change: String? = nil, changeLabel: String? = nil) {
        self.value = value
        self.unit = unit
        self.change = change
        self.changeLabel = changeLabel
    }
}

/// What the Health tab shows: the heart measurements, the sleep and oxygen tiles and their small plots.
struct DirectionHealthData: Equatable {
    let hrv: Int?
    let hrvMetric: String?
    /// The HRV change in percent against the comparison period.
    let hrvDelta: Int?
    let restingHeartRate: Int?
    let heartRateDelta: Int?
    let comparisonDays: Int
    let hrvComparisonCount: Int?
    let pulseComparisonCount: Int?
    let pulseCarried: Bool
    let sleepScore: Int?
    let sleepEstimated: Bool
    let sleepDuration: Duration?
    let oxygenPercent: Int?
    /// Aligned to trendDays. The most recent slot is today's, even when it is empty.
    let respiratoryRates: [Double?]
    var respiratoryRate: Double? { respiratoryRates.last.flatMap { $0 } }
    /// Raw readings when dated by the live adapter. Undated fixture curves are artwork only.
    let trendDays: DirectionTrendDays?
    let hrvTrend: [Double?]
    let heartRateTrend: [Double?]
    /// Bar heights in the 30 pt plots.
    let sleepBars: [CGFloat]
    let oxygenBars: [CGFloat]
    let focus: DirectionFocusHistory

    // Explicit, since other files build it (ci-quality trap 12).
    init(hrv: Int?, hrvDelta: Int?, restingHeartRate: Int?, heartRateDelta: Int?, comparisonDays: Int, sleepScore: Int?, sleepDuration: Duration?,
         oxygenPercent: Int?, hrvMetric: String? = nil, hrvTrend: [Double?], heartRateTrend: [Double?],
         sleepBars: [CGFloat], oxygenBars: [CGFloat], trendDays: DirectionTrendDays? = nil, sleepEstimated: Bool = false,
         focus: DirectionFocusHistory = .init(), hrvComparisonCount: Int? = nil, pulseComparisonCount: Int? = nil,
         pulseCarried: Bool = false, respiratoryRates: [Double?] = []) {
        self.respiratoryRates = respiratoryRates
        self.hrvComparisonCount = hrvComparisonCount
        self.pulseComparisonCount = pulseComparisonCount
        self.pulseCarried = pulseCarried
        self.focus = focus
        self.sleepEstimated = sleepEstimated
        self.trendDays = trendDays
        self.hrv = hrv
        self.hrvMetric = hrvMetric
        self.hrvDelta = hrvDelta
        self.restingHeartRate = restingHeartRate
        self.heartRateDelta = heartRateDelta
        self.comparisonDays = comparisonDays
        self.sleepScore = sleepScore
        self.sleepDuration = sleepDuration
        self.oxygenPercent = oxygenPercent
        self.hrvTrend = hrvTrend
        self.heartRateTrend = heartRateTrend
        self.sleepBars = sleepBars
        self.oxygenBars = oxygenBars
    }

    func reading(for metric: DirectionFocusMetric, locale: Locale) -> DirectionHealthReading {
        let format = DirectionDetailFormat.self
        switch metric {
        case .hrv, .rhr:
            let isHRV = metric == .hrv
            let value = (isHRV ? hrv : restingHeartRate).map { format.integer($0, locale: locale) }
            let unit = isHRV ? UnitDuration.milliseconds.symbol : format.text("unit_bpm", locale: locale)
            if !isHRV, pulseCarried, value != nil {
                let origin = format.text("health_week_carried", locale: locale)
                return DirectionHealthReading(value: value, unit: unit, change: origin, changeLabel: origin)
            }
            let change = if isHRV {
                hrvDelta.map { format.percentChange($0, locale: locale) }
            } else {
                heartRateDelta.map { format.text("heart_rate_bpm", locale: locale, format.signed($0, locale: locale)) }
            }
            let label = change.map { format.text("delta_vs_days", locale: locale, $0, format.integer(comparisonDays, locale: locale)) }
            return DirectionHealthReading(value: value, unit: unit, change: change, changeLabel: label)
        case .sleep:
            let value = sleepDuration.map { format.duration($0, locale: locale) }
            let points = sleepScore.map { format.integer($0, locale: locale) }
            let key = sleepEstimated ? "sleep_quality_estimate" : "sleep_quality_short"
            let quality = points.map { format.text(key, locale: locale, $0) }
            let spoken = points.map { format.text("sleep_points", locale: locale, $0) }
            let label = format.text("sleep_quality_title", locale: locale)
            let estimate = sleepEstimated ? format.text("live_estimated_sleep", locale: locale) : nil
            return DirectionHealthReading(value: value, change: quality ?? estimate,
                                          changeLabel: spoken.map { [label, $0, estimate].compactMap { $0 }.joined(separator: ", ") } ?? estimate)
        case .spo2:
            return DirectionHealthReading(value: oxygenPercent.map { format.percent($0, locale: locale) })
        }
    }
}
