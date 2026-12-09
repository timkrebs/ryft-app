import Observation
import SwiftUI

@MainActor
@Observable
final class NotificationPrimerModel {
    private let push: PushRegistrar
    private(set) var isAsking = false

    init(push: PushRegistrar) { self.push = push }

    func allow(in env: AppEnvironment, firstRun: Bool) async {
        guard !isAsking, firstRun ? push.showsPrimer : push.showsPrePrompt else { return }
        let binding = AccountBinding(env)
        let analyticsPeriod = firstRun ? env.analytics.deferredPeriod(for: .onboardingStepResult(.notifications, .allowed)) : nil
        isAsking = true
        defer { isAsking = false }
        let status = await push.accept()
        guard binding.isCurrent(in: env), let status else { return }

        // If iOS failed to prompt, keep Today's retry on the same schedule as a deferral.
        if status == .notDetermined { push.dismissPrompt() }
        if firstRun {
            let allowed = PushRegistrar.allowsNotifications(status)
            env.analytics.track(.onboardingStepResult(.notifications, allowed ? .allowed : .notAllowed),
                                deferredFrom: analyticsPeriod)
            push.markPrimerAnswered()
        }
    }

    func notNow(in env: AppEnvironment, firstRun: Bool) {
        guard !isAsking, firstRun ? push.showsPrimer : push.showsPrePrompt else { return }
        push.dismissPrompt()
        if firstRun {
            if env.analytics.optIn == .optedIn { env.analytics.track(.onboardingStepResult(.notifications, .skipped)) }
            push.markPrimerAnswered()
        }
    }
}

/// One example and one answer flow, shared by onboarding and Today's second chance.
struct NotificationPrimer: View {
    enum Style { case screen, card }

    let style: Style
    var progress: FirstRunProgress?
    var back: (() -> Void)?
    var showsBusy = false
    @State private var model: NotificationPrimerModel
    @Environment(\.appEnvironment) private var env

    init(style: Style, push: PushRegistrar, progress: FirstRunProgress? = nil, back: (() -> Void)? = nil, showsBusy: Bool = false) {
        self.style = style
        self.progress = progress
        self.back = back
        self.showsBusy = showsBusy
        _model = State(initialValue: NotificationPrimerModel(push: push))
    }

    private var title: Text { Text("Hear from RYFT when it matters") }
    private var isScreen: Bool { style == .screen }
    private var isBusy: Bool { model.isAsking || showsBusy }

    var body: some View {
        if isScreen {
            OnboardingScreen(title: title,
                             lead: Text("RYFT can tell you when your morning score is ready, and when your data stops syncing. You choose which in Profile."),
                             showsLockup: true, dismissible: false, progress: progress, back: back, backDisabled: isBusy) {
                example
            }
            .pinnedBar { actions }
        } else {
            Card {
                VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
                    Label { title } icon: { Image(systemName: "bell.badge") }
                        .font(.ryft(.headline))
                        .accessibilityAddTraits(.isHeader)
                    example
                    VStack(spacing: OnboardingSpec.quietGap) { actions }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("push.prePrompt")
        }
    }

    private var example: some View {
        VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
            NotificationPrimerExample.mock(style: isScreen ? .phone : .card, on: env.clock.now())
                .accessibilityIdentifier("notifications.example")
            Text("An example. What your lock screen shows follows your iOS setting for previews. Change what RYFT sends in Profile → Notifications.")
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var actions: some View {
        PillButton(Text("Continue"), busy: isBusy) { await model.allow(in: env, firstRun: isScreen) }
            .accessibilityHint(Text("iOS asks next"))
            .accessibilityIdentifier(isScreen ? "notifications.continue" : "push.continue")
        LaterButton(title: "Not now") { model.notNow(in: env, firstRun: isScreen) }
            .disabled(isBusy)
            .accessibilityIdentifier(isScreen ? "notifications.notNow" : "push.notNow")
    }
}

@MainActor
private func primerPreview(style: NotificationPrimer.Style = .screen, busy: Bool = false,
                           size: DynamicTypeSize = .large) -> some View {
    let env = AppEnvironment.test(flags: [.pushEnabled: true])
    let back: (() -> Void)? = style == .screen ? {} : nil
    return NotificationPrimer(style: style, push: PushRegistrar(env: env),
                              progress: style == .screen ? FirstRunProgress(step: 6, count: 8) : nil, back: back, showsBusy: busy)
        .environment(\.appEnvironment, env)
        .background(Theme.background)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(size)
}

#Preview("Notification primer") { primerPreview() }
#Preview("Notification primer · busy") { primerPreview(busy: true) }
#Preview("Notification primer · AX3") { primerPreview(size: .accessibility3) }
#Preview("Notification primer · AX5") { primerPreview(size: .accessibility5) }
#Preview("Notification primer · Today") { primerPreview(style: .card) }
#Preview("Notification primer · Today AX3") { primerPreview(style: .card, size: .accessibility3) }
