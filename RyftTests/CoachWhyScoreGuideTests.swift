import Foundation
import Testing
@testable import Ryft

@Suite("The coach Why sheet's score guide")
@MainActor
struct CoachWhyScoreGuideTests {
    private let clock = TestClock()
    private let api = MockPlatformAPI()
    private let state: AppState
    private let today: TodayViewModel
    private let recovery: RecoveryCheckinStore

    init() {
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.recoveryCheckin: true], online: false)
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
        let datedLink = todayLink(briefDay: yesterday)
        #expect(datedLink.content == ScoreGuideContent(score: nil))
        #expect(datedLink.content.sections.allSatisfy { $0.values.isEmpty })
        #expect(todayLink(briefDay: todayKey).content == day.scoreGuide)
        #expect(link(briefDay: todayKey) { .unavailable }.content == ScoreGuideContent(score: nil))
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

    enum SleepRefresh: CaseIterable, Sendable {
        case duration, need, performance, missingNight
    }

    @Test(arguments: SleepRefresh.allCases)
    func sleepKeepsItsDetailAndWithholdsMismatchedGuideValues(_ change: SleepRefresh) async throws {
        var detail = MockData.Window(endingOn: now).today
        detail.score.computedAt = now.addingTimeInterval(-3600)
        detail.score.scoringState = .scored
        detail.score.sleepPerformance = 73
        detail.score.sleepNeedMin = 498
        detail.score.sleepActualMin = 468
        let night = try #require(detail.sleep)
        detail.sleep = change == .missingNight ? nil : night
        state.today = detail
        let sleep = SleepViewModel(state: state)
        sleep.mode = .day
        let guide = link(briefDay: todayKey) { sleep.coachScoreGuideDisplay }
        let before = sleep.board
        if change != .missingNight {
            #expect(guide.content == today.content(recovery: recovery).scoreGuide.keepingValues(in: [.sleep]))
        }

        var newer = detail.score
        newer.computedAt = now
        switch change {
        case .duration: newer.sleepActualMin = 489
        case .need: newer.sleepNeedMin = 511
        case .performance: newer.sleepPerformance = 94
        case .missingNight: break
        }
        try #require(night.totalMin == detail.score.sleepActualMin)
        await state.repository.store(scores: [newer]).committed()
        let source = today.content(recovery: recovery)
        try #require(source.presentation.tiles.source?.computedAt == now)
        try #require(source.scoreGuide.sections.first { $0.id == .sleep }?.values.count == 3)
        #expect(sleep.board == before)
        #expect(sleep.score?.computedAt == detail.score.computedAt)
        #expect(sleep.board.look == (change == .missingNight ? .noSleep : .night))
        #expect(guide.content == ScoreGuideContent(score: nil))
    }

    @Test func guideWithholdsYesterdaysValuesFromFitnessAndSleepOnToday() async throws {
        let window = MockData.Window(endingOn: now)
        var detail = window.today
        var prior = window.detail(for: DayFormat.shift(now, days: -1)).score
        let yesterday = prior.day
        prior.strain = detail.score.strain
        prior.sleepActualMin = detail.sleep?.totalMin
        prior.sleepNeedMin = detail.sleep?.need?.total
        prior.sleepPerformance = nil
        detail.score.readiness = nil
        detail.score.scoringState = .waitingForSleep
        state.today = detail
        await state.repository.store(scores: [prior]).committed()

        let day = today.content(recovery: recovery)
        try #require(day.presentation.tiles.isEarlierDay)
        try #require(day.presentation.tiles.source?.day == yesterday)
        let fitness = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        let sleep = SleepViewModel(state: state)
        sleep.mode = .day
        let fitnessDisplay = fitness.coachScoreGuideDisplay
        let sleepDisplay = sleep.coachScoreGuideDisplay
        try #require(fitnessDisplay.day == todayKey && sleepDisplay.day == todayKey)
        try #require(fitnessDisplay.matchingSections(in: day.coachScoreGuideDisplay) == [.strain])
        try #require(sleepDisplay.matchingSections(in: day.coachScoreGuideDisplay) == [.sleep])

        #expect(link(briefDay: yesterday) { fitness.coachScoreGuideDisplay }.content == ScoreGuideContent(score: nil))
        #expect(link(briefDay: yesterday) { sleep.coachScoreGuideDisplay }.content == ScoreGuideContent(score: nil))
        #expect(todayLink(briefDay: yesterday).content == day.scoreGuide)
    }

    /// #200: the pickers' day is `selectedDay`; the guide compares against the day the tab shows, so a step back to
    /// yesterday withholds Today's values from Fitness and Sleep.
    @Test func guideFollowsThePickersSelectedDay() {
        let window = MockData.Window(endingOn: now)
        state.today = window.today
        // Sleep's Previous reaches the oldest cached night: give it the three before today.
        state.history = (1...3).map { window.detail(for: DayFormat.shift(now, days: -$0)).score } + [window.today.score]
        let fitness = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        let sleep = SleepViewModel(state: state)
        sleep.mode = .day
        let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
        fitness.step(to: DayFormat.shift(now, days: -1))
        sleep.step(by: -1)
        #expect(fitness.selectedDay == yesterday && sleep.selectedDay == yesterday)
        #expect(fitness.coachScoreGuideDisplay.day == yesterday)
        #expect(sleep.coachScoreGuideDisplay.day == yesterday)
        #expect(link(briefDay: todayKey) { fitness.coachScoreGuideDisplay }.content == ScoreGuideContent(score: nil))
        #expect(link(briefDay: todayKey) { sleep.coachScoreGuideDisplay }.content == ScoreGuideContent(score: nil))
    }

    @Test func whyGuideWithholdsRecoveryDuringBaselineCalibration() throws {
        var score = DailyScore(day: todayKey, readiness: 74, state: .calibrating, recovery: 73, baselineDays: 3,
                               calibrating: true, computedAt: now, scoringState: .scored)
        score.sleepEstimated = true
        score.hrvMs = 62
        state.today = DayDetail(score: score, sleep: nil, workouts: [])

        let day = today.content(recovery: recovery)
        try #require(day.presentation.gauge == .baselines(nights: 3))
        try #require(day.readiness == nil && day.recovery == nil)
        // Today's own guide: the old one showed Readiness 74 and its estimated-night note beside the baseline counter.
        // No Recovery number either; the night's inputs (HRV) stay there, as on main.
        let own = day.scoreGuide
        let ownReadiness = try #require(own.sections.first { $0.id == .readiness })
        let ownRecovery = try #require(own.sections.first { $0.id == .recovery })
        #expect(ownReadiness.values.isEmpty && ownReadiness.notes.isEmpty)
        #expect(!ownRecovery.values.contains { $0.title == ScoreGuideContent.Words(locale: .current)("Today") })
        #expect(ownRecovery.values.contains { $0.text.hasPrefix("62") })

        // The Why guide from Today: neither section shows a value or a note about this day's values.
        let why = todayLink(briefDay: todayKey).content
        for id in [ScoreGuideSection.readiness, .recovery] {
            let section = try #require(why.sections.first { $0.id == id })
            #expect(section.values.isEmpty && section.notes.isEmpty)
        }
    }

    @Test func fitnessKeepsItsDetailStrainAndSplitAfterAHistoryRefresh() async throws {
        var detail = MockData.Window(endingOn: now).today
        detail.score.computedAt = now.addingTimeInterval(-3600)
        detail.score.strain = 8.2
        detail.strain = DayStrain(trimp: 60, hrMin: 60, zoneMin: [60, 0, 0, 0, 0], muscularTrimp: 40)
        state.today = detail
        let fitness = StrainViewModel(state: state, store: TrainStore(inMemory: true))
        let guide = link(briefDay: todayKey) { fitness.coachScoreGuideDisplay }
        #expect(guide.content == today.content(recovery: recovery).scoreGuide.keepingValues(in: [.strain]))

        var newer = detail.score
        newer.computedAt = now
        newer.strain = 12.6
        await state.repository.store(scores: [newer]).committed()
        try #require(today.content(recovery: recovery).strain == 12.6)

        let hero = fitness.board.hero
        #expect(hero.strain == 8.2)
        #expect(hero.split == String(localized: "Cardio \(Fmt.strain(4.9)) · Strength \(Fmt.strain(3.3))"))
        #expect(guide.content == ScoreGuideContent(score: nil))
    }

    @Test func whyGuideShowsTheMorningCheckInEstimate() async throws {
        let status = try Fixture.decode(RecoveryStatus.self, "recovery_status_checkin")
        let wakeDay = try #require(DayFormat.date(from: status.date))
        clock.set(wakeDay.addingTimeInterval(12 * 3600))
        let score = DailyScore(day: todayKey, strain: 3, computedAt: now, scoringState: .scored)
        state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let answer = try #require(status.checkin)
        let draft = RecoveryCheckinPut(bedtime: answer.bedtime, wakeTime: answer.wakeTime, tzOffsetSec: answer.tzOffsetSec,
                                       perceivedSleepQuality: answer.perceivedSleepQuality,
                                       perceivedFreshness: answer.perceivedFreshness, soreness: answer.soreness)
        let pending = [RecoveryCheckinStore.Pending(date: todayKey, body: draft)]
        state.env.accountDocuments?.saveDocument(pending, key: RecoveryCheckinStore.pendingKey, at: now)
        api.recoveryStatusOverride = status
        api.faults["recoveryCheckin"] = .init(.unavailable)
        state.env.connectivityMonitor.update(true)
        await recovery.load()
        try #require(recovery.status?.recoveryScore == 31 && recovery.pending == pending)
        try #require(api.count("recoveryStatus") == 1 && api.count("recoveryCheckin") == 1)
        let calls = api.calls

        for _ in 0..<2 {
            let link = todayLink(briefDay: todayKey)
            link.restoreCachedStatus()
            #expect(link.content.sections.first { $0.id == .recovery }?.values.first?.text == percent(31))
        }
        #expect(api.calls == calls)

        let cold = RecoveryCheckinStore(state: state, apiStatus: APIStatus())
        let guideLink = CoachScoreGuideLink(today: today, recovery: cold, briefDay: todayKey) {
            today.content(recovery: cold).coachScoreGuideDisplay
        }
        try #require(cold.status == nil)
        #expect(guideLink.content.sections.first { $0.id == .recovery }?.values.isEmpty == true)
        guideLink.restoreCachedStatus()
        #expect(api.calls == calls && cold.pending.isEmpty)

        let day = today.content(recovery: cold)
        try #require(day.recovery == 31)
        let guide = guideLink.content
        #expect(guide == day.scoreGuide)
        let value = try #require(guide.sections.first { $0.id == .recovery }?.values.first)
        #expect(value.text == percent(31))
        #expect(value.detail == RecoveryRing.source(.low))
    }

    private func whyGuide(matching day: TodayContent) -> ScoreGuideContent {
        let guide = todayLink(briefDay: todayKey).content
        #expect(guide == day.scoreGuide)
        return guide
    }

    private func todayLink(briefDay: String) -> CoachScoreGuideLink {
        link(briefDay: briefDay) { today.content(recovery: recovery).coachScoreGuideDisplay }
    }

    private func link(briefDay: String, guide: @escaping @MainActor () -> CoachScoreGuideDisplay) -> CoachScoreGuideLink {
        CoachScoreGuideLink(today: today, recovery: recovery, briefDay: briefDay, guide: guide)
    }

    private func percent(_ value: Int) -> String {
        ScoreGuideContent.Words(locale: .current).percent(value)
    }
}
