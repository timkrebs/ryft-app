import SwiftUI
import Testing
import UserNotifications
@testable import Ryft

@Suite("First run notification primer")
@MainActor
struct NotificationPrimerTests {
    @Test(.timeLimit(.minutes(1)), arguments: ["notifications.notNow", "notifications.continue"], [false, true])
    func aPrimerAnswerKeepsTheTodayCardOutOfTheSameRun(button: String, grants: Bool) async throws {
        let notifier = MockNotifier()
        notifier.grants = grants
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(notifier: notifier, flags: [.pushEnabled: true, .analyticsEnabled: true], analyticsSink: sink)
        (env.flags as? StaticFlags)?.analytics = AnalyticsFixture.config
        env.analytics.setOptIn(true)
        #expect(env.analytics.running != nil)
        let push = PushRegistrar(env: env, apiStatus: APIStatus())
        await push.readAuthorizationStatus()
        push.syncSucceeded()
        let state = AppState(env: env)
        let sync = SyncService(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock)
        let today = TodayViewModel(state: state, sync: sync, coordinator: coordinator, push: push)
        #expect(today.showsPushPrompt)

        let primer = NotificationPrimer(style: .screen, push: push).environment(\.appEnvironment, env)
        try await HostedWindow.run(width: 390, height: 1000, primer) { w in
            try await w.wait("the primer action") { w.nodes().contains { $0.identifier == button } }
            let action = try #require(w.nodes().first { $0.identifier == button })
            #expect(action.activate())
            try await w.wait("the answer") { !push.primerDue && !today.showsPushPrompt }
            let continued = button == "notifications.continue"
            #expect(notifier.authorizationPrompts == (continued ? 1 : 0))
            #expect(push.status == (continued ? (grants ? .authorized : .denied) : .notDetermined))
        }

        let relaunched = PushRegistrar(env: env, apiStatus: APIStatus())
        await relaunched.readAuthorizationStatus()
        #expect(!relaunched.primerDue && !relaunched.showsPrePrompt)
        // The step result is tracked but no published policy version names it, so it never reaches the sink; a grant
        // still sends the existing, named `feature_used.notifications_allowed`.
        let granted = button == "notifications.continue" && grants
        #expect(sink.captures.map(\.name) == (granted ? ["feature_used"] : []))
    }

    @Test(arguments: [false, true], [UNAuthorizationStatus.notDetermined, .provisional, .authorized, .denied, .ephemeral])
    func thePlanIncludesThePrimerOnlyWhilePushIsEnabledAndIOSCanAsk(enabled: Bool, status: UNAuthorizationStatus) async {
        let notifier = MockNotifier()
        notifier.status = status
        // Analytics' step and "What do you wear?" (on by default since the public beta) would come first.
        let env = AppEnvironment.test(notifier: notifier, flags: [.pushEnabled: enabled, .analyticsEnabled: false,
                                                                  .devicesSetup: false], online: false)
        let state = AppState(env: env)
        var user = MockData.user
        user.birthYear = 1990
        user.consent = Consent(policyVersion: "1", grantedAt: env.clock.now())
        state.user = user
        let apiStatus = APIStatus()
        let push = PushRegistrar(env: env, apiStatus: apiStatus)
        let onboarding = OnboardingCoordinator(state: state, apiStatus: apiStatus, push: push) {}
        await onboarding.check()

        let due = enabled && status == .notDetermined
        #expect(onboarding.firstRunPlan?.steps.contains(.notifications) == due)
        #expect(onboarding.showsNotificationsStep == due)
        #expect(notifier.authorizationPrompts == 0)
    }

