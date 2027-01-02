#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveRefreshTests {
    @Test func pullsRunSharedSyncBeforeScreenReadsAndRapidPullsCoalesce() async throws {
        let rig = RefreshRig()
        let upload = RequestHold()
        let day = RequestHold()
        rig.api.beforeSync = { await upload.wait() }
        rig.api.beforeDayAnswer = { await day.wait() }
        defer {
            upload.release()
            day.release()
        }
        let first = Task {
            await rig.pull(sync: {
                await rig.screens.pullToRefresh()
                rig.steps.append("sync returned")
            }, read: {
                rig.steps.append("screen read")
                _ = try? await rig.state.dayDetail(for: rig.clock.now())
            })
        }
        try #require(await eventually { upload.waiting == 1 && day.waiting == 1 })
        await rig.pull(sync: { rig.steps.append("second sync") }, read: { rig.steps.append("second read") })
        #expect(rig.api.count("sync") == 1)
        upload.release()
        day.release()
        await first.value
        #expect(rig.steps == ["sync returned", "screen read"])
        #expect(rig.api.count("sync") == 1)
    }

    @Test func onlyAnActivePullOwnsTheSystemIndicator() async throws {
        let rig = RefreshRig()
        for source in [DirectionRefreshSource.pull, .accessibility] {
            let hold = RequestHold()
            defer { hold.release() }
            let run = Task {
                await rig.refresh.run(in: rig.env, owner: AccountBinding(rig.env), source: source, target: .health,
                                      sync: {}, read: { await hold.wait() })
            }
            try #require(await eventually { hold.waiting == 1 })
            #expect(rig.refresh.isRunning)
            #expect(rig.refresh.pullTarget == (source == .pull ? .health : nil))
            hold.release()
            await run.value
            #expect(!rig.refresh.isRunning && rig.refresh.pullTarget == nil)
        }
    }

    @Test func pullKeepsTheRawUpdatingLineForVisibleValues() async throws {
        let rig = RefreshRig()
        _ = DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let pages = try #require(reads.pages(today: rig.screens.today))
        var display = DirectionLiveDayPresentation()
        display.remember(pages, health: reads.health, key: reads.key)
        let hold = RequestHold()
        defer { hold.release() }
        let run = Task { await rig.pull(sync: { await hold.wait() }, read: {}) }
        try #require(await eventually { hold.waiting == 1 })
        let raw = rig.line
        #expect(raw?.kind == .updating)
        #expect(rig.refresh.pullTarget == .today)
        rig.state.today = DayDetail(score: .empty(day: reads.key), sleep: nil, workouts: [])
        let provisional = reads.pages(today: rig.screens.today)
        let shown = display.resolve(provisional, key: reads.key, preserve: reads.canRead && raw?.kind == .updating)
        #expect(shown?.today.recovery == pages.today.recovery)
        hold.release()
        await run.value
    }

    @Test func voiceOverRefreshRunsTheScrollsActionOnlyOnceWhileBusy() async throws {
        let hold = RequestHold()
        defer { hold.release() }
        var pulls = 0
        // The tab page's title carries the action (a scroll view's own actions aren't an element VoiceOver can reach).
        let view = DirectionTabPage(.today, day: DirectionDeviceFixtures.device.day) {
            Text("recovery", tableName: "Direction")
        }
        .directionTabScroll(refresh: .today)
        .environment(\.directionRefresh, { screen, source, started in
            #expect(source == .accessibility)
            #expect(screen == .today)
            pulls += 1
            started()
            await hold.wait()
        })
        .environment(\.locale, Locale(identifier: "en"))
        .environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            let action = "Refresh"
            try await window.wait("the scroll's VoiceOver action") { window.nodes().contains { $0.actionNames.contains(action) } }
            let scroll = try #require(window.nodes().first { $0.actionNames.contains(action) })
            #expect(scroll.perform(action: action))
            try #require(await eventually { hold.waiting == 1 })
            #expect(scroll.perform(action: action))
            #expect(pulls == 1)
            hold.release()
        }
    }

    @Test func closedConsentGatePreventsUploadFromDirectionPull() async {
        let rig = RefreshRig()
        var checked = false
        rig.screens.sync.gate = {
            checked = true
            return .gate(.consentRequired)
        }
        await rig.pull(sync: { await rig.screens.pullToRefresh() }, read: {})
        await rig.state.pullUploaded?.value
        #expect(checked && rig.api.count("sync") == 0)
    }

    @Test func offlinePullReturnsWithoutWaitingOrUploading() async {
        let rig = RefreshRig(online: false)
        await rig.pull(sync: {
            rig.steps.append("sync")
            await rig.screens.pullToRefresh()
        }, read: { rig.steps.append("read") })
        #expect(rig.steps.isEmpty && rig.api.count("sync") == 0 && rig.clock.pendingSleeps == 0)
        #expect(rig.line == .offline(lastSynced: nil))
    }

    @Test func statusWaitsForCurrentAfterUpload() async throws {
        let rig = RefreshRig()
        let now = rig.clock.now()
        let day = DayFormat.string(from: now)
        rig.api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: [day],
                                            scoring: SyncScoring(queuedDays: [day], expectedWithinSec: 20))
        rig.api.pendingDays = [day]
        rig.api.scoringToday = TodayState(day: day, state: .pending, scoredAt: nil, modelVersion: "test")
        let current = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                 today: TodayState(day: day, state: .scored, scoredAt: now, modelVersion: "test"),
                                 pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil)
        let run = Task { await rig.pull(sync: { await rig.screens.pullToRefresh() }, read: {}) }
        try #require(await eventually { rig.screens.sync.phase == .awaitingScores && rig.screens.homeSync.hasUnconfirmedUpload })
        await run.value
        #expect(rig.line == .updating(lastSynced: rig.screens.homeSync.lastSync))
        // AppState's pull also lets its other reads finish in the background. Let those settle before advancing time.
        await rig.state.pullPhases?.value
        try #require(await eventually { rig.clock.pendingSleeps == 1 })
        rig.api.syncStatusOverride = current
        rig.clock.advance(by: .seconds(25))
        try #require(await eventually { rig.screens.homeSync.actualState == .upToDate })
        #expect(rig.line == .synced(now))
        // The asynchronous follow-up observer may still be delivering its final event.
        let settled = DirectionLiveSyncLine.current(state: rig.state, screens: rig.screens, online: true, working: true)
        #expect(settled == .synced(now))
        #expect(DirectionLiveSyncLine.merge(settled, catchUp: .init(syncedTo: now)) == settled)
        #expect(DirectionLiveSyncLine.current(state: rig.state, screens: rig.screens, online: true,
                                              working: false, refreshing: true)?.kind == .updating)
        #expect(rig.api.count("sync") == 1)
    }

    @Test func delayedScoreCheckKeepsTheDayUntilCurrentWithoutUploadingAgain() async throws {
        let rig = RefreshRig()
        let previous = rig.scoreStatus(pending: true)
        rig.state.syncStatus = previous
        rig.api.syncStatusOverride = previous
        try #require(rig.line?.kind == .scoresPending)
        await rig.checkScores()
        #expect(rig.refresh.scoreCheck == .pending)
        #expect(rig.api.count("syncStatus") == 1 && rig.api.count("day") == 0)
        #expect(rig.line?.kind == .scoresPending && rig.state.syncTodayReloadedAt == nil)

        rig.clock.advance(by: .seconds(15))
        rig.api.syncStatusOverride = rig.scoreStatus(pending: false)
        await rig.checkScores()
        #expect(rig.refresh.scoreCheck == .ready)
        #expect(rig.api.count("syncStatus") == 2 && rig.api.count("day") == 1)
        #expect(rig.state.syncTodayReloadedAt == rig.clock.now())
        #expect(rig.line?.kind == .synced)
        await rig.checkScores()
        #expect(rig.api.count("syncStatus") == 2 && rig.api.count("sync") == 0)
    }

    @Test(arguments: [true, false])
    func aCurrentScoreCheckCanRetryTheDayOnceWithoutASecondUpload(background: Bool) async throws {
        let rig = RefreshRig()
        rig.state.syncStatus = rig.scoreStatus(pending: true)
        rig.api.syncStatusOverride = rig.scoreStatus(pending: false)
        var attempts = 0
        rig.state.activeNutritionBriefing = (UUID(), {
            attempts += 1
            return attempts > 1
        })
        let check = Task { await rig.checkScores() }
        defer { check.cancel() }
        try #require(await eventually { rig.clock.pendingUptimeDeadlines.contains(.seconds(2)) && attempts == 1 })
        #expect(rig.line?.kind != .synced)
        if background { await rig.screens.coordinator.windDown() }
        rig.clock.advance(by: .seconds(2))
        await check.value
        #expect(rig.api.count("syncStatus") == 1 && rig.api.count("sync") == 0)
        #expect(attempts == (background ? 1 : 2))
        #expect((rig.state.syncTodayReloadedAt != nil) == !background)
    }

    @Test(arguments: [true, false])
    func aFailedDayReadRetriesOnlyWhileAccessIsStillOpen(closed: Bool) async throws {
        let rig = RefreshRig()
        rig.state.syncStatus = rig.scoreStatus(pending: true)
        rig.api.syncStatusOverride = rig.scoreStatus(pending: false)
        rig.api.faults["day"] = .init(.status(404, retryAfter: nil), times: 1)
        let check = Task { await rig.checkScores() }
        defer { check.cancel() }
        try #require(await eventually { rig.clock.pendingUptimeDeadlines.contains(.seconds(2)) && rig.api.count("day") == 1 })
        #expect(rig.line?.kind != .synced)
        if closed { rig.screens.sync.gate = { .gate(.consentRequired) } }
        rig.clock.advance(by: .seconds(2))
        await check.value
        #expect(rig.api.count("day") == (closed ? 1 : 2))
        #expect(rig.api.count("syncStatus") == 1 && rig.api.count("sync") == 0)
        #expect((rig.state.syncTodayReloadedAt != nil) == !closed)
    }

    @Test func aFailedScoreCheckLeavesTheLastReadingAndDoesNotRetryAnUpload() async {
        let rig = RefreshRig()
        let pending = rig.scoreStatus(pending: true)
        rig.state.syncStatus = pending
        rig.api.faults["syncStatus"] = .init(.status(429, retryAfter: 20), times: 1)
        await rig.checkScores()
        #expect(rig.refresh.scoreCheck == .failed)
        #expect(rig.state.syncStatus == pending)
        #expect(rig.api.count("syncStatus") == 1 && rig.api.count("sync") == 0 && rig.api.count("day") == 0)
    }

    @Test func delayedScoreChecksCoalesceAndStayBoundToTheCurrentSession() async throws {
        let rig = RefreshRig()
        rig.state.syncStatus = rig.scoreStatus(pending: true)
        rig.api.syncStatusOverride = rig.scoreStatus(pending: false)
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeSyncStatus = { await hold.wait() }
        let check = Task { await rig.checkScores() }
        try #require(await eventually { hold.waiting == 1 })
        #expect(rig.refresh.scoreCheck == .checking)
        await rig.checkScores()
        hold.release()
        await check.value
        #expect(rig.api.count("syncStatus") == 1 && rig.api.count("day") == 1 && rig.api.count("sync") == 0)
        let offline = RefreshRig(online: false)
        offline.state.syncStatus = offline.scoreStatus(pending: true)
        await offline.checkScores()
        #expect(offline.api.count("syncStatus") == 0 && offline.api.count("sync") == 0)
    }

    @Test func screenReadsCanFinishAfterThePullCap() async throws {
        let rig = RefreshRig()
        let hold = RequestHold()
        defer { hold.release() }
        let run = Task {
            await rig.pull(sync: {}, read: { await hold.wait() })
        }
        try #require(await eventually { hold.waiting == 1 && rig.clock.pendingUptimeDeadlines == [AppState.spinnerCap] })
        rig.clock.advance(by: AppState.spinnerCap)
        await run.value
        #expect(!rig.refresh.isRunning && hold.waiting == 1)
    }

    @Test func switchingAccountsDuringSyncSkipsOldScreenRead() async throws {
        let rig = DirectionProfileTestRig()
        DirectionLiveMeasurementTests.seedDay(rig.state)
        let owner = AccountBinding(rig.env)
        let hold = RequestHold()
        defer { hold.release() }
        var startedRead = false
        let refresh = DirectionLiveRefresh()
        let run = Task {
            await refresh.run(in: rig.env, owner: owner, source: .pull, target: .today, sync: { await hold.wait() }, read: { startedRead = true })
        }
        try #require(await eventually { hold.waiting == 1 })
        try await rig.switchToB()
        hold.release()
        await run.value
        #expect(!startedRead)
        #expect(rig.state.cachedDayDetail(for: rig.clock.now()) == nil)
    }

    @Test func failedDayReadAfterPullKeepsLastValuesWithErrorLine() async throws {
        let rig = RefreshRig()
        let detail = DirectionLiveMeasurementTests.seedDay(rig.state)
        let lastSync = rig.clock.now()
        rig.env.settings.lastSync = lastSync
        rig.api.faults["day"] = .init(.status(429, retryAfter: 30), times: 1)
        await ReadScheduler.$automaticRetries.withValue(false) {
            await rig.pull(sync: {}, read: {
                _ = try? await rig.state.repository.refreshDay(lastSync, mode: .latest)
            })
        }
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        #expect(reads.pages(today: rig.screens.today)?.today.recovery == detail.score.recovery)
        #expect(rig.line == .error(lastSynced: lastSync))
        #expect(rig.api.count("day") == 1)
    }

    @Test func olderPullReadCannotReplaceTheNextDaysMeasurements() async throws {
        let start = MockData.today
        let tomorrow = DayFormat.shift(start, days: 1)
        let source = MockDataSource(dayWindow: MockData.Window(endingOn: tomorrow))
        let rig = RefreshRig(api: MockPlatformAPI(screens: source))
        let old = DirectionLiveMeasurementTests.seedDay(rig.state)
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeDayAnswer = { await hold.wait() }
        let pull = Task {
            await rig.pull(sync: {}, read: { _ = try? await rig.state.repository.refreshDay(start, mode: .latest) })
        }
        try #require(await eventually { hold.waiting == 1 })

        // The next day owns Today now. Finish its read first, then let yesterday's delayed answer land.
        rig.clock.advance(by: .seconds(tomorrow.timeIntervalSince(start)))
        rig.api.beforeDayAnswer = nil
        let newest = try await rig.state.dayDetail(for: tomorrow)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let recovery = try #require(newest.score.recovery)
        #expect(reads.key == newest.score.day && newest.score.day != old.score.day)
        hold.release()
        await pull.value
        try #require(await eventually { !rig.env.reads.inFlight.contains(ReadKey(.today, id: old.score.day)) })
        let visible = reads.pages(today: rig.screens.today)
        #expect(visible?.today.recovery == recovery && visible?.today.measurementDayCaption == nil)
    }

    @Test func updatingRetainsCachedDayAndHealthWhenProvisionalReadDropsValues() throws {
        let rig = RefreshRig()
        let cached = DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let pages = try #require(reads.pages(today: rig.screens.today))
        var display = DirectionLiveDayPresentation()
        let health = try #require(reads.health)
        display.remember(pages, health: health, key: reads.key)
        rig.state.today = DayDetail(score: .empty(day: reads.key), sleep: nil, workouts: [])
        let provisional = reads.pages(today: rig.screens.today)
        #expect(display.resolve(provisional, key: reads.key, preserve: true)?.today.recovery == cached.score.recovery)
        #expect(display.resolve(provisional, key: reads.key, preserve: false)?.today.recovery == nil)
        #expect(display.resolve(nil, key: "another-day", preserve: true) == nil)
        #expect(display.resolveHealth(reads.health, key: reads.key, preserve: true) == health)
        #expect(display.resolveHealth(nil, key: "another-day", preserve: true) == nil)
    }

    @Test func aChangedBriefingDuringUpdatingKeepsTheVisibleNight() throws {
        let rig = RefreshRig()
        _ = DirectionLiveMeasurementTests.seedDay(rig.state)
        let reads = DirectionLiveMeasurementTests.reads(rig.state)
        let pages = try #require(reads.pages(today: rig.screens.today))
        try #require(pages.today.night.hasMeasurements && (pages.today.recovery ?? 0) >= 34)
        var display = DirectionLiveDayPresentation()
        display.remember(pages, health: reads.health, key: reads.key)
        let score = DailyScore(day: reads.key, readiness: 20, recovery: 20, computedAt: rig.clock.now())
        rig.state.today = DayDetail(score: score, sleep: nil, workouts: [])
        let provisional = try #require(reads.pages(today: rig.screens.today))
        try #require(provisional.today.recovery == 20 && provisional.today.briefingSubtitle != pages.today.briefingSubtitle)
        let shown = display.resolve(provisional, key: reads.key, preserve: true)
        #expect(shown?.today.recovery == pages.today.recovery && shown?.today.briefingSubtitle == pages.today.briefingSubtitle)
        #expect(shown?.today.night.hasMeasurements == true)
    }
}

