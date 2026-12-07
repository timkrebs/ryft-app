import Foundation
import Testing
@testable import Ryft

@Suite("The coach Why sheet's score guide")
@MainActor
struct CoachWhyScoreGuideTests {
    private let clock = TestClock()
    private let state: AppState
    private let today: TodayViewModel
    private let recovery: RecoveryCheckinStore

    init() {
        let env = AppEnvironment.test(clock: clock, flags: [.recoveryCheckin: true], online: false)
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
        let apiStatus = APIStatus()
        self.state = state
        today = TodayViewModel(state: state, sync: sync, coordinator: coordinator, apiStatus: apiStatus)
        recovery = RecoveryCheckinStore(state: state, apiStatus: apiStatus)
    }

    private var now: Date { clock.now() }
    private var todayKey: String { DayFormat.string(from: now) }

    @Test func whyGuideWithholdsValuesForABriefFromAnotherDay() throws {
        state.today = MockData.Window(endingOn: now).today
        let day = today.content(recovery: recovery)
        try #require(day.presentation.tiles.source?.day == todayKey)
        try #require(day.scoreGuide.sections.allSatisfy { !$0.values.isEmpty })

        let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
        let datedLink = CoachScoreGuideLink(today: today, recovery: recovery, briefDay: yesterday)
        #expect(datedLink.content == ScoreGuideContent(score: nil))
        #expect(datedLink.content.sections.allSatisfy { $0.values.isEmpty })
        let sameDayLink = CoachScoreGuideLink(today: today, recovery: recovery, briefDay: todayKey)
        #expect(sameDayLink.content == day.scoreGuide)
    }

    @Test func whyGuideUsesTheNewerHistoryScore() async throws {
        var detail = MockData.Window(endingOn: now).today
        detail.score.computedAt = now.addingTimeInterval(-3600)
        state.today = detail
        var newer = detail.score
        newer.computedAt = now
        newer.readiness = 91
        newer.recovery = 88
        await state.repository.store(scores: [newer]).committed()
        try #require(state.today?.score.recovery == 82)

        let day = today.content(recovery: recovery)
        try #require(day.recovery == 88)
        let guide = whyGuide(matching: day)
        // The old link would show the cached detail's 84 Readiness and 82% Recovery.
        #expect(guide.sections.first { $0.id == .readiness }?.values.first?.text == 91.formatted())
        #expect(guide.sections.first { $0.id == .recovery }?.values.first?.text == percent(88))
    }

    @Test func fitnessAndSleepMatchTheGuideAfterAHistoryRefresh() async throws {
        var detail = MockData.Window(endingOn: now).today
        detail.score.computedAt = now.addingTimeInterval(-3600)
        detail.score.strain = 8.2
        detail.score.sleepPerformance = 73
        state.today = detail
        let fitness = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        let sleep = SleepViewModel(state: state)
        let strain = 12.6
        let performance = 94
        var newer = detail.score
        newer.computedAt = now
        newer.strain = strain
        newer.sleepPerformance = performance
        await state.repository.store(scores: [newer]).committed()
        try #require(state.today?.score.strain == 8.2)
        try #require(state.today?.score.sleepPerformance == 73)

        let guide = whyGuide(matching: today.content(recovery: recovery))
        #expect(fitness.board.hero.strain == strain)
        #expect(sleep.board.caption == String(localized: "Asleep · \(performance)\u{00A0}% of your need"))
        #expect(guide.sections.first { $0.id == .strain }?.values.first?.text == "\(Fmt.strain(strain)) \(TodayStrainBand(strain).caption)")
        #expect(guide.sections.first { $0.id == .sleep }?.values.last?.text == percent(performance))
    }

    @Test func whyGuideWithholdsRecoveryDuringBaselineCalibration() throws {
        let score = DailyScore(day: todayKey, readiness: 74, state: .calibrating, recovery: 73, baselineDays: 3,
                               calibrating: true, computedAt: now, scoringState: .scored)
        state.today = DayDetail(score: score, sleep: nil, workouts: [])

        let day = today.content(recovery: recovery)
        try #require(day.presentation.gauge == .baselines(nights: 3))
        try #require(day.recovery == nil)
        let guide = whyGuide(matching: day)
        let section = try #require(guide.sections.first { $0.id == .recovery })
        // The old link would show the raw 73% Recovery while Today shows the baseline counter.
        #expect(section.values.isEmpty)
    }

    @Test func whyGuideShowsTheMorningCheckInEstimate() async throws {
        let status = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        let wakeDay = try #require(DayFormat.date(from: status.date))
        clock.set(wakeDay.addingTimeInterval(12 * 3600))
        let score = DailyScore(day: todayKey, strain: 3, computedAt: now, scoringState: .scored)
        state.today = DayDetail(score: score, sleep: nil, workouts: [])
        state.env.persistence.saveDocument(status, key: RecoveryCheckinStore.statusKey, at: now)
        let link = CoachScoreGuideLink(today: today, recovery: recovery, briefDay: todayKey)
        try #require(recovery.status == nil)
        #expect(link.content.sections.first { $0.id == .recovery }?.values.isEmpty == true)

        await link.loadRecovery()

        let day = today.content(recovery: recovery)
        try #require(day.recovery == 31)
        let guide = link.content
        #expect(guide == day.scoreGuide)
        let value = try #require(guide.sections.first { $0.id == .recovery }?.values.first)
        #expect(value.text == percent(31))
        #expect(value.detail == RecoveryRing.source(.low))
    }

    private func whyGuide(matching day: TodayContent) -> ScoreGuideContent {
        let guide = CoachScoreGuideLink(today: today, recovery: recovery, briefDay: todayKey).content
        #expect(guide == day.scoreGuide)
        return guide
    }

    private func percent(_ value: Int) -> String {
        ScoreGuideContent.Words(locale: .current).percent(value)
    }
}
