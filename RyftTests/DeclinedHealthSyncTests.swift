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
