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
    let sleepScore: Int?
    let sleepDuration: Duration?
    let oxygenPercent: Int?
    /// Raw readings when dated by the live adapter. Undated fixture curves are artwork only.
    let trendDays: DirectionTrendDays?
    let hrvTrend: [Double?]
    let heartRateTrend: [Double?]
    /// Bar heights in the 30 pt plots.
    let sleepBars: [CGFloat]
    let oxygenBars: [CGFloat]

    // Explicit, since other files build it (ci-quality trap 12).
    init(hrv: Int?, hrvDelta: Int?, restingHeartRate: Int?, heartRateDelta: Int?, comparisonDays: Int, sleepScore: Int?, sleepDuration: Duration?,
         oxygenPercent: Int?, hrvMetric: String? = nil, hrvTrend: [Double?], heartRateTrend: [Double?],
         sleepBars: [CGFloat], oxygenBars: [CGFloat], trendDays: DirectionTrendDays? = nil) {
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
            let change = if isHRV {
                hrvDelta.map { format.percentChange($0, locale: locale) }
            } else {
                heartRateDelta.map { format.text("heart_rate_bpm", locale: locale, format.signed($0, locale: locale)) }
            }
            let label = change.map { format.text("delta_vs_days", locale: locale, $0, format.integer(comparisonDays, locale: locale)) }
            return DirectionHealthReading(value: value, unit: unit, change: change, changeLabel: label)
        case .sleep:
            let value = sleepDuration.map { format.duration($0, locale: locale) }
            let change = sleepScore.map { format.percent($0, locale: locale) }
            let title = String(localized: "sleep_score", table: "Direction", locale: locale)
            return DirectionHealthReading(value: value, change: change, changeLabel: change.map { [title, $0].joined(separator: ", ") })
        case .spo2:
            return DirectionHealthReading(value: oxygenPercent.map { format.percent($0, locale: locale) })
        }
    }
}
