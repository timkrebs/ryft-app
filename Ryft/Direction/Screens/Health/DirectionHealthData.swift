import SwiftUI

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
    /// Heights above the lowest point of each curve.
    let hrvTrend: [Double?]
    let heartRateTrend: [Double?]
    /// Bar heights in the 30 pt plots.
    let sleepBars: [CGFloat]
    let oxygenBars: [CGFloat]

    // Explicit, since other files build it (ci-quality trap 12).
    init(hrv: Int?, hrvDelta: Int?, restingHeartRate: Int?, heartRateDelta: Int?, comparisonDays: Int, sleepScore: Int?, sleepDuration: Duration?,
         oxygenPercent: Int?, hrvMetric: String? = nil, hrvTrend: [Double?], heartRateTrend: [Double?],
         sleepBars: [CGFloat], oxygenBars: [CGFloat]) {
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
}