    @Test(arguments: [false, true], [[], ["apple_watch"], ["garmin"]])
    func countsCombineTheInviteGateTrackerAndOptionalPrompts(invite: Bool, trackers: [String]) {
        let facts = OnboardingCoordinator.Facts(userKnown: true, betaAccess: false,
                                                serverGate: invite ? .inviteRequired : nil, devicesSetup: true)
        for analytics in [false, true] {
            for push in [false, true] {
                // The coordinator's `isDue`, per step: its four from the facts, then the prompts and the setup.
                let flow = Set(OnboardingCoordinator.missing(facts).map(FirstRunStep.init))
                let selected = FirstRunPlan.make(shown: []) { step in
                    switch step {
                    case .invite, .consent, .aboutYou, .wear: flow.contains(step)
                    case .analytics: analytics
                    case .crashReports: false
                    case .health: true
                    case .notifications: push
                    case .trackerSetup: trackers == ["garmin"]
                    }
                }
                let baseCount = invite ? 5 : 4
                #expect(selected.steps.count == baseCount + (analytics ? 1 : 0) + (push ? 1 : 0) + (trackers == ["garmin"] ? 1 : 0))
                #expect(selected.steps.contains(.notifications) == push)
                if push, trackers == ["garmin"] {
                    #expect(selected.steps.suffix(2).elementsEqual([.notifications, .trackerSetup]))
                }
            }
        }
    }

    // MARK: the step's slot when `push.enabled` changes mid-run (Codex r1, finding 3)

    /// A first run with consent, About you, Wear and Apple Health due, iOS never asked about notifications, `push.enabled`
    /// as given. The flags are the environment's own, so a test can turn one as the flags' refresh would.
    private func firstRun(push enabled: Bool, user known: Bool = true)
        async throws -> (OnboardingCoordinator, AppEnvironment, StaticFlags, MockNotifier) {
        let notifier = MockNotifier()
        let health = MockHealthStore()
        health.access = .notAsked
        let env = AppEnvironment.test(health: health, notifier: notifier,
                                      flags: [.pushEnabled: enabled, .devicesSetup: true], online: false)
        let flags = try #require(env.flags as? StaticFlags)
        let state = AppState(env: env)
        if known {
            var user = MockData.user
            user.birthYear = nil
            user.consent = nil
            state.user = user
        }
        let apiStatus = APIStatus()
        let push = PushRegistrar(env: env, apiStatus: apiStatus)
        let onboarding = OnboardingCoordinator(state: state, apiStatus: apiStatus, push: push) {}
        await onboarding.check()
        return (onboarding, env, flags, notifier)
    }

    /// Consent and About you put off, Garmin picked: the run up to Apple Health, as RootView shows it.
    private func walkToHealth(_ model: OnboardingCoordinator) {
        model.firstRunScreenShown(model.firstRunScreen)
        model.later(.consent)
        model.firstRunScreenShown(model.firstRunScreen)
        model.later(.aboutYou)
        model.firstRunScreenShown(model.firstRunScreen)
        model.answerWear(["garmin"])
    }

