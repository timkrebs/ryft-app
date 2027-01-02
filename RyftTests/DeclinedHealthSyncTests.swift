import Foundation
import HealthKit
import Testing
@testable import Ryft

/// "Not now" on Connect Apple Health (`Settings.healthIntroDeclined`): every sync trigger skips the Apple Health part in
/// one place (`SyncService.run`), without an error, and the rest of the run goes on. Review of RFT-192 PR 1.
@Suite("Declined Apple Health: the sync skips it")
@MainActor
struct DeclinedHealthSyncTests {
    private struct Graph {
        let health: MockHealthStore
        let api: MockPlatformAPI
        let env: AppEnvironment
        let state: AppState
        let sync: SyncService
        let coordinator: SyncCoordinator
    }

    /// A never-asked install that tapped Not now: HealthKit would answer a read with `errorAuthorizationNotDetermined`,
    /// so a read that slipped through also flips `healthAccessDenied` and fails the run.
    private func declined(inBackground: Bool = false) -> Graph {
        let t = Date(timeIntervalSince1970: 1_792_300_000)
        let page = HealthDelta(samples: [Sample(type: .heartRate, start: t, end: t, value: 60, unit: "bpm", source: "Watch")])
        let health = MockHealthStore(streams: [.quantity(.heartRate)], pages: [.quantity(.heartRate): [page]])
        health.access = .notAsked
        health.nextError = HKError(.errorAuthorizationNotDetermined)
        let api = MockPlatformAPI()
        api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: ["2026-10-19"])
        let env = AppEnvironment.test(api: api, health: health)
        env.settings.healthIntroDone = true
        env.settings.healthIntroDeclined = true
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock,
                                          inBackground: inBackground)
        return Graph(health: health, api: api, env: env, state: state, sync: sync, coordinator: coordinator)
    }

    private func expectNoHealthKit(_ g: Graph, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(g.health.limits.isEmpty, "no HealthKit query", sourceLocation: sourceLocation)
        #expect(g.health.pageReads == 0 && g.health.recentReads == 0, sourceLocation: sourceLocation)
        #expect(g.health.authorizationRequests == 0, "never asks iOS", sourceLocation: sourceLocation)
        #expect(g.health.committed.isEmpty && g.health.resets == 0, "the anchors stay", sourceLocation: sourceLocation)
        #expect(g.api.count("sync") == 0, sourceLocation: sourceLocation)
        #expect(!g.sync.healthAccessDenied && g.sync.lastError == nil, sourceLocation: sourceLocation)
        #expect(g.sync.phase != .failed, sourceLocation: sourceLocation)
    }

    @Test(.timeLimit(.minutes(1)))
    func noReadBeforeTheAccountHasAnsweredEvenWhenIOSWasAsked() async {
        let g = declined(inBackground: true)
        g.health.access = .asked
        g.env.settings.healthIntroDone = false
        g.env.settings.healthIntroDeclined = false
        await g.sync.syncNow()
        expectNoHealthKit(g)
        await g.sync.fullResync()
        expectNoHealthKit(g)
    }

    @Test(.timeLimit(.minutes(1)))
    func aPullToRefreshSkipsAppleHealthAndStillReadsTheStatus() async throws {
        let g = declined()

        let run = try #require(await g.state.pullToRefreshRun(coordinator: g.coordinator))
        let outcome = await run.value

        #expect(outcome.error == nil && !outcome.cancelled)
        expectNoHealthKit(g)
        #expect(g.api.count("syncStatus") >= 1, "the rest of the run goes on: the platform's status")
        #expect(g.env.settings.lastSync == nil, "nothing synced from Apple Health")
    }

    @Test(.timeLimit(.minutes(1)))
    func backgroundTasksCompleteAsSuccessWithoutHealthKitOrABackfill() async {
        let g = declined(inBackground: true)

        let refresh = FakeProcessingTask()
        await BackgroundWork.runRefresh(refresh, coordinator: g.coordinator).value
        #expect(refresh.completed == true)

        let backfill = FakeProcessingTask()
        var scheduled: [Int] = []
        await BackgroundWork.runBackfill(backfill, coordinator: g.coordinator,
                                         backlogBytes: { g.sync.backlogBytes }) { scheduled.append($0) }
        #expect(backfill.completed == true)
        #expect(scheduled.isEmpty, "no backfill task while declined")

        // A delivery or a reconnect (observers aren't registered while declined, but the rule doesn't rely on it).
        let delivered = await g.coordinator.run(.healthKit)
        let reconnected = await g.coordinator.run(.reconnect)
        #expect(delivered.error == nil && reconnected.error == nil)
        expectNoHealthKit(g)
    }

    @Test(.timeLimit(.minutes(1)))
    func aFullResyncKeepsTheAnchors() async {
        let g = declined()

        await g.sync.fullResync()

        expectNoHealthKit(g)
        #expect(g.sync.engineState.lastFullResyncAt == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func afterTheFlagClearsTheNextSyncReadsAppleHealth() async throws {
        let g = declined()
        _ = await g.coordinator.run(.userInitiated)
        expectNoHealthKit(g)

        // Today's Connect Apple Health: iOS asked and granted (`HealthBootstrap.requestAccess` clears the flag).
        await HealthBootstrap.requestAccess(in: g.env, using: g.health)
        g.health.nextError = nil
        #expect(!g.env.settings.healthIntroDeclined)
        // No days to score: the run ends after its status read, without a scoring wait on the test clock.
        g.api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: [])

        let outcome = await g.coordinator.run(.userInitiated)

        #expect(outcome.error == nil)
        #expect(g.health.pageReads >= 1)
        #expect(g.health.committed.contains(.quantity(.heartRate)))
        #expect(g.api.count("sync") >= 1)
        #expect(g.env.settings.lastSync != nil)
    }

    /// The indicator doesn't call a choice an error: Today's connect card is the way back.
    @Test(.timeLimit(.minutes(1)))
    func theIndicatorShowsNoAccessErrorWhileDeclined() async {
        let g = declined()
        let home = HomeSyncModel(state: g.state, sync: g.sync, coordinator: g.coordinator)

        await home.enterForeground(eligible: g.env.settings.healthIntroDone)

        #expect(home.state != .error(.healthAccess))
        expectNoHealthKit(g)
        #expect(g.api.count("syncStatus") >= 1, "the foreground's status read still happens")

        g.env.settings.healthIntroDeclined = false
        #expect(home.state == .error(.healthAccess), "never asked, not declined: access is needed")
    }
}

