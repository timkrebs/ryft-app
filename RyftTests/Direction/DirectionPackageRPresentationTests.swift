#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionPackageRPresentationTests {
    private let locale = Locale(identifier: "en_US")
    private let calendar = DirectionDetailFormat.utcCalendar

    @Test func focusUsesTheFirstRecognisedGoalMetricAndTheHealthReading() throws {
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurements(state: rig.state, day: rig.clock.now(), calendar: calendar, locale: locale)
        let yesterday = DayFormat.shift(reads.day, days: -1, calendar: calendar)
        rig.state.history = [DailyScore(day: DayFormat.string(from: yesterday, calendar: calendar), hrvMs: 52, rhr: 55)]
        rig.state.today = DayDetail(score: DailyScore(day: reads.key, readiness: 80, hrvMs: 68, rhr: 53), sleep: nil, workouts: [])
        var user = MockData.user
        user.goalDetail = "get_fitter"
        user.focusMetrics = ["future", "rhr", "hrv"]
        rig.state.user = user
        let health = try #require(reads.health)
        let expected = health.reading(for: .rhr, locale: locale)
        let today = try #require(reads.pages(today: rig.screens.today)?.today)
        let focus = try #require(today.focus)
        #expect(focus.metric == .rhr && focus.basedOnGoals)
        #expect(focus.reading.value == expected.value && focus.reading.unit == expected.unit && focus.reading.change == expected.change)
        #expect(focus.reading.value == "53" && focus.reading.unit == "bpm")
        #expect(focus.reading.change?.contains("2 bpm") == true)

        user.goalDetail = nil
        rig.state.user = user
        let withoutGoal = try #require(reads.pages(today: rig.screens.today)?.today.focus)
        #expect(withoutGoal.metric == .hrv && !withoutGoal.basedOnGoals)

        user.goal = .endurance
        #expect(DirectionLiveMeasurements.focus(user: user, health: health, locale: locale)?.basedOnGoals == true)
        for metrics in [[], ["future"]] {
            user.focusMetrics = metrics
            let fallback = try #require(DirectionLiveMeasurements.focus(user: user, health: health, locale: locale))
            #expect(fallback.metric == .hrv && !fallback.basedOnGoals && fallback.reading.unit == "ms")
        }

        user.focusMetrics = ["spo2", "hrv"]
        rig.state.user = user
        #expect(reads.pages(today: rig.screens.today)?.today.focus == nil)
    }

    @Test func focusRowSpeaksTheReadingAndOpensItsHealthMetric() async throws {
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurements(state: rig.state, day: rig.clock.now(), calendar: calendar, locale: locale)
        let yesterday = DayFormat.shift(reads.day, days: -1, calendar: calendar)
        rig.state.history = [DailyScore(day: DayFormat.string(from: yesterday, calendar: calendar), rhr: 55)]
        rig.state.today = DayDetail(score: DailyScore(day: reads.key, readiness: 80, rhr: 53), sleep: nil, workouts: [])
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "health"
        user.focusMetrics = ["rhr"]
        rig.state.user = user
        let today = try #require(reads.pages(today: rig.screens.today)?.today)
        let content = DirectionUnwiredContent(day: reads.day, calendar: calendar, staleSince: nil, requestID: nil)
        let status = DirectionReadStatus(state: .device, data: content, seconds: 0, retry: {})
        var opened: DirectionFocusMetric?
        let view = DirectionToday(data: today, calendar: calendar, readStatus: status, showsEffort: false, openFocus: { opened = $0 })
            .environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 900, view) { window in
            let identifier = "direction.today.focus.rhr"
            try await window.wait("The resting heart rate row is visible") { window.nodes().contains { $0.identifier == identifier } }
            let row = try #require(window.nodes().first { $0.identifier == identifier })
            #expect(row.label.localizedCaseInsensitiveContains("Resting heart rate") && row.label.contains("53") && row.label.contains("bpm"))
            #expect(row.label.contains("2 bpm") && row.frame.height >= 44)
            #expect(row.activate() && opened == .rhr)
            #expect(window.nodes().contains { $0.label.contains("Based on your goals") })
        }
    }

    @Test func focusAloneDoesNotCreateATodayPage() throws {
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurements(state: rig.state, day: rig.clock.now(), calendar: calendar, locale: locale)
        let night = SleepNight(day: reads.key, totalMin: 427, stages: [], quality: nil)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [night], avgTotalMin: nil, avgQuality: nil)))
        var user = MockData.user
        user.goalDetail = "sleep_recovery"
        user.focusMetrics = ["sleep"]
        rig.state.user = user
        let focus = try #require(DirectionLiveMeasurements.focus(user: user, health: reads.health, locale: locale))
        #expect(focus.metric == .sleep && focus.basedOnGoals)
        #expect(reads.pages(today: rig.screens.today) == nil)
    }

    @Test func recoveryUsesServedOrderAndKeepsMissingRangesAndDriversDistinct() async throws {
        let rig = DirectionProfileTestRig()
        let reads = DirectionLiveMeasurements(state: rig.state, day: rig.clock.now(), calendar: calendar, locale: locale)
        var score = DailyScore(day: reads.key, readiness: 77, recovery: 72, hrvMs: 68, rhr: 53, respRate: 14.2,
                               hrvBaselineMs: 56, rhrBaseline: 52, coverage: ScoreCoverage(hrvMetric: .rmssd))
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let baseline = try #require(reads.pages(today: rig.screens.today)?.recovery)
        #expect(baseline.drivers == nil && baseline.hrvDelta == 12 && baseline.restingDelta == 1 && !baseline.respiratoryStable)

        score.drivers = [
            .init(metric: "strain_previous_day", value: 13.4, unit: "strain", usual: nil, position: nil),
            .init(metric: "future", value: 2, unit: "", usual: nil, position: nil),
            .init(metric: "hrv", value: 68, unit: "ms", usual: .init(low: 52, high: 71, days: 27), position: .within),
            .init(metric: "resp_rate", value: 14.2, unit: "per_min", usual: .init(low: 13, high: 15, days: 27), position: .within),
        ]
        let detail = DayDetail(score: score, sleep: nil, workouts: [])
        try #require(!(await rig.state.repository.store(detail: detail).committed()).dropped)
        #expect(rig.state.repository.day(reads.key)?.score.drivers == score.drivers)
        let mapped = try #require(reads.pages(today: rig.screens.today)?.recovery)
        let drivers = try #require(mapped.drivers)
        #expect(drivers.map(\.metric) == [.strain, .hrv])
        #expect(drivers.first?.range == nil && drivers.first?.value == 13.4)
        #expect(drivers.last?.range?.bounds == 52...71 && drivers.last?.hrvMetric == "RMSSD")
        #expect(mapped.respiratoryStable && mapped.respiratoryRate == 14.2)
        // The tile draws only `delta`, so "Stable" must be there to be seen (and is absent without `within`).
        #expect(DirectionDetailMetric.respiration(mapped.respiratoryRate, locale: locale, stable: mapped.respiratoryStable).delta == "Stable")
        #expect(DirectionDetailMetric.respiration(mapped.respiratoryRate, locale: locale, stable: false).delta.isEmpty)

        for position in [DriverPosition.below, .above, nil] {
            score.drivers = [.init(metric: "resp_rate", value: 14.2, unit: "per_min", usual: nil, position: position)]
            rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
            let changed = try #require(reads.pages(today: rig.screens.today)?.recovery)
            #expect(changed.drivers?.isEmpty == true && !changed.respiratoryStable)
        }
        score.drivers = []
        score.respRate = nil
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let empty = try #require(reads.pages(today: rig.screens.today)?.recovery)
        #expect(empty.drivers?.isEmpty == true && empty.respiratoryRate == nil)
    }

    @Test func needleFollowsTheServedPositionIncludingBothEdges() {
        for bounds in [52.0...71.0, 52.0...52.0] {
            for value in [42.0, bounds.lowerBound, 60.0, bounds.upperBound, 85.0] {
                for position in [DirectionUsualRange.Position.below, .within, .above] {
                    let range = DirectionUsualRange(bounds: bounds, position: position)
                    let geometry = DirectionUsualRangeGeometry(value: value, range: range)
                    #expect((0...1).contains(geometry.needle))
                    #expect(geometry.band.contains(geometry.needle) == (position == .within))
                    if position == .below { #expect(geometry.needle < geometry.band.lowerBound) }
                    if position == .above { #expect(geometry.needle > geometry.band.upperBound) }
                }
            }
        }
    }

    @Test func connectedCountsAreLocalisedAndOnlyPartialCountsSaySoFar() throws {
        let day = "2026-12-16"
        let date = try #require(DayFormat.date(from: day, calendar: calendar))
        let latest = [SourceKind.sleep.rawValue: date]
        let receipts = DirectionLiveMilestone.connection(Self.connectionStatus(on: date, latest: latest, coverage: nil),
                                                         locale: locale, timeZone: calendar.timeZone)
        #expect(receipts.complete == nil && receipts.rows.count == 1)
        #expect(receipts.rows.first?.count == nil && receipts.rows.first?.value == "Dec 16, 2026")
        let german = Locale(identifier: "de_DE")
        for complete in [false, true] {
            let coverage = ImportCoverage(from: day, to: day, sleepNights: 22, workouts: 1_234, heartRateDays: 28, complete: complete)
            let counts = DirectionLiveMilestone.connection(Self.connectionStatus(on: date, latest: latest, coverage: coverage))
            #expect(counts.complete == complete && counts.rows.map(\.count) == [22, 1_234, 28])
            #expect(counts.rows.allSatisfy { $0.subtitle == nil })
            #expect(counts.rows[1].countText(locale: locale) == "1,234" && counts.rows[1].countText(locale: german) == "1.234")
            #expect(counts.rows[1].spokenCount(locale: locale) == (complete ? "1,234" : "1,234 so far"))
            #expect(counts.rows[1].spokenCount(locale: german) == (complete ? "1.234" : "bisher 1.234"))
        }
    }

    static func connectionStatus(on date: Date, latest: [String: Date], coverage: ImportCoverage?) -> SyncStatus {
        let day = DayFormat.string(from: date, calendar: DirectionDetailFormat.utcCalendar)
        let today = TodayState(day: day, state: .scored, scoredAt: date, modelVersion: "2026.10.1")
        return SyncStatus(gate: nil, lastSyncAt: date, lastSyncDevice: nil, latest: latest, today: today, pendingDays: [],
                          expectedWithinSec: 30, resyncRequestedAt: nil, importCoverage: coverage)
    }

    @Test func flagOffTodayAndRecoveryGuideIgnoreDrivers() throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: false])
        let day = DayFormat.string(from: rig.clock.now())
        var score = DailyScore(day: day, readiness: 88, recovery: 82, strain: 10, sleepPerformance: 86, hrvMs: 68, rhr: 53,
                               respRate: 14, hrvBaselineMs: 52, rhrBaseline: 56)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let before = TodayTilesContent(rig.screens.today.content)
        let guide = ScoreGuideContent(score: rig.state.today?.score, locale: locale)
        try #require(before.recovery == 82 && guide.sections.contains { $0.id == .recovery && !$0.values.isEmpty })

        score.drivers = [.init(metric: "hrv", value: 68, unit: "ms", usual: .init(low: 52, high: 71, days: 27), position: .within)]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        #expect(TodayTilesContent(rig.screens.today.content) == before)
        #expect(ScoreGuideContent(score: rig.state.today?.score, locale: locale) == guide)
    }
}
#endif
