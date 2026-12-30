#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct HealthWeekTests {
    @Test func eightCalendarDaysFeedTwoDistinctWindows() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let hrv: [Double] = [57, 64, 59, 65, 58, 66, 61, 68]
        let pulse: [Double] = [56, 53, 55, 57, 54, 55, 55, 52]
        let minutes = [417, 453, 407, 472, 430, 409, 428, 452]
        let oxygen: [Double] = [98, 97, 96, 98, 97, 99, 97, 98]
        let rows = hrv.indices.map { index in
            let date = DayFormat.shift(live.day, days: index - 7, calendar: live.calendar)
            return DailyScore(day: DayFormat.string(from: date, calendar: live.calendar), sleepActualMin: minutes[index],
                              hrvMs: hrv[index], rhr: pulse[index], spo2: oxygen[index], computedAt: date,
                              sleepQuality: 91, coverage: ScoreCoverage(hrvMetric: .sdnn))
        }
        rig.state.history = Array(rows.dropLast())
        rig.state.today = DayDetail(score: rows[7], sleep: SleepDetail(totalMin: 401), workouts: [])
        let nights = rows.map { SleepNight(day: $0.day, totalMin: 500, stages: [], quality: nil) }
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: nights, avgTotalMin: nil, avgQuality: nil)))
        let data = try #require(live.health)
        #expect(data.hrv == 68 && data.hrvDelta == 11)
        #expect(data.restingHeartRate == 52 && data.heartRateDelta == -3)
        #expect(data.hrvComparisonCount == 7 && data.pulseComparisonCount == 7)
        #expect(data.sleepDuration == Duration.seconds(452 * 60))
        #expect(data.sleepScore == 91 && data.oxygenPercent == 98)
        let week = HealthWeek(data: data, metric: .sleep)
        #expect(week.values == [453, 407, 472, 430, 409, 428, 452])
        #expect(HealthWeek(data: data, metric: .spo2).values == [97, 96, 98, 97, 99, 97, 98])
        #expect(HealthWeek(data: data, metric: .hrv).values == [64, 59, 65, 58, 66, 61, 68])
        #expect(HealthWeek(data: data, metric: .rhr).values == [53, 55, 57, 54, 55, 55, 52])
        #expect(week.index(nil) == 6)
        #expect(week.explicitSelection(week.dates[6]) == nil)
        let selected = try #require(week.explicitSelection(week.dates[3]))
        #expect(HealthWeek(data: data, metric: .rhr).index(selected) == 3)
        #expect(DirectionFocusMetric.sleep.columnValue(430, locale: Locale(identifier: "de")) == "7:10")
    }

    @Test func aTrendWithoutItsDailyScoreCannotProveAFreshPulse() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        func key(_ offset: Int) -> String {
            DayFormat.string(from: DayFormat.shift(live.day, days: offset, calendar: live.calendar), calendar: live.calendar)
        }
        rig.state.history = [DailyScore(day: key(-3), rhr: 52), DailyScore(day: key(-2), rhr: 60)]
        let series = TrendSeries(metric: "rhr", range: "7d",
                                 points: [TrendPoint(day: key(-1), value: 60), TrendPoint(day: live.key, value: 60)],
                                 avg: nil, min: nil, max: nil, baseline: nil)
        rig.state.repository.seed(.trend(series, key: Repository.trendKey(.rhr, .week)))
        let partial = try #require(live.health)
        #expect(partial.restingHeartRate == nil && !partial.pulseCarried)
        #expect(partial.heartRateTrend == [nil, nil, nil, 52, 60, nil, nil])
        #expect(partial.pulseComparisonCount == 2 && partial.focus.pulseMean == 56)

        rig.state.today = DayDetail(score: DailyScore(day: live.key, rhr: 58), sleep: nil, workouts: [])
        let current = try #require(live.health)
        #expect(current.restingHeartRate == 58 && current.heartRateDelta == 2)
        #expect(current.pulseComparisonCount == 2)

        // Identical readings are valid once the missing day's score confirms the observation.
        rig.state.repository.seed(.scores([DailyScore(day: key(-1), rhr: 60)]))
        let complete = try #require(live.health)
        #expect(complete.pulseComparisonCount == 3)
        #expect(complete.heartRateTrend == [nil, nil, nil, 52, 60, 60, 58])
    }

    @Test func recoveryOnlyShowsPulseDriversMatchingTheDaysRoundedBPM() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        for (value, unit, expected) in [(77.0, "bpm", false), (53.0, "ms", false), (53.0, "bpm", true)] {
            var score = DailyScore(day: live.key, readiness: 70, recovery: 70, rhr: 52.5)
            score.drivers = [DayDriver(metric: "rhr", value: value, unit: unit, usual: nil, position: nil)]
            rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
            let recovery = try #require(live.pages(today: rig.screens.today)?.recovery)
            #expect(recovery.restingHeartRate == 53)
            #expect(recovery.drivers?.map(\.value) == (expected ? [53] : []))
        }
    }

    @Test func recoveryRejectsConflictingSleepAndStrainExplanations() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let yesterday = DayFormat.shift(live.day, days: -1, calendar: live.calendar)
        let key = DayFormat.string(from: yesterday, calendar: live.calendar)
        rig.state.history = [DailyScore(day: key, strain: 10.1)]
        var score = DailyScore(day: live.key, readiness: 70, recovery: 70, sleepPerformance: 89)
        score.drivers = [
            .init(metric: "sleep_performance", value: 95, unit: "percent", usual: nil, position: nil),
            .init(metric: "sleep_performance", value: 89, unit: "minutes", usual: nil, position: nil),
            .init(metric: "sleep_performance", value: 1e30, unit: "percent", usual: nil, position: nil),
            .init(metric: "strain_previous_day", value: 10.1, unit: "percent", usual: nil, position: nil),
            .init(metric: "strain_previous_day", value: 8, unit: "strain", usual: nil, position: nil),
        ]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let first = try #require(live.pages(today: rig.screens.today)?.recovery)
        #expect(first.drivers?.isEmpty == true)
        score.drivers = [
            .init(metric: "strain_previous_day", value: 10.1, unit: "strain", usual: nil, position: nil),
            .init(metric: "sleep_performance", value: 89, unit: "percent", usual: nil, position: nil),
        ]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let second = try #require(live.pages(today: rig.screens.today)?.recovery)
        #expect(second.drivers?.map(\.value) == [10.1, 89])
    }

    @Test func inconsistentRangesNeverPositionTheNeedleOrClaimStableBreathing() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        var score = DailyScore(day: live.key, readiness: 70, recovery: 70, sleepPerformance: 89, respRate: 14.2)
        score.drivers = [
            .init(metric: "sleep_performance", value: 89, unit: "percent", usual: .init(low: 70, high: 1e30, days: 15), position: .within),
            .init(metric: "strain_previous_day", value: 13.4, unit: "strain", usual: .init(low: 5, high: 16, days: 13), position: .within),
            .init(metric: "resp_rate", value: 14.2, unit: "per_min", usual: .init(low: 15, high: 16, days: 14), position: .within),
        ]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let first = try #require(live.pages(today: rig.screens.today)?.recovery)
        #expect(first.drivers?.map(\.value) == [89, 13.4])
        #expect(first.drivers?.allSatisfy { $0.range == nil } == true)
        #expect(!first.respiratoryStable && first.respiratoryRate == 14.2)
        score.drivers = [
            .init(metric: "sleep_performance", value: 89, unit: "percent", usual: .init(low: 89, high: 94, days: 14), position: .within),
            .init(metric: "resp_rate", value: 14.2, unit: "per_min", usual: .init(low: 13, high: 14.2, days: 30), position: .within),
        ]
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let second = try #require(live.pages(today: rig.screens.today)?.recovery)
        #expect(second.drivers?.first?.range?.bounds == 89...94)
        #expect(second.respiratoryStable)
    }

    @Test func breathingRequiresBothTheServedPositionAndItsSupportingRange() {
        let valid = DriverUsual(low: 13, high: 15, days: 16)
        func stable(_ range: DriverUsual?, _ position: DriverPosition?) -> Bool {
            DayDriver(metric: "resp_rate", value: 14.2, unit: "per_min", usual: range, position: position)
                .confirmsStableRespiration(14.2)
        }
        #expect(stable(valid, .within))
        #expect(!stable(nil, .within))
        #expect(!stable(valid, nil))
        #expect(!stable(valid, .above))
        #expect(!stable(.init(low: 13, high: 15, days: 31), .within))
        #expect(!stable(.init(low: 15, high: 13, days: 16), .within))
    }

    @Test func carriedPulseRetainsOnlyProvenanceAcrossCacheAndDoesNotCount() throws {
        // API.md, D339 DailyScore example (changed fields only), plus required day.
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let fixture = """
        {"day":"\(live.key)", "model_version": "2026.12.1", "rhr": 70, "rhr_baseline": 57, "sleep_actual_min": 351,
          "readiness": 74, "recovery": 74,
          "details": { "rhr_carried": true, "sleep_in_bed_only": true, "sleep_in_bed_union_min": 390 },
          "heart_zone_minutes": null, "hr_minutes_awake": null }
        """
        let row = try #require(WireCoding.decode(DailyScore.self, Data(fixture.utf8)))
        #expect(row.details?.rhrCarried == true)
        let encoded = try #require(WireCoding.encode(row))
        #expect(!String(decoding: encoded, as: UTF8.self).contains("sleep_in_bed"))
        let yesterday = DayFormat.shift(live.day, days: -1, calendar: live.calendar)
        let before = DayFormat.shift(live.day, days: -2, calendar: live.calendar)
        let priorKey = DayFormat.string(from: yesterday, calendar: live.calendar)
        let priorJSON = fixture.replacingOccurrences(of: live.key, with: priorKey)
        let previous = try #require(WireCoding.decode(DailyScore.self, Data(priorJSON.utf8)))
        rig.state.history = [DailyScore(day: DayFormat.string(from: before, calendar: live.calendar), rhr: 60), previous]
        rig.state.today = DayDetail(score: row, sleep: nil, workouts: [])
        let data = try #require(live.health)
        #expect(data.pulseCarried && data.restingHeartRate == 70)
        #expect(data.heartRateDelta == nil && data.pulseComparisonCount == 1)
        #expect(data.heartRateTrend == [nil, nil, nil, nil, 60, nil, nil])
        #expect(data.reading(for: .rhr, locale: Locale(identifier: "de")).change == "Vom Vortag")
        var profile = MockData.user
        profile.goalDetail = "health"
        profile.focusMetrics = ["rhr"]
        rig.state.user = profile
        let pages = try #require(live.pages(today: rig.screens.today))
        let focus = try #require(pages.today.focus)
        #expect(focus.pulseCarried && focus.delta == nil && focus.observationCount == 1)
        #expect(pages.recovery.pulseCarried && pages.recovery.restingHeartRate == 70)
        #expect(pages.recovery.restingDelta == nil)
        #expect(pages.recovery.scores.week.compactMap(\.pulse) == [60])
    }

    @Test(arguments: [false, true])
    func aRescoredNightNeverReusesOldStagesOrEfficiency(lateDetail: Bool) throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let now = rig.clock.now()
        let old = DailyScore(day: live.key, sleepActualMin: 360, computedAt: now.addingTimeInterval(-120))
        let stages = [StageShare(stage: .light, min: 360), StageShare(stage: .awake, min: 40)]
        let detail = DayDetail(score: old, sleep: SleepDetail(totalMin: 360, inBedMin: 400, efficiency: 90, stages: stages), workouts: [])
        let range = SleepNight(day: live.key, totalMin: 360, stages: stages, quality: 80, inBedMin: 400, efficiency: 90)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [range], avgTotalMin: nil, avgQuality: nil)))
        let current = DailyScore(day: live.key, sleepActualMin: 480, computedAt: now, scoringState: .scored)
        if lateDetail {
            rig.state.repository.seed(.scores([current]), .detail(detail, keepsScore: true))
        } else {
            rig.state.repository.seed(.detail(detail), .scores([current]))
        }
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(pages.today.night.duration == Duration.seconds(480 * 60))
        #expect(live.health?.sleepDuration == pages.today.night.duration)
        #expect(pages.today.night.awakeMinutes == nil)
        #expect(pages.sleep.stages.isEmpty)
        #expect(pages.sleep.inBedMinutes == nil)
        #expect(pages.sleep.efficiency == nil)

        let fresh = SleepDetail(totalMin: 480, inBedMin: 500, efficiency: 96, stages: [StageShare(stage: .light, min: 480)])
        rig.state.repository.seed(.detail(DayDetail(score: current, sleep: fresh, workouts: [])))
        let updated = try #require(live.pages(today: rig.screens.today))
        #expect(updated.sleep.efficiency == 96 && updated.sleep.stages.first?.minutes == 480)
        #expect(updated.sleep.night.awakeMinutes == nil)
    }

    @Test func aNewerDayWithoutANightCannotInheritOldSleepMinutes() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let now = rig.clock.now()
        let old = DailyScore(day: live.key, sleepActualMin: 410, computedAt: now.addingTimeInterval(-60))
        let current = DailyScore(day: live.key, computedAt: now, scoringState: .scored, recoveryMissing: .noNight)
        rig.state.repository.seed(.detail(DayDetail(score: old, sleep: SleepDetail(totalMin: 410), workouts: [])), .scores([current]))
        let pages = try #require(live.pages(today: rig.screens.today))
        #expect(pages.today.night.duration == nil)
        #expect(live.health?.sleepDuration == nil)
        #expect(rig.screens.today.content.sleepMinutes == nil)
    }

    @Test func aCachedWeekYieldsToANewNoNightUntilTrackerDataArrives() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let old = SleepNight(day: live.key, totalMin: 430, stages: [], quality: 82)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [old], avgTotalMin: nil, avgQuality: nil)))
        rig.clock.advance(by: .seconds(2))
        let missing = DailyScore(day: live.key, computedAt: rig.clock.now(), scoringState: .scored, recoveryMissing: .noNight)
        rig.state.repository.seed(.scores([missing]))
        let initial = try #require(live.pages(today: rig.screens.today))
        #expect(initial.today.night.duration == nil && live.health?.sleepDuration == nil)
        let wake = try #require(live.calendar.date(bySettingHour: 7, minute: 0, second: 0, of: live.day))
        let bed = wake.addingTimeInterval(-390 * 60)
        try #require(rig.env.activities.saveSleep(day: live.key, bed: bed, wake: wake, localOnly: true) != nil)
        #expect(live.standInNight(hasTracker: true) == DateInterval(start: bed, end: wake))
        #expect(live.health?.sleepDuration == Duration.seconds(390 * 60))
        rig.clock.advance(by: .seconds(2))
        let new = SleepNight(day: live.key, totalMin: 411, stages: [], quality: nil)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [new], avgTotalMin: nil, avgQuality: nil)))
        #expect(live.standInNight(hasTracker: true) == nil)
        let updated = try #require(live.pages(today: rig.screens.today))
        #expect(updated.today.night.duration == Duration.seconds(411 * 60))
        #expect(live.health?.sleepDuration == updated.today.night.duration)
        #expect(updated.today.night.score == nil)
    }

    @Test func theSameNumberOfMinutesDoesNotProveTheWeeklyBreakdownIsCurrent() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let stages = [StageShare(stage: .light, min: 400)]
        let old = SleepNight(day: live.key, totalMin: 400, stages: stages, quality: 80, efficiency: 93)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [old], avgTotalMin: nil, avgQuality: nil)))
        rig.clock.advance(by: .seconds(60))
        let recalculated = DailyScore(day: live.key, sleepActualMin: 400, computedAt: rig.clock.now())
        rig.state.repository.seed(.scores([recalculated]))
        let pending = try #require(live.pages(today: rig.screens.today))
        #expect(pending.sleep.night.duration == Duration.seconds(400 * 60))
        #expect(pending.sleep.efficiency == nil && pending.sleep.stages.isEmpty)
        let measured = SleepNight(day: live.key, totalMin: 400, stages: stages, quality: 82, efficiency: 97)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [measured], avgTotalMin: nil, avgQuality: nil)))
        let updated = try #require(live.pages(today: rig.screens.today))
        #expect(updated.sleep.efficiency == 97 && updated.sleep.stages.first?.minutes == 400)
    }

    @Test func aLateResponseCannotDisplaceTheMatchingDetailEvenWithTheSameDuration() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let now = rig.clock.now()
        let current = DailyScore(day: live.key, sleepActualMin: 400, computedAt: now)
        let old = DailyScore(day: live.key, sleepActualMin: 400, computedAt: now.addingTimeInterval(-30))
        let good = DayDetail(score: current, sleep: SleepDetail(totalMin: 400, efficiency: 96), workouts: [])
        let late = DayDetail(score: old, sleep: SleepDetail(totalMin: 400, efficiency: 75), workouts: [])
        rig.state.repository.seed(.detail(good), .detail(late, keepsScore: true))
        #expect(rig.state.repository.day(live.key)?.sleep?.efficiency == 96)
        #expect(live.pages(today: rig.screens.today)?.sleep.efficiency == 96)
    }

    @Test func laterScoreCannotInheritEarlierDrivers() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let now = rig.clock.now()
        var old = DailyScore(day: live.key, readiness: 70, recovery: 70, rhr: 60, respRate: 14, computedAt: now.addingTimeInterval(-60))
        old.drivers = [.init(metric: "resp_rate", value: 14, unit: "per_min", usual: .init(low: 13, high: 15, days: 16), position: .within)]
        rig.state.today = DayDetail(score: old, sleep: nil, workouts: [])
        let first = try #require(live.pages(today: rig.screens.today))
        #expect(first.recovery.respiratoryStable)
        let latest = DailyScore(day: live.key, readiness: 72, recovery: 72, rhr: 0, respRate: 16, computedAt: now)
        rig.state.repository.seed(.scores([latest]))
        let changed = try #require(live.pages(today: rig.screens.today))
        #expect(changed.recovery.respiratoryRate == 16 && !changed.recovery.respiratoryStable)
        #expect(changed.recovery.restingHeartRate == nil)
        #expect(changed.recovery.drivers == nil)
    }

    @Test func ambiguousCoverageAndOtherMethodsAreNotAPersonalBaseline() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let methods: [ScoreCoverage?] = [nil, ScoreCoverage(hrvMetric: nil), ScoreCoverage(hrvMetric: .rmssd)]
        rig.state.history = methods.enumerated().map { index, method in
            let date = DayFormat.shift(live.day, days: index - 3, calendar: live.calendar)
            return DailyScore(day: DayFormat.string(from: date, calendar: live.calendar), hrvMs: 40 + Double(index),
                              computedAt: date, coverage: method)
        }
        rig.state.today = DayDetail(score: DailyScore(day: live.key, hrvMs: 44), sleep: nil, workouts: [])
        let data = try #require(live.health)
        #expect(data.hrvMetric == "SDNN" && data.hrvComparisonCount == 1 && data.hrvDelta == 10)
        #expect(data.hrvTrend == [nil, nil, nil, 40, nil, nil, 44])
        let week = HealthWeek(data: data, metric: .hrv)
        #expect(week.segments.map(\.count) == [1, 1])
        #expect(week.index(week.dates[4]) == 4 && week.heights[4] == nil)
    }

    @Test func manualNightOnlyFillsAConfirmedGapAndNeverInventsAScore() throws {
        let rig = DirectionProfileTestRig()
        let live = DirectionLiveMeasurementTests.reads(rig.state)
        let wake = try #require(live.calendar.date(bySettingHour: 7, minute: 0, second: 0, of: live.day))
        let bed = try #require(live.calendar.date(byAdding: .minute, value: -410, to: wake))
        try #require(rig.env.activities.saveSleep(day: live.key, bed: bed, wake: wake, localOnly: true) != nil)
        let score = DailyScore(day: live.key, hrvMs: 52, spo2: 98, recoveryMissing: .noNight)
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let health = try #require(live.health)
        #expect(health.sleepDuration == Duration.seconds(410 * 60) && health.sleepScore == nil)
        #expect(HealthWeek(data: health, metric: .sleep).values == [nil, nil, nil, nil, nil, nil, 410])
        #expect(health.hrvDelta == nil && health.hrvComparisonCount == 0)
        #expect(HealthWeek(data: health, metric: .spo2).segments.map(\.count) == [1])
        let actual = SleepNight(day: live.key, totalMin: 429, stages: [], quality: nil)
        rig.state.repository.seed(.sleepRange(SleepRange(range: "week", days: [actual], avgTotalMin: nil, avgQuality: nil)))
        let measured = try #require(live.health)
        #expect(measured.sleepDuration == Duration.seconds(429 * 60))
        #expect(HealthWeek(data: measured, metric: .sleep).values.last == 429)
    }

    @Test func civilDatesSurviveSpringForwardAndOnlyTheAnchorFollowsMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        func week(_ end: Int, _ values: [Double?]) -> HealthWeek {
            let dates = ((end - 6)...end).compactMap { calendar.date(from: DateComponents(year: 2026, month: 3, day: $0)) }
            let data = DirectionHealthData(hrv: nil, hrvDelta: nil, restingHeartRate: nil, heartRateDelta: nil, comparisonDays: 7,
                                           sleepScore: nil, sleepDuration: nil, oxygenPercent: nil, hrvTrend: values, heartRateTrend: [],
                                           sleepBars: [], oxygenBars: [], trendDays: DirectionTrendDays(dates: dates, calendar: calendar))
            return HealthWeek(data: data, metric: .hrv)
        }
        let old = week(30, Array(repeating: 40, count: 7))
        let new = week(31, Array(repeating: nil, count: 7))
        try #require(old.dates.count == 7 && new.dates.count == 7)
        #expect(old.dates[6].timeIntervalSince(old.dates[5]) == 23 * 60 * 60)
        #expect(old.heights == Array(repeating: 1, count: 7))
        #expect(old.segments.first?.allSatisfy { $0.y == 0.5 } == true)
        #expect(new.segments.isEmpty && new.heights.allSatisfy { $0 == nil })
        #expect(new.index(old.explicitSelection(old.dates[3])) == 2)
        #expect(new.index(old.explicitSelection(old.dates[6])) == 6)
        #expect(new.explicitSelection(old.dates[0]) == nil)
    }
}
#endif
