import SwiftUI

/// What the Health tab shows: the heart measurements, the sleep, oxygen and temperature tiles and their small plots.
struct DirectionHealthData {
    let hrv: Int
    /// The HRV change in percent against the comparison period.
    let hrvDelta: Int
    let restingHeartRate: Int
    let heartRateDelta: Int
    let comparisonDays: Int
    let sleepScore: Int
    let sleepDuration: Duration
    let oxygenPercent: Int
    let temperature: Double
    let temperatureDelta: Double
    /// Heights above the lowest point of each curve.
    let hrvTrend: [Double]
    let heartRateTrend: [Double]
    let temperatureTrend: [Double]
    /// Bar heights in the 30 pt plots.
    let sleepBars: [CGFloat]
    let oxygenBars: [CGFloat]

    // Explicit, since other files build it (ci-quality trap 12).
    // swiftlint:disable:next unneeded_synthesized_initializer
    init(hrv: Int, hrvDelta: Int, restingHeartRate: Int, heartRateDelta: Int, comparisonDays: Int, sleepScore: Int, sleepDuration: Duration,
         oxygenPercent: Int, temperature: Double, temperatureDelta: Double, hrvTrend: [Double], heartRateTrend: [Double],
         temperatureTrend: [Double], sleepBars: [CGFloat], oxygenBars: [CGFloat]) {
        self.hrv = hrv
        self.hrvDelta = hrvDelta
        self.restingHeartRate = restingHeartRate
        self.heartRateDelta = heartRateDelta
        self.comparisonDays = comparisonDays
        self.sleepScore = sleepScore
        self.sleepDuration = sleepDuration
        self.oxygenPercent = oxygenPercent
        self.temperature = temperature
        self.temperatureDelta = temperatureDelta
        self.hrvTrend = hrvTrend
        self.heartRateTrend = heartRateTrend
        self.temperatureTrend = temperatureTrend
        self.sleepBars = sleepBars
        self.oxygenBars = oxygenBars
    }
}