    @Test func aPrimerDueLateGetsItsNumberInScreenOrder() async throws {
        let (model, env, flags, _) = try await firstRun(push: false)
        walkToHealth(model)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .trackerSetup])

        // `push.enabled` turns on after /me: the primer is counted between Apple Health and tracker setup.
        flags.overrides[.pushEnabled] = true
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .notifications, .trackerSetup])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 6))
        model.firstRunScreenShown(model.firstRunScreen)
        HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
        #expect(model.firstRunScreen == .notifications && model.showsNotificationsStep)
        #expect(model.progress(for: .notifications) == FirstRunProgress(step: 5, count: 6))
        #expect(model.progress(for: .trackerSetup) == FirstRunProgress(step: 6, count: 6))
    }

    /// Codex r3: `push.enabled` turns on while tracker setup shows unanswered as Step 5 of 5. The primer waits behind it
    /// (routing and the count share the order), so the numbers on screen go 5, then 6, never back to 5.
    @Test func aPrimerDueLateWaitsBehindTheUnansweredScreen() async throws {
        let (model, env, flags, _) = try await firstRun(push: false)
        walkToHealth(model)
        model.firstRunScreenShown(model.firstRunScreen)
        HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
        #expect(model.firstRunScreen == .trackerSetup)
        model.firstRunScreenShown(model.firstRunScreen) // RootView's onChange
        var shown = [try #require(model.progress(for: .trackerSetup))]

        flags.overrides[.pushEnabled] = true
        #expect(!model.showsNotificationsStep, "the primer doesn't take the screen from the unanswered setup")
        #expect(model.firstRunScreen == .trackerSetup)
        shown.append(try #require(model.progress(for: .trackerSetup)))

        model.finishTrackerSetup(later: false)
        #expect(model.firstRunScreen == .notifications && model.showsNotificationsStep)
        model.firstRunScreenShown(model.firstRunScreen)
        shown.append(try #require(model.progress(for: .notifications)))

        #expect(shown.map(\.step) == [5, 5, 6], "the step on screen never goes back")
        #expect(shown.last == FirstRunProgress(step: 6, count: 6))
    }

    @Test func aPrimerNoLongerDueBeforeItsScreenLeavesTheCount() async throws {
        let (model, _, flags, _) = try await firstRun(push: true)
        walkToHealth(model)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .notifications, .trackerSetup])
        #expect(model.progress(for: .health) == FirstRunProgress(step: 4, count: 6))

        flags.overrides[.pushEnabled] = false
        #expect(!model.showsNotificationsStep)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .trackerSetup])
        #expect(model.progress(for: .trackerSetup) == FirstRunProgress(step: 5, count: 5))
    }

    @Test func aPrimerAlreadyShownKeepsItsSlot() async throws {
        let (model, env, flags, _) = try await firstRun(push: true)
        walkToHealth(model)
        model.firstRunScreenShown(model.firstRunScreen)
        HealthOnboardingViewModel(env: env, answered: model.healthIntroAnswered).notNow()
        #expect(model.firstRunScreen == .notifications)
        model.firstRunScreenShown(model.firstRunScreen) // RootView's onChange
        #expect(model.progress(for: .notifications) == FirstRunProgress(step: 5, count: 6))

        // Off while the primer is on screen: the route moves on, the primer keeps the number it showed.
        flags.overrides[.pushEnabled] = false
        #expect(model.firstRunScreen == .trackerSetup)
        #expect(model.firstRunPlan?.steps == [.consent, .aboutYou, .wear, .health, .notifications, .trackerSetup])
        #expect(model.progress(for: .trackerSetup) == FirstRunProgress(step: 6, count: 6))
    }

    /// iOS's notification status is read once for the run, before the count needs it, not on every check: also while
    /// no /me is known yet (the count waits for it).
    @Test(arguments: [true, false])
    func theFirstRunReadsTheNotificationStatusOnce(userKnown: Bool) async throws {
        let (model, _, _, notifier) = try await firstRun(push: true, user: userKnown)
        #expect(notifier.statusReads == 1)
        await model.check(force: true)
        await model.check(force: true)
        #expect(notifier.statusReads == 1, "not on every check")
        #expect(model.isDue(.notifications), "read before the count needs it")
    }

    @Test(arguments: ["en", "de"])
    func laterPrimerWording(_ language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let german = language == "de"
        func text(_ key: String) -> String {
            bundle.localizedString(forKey: key, value: german ? "MISSING" : key, table: nil)
        }

        #expect(text("Would you like notifications?") == (german ? "Möchtest du Mitteilungen erhalten?" : "Would you like notifications?"))
        #expect(text("iOS will ask for permission next") == (german ? "Gleich fragt iOS nach deiner Erlaubnis" : "iOS will ask for permission next"))
        let title = text("Your morning scores are ready")
        let message = text("See how well you recovered overnight in RYFT.")
        #expect(title == (german ? "Deine Morgenwerte sind da" : "Your morning scores are ready"))
        #expect(message == (german ? "In RYFT siehst du, wie gut du dich über Nacht erholt hast." : "See how well you recovered overnight in RYFT."))
        if Bundle.main.preferredLocalizations.first == language {
            #expect(NotificationPrimerExample.title == title)
            #expect(NotificationPrimerExample.message == message)
        }
    }

    @Test func theMorningExampleContainsNoNumbers() {
        let hasDigit = { (text: String) in text.contains { $0.isNumber } }
        #expect(!hasDigit(NotificationPrimerExample.title))
        #expect(!hasDigit(NotificationPrimerExample.message))
    }
}
