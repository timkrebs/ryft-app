import SwiftUI
import Testing
@testable import Ryft

/// What `Analytics.track` was asked for, in order (`Analytics.onTrack`).
@MainActor
private final class TrackedEvents {
    var events: [AnalyticsEvent] = []
}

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

    /// Codex r1, finding 2: Garmin picked, Apple Health put off with Not now, then tracker setup's Check sync. The check
    /// must not reopen Apple Health: no probe of iOS's answer, no read, no request, and no Allow access; it points to Today.
    @Test(.timeLimit(.minutes(1)))
    func garminSetupAfterNotNowNeverReopensAppleHealth() async {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, flags: [.devicesSetup: true], online: false)
        let state = AppState(env: env)
        state.user = MockData.user
        let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        await model.check()
        while let step = model.flowStep, step != .wear { model.later(step) }
        #expect(model.flowStep == .wear)

        model.answerWear(["garmin"])
        #expect(model.flowStep == nil && !model.showsAnalyticsStep)
        #expect(HealthBootstrap.needsIntro(in: env))
        HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
        #expect(!HealthBootstrap.needsIntro(in: env) && env.settings.healthIntroDeclined)
        #expect(model.showsTrackerSetup)
        let probesBefore = health.accessStatusReads

        let check = model.setupCheck()
        await check.start(stagger: false)
        #expect(CheckSyncPrimary.decide(check.phase) != .allowAccess, "no button that asks iOS")
        #expect(check.phase == .healthDeferred, "the 'connect on Today' state")
        await check.run() // Check again
        await check.requestAccess() // even if something called it

        #expect(health.authorizationRequests == 0, "no iOS sheet from the setup step")
        #expect(health.accessStatusReads == probesBefore, "no probe of iOS's answer")
        #expect(health.probeReads == 0 && health.limits.isEmpty, "no Apple Health read")
        #expect(env.settings.healthIntroDeclined, "Not now stands")
        #expect(check.phase == .healthDeferred && CheckSyncPrimary.decide(check.phase) == CheckSyncPrimary.none)

        // Profile's own Check sync keeps its explicit Allow access (plan D1): asking there clears the record.
        let profile = TrackerCheckModel.make(env: env, trackers: model.devices.trackers)
        await profile.start(stagger: false)
        #expect(profile.phase == .notAsked && CheckSyncPrimary.decide(profile.phase) == .allowAccess)
        #expect(health.authorizationRequests == 0)
    }

    /// Codex r1, finding 4: an account past its first run that put Apple Health off, signed out (which clears the
    /// install's intro flags) and back in sees the intro again, since iOS never asked. Its answer is not a first-run
    /// result. On a true first run both answers still are. Asserted on what is tracked: `onboarding_step_result` is named
    /// by no published policy version, so no sink ever sees it.
    @Test(arguments: [false, true], [OnboardingStepResult.continued, .skipped])
    func theHealthIntroRecordsAResultOnlyOnTheFirstRun(returning: Bool, answer: OnboardingStepResult) async {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, online: false)
        let tracked = TrackedEvents()
        env.analytics.onTrack = { tracked.events.append($0) }
        // Funnel results count only after the analytics opt-in (#218 r1).
        env.analytics.setOptIn(true)
        #expect(env.analytics.optIn == .optedIn)
        let state = AppState(env: env)
        state.user = MockData.user
        var model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        await model.check()
        #expect(model.isFirstRun && model.isDue(.health))
        if returning {
            HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
            model.reachedTabs()
            env.settings.clearPerUserState() // the sign-out
            model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {} // signed back in
            await model.check()
            #expect(!model.isFirstRun && model.isDue(.health), "the intro shows again")
        }
        tracked.events.removeAll()

        let intro = HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered)
        if answer == .continued { await intro.connect() } else { intro.notNow() }

        let results = tracked.events.filter { if case .onboardingStepResult = $0 { true } else { false } }
        #expect(results == (returning ? [] : [.onboardingStepResult(.health, answer)]))
        #expect(model.firstRunShown.contains(.health) == !returning, "the first run's slot, on answer")
        // The buttons themselves as before.
        #expect(tracked.events.contains(.healthAccessRequested) == (answer == .continued))
        #expect(health.authorizationRequests == (answer == .continued ? 1 : 0))
        #expect(env.settings.healthIntroDone && env.settings.healthIntroDeclined == (answer == .skipped))
    }

    @Test(arguments: [WipeHarness.a, WipeHarness.b])
    func aLateReconnectCannotUndoTheNextSessionsDeferral(_ next: UUID) async throws {
        let rig = WipeHarness()
        let health = try #require(rig.env.health as? MockHealthStore)
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = true
        let hold = RequestHold()
        defer { hold.release() }
        health.beforeAuthorization = { await hold.wait() }
        let reconnect = Task { await HealthBootstrap.requestAccess(in: rig.env, using: health) }
        try #require(await eventually { hold.waiting == 1 })
        await rig.auth.signOut()
        await rig.signIn(next)
        rig.env.settings.healthIntroDone = true
        rig.env.settings.healthIntroDeclined = true
        hold.release()
        await reconnect.value
        #expect(rig.env.settings.healthIntroDeclined)
        #expect(!HealthBootstrap.isEligible(in: rig.env))
        #expect(health.accessStatusReads == 0)
    }

    @Test(arguments: [HealthAccess.unknown, .notAsked, .unavailable, .asked])
    func reconnectOnlyResumesAfterAnAnsweredRequest(_ result: HealthAccess) async {
        let health = MockHealthStore()
        let env = AppEnvironment.test(health: health)
        env.settings.healthIntroDone = true
        env.settings.healthIntroDeclined = true
        health.authorizationResult = .success(result)
        await HealthBootstrap.requestAccess(in: env, using: health)
        #expect(health.authorizationRequests == 1)
        #expect(env.settings.healthIntroDeclined == (result != .asked))
        #expect(HealthBootstrap.isEligible(in: env) == (result == .asked))
    }

    @Test func bootstrapNeedsAnAnsweredIntroAndAvailableHealthKit() {
        #expect(!HealthBootstrap.shouldRequest(introDone: false, declined: false, available: true))
        #expect(!HealthBootstrap.shouldRequest(introDone: true, declined: true, available: true))
        #expect(!HealthBootstrap.shouldRequest(introDone: true, declined: false, available: false))
        #expect(HealthBootstrap.shouldRequest(introDone: true, declined: false, available: true))
    }

    @Test func anAppleHealthAnswerFromAnAccountThatLeftDoesNotFinishTheIntro() async {
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health)
        let intro = HealthOnboardingViewModel(env: env) { _ in }

        // Make the owner check fail at the point where the asynchronous iOS request has answered.
        await intro.connect(isCurrent: { health.authorizationRequests == 0 })
        #expect(health.authorizationRequests == 1)
        #expect(health.accessStatusReads == 0)
        #expect(!env.settings.healthIntroDone)
    }
}
