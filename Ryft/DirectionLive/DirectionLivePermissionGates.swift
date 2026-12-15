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
    @State private var operation: HealthOnboardingViewModel
    @State private var legal: LegalPage?
    let back: (() -> Void)?
    let isCurrent: () -> Bool

    init(env: AppEnvironment, back: (() -> Void)?, isCurrent: @escaping () -> Bool,
         answer: @escaping @MainActor (OnboardingStepResult) -> Void) {
        self.back = back
        self.isCurrent = isCurrent
        _operation = State(initialValue: HealthOnboardingViewModel(env: env, answered: answer))
    }

    var body: some View {
        DirectionHealthGate(header: .init(route: .appleHealth, back: back, busy: operation.isRequesting),
                            title: Text("allow_access_to_apple_health", tableName: "Direction"),
                            lead: Text("ryft_reads_your_data_to_build_your_scores_on", tableName: "Direction"),
                            points: DirectionGateCopy.healthPoints, policy: Text("Privacy Policy"),
                            continueTitle: DirectionGateCopy.continueTitle, notNowTitle: DirectionGateCopy.notNowTitle,
                            busy: operation.isRequesting, openPolicy: { if isCurrent() { legal = .privacy } },
                            connect: { Task { await operation.connect(isCurrent: isCurrent) } },
                            notNow: { if isCurrent() { operation.notNow() } })
            .safariSheet($legal)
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

    var body: some View {
        let gate = DirectionNotificationsGate(
            header: .init(route: .notifications, back: back, busy: operation.isAsking, sheet: !firstRun, dismissible: false),
            title: firstRun ? Text("stay_on_top_of_your_day", tableName: "Direction") : Text("Hear from RYFT when it matters"),
            lead: Text("RYFT can tell you when your morning score is ready, and when your data stops syncing. You choose which in Profile."),
            note: Text("An example. What your lock screen shows follows your iOS setting for previews. Change what RYFT sends in Profile → Notifications."),
            continueTitle: firstRun ? Text("turn_on_notifications", tableName: "Direction") : DirectionGateCopy.continueTitle,
            notNowTitle: DirectionGateCopy.notNowTitle, permissionHint: Text("iOS asks next"),
            busy: operation.isAsking, allow: {
                Task { if isCurrent() { await operation.allow(in: env, firstRun: firstRun) } }
            }, notNow: {
                if isCurrent() { operation.notNow(in: env, firstRun: firstRun) }
            }) {
                if firstRun {
                    VStack(spacing: DirectionOnboardingMetrics.sampleGap) {
                        DirectionNotificationPreview("recovery_is_ready", message: String(localized: "Open RYFT to see your morning score."),
                                                     time: "now", monogram: DirectionDetailFormat.text("ryft_monogram"),
                                                     monogramTop: DirectionOnboardingMetrics.notificationMonogramTop)
                        DirectionNotificationPreview("sync_details", message: String(localized: "Check when your data last synced."),
                                                     time: "now", monogram: DirectionDetailFormat.text("ryft_monogram"),
                                                     monogramTop: DirectionOnboardingMetrics.notificationMonogramTop)
                    }
                } else {
                    NotificationPrimerExample.mock(style: .card, on: env.clock.now())
                }
            }
        if firstRun { gate } else { gate.card }
    }
}