/// Not now tapped while a run is already past the run-start check (Codex review r1 on PR #181, finding 1): the Health
/// intro can still be on screen while consent confirmation or a reconnect syncs. The decline is asked again after the
/// policy read, before every HealthKit read and right before every send; a decline seen mid-run stops the run like the
/// run-start case (no error, no gate), keeping the anchors of the pages the platform accepted and nothing more.
@Suite("Declined Apple Health: a decline mid-run stops the sync")
@MainActor
struct DeclinedMidRunSyncTests {
    private static let t = Date(timeIntervalSince1970: 1_792_300_000)

    private static func page(_ value: Double) -> HealthDelta {
        HealthDelta(samples: [Sample(type: .heartRate, start: t, end: t, value: value, unit: "bpm", source: "Watch")])
    }

    private struct Graph {
        let health: MockHealthStore
        let api: MockPlatformAPI
        let clock: TestClock
        let env: AppEnvironment
        let sync: SyncService
    }

    /// A granted install whose heart rate comes in `pages` pages, not declined yet.
    private func granted(pages: Int) -> Graph {
        let health = MockHealthStore(streams: [.quantity(.heartRate)],
                                     pages: [.quantity(.heartRate): (0..<pages).map { Self.page(Double(60 + $0)) }])
        let api = MockPlatformAPI()
        api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: ["2026-10-19"])
        let clock = TestClock()
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        env.settings.healthIntroDone = true
        let sync = SyncService.ungated(env: env)
        return Graph(health: health, api: api, clock: clock, env: env, sync: sync)
    }

    /// Ended like the run-start case: no error, not "access denied", not failed, held at no gate. `phase`: `.idle` when
    /// nothing was accepted; after an accepted page it stays where the upload left it, so the coordinator's scoring
    /// wait for that page can still begin (`idle → awaitingScores` isn't an edge).
    private func expectQuietStop(_ g: Graph, phase: SyncPhase, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(!g.sync.healthAccessDenied && g.sync.lastError == nil, sourceLocation: sourceLocation)
        #expect(g.sync.phase == phase, sourceLocation: sourceLocation)
        #expect(!g.sync.isPostingPage && g.sync.activity == nil, sourceLocation: sourceLocation)
        #expect(g.sync.pausedFor == nil, sourceLocation: sourceLocation)
        #expect(g.sync.engineState.lastError == nil, sourceLocation: sourceLocation)
    }

    @Test(.timeLimit(.minutes(1)))
    func aPolicyReadCannotMoveTheOriginalRunAcrossAWithdrawal() async throws {
        let g = granted(pages: 1)
        let consent = g.env.consent
        consent.isProtectedDataAvailable = { true }
        let clock = g.clock
        let api = g.api
        g.sync.gate = { api.count("config") == 0 ? .policyUnknown : nil }
        api.beforeConfig = { @MainActor in
            consent.withdrawalUnresolved(since: clock.now())
            consent.setWithdrawalHolds(upload: nil, analytics: nil)
        }

        let touched = try await g.sync.upload()
        #expect(api.count("config") == 1)
        #expect(g.health.limits.isEmpty && g.health.dropped.isEmpty)
        #expect(touched.isEmpty && api.count("sync") == 0 && g.health.committed.isEmpty)
        #expect(g.sync.phase == .idle && g.env.settings.lastSync == nil)
        #expect(g.sync.pausedFor == .gate(.consentRequired) && g.sync.lastError == nil)

        api.beforeConfig = nil
        _ = try await g.sync.upload()
        #expect(g.sync.pausedFor == nil && api.count("sync") == 1 && g.health.committed.count == 1)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func aWithdrawalDuringTheRecentWindowStopsTheNextHealthRead(resolved: Bool) async throws {
        let g = granted(pages: 2)
        g.health.recent = [.quantity(.heartRate): [Self.page(58)]]
        g.api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: [])
        let consent = g.env.consent
        let clock = g.clock
        g.api.beforeSync = { @MainActor in
            consent.withdrawalUnresolved(since: clock.now())
            if resolved { consent.setWithdrawalHolds(upload: nil, analytics: nil) }
        }

        _ = try await g.sync.upload()
        #expect(g.health.recentReads == 1 && g.api.count("sync") == 1)
        #expect(g.health.anchoredReads == 0 && g.health.committed.isEmpty)
        #expect(g.sync.pausedFor == .gate(.consentRequired) && g.sync.lastError == nil)
        #expect(g.sync.engineState.recentDone && !g.sync.engineState.backfillDone)

        g.api.beforeSync = nil
        consent.setWithdrawalHolds(upload: nil, analytics: nil)
        _ = try await g.sync.upload()
        #expect(g.health.recentReads == 1 && g.health.committed.count == 2)
        #expect(g.api.count("sync") == 3 && g.sync.engineState.backfillDone)
    }

    @Test(.timeLimit(.minutes(1)))
    func acceptedAnchorSurvivesWithdrawalAndOnlyRemainingPagesResume() async throws {
        let g = granted(pages: 3)
        let consent = g.env.consent
        let clock = g.clock
        g.api.beforeSync = { @MainActor in
            consent.withdrawalUnresolved(since: clock.now())
        }
        let accepted = try await g.sync.upload()
        #expect(accepted == ["2026-10-19"])
        #expect(g.sync.pausedFor == .gate(.consentRequired) && g.sync.lastError == nil)
        #expect(g.health.pageReads <= 2 && g.health.committed.count == 1)
        let reads = g.health.limits.count
        _ = try await g.sync.upload()
        #expect(g.health.limits.count == reads && g.api.count("sync") == 1)

        g.api.beforeSync = nil
        consent.setWithdrawalHolds(upload: nil, analytics: nil)
        _ = try await g.sync.upload()
        #expect(g.health.committed.count == 3 && g.sync.engineState.backfillDone)
        #expect(g.api.syncRequests.flatMap(\.samples).map(\.value) == [60, 61, 62])
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineDuringThePolicyReadReadsAndSendsNothing() async throws {
        let g = granted(pages: 1)
        g.env.consent.isProtectedDataAvailable = { true }
        // The policy isn't known: the run asks `/v1/config` first, then the gate again.
        var asked = 0
        g.sync.gate = {
            asked += 1
            return asked == 1 ? .policyUnknown : nil
        }
        let settings = g.env.settings
        g.api.beforeConfig = { @MainActor in settings.healthIntroDeclined = true }

        let touched = try await g.sync.upload()

        #expect(g.api.count("config") == 1, "the run did wait on the policy read")
        #expect(touched.isEmpty)
        #expect(g.health.limits.isEmpty, "no HealthKit query after the decline")
        #expect(g.health.committed.isEmpty, "the anchors stay")
        #expect(g.api.count("sync") == 0)
        #expect(g.env.settings.lastSync == nil)
        expectQuietStop(g, phase: .idle)
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineWhileAPageUploadsSendsNoFurtherPage() async throws {
        let g = granted(pages: 3)
        let settings = g.env.settings
        // Not now lands while the first page is on its way: that page is the platform's (its anchor commits).
        g.api.beforeSync = { @MainActor in settings.healthIntroDeclined = true }
        // Time moves once the accepted page is committed: a pass that still counted as a sync would show it.
        let clock = g.clock
        g.health.onCommit = { _ in clock.advance(by: .seconds(60)) }

        let touched = try await g.sync.upload()

        #expect(g.api.count("sync") == 1, "the next page isn't sent")
        #expect(g.health.committed == [.quantity(.heartRate)], "only the accepted page's anchor is committed")
        #expect(g.health.pageReads <= 2, "nothing read after the page read ahead: the third page stays unread")
        // The empty first-score window, the first page, and at most the page read ahead beside its upload.
        #expect(g.health.limits.count <= 3)
        #expect(touched == ["2026-10-19"], "the accepted page's days are being scored")
        #expect(g.env.settings.lastSync == TestClock().now(), "moved by the accepted page, not by a finished pass")
        #expect(!g.sync.hasBacklog)
        expectQuietStop(g, phase: .uploading)
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineAtAPagesGateKeepsThatPageAfterItsEncoding() async throws {
        let g = granted(pages: 2)
        let settings = g.env.settings
        // The run-start gate passes; Not now lands while the first page is screened at its own gate (the encoding
        // comes after it): the send itself asks again.
        var asked = 0
        g.sync.gate = {
            asked += 1
            if asked == 2 { settings.healthIntroDeclined = true }
            return nil
        }

        let touched = try await g.sync.upload()

        #expect(asked == 2)
        #expect(g.api.count("sync") == 0, "the encoded page isn't sent")
        #expect(g.health.committed.isEmpty, "its anchor stays")
        #expect(touched.isEmpty)
        #expect(g.env.settings.lastSync == nil)
        expectQuietStop(g, phase: .idle)
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineDuringTheFirstScoreWindowReadsNoBackfill() async throws {
        let g = granted(pages: 2)
        // A first sync: the window goes first; with nothing to score it the backfill would follow in the same run.
        g.health.recent = [.quantity(.heartRate): [Self.page(58)]]
        g.api.syncResponse = SyncResponse(samples: 1, sleep: 0, workouts: 0, daysTouched: [])
        let settings = g.env.settings
        g.api.beforeSync = { @MainActor in settings.healthIntroDeclined = true }

        let touched = try await g.sync.upload()

        #expect(g.health.recentReads == 1 && g.api.count("sync") == 1)
        #expect(g.health.pageReads == 0, "the backfill's first read isn't made")
        #expect(g.health.limits.count == 1)
        #expect(g.health.committed.isEmpty)
        #expect(touched.isEmpty)
        expectQuietStop(g, phase: .idle)
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineDuringAFailingPolicyReadIsNoError() async throws {
        let g = granted(pages: 1)
        g.env.consent.isProtectedDataAvailable = { true }
        g.api.faults["config"] = .init(.status(404, retryAfter: nil))
        let settings = g.env.settings
        // Not now lands while the policy is asked for, and that read fails.
        var asked = 0
        g.sync.gate = {
            asked += 1
            if asked == 1 { settings.healthIntroDeclined = true }
            return asked == 1 ? .policyUnknown : nil
        }

        let touched = try await g.sync.upload()

        #expect(g.api.count("config") >= 1, "the run did ask for the policy")
        #expect(touched.isEmpty && g.health.limits.isEmpty && g.api.count("sync") == 0)
        #expect(g.sync.lastErrorDetails == nil)
        expectQuietStop(g, phase: .idle)
    }
}
