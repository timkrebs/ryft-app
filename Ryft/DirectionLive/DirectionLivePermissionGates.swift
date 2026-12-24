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
    @Environment(\.locale) private var locale
    @State private var operation: NotificationPrimerModel
    @State private var edits: [NotificationCategory: Bool] = [:]
    @State private var committing = false
    @State private var failed = false
    private let preferences: NotificationSettingsViewModel?
    let back: (() -> Void)?
    let isCurrent: () -> Bool
    let firstRun: Bool

    init(push: PushRegistrar, back: (() -> Void)? = nil,
         isCurrent: @escaping () -> Bool, firstRun: Bool = true, preferences: NotificationSettingsViewModel? = nil) {
        self.preferences = preferences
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
        if firstRun, let preferences {
            setup(preferences)
        } else if firstRun { gate } else { gate.card }
    }

    private func setup(_ preferences: NotificationSettingsViewModel) -> some View {
        let busy = committing || preferences.saving || operation.isAsking
        let categories = preferences.switchCategories
        let anySelected = categories.contains { edits[$0] ?? preferences.isOn($0) }
        return DirectionOnboardingFrame(route: .notifications, lead: Text("dawn_push_intro", tableName: "Direction"),
                                        back: back, backDisabled: busy, headingID: "direction.gate.heading") {
            VStack(spacing: DirectionOnboardingMetrics.rowGap) {
                if categories.contains(.morningScore) {
                    DirectionCard {
                        DirectionSetupRow(icon: .sun, tint: DirectionColor.volt, title: "dawn_push_example", detail: "dawn_push_morning")
                            .padding(.horizontal, DirectionSpacing.cardPadding)
                    }
                    .accessibilityIdentifier("notifications.example")
                }
                ForEach(categories) { category in
                    let selected = edits[category] ?? preferences.isOn(category)
                    let title = DirectionDetailFormat.text("dawn_push_" + category.rawValue.lowercased(), locale: locale)
                    DirectionSelectRow(text: Text(String(title)),
                                       kind: .check, selected: selected) {
                        failed = false
                        edits[category] = !selected
                    }
                    .disabled(busy)
                    .accessibilityIdentifier("notifications.category." + category.rawValue)
                }
                if failed { DirectionGateNote(text: Text("dawn_push_failed", tableName: "Direction")) }
            }
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionActionButton(text: anySelected ? Text("turn_on_notifications", tableName: "Direction") : DirectionGateCopy.continueTitle,
                                      fill: DirectionColor.scoreSurface, ink: DirectionColor.pure, busy: busy) {
                    guard !busy, canAnswer else { return }
                    committing = true
                    Task {
                        defer { committing = false }
                        guard canAnswer else { return }
                        let saved = await preferences.applyPrimer(edits)
                        guard canAnswer else { return }
                        guard saved, preferences.switchCategories.contains(where: { preferences.isOn($0) }) == anySelected else {
                            failed = true
                            return
                        }
                        if anySelected {
                            await operation.allow(in: env, firstRun: true)
                        } else {
                            operation.notNow(in: env, firstRun: true)
                        }
                    }
                }
                .accessibilityHint(anySelected ? Text("iOS will ask for permission next") : Text(verbatim: ""))
                .accessibilityIdentifier("notifications.continue")
                DirectionQuietButton("not_now") {
                    if !busy, canAnswer { operation.notNow(in: env, firstRun: true) }
                }
                .disabled(busy)
                .accessibilityIdentifier("notifications.notNow")
            }
        }
    }
}
