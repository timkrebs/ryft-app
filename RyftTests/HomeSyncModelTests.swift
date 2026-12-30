import Foundation
import Testing
@testable import Ryft

@Suite("Home sync")
@MainActor
struct HomeSyncModelTests {
    private func graph(clock: TestClock, steps: FakeSteps, hasSleepAndVitals: Bool = false,
                       coordinator suppliedCoordinator: SyncCoordinator? = nil) -> (HomeSyncModel, AppState, AnalyticsRig) {
        let analytics = AnalyticsRig()
        analytics.optIn()
        let env = AppEnvironment.test(clock: clock)
        if hasSleepAndVitals, let account = env.auth.accountID {
            var state = SyncEngineState()
            state.streams["sleep", default: .init()].records = 1
            state.streams[HealthStream.quantity(.heartRate).anchorID, default: .init()].records = 1
            state.save(account: account, defaults: env.defaults)
        }
        env.analytics = analytics.analytics
        let app = AppState(env: env)
        let coordinator = suppliedCoordinator ?? SyncCoordinator(steps: steps, clock: clock)
        return (HomeSyncModel(state: app, sync: SyncService.ungated(env: env), coordinator: coordinator), app, analytics)
    }

    /// Steps the test clock 5 s at a time (each wait sleeps anew after the last one fired) until `done`, for at most
    /// 10 minutes of clock time.
    private func drain(_ clock: TestClock, until done: () async -> Bool) async {
        for _ in 0..<120 {
            if await done() { return }
            clock.advance(by: .seconds(5))
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    /// `eventually` for a condition that awaits (an actor's state), on the real clock: at most 30 s.
    private func eventuallyAsync(_ condition: () async -> Bool) async -> Bool {
        for _ in 0..<3000 {
            if await condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return false
    }

    /// Device test of #151: a tap with nothing new never POSTed, so the button skipped `.syncing`. A tap shows it for the
    /// whole run (the HealthKit read included) and for at least `minimumSyncingTime`, however fast the run is.
    @Test func aTapShowsSyncingUntilTheRunEndsAndForAtLeastTheMinimum() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        steps.uploadDuration = .seconds(2)
        let (model, app, _) = graph(clock: clock, steps: steps)
        app.env.settings.lastSync = clock.now().addingTimeInterval(-60)
        #expect(model.state != .syncing)

        let tap = Task { await model.sync(trigger: .homescreenTopRight) }
        try #require(await eventually { steps.isUploading })
        #expect(model.state == .syncing, "while Apple Health is read, before any POST")
        clock.advance(by: .seconds(1))
        #expect(model.state == .syncing, "past the minimum, the run still goes on")
        clock.advance(by: .seconds(1))
        _ = await tap.value
        #expect(!model.runInFlight)
        #expect(model.state != .syncing, "the run ended after the minimum: syncing ends with it")

        // A run faster than the minimum still shows syncing until it has passed.
        steps.uploadDuration = .zero
        let quick = Task { await model.sync(trigger: .homescreenTopRight) }
        _ = await quick.value
        #expect(!model.runInFlight)
        #expect(model.state == .syncing, "the run is over, the 0.8 s are not")
        clock.advance(by: .milliseconds(800))
        #expect(model.state != .syncing)
    }

    @Test func quietForegroundUsesStatusOnlyUntilFiveMinutesHavePassed() async {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        let (model, app, analytics) = graph(clock: clock, steps: steps, hasSleepAndVitals: true)
        app.env.settings.lastSync = clock.now().addingTimeInterval(-299)

        await model.enterForeground()
        #expect(steps.count("upload") == 0)
        #expect(steps.count("poll") == 1)
        #expect(analytics.sink.captures.isEmpty)

        clock.advance(by: .seconds(2))
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
        #expect(analytics.sink.captures.map { $0.properties["trigger_source"] } == ["auto_foreground", "auto_foreground"])
    }

    @Test func backgroundedForegroundCheckDoesNotStartASyncAndNextActivationCanRetry() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        steps.askDuration = .seconds(2)
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        let (model, app, analytics) = graph(clock: clock, steps: steps, hasSleepAndVitals: true, coordinator: coordinator)
        app.env.settings.lastSync = clock.now().addingTimeInterval(-60)
        app.syncStatus = try Fixture.decode(SyncStatus.self, "me_sync_pending")

        // A recent upload gets one status read; pending scores would start a home run after that read.
        let check = Task { await model.enterForeground() }
        try #require(await eventually { steps.count("poll") == 1 && clock.pendingSleeps > 0 })
        model.sceneEnteredBackground()
        await coordinator.windDown()
        clock.advance(by: .seconds(2))
        await check.value

        #expect(steps.count("upload") == 0)
        #expect(analytics.sink.captures.isEmpty)
        #expect(!model.runInFlight)

        // A held gate released while backgrounded must not start a new automatic home run either.
        await model.resumeHeldSync()
        #expect(steps.count("upload") == 0)
        #expect(analytics.sink.captures.isEmpty)

        // A fresh activation may run normally, without waiting behind or joining the abandoned check.
        model.sceneBecameActive()
        app.env.settings.lastSync = clock.now().addingTimeInterval(-301)
        app.syncStatus = nil
        steps.askDuration = .zero
        steps.scored = [true]
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
        #expect(analytics.sink.captures.last?.properties["status"] == "success")
    }

    @Test func backgroundAdmissionRejectsAnAutomaticRunButLeavesManualSyncAvailable() async {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        let coordinator = SyncCoordinator(steps: steps, clock: clock, inBackground: true)
        let (model, _, analytics) = graph(clock: clock, steps: steps, coordinator: coordinator)
        #expect(await model.sync(trigger: .autoForeground) == .skipped)
        #expect(steps.count("upload") == 0)
        #expect(analytics.sink.captures.isEmpty)
        #expect(!model.runInFlight)

        // A foreground activation and manual request still use the existing shared pipeline.
        model.sceneBecameActive()
        await coordinator.enterForeground()
        #expect(await model.sync(trigger: .profileButton) == .success)
        #expect(steps.count("upload") == 1)
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
    }

    @Test func secondTapJoinsAndRecordsOnlyTheOriginalTrigger() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        steps.uploadDuration = .seconds(2)
        let (model, app, analytics) = graph(clock: clock, steps: steps)
        app.syncStatus = try Fixture.decode(SyncStatus.self, "me_sync_unknown")
        #expect(model.sources.map(\.source) == ["healthkit", "garmin"])

        let first = Task { await model.sync(trigger: .homescreenTopRight) }
        try #require(await eventually { steps.isUploading })
        var secondAsked = false
        let second = Task {
            secondAsked = true
            return await model.sync(trigger: .profileButton)
        }
        try #require(await eventually { secondAsked })
        clock.advance(by: .seconds(2))
        try #require(await eventually { analytics.sink.captures.count == 2 })
        #expect(await first.value == .success)
        #expect(await second.value == .success)
        #expect(steps.count("upload") == 1)
        #expect(analytics.sink.captures[0] == .init(name: "sync_triggered", properties: [
            "trigger_source": "homescreen_top_right", "previous_state": "error",
        ]))
        let completed = analytics.sink.captures[1]
        #expect(completed.name == "sync_completed")
        #expect(completed.properties["connected_providers_count"] == "2+")
        #expect(completed.properties["trigger_source"] == "homescreen_top_right")
        #expect(completed.properties["status"] == "success")
        #expect(analytics.refusals.isEmpty)
    }

    @Test(arguments: [3, 20])
    func pollsAtTheFixedIntervalAndStopsAtThreeMinutes(expected: Int) async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.scored = []
        steps.expectedScoringSeconds = expected
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        let run = Task { await coordinator.runHomeSync(.userInitiated, afterUpload: {}) }
        try #require(await eventually { clock.pendingSleeps == 1 })

        let interval = max(expected, 10)
        clock.advance(by: .seconds(interval - 1))
        #expect(steps.statusRequestTimes.isEmpty)
        clock.advance(by: .seconds(1))
        let polls = Array(stride(from: interval, to: 180, by: interval))
        for (index, second) in polls.enumerated() {
            if index > 0 { clock.advance(by: .seconds(interval)) }
            try #require(await eventually { steps.statusRequestTimes.count == index + 1 && clock.pendingSleeps == 1 })
            #expect(steps.statusRequestTimes.last == .seconds(second))
        }
        clock.advance(by: .seconds(180 - (polls.last ?? 0)))
        try #require(await eventually { steps.phases.last == .done })
        #expect(await run.value.scoringTimedOut)
        #expect(steps.count("home-reload") == 0)
        #expect(steps.statusRequestTimes == polls.map { .seconds($0) })

        steps.scored = [true]
        await coordinator.refreshHomeStatus()
        #expect(steps.statusRequestTimes.last == .seconds(180))
        #expect(steps.count("home-reload") == 1)
    }

    /// Code review (PR 151, blocking 1): the push used to wait for the button's run and cancel it at its 25 s budget.
    @Test func aPushDuringTheButtonsWaitReturnsAtOnceAndMakesItAskNow() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.scored = []
        steps.expectedScoringSeconds = 30
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        let run = Task { await coordinator.runHomeSync(.userInitiated, afterUpload: {}) }
        try #require(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: .seconds(12))

        let push = await coordinator.run(.silentPush(days: ["2026-10-19"], binding: FakeSteps.binding))
        #expect(push.error == nil && !push.cancelled, "the push is done without waiting for the button's run")
        try #require(await eventually { steps.statusRequestTimes == [.seconds(12)] })
        #expect(await coordinator.isRunning, "the button's run goes on")

        await drain(clock) { await !coordinator.isRunning }
        let outcome = await run.value
        #expect(!outcome.cancelled && outcome.error == nil)
        #expect(outcome.scoringTimedOut)
    }

    /// Code review (PR 151, should-fix 3): a tap during a run that sends nothing reads Apple Health after it.
    @Test func aTapDuringAnActivitysRunQueuesAnUploadInsteadOfJoiningIt() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        let days = Task { await coordinator.run(.daysChanged(days: ["2026-10-19"])) }
        try #require(await eventuallyAsync { await coordinator.isRunning })
        let tap = Task { await coordinator.runHomeSync(.userInitiated, afterUpload: {}) }
        try #require(await eventuallyAsync { await coordinator.hasQueuedRun })
        await drain(clock) { await !coordinator.hasWork }
        _ = await days.value
        _ = await tap.value
        #expect(steps.count("upload") == 1)
    }

    @Test func aTimedOutRunReportsPartial() async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        steps.scored = []
        steps.expectedScoringSeconds = 180
        let (model, _, analytics) = graph(clock: clock, steps: steps)
        let scoringEnds = clock.now().addingTimeInterval(SyncIndicatorState.scoringLimit)
        var spinnerEnded = false
        let pull = Task {
            await model.sync(trigger: .homescreenPullToRefresh)
            spinnerEnded = true
        }
        // The scoring wait's own sleep, not one of the pull's caps (2 s, 3 s, 60 s): the coordinator counts its 180 s
        // before the sleep registers, so a sleep that registered after the 3 s below ended at 183 s and the test hung.
        try #require(await eventually {
            steps.phases.contains(.awaitingScores) && clock.pendingDeadlines.contains(scoringEnds)
        })
        clock.advance(by: .seconds(3))
        try #require(await eventually { spinnerEnded })
        await pull.value
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered"])
        // The pull spinner is gone, but the button still shows the sync as running through the scoring wait.
        #expect(model.state == .syncing)
        clock.advance(by: .seconds(177))
        try #require(await eventually { analytics.sink.captures.count == 2 })
        #expect(analytics.sink.captures.last?.properties["status"] == "partial")
        // Privacy 2026-11-28 §7: "how long the app showed the sync as running", so the 180 s wait counts, not the 3 s
        // pull.
        #expect(analytics.sink.captures.last?.properties["duration_ms"] == "60000+")
        #expect(analytics.sink.captures.last?.properties["trigger_source"] == "homescreen_pull_to_refresh")
        #expect(steps.statusRequestTimes.isEmpty)
    }

    private func scoringCutOff(clock: TestClock, steps: FakeSteps, coordinator: SyncCoordinator) async throws {
        steps.scored = []
        steps.expectedScoringSeconds = 180
        let run = Task { await coordinator.runHomeSync(.appActive, afterUpload: {}) }
        let deadline = clock.now().addingTimeInterval(180)
        try #require(await eventually { clock.pendingDeadlines.contains(deadline) })
        clock.advance(by: .seconds(180))
        #expect(await run.value.scoringTimedOut)
        try #require(await eventually { clock.pendingUptimeDeadlines.contains(.seconds(185)) })
    }

    @Test(arguments: [true, false])
    func followsCutOffAtFiveFifteenAndFortyFiveSeconds(currentOnSecondRead: Bool) async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        try await scoringCutOff(clock: clock, steps: steps, coordinator: coordinator)
        clock.advance(by: .seconds(4))
        #expect(steps.statusRequestTimes.isEmpty)
        clock.advance(by: .seconds(1))
        try #require(await eventually { clock.pendingUptimeDeadlines.contains(.seconds(195)) })
        #expect(steps.statusRequestTimes == [.seconds(185)])
        #expect(steps.count("home-reload") == 0)

        steps.scored = [currentOnSecondRead]
        clock.advance(by: .seconds(10))
        if currentOnSecondRead {
            try #require(await eventuallyAsync { await !coordinator.hasScoringFollowUp })
            clock.advance(by: .seconds(60))
            #expect(steps.statusRequestTimes == [.seconds(185), .seconds(195)])
            #expect(steps.count("home-reload") == 1 && clock.pendingSleeps == 0)
        } else {
            try #require(await eventually { clock.pendingUptimeDeadlines.contains(.seconds(225)) })
            clock.advance(by: .seconds(30))
            try #require(await eventuallyAsync { await !coordinator.hasScoringFollowUp })
            clock.advance(by: .seconds(60))
            #expect(steps.statusRequestTimes == [.seconds(185), .seconds(195), .seconds(225)])
            #expect(steps.count("home-reload") == 0 && clock.pendingSleeps == 0)
        }
    }

    @Test(arguments: [true, false])
    func backgroundOrNewRunCancelsFollowUp(goesToBackground: Bool) async throws {
        let clock = TestClock()
        let steps = FakeSteps(clock: clock)
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        try await scoringCutOff(clock: clock, steps: steps, coordinator: coordinator)
        if goesToBackground {
            await coordinator.windDown()
        } else {
            steps.touched = []
            steps.readsScoringStatus = false
            await coordinator.run(.healthKit)
        }
        #expect(await !coordinator.hasScoringFollowUp)
        #expect(clock.pendingSleeps == 0)
        clock.advance(by: .seconds(45))
        #expect(steps.statusRequestTimes.isEmpty && steps.count("home-reload") == 0)
    }

    @Test func flagOffPullReturnsAtSpinnerCapAndKeepsReadOrderAndEvents() async throws {
        let clock = TestClock()
        let api = MockPlatformAPI()
        api.beforeDayAnswer = { try? await clock.sleep(untilUptime: .seconds(10)) }
        let analytics = AnalyticsRig()
        analytics.optIn()
        let store = TrainStore(inMemory: true)
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.designDirection: false], persistence: store)
        env.analytics = analytics.analytics
        let app = AppState(env: env)
        let steps = FakeSteps(clock: clock)
        steps.touched = []
        steps.uploadDuration = .seconds(5)
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        let outbox = TrainSyncService.preview(store: store)
        let library = TrainLibrary(store: store, remote: { api }, outbox: { outbox }, restore: false)
        let screens = ScreenModels(state: app, sync: SyncService.ungated(env: env), coordinator: coordinator,
                                   store: store, library: library, apiStatus: APIStatus())
        #expect(!env.flags.designDirectionLatched)

        let began = clock.now()
        var pullReturned = false
        let pull = Task {
            await screens.pullToRefresh()
            pullReturned = true
        }
        try #require(await eventually {
            let caps = [AppState.uploadHeadStart, AppState.spinnerCap, steps.uploadDuration]
            return api.count("day") == 1 && steps.isUploading && clock.pendingUptimeDeadlines.contains(.seconds(10))
                && caps.allSatisfy { clock.pendingDeadlines.contains(began.addingTimeInterval($0.timeInterval)) }
        })
        #expect(api.count("days") + api.count("me") + api.count("trends") + api.count("insights") == 0)
        #expect(steps.statusRequestTimes.isEmpty)
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered"])

        clock.advance(by: .seconds(2))
        try #require(await eventually { api.count("days") == 1 && api.count("insights") == 1 })
        #expect(!pullReturned && steps.isUploading)
        clock.advance(by: .seconds(1))
        try #require(await eventually { pullReturned })
        await pull.value
        #expect(steps.isUploading && analytics.sink.captures.map(\.name) == ["sync_triggered"])

        clock.advance(by: .seconds(2))
        try #require(await eventually { analytics.sink.captures.count == 2 })
        #expect(analytics.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
        #expect(analytics.sink.captures.map { $0.properties["trigger_source"] }
            == ["homescreen_pull_to_refresh", "homescreen_pull_to_refresh"])
        clock.advance(by: .seconds(5))
        await app.pullPhases?.value
    }

    @Test func currentStatusMustBeLateEnoughAndTodayAndTheActiveBriefingMustReload() async throws {
        let current = try Fixture.decode(SyncStatus.self, "me_sync_current")
        let uploadedAt = try #require(current.lastSyncAt)
        let clock = TestClock(now: uploadedAt)
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock)
        let app = AppState(env: env)
        var briefings = 0
        app.activeNutritionBriefing = (UUID(), {
            briefings += 1
            return briefings == 2
        })

        app.setSyncStatus(current, askedAt: clock.now())
        await app.reloadTodayAfterCurrent(uploadedAt: uploadedAt)
        #expect(api.count("day") == 0 && briefings == 0 && app.syncTodayReloadedAt == nil)

        clock.advance(by: .seconds(10))
        app.setSyncStatus(current, askedAt: clock.now())
        await app.reloadTodayAfterCurrent(uploadedAt: uploadedAt)
        #expect(api.count("day") == 1 && briefings == 1 && app.syncTodayReloadedAt == nil)
        await app.reloadTodayAfterCurrent(uploadedAt: uploadedAt)
        #expect(api.count("day") == 2 && briefings == 2 && app.syncTodayReloadedAt == clock.now())
    }
}
