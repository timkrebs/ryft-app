import SwiftUI

struct DirectionLiveAnalytics: View {
    @Environment(\.appEnvironment) private var env
    @State private var legal: LegalPage?
    let header: DirectionGateHeader
    let isCurrent: () -> Bool
    let answer: (Bool) -> Void

    var body: some View {
        DirectionAnalyticsGate(header: header, title: Text("Share usage analytics?"),
                               lead: Text("This is separate from your health-data consent. It stays off unless you say yes."),
                               points: DirectionGateCopy.analyticsPoints, privacyNote: DirectionGateCopy.privacyNote,
                               policy: Text("Privacy Policy"), share: Text("Share usage analytics"), decline: DirectionGateCopy.notNowTitle,
                               openPolicy: {
                                   guard isCurrent() else { return }
                                   legal = env.consent.policyURL.flatMap(URL.init(string:)).flatMap(LegalPage.init(url:)) ?? .privacy
                               }, answer: answer)
            .safariSheet($legal)
    }
}

struct DirectionLiveHealth: View {
    @Environment(ScreenModels.self) private var screens
    @State private var operation: HealthOnboardingViewModel
    let back: (() -> Void)?
    let isCurrent: () -> Bool

    init(env: AppEnvironment, back: (() -> Void)?, isCurrent: @escaping () -> Bool,
         answer: @escaping @MainActor (OnboardingStepResult) -> Void) {
        self.back = back
        self.isCurrent = isCurrent
        _operation = State(initialValue: HealthOnboardingViewModel(env: env, answered: answer))
    }

    var body: some View {
        DirectionHealthGate(header: .init(route: .appleHealth, back: back, busy: operation.isRequesting), busy: operation.isRequesting) {
            Task { await operation.connect(direction: screens.onboarding, isCurrent: isCurrent) }
        } notNow: {
            if isCurrent() { operation.notNowForDirection() }
        }
    }
}

struct DirectionLiveNotifications: View {
    @Environment(\.appEnvironment) private var env
    @State private var operation: NotificationPrimerModel
    let back: (() -> Void)?
    let isCurrent: () -> Bool
    let firstRun: Bool

    init(push: PushRegistrar, back: (() -> Void)? = nil,
         isCurrent: @escaping () -> Bool, firstRun: Bool = true) {
        self.back = back
        self.isCurrent = isCurrent
        self.firstRun = firstRun
        _operation = State(initialValue: NotificationPrimerModel(push: push))
    }

    private var canAnswer: Bool {
        isCurrent() && env.flags.isOn(.pushEnabled) && env.flags.newest(.pushEnabled)
    }

    var body: some View {
        let gate = DirectionNotificationsGate(
            header: .init(route: .notifications, back: back, busy: operation.isAsking, sheet: !firstRun, dismissible: false),
            title: Text("Would you like notifications?"),
            note: Text("Here’s how notifications can look. Your iOS preview settings control what appears on the Lock Screen. Choose what RYFT sends in Profile → Notifications."),
            continueTitle: firstRun ? Text("turn_on_notifications", tableName: "Direction") : DirectionGateCopy.continueTitle,
            notNowTitle: firstRun ? Text("not_now", tableName: "Direction") : DirectionGateCopy.notNowTitle,
            permissionHint: Text("iOS will ask for permission next"),
            busy: operation.isAsking, allow: {
                Task {
                    if canAnswer {
                        await operation.allow(in: env, firstRun: firstRun)
                    }
                }
            }, notNow: {
                if canAnswer { operation.notNow(in: env, firstRun: firstRun) }
            }) {
                if firstRun {
                    DirectionNotificationLockScreen(now: env.clock.now())
                } else {
                    NotificationPrimerExample.mock(style: .card, on: env.clock.now())
                }
            }
        if firstRun { gate } else { gate.card }
    }
}
