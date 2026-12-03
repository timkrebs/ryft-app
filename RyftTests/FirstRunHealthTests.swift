import SwiftUI
import Testing
@testable import Ryft

@Suite("First run Apple Health")
@MainActor
struct FirstRunHealthTests {
    @Test(.timeLimit(.minutes(1)))
    func deferringLeavesTheRequestForTodaysConnectButton() async throws {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health)

        let intro = HealthPermissionView().environment(\.appEnvironment, env)
        try await HostedWindow.run(width: 390, height: 1000, intro) { w in
            try await w.wait("Not now") { w.nodes().contains { $0.identifier == "health.notNow" } }
            let notNow = try #require(w.nodes().first { $0.identifier == "health.notNow" })
            #expect(notNow.activate())
            try await w.wait("the intro is deferred") { env.settings.healthIntroDone && env.settings.healthIntroDeclined }
            await HealthBootstrap.requestIfNeeded(in: env)
            #expect(!HealthBootstrap.isEligible(in: env))
            #expect(health.authorizationRequests == 0)
        }

        let state = AppState(env: env)
        // Past the consent gate: only the declined record keeps HealthKit out of a sync (`SyncService.run`).
        let sync = SyncService.ungated(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
        let model = TodayViewModel(state: state, sync: sync, coordinator: coordinator)
        #expect(!state.hasNoHealthData && model.showsHealthHint)
        await sync.syncNow()
        #expect(sync.lastError == nil)
        #expect(health.limits.isEmpty && health.authorizationRequests == 0, "no HealthKit query while declined")
        #expect(!sync.healthAccessDenied)

        let hint = HealthAccessHint(offersConnection: true).environment(\.appEnvironment, env)
        try await HostedWindow.run(width: 390, height: 750, hint) { w in
            try await w.wait("Connect Apple Health") { w.nodes().contains { $0.identifier == "health.connect" } }
            let connect = try #require(w.nodes().first { $0.identifier == "health.connect" })
            #expect(connect.activate())
            try await w.wait("the deferral is cleared") { !env.settings.healthIntroDeclined }
            #expect(HealthBootstrap.isEligible(in: env))
            await HealthBootstrap.requestIfNeeded(in: env)
            #expect(health.authorizationRequests == 1)
            #expect(!model.showsHealthHint)
        }
        await sync.syncNow()
        #expect(!health.limits.isEmpty, "cleared: the next sync reads Apple Health")
    }

    @Test func bootstrapNeedsAnAnsweredIntroAndAvailableHealthKit() {
        #expect(!HealthBootstrap.shouldRequest(introDone: false, declined: false, available: true))
        #expect(!HealthBootstrap.shouldRequest(introDone: true, declined: true, available: true))
        #expect(!HealthBootstrap.shouldRequest(introDone: true, declined: false, available: false))
        #expect(HealthBootstrap.shouldRequest(introDone: true, declined: false, available: true))
    }
}