@MainActor
private final class RefreshRig {
    let clock = TestClock(now: MockData.today)
    let api: MockPlatformAPI
    let env: AppEnvironment
    let state: AppState
    let screens: ScreenModels
    let refresh = DirectionLiveRefresh()
    var steps: [String] = []

    init(online: Bool = true, api: MockPlatformAPI = MockPlatformAPI()) {
        self.api = api
        let stream = HealthStream.quantity(.heartRate)
        let health = MockHealthStore(streams: [stream])
        health.commit(HealthPage(delta: HealthDelta(), anchor: nil, more: false), for: stream)
        let start = clock.now().addingTimeInterval(-300)
        health.pages = [stream: [HealthDelta(samples: [Sample(type: .heartRate, start: start, end: start,
                                                              value: 52, unit: "bpm", source: "Test")])]]
        api.scoringToday = TodayState(day: DayFormat.string(from: clock.now()), state: .scored,
                                      scoredAt: clock.now(), modelVersion: "test")
        let store = TrainStore(inMemory: true)
        env = .test(api: api, health: health, clock: clock, flags: [.designDirection: true], online: online, persistence: store)
        env.settings.devAPIURLOverride = "https://api.example.test"
        env.settings.healthIntroDone = true
        state = AppState(env: env)
        let sync = SyncService(env: env)
        let pipeline = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync, apiStatus: APIStatus()), clock: clock)
        screens = ScreenModels(state: state, sync: sync, coordinator: pipeline, store: store,
                               library: TrainPreview.library, apiStatus: APIStatus())
        sync.gate = { nil }
    }

    var line: DirectionSyncLine? {
        DirectionLiveSyncLine.current(state: state, screens: screens, online: env.connectivity.isOnline,
                                      working: false, refreshing: refresh.isRunning)
    }

    func checkScores() async {
        await refresh.checkScores(in: state, screens: screens, owner: AccountBinding(env))
    }

    func scoreStatus(pending: Bool) -> SyncStatus {
        let day = DayFormat.string(from: clock.now())
        let last = clock.now().addingTimeInterval(-240)
        let today = TodayState(day: day, state: pending ? .pending : .scored, scoredAt: pending ? nil : clock.now(), modelVersion: "test")
        return SyncStatus(gate: nil, lastSyncAt: last, lastSyncDevice: nil, latest: [:], today: today,
                          pendingDays: pending ? [day] : [], expectedWithinSec: 20, resyncRequestedAt: nil,
                          freshness: pending ? .scoresPending : .current, scoresPendingSince: pending ? last : nil)
    }

    func pull(sync: () async -> Void, read: @escaping @MainActor () async -> Void) async {
        await refresh.run(in: env, owner: AccountBinding(env), source: .pull, target: .today, sync: sync, read: read)
    }
}
#endif
