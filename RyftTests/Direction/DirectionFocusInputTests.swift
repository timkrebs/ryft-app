#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectionFocusInputTests {
    private func mapped(_ metrics: [String], days: Int = 14, hrvDelta: Int? = 0, performance: Int? = nil,
                        oxygen: Int? = 98, locale: Locale = Locale(identifier: "de_DE")) -> DirectionTodayFocus? {
        var user = MockData.user
        user.goalDetail = "health"
        user.focusMetrics = metrics
        let health = DirectionHealthData(hrv: 62, hrvDelta: hrvDelta, restingHeartRate: 54, heartRateDelta: -3,
                                         comparisonDays: days, sleepScore: 93, sleepDuration: .seconds(452 * 60),
                                         oxygenPercent: oxygen, hrvTrend: [], heartRateTrend: [], sleepBars: [], oxygenBars: [],
                                         sleepEstimated: true)
        return DirectionLiveMeasurements.focus(user: user, health: health, locale: locale, sleepPerformance: performance)
    }

    @Test func firstRecognisedMetricUsesItsOwnDeltaAndWindow() throws {
        let pulse = try #require(mapped(["future", "rhr", "hrv"], days: 28, performance: 77))
        #expect(pulse.metric == .rhr && pulse.basedOnGoals)
        #expect(pulse.delta == -3 && pulse.comparisonDays == 28)
        #expect(pulse.reading.unit == "bpm" && pulse.sleepCoverage == nil)
        for metrics in [[], ["future"]] {
            let fallback = try #require(mapped(metrics))
            #expect(fallback.metric == .hrv && !fallback.basedOnGoals)
            #expect(fallback.delta == 0 && fallback.comparisonDays == 14)
            #expect(fallback.reading.unit == "ms")
        }
    }

    @Test func missingComparisonKeepsTheMeasurement() throws {
        let incomplete = try #require(mapped(["hrv"], hrvDelta: nil))
        #expect(incomplete.delta == nil && incomplete.comparisonDays == nil && incomplete.reading.value == "62")
        let empty = try #require(mapped(["rhr"], days: 0))
        #expect(empty.delta == nil && empty.comparisonDays == nil && empty.reading.value == "54")
    }

    @Test(arguments: ["de_DE", "en_US"])
    func oxygenAlreadyIncludesItsUnit(language: String) throws {
        let locale = Locale(identifier: language)
        let oxygen = try #require(mapped(["spo2"], performance: 70, locale: locale))
        #expect(oxygen.reading.value == DirectionDetailFormat.percent(98, locale: locale))
        #expect(oxygen.reading.unit == nil && oxygen.sleepCoverage == nil && oxygen.delta == nil)
        #expect(mapped(["spo2", "hrv"], oxygen: nil) == nil)
    }

    @Test func sleepCoverageKeepsZeroAndOmitsMissingOrInvalidPerformance() throws {
        for value in [0, 100] {
            let sleep = try #require(mapped(["sleep"], performance: value))
            #expect(sleep.sleepCoverage == value && sleep.sleepEstimated)
            #expect(sleep.sleepDuration == .seconds(452 * 60))
            #expect(sleep.reading.unit == nil && sleep.delta == nil && sleep.comparisonDays == nil)
        }
        for value in [nil, -1, 101] as [Int?] {
            let sleep = try #require(mapped(["sleep"], performance: value))
            #expect(sleep.sleepCoverage == nil && sleep.reading.value != nil)
        }
    }

    @Test func liveFocusShowsNeedMetFromTheDisplayedScore() throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goalDetail = "sleep_recovery"
        user.focusMetrics = ["sleep"]
        rig.state.user = user
        var day = DirectionLiveMeasurementTests.seedDay(rig.state)
        day.score.sleepQuality = 93
        day.score.sleepPerformance = 72
        rig.state.today = day
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let today = try #require(reads.pages(today: rig.screens.today)?.today)
        #expect(today.focus?.sleepCoverage == 72 && today.night.coverage == 72)
        #expect(today.night.score == 93)
    }
}
#endif
