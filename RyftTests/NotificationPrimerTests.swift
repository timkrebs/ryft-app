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
        let env = AppEnvironment.test(notifier: notifier, flags: [.pushEnabled: enabled], online: false)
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

    @Test func theMorningExampleContainsNoNumbers() {
        let hasDigit = { (text: String) in text.contains { $0.isNumber } }
        #expect(!hasDigit(NotificationPrimerExample.title))
        #expect(!hasDigit(NotificationPrimerExample.message))
    }
}
