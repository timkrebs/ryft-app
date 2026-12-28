#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct GarminHRVTests {
    @Test func metricSurvivesCacheWithoutGuessingMalformedCoverage() throws {
        let cases: [(String, HRVMetric?)] = [
            ("", .sdnn), (#","coverage":null"#, .sdnn),
            (#","coverage":{"hrv_metric":"sdnn"}"#, .sdnn),
            (#","coverage":{"hrv_metric":"rmssd"}"#, .rmssd),
            (#","coverage":{"hrv_metric":null}"#, nil),
            (#","coverage":{"hrv_metric":"future"}"#, nil),
            (#","coverage":{"hrv_metric":7}"#, nil),
            (#","coverage":[] "#, nil), (#","coverage":true"#, nil),
        ]
        for (suffix, method) in cases {
            let json = #"{"day":"2026-10-18","hrv_ms":58.2\#(suffix)}"#
            let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
            let restored = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(score)))
            #expect(score.hrvMethod == method && restored.hrvMethod == method)
            #expect(restored.validHRV == 58.2)
        }
    }

    @Test func onlyMatchingNightsContributeToTheDisplayedWeek() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let methods: [HRVMetric?] = [.rmssd, .sdnn, nil, .rmssd]
        let values = [48.0, 144, 98, 52]
        rig.state.history = methods.enumerated().map { index, method in
            let date = DayFormat.shift(live.day, days: index - methods.count, calendar: live.calendar)
            return DailyScore(day: DayFormat.string(from: date, calendar: live.calendar), hrvMs: values[index],
                              computedAt: date, coverage: ScoreCoverage(hrvMetric: method))
        }
        let score = DailyScore(day: live.key, readiness: 79, recovery: 77, hrvMs: 60, hrvBaselineMs: 53,
                               coverage: ScoreCoverage(hrvMetric: .rmssd))
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let health = try #require(live.health)
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(health.hrvMetric == "RMSSD" && pages.today.hrvMetric == "RMSSD")
        #expect(health.hrvComparisonCount == 2 && health.hrvDelta == 20)
        #expect(health.hrvTrend == [nil, nil, 48, nil, nil, 52, 60])
        #expect(pages.recovery.scores.week.map(\.hrv) == health.hrvTrend)
        #expect(pages.today.hrvDelta == 20 && pages.sleep.hrvDelta == 20)
        #expect(pages.recovery.hrvDelta == 7)
    }

    @Test func unknownLatestNightDoesNotDisappearBehindOlderSDNN() {
        let earlier = DailyScore(day: "2026-10-16", hrvMs: 41)
        let last = DailyScore(day: "2026-10-17", hrvMs: 57, coverage: ScoreCoverage(hrvMetric: nil))
        let missing = DailyScore(day: "2026-10-18", hrvMs: nil)
        let history = DailyScore.hrvHistory([earlier, last, missing])
        #expect(history.method == nil)
        #expect(history.values == [nil, 57, nil])
    }

    @Test func recalibrationOnACachedRowCountsOnlyTheCurrentMethod() {
        let today = DailyScore(day: "2026-10-18", readiness: 75, hrvMs: 50, calibrating: true,
                               coverage: ScoreCoverage(hrvMetric: .rmssd))
        let prior = (10...17).map { day in
            DailyScore(day: "2026-10-\(day)", readiness: 74, hrvMs: 55, rhr: 60,
                       coverage: ScoreCoverage(hrvMetric: day < 14 ? .sdnn : .rmssd))
        }
        let facts = TodayScoreFacts(day: today.day, today: today, scoringState: .scored, prior: prior)
        let presentation = TodayPresentation.decide(facts)
        #expect(presentation.row == .calibrating)
        #expect(presentation.note == .needsVitals)
    }

    @Test func inconsistentDriverAndZeroBaselineDoNotExplainTheNewNight() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let stale = DayDriver(metric: "hrv", value: 98, unit: "ms", usual: nil, position: nil)
        let score = DailyScore(day: live.key, readiness: 75, recovery: 72, hrvMs: 50, hrvBaselineMs: 0,
                               coverage: ScoreCoverage(hrvMetric: .rmssd), drivers: [stale])
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let recovery = try #require(live.pages(today: rig.screens.today)?.recovery)
        #expect(recovery.hrv == 50 && recovery.hrvMetric == "RMSSD")
        #expect(recovery.hrvDelta == nil && recovery.drivers?.isEmpty == true)
    }
}
#endif
