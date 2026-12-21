import GameplayKit
import Observation
import SwiftUI
import UIKit

// MARK: - Apple Health

/// After sign-in: what RYFT reads from Apple Health, why, and where it goes.
/// Continue asks iOS. After deferring, Today and Profile can ask later.
struct HealthPermissionView: View {
    @Environment(\.appEnvironment) private var env
    /// Previews and tests: the busy state, which the model only enters while the system sheet is up.
    var showsBusy = false
    var progress: FirstRunProgress?
    var back: (() -> Void)?
    /// Continue or Not now, for the coordinator (`OnboardingCoordinator.healthIntroAnswered`: the first run's result and
    /// slot). RootView passes it; previews and screenshots answer nobody.
    var answered: @MainActor (OnboardingStepResult) -> Void = { _ in }

    var body: some View {
        HealthPermissionScreen(model: HealthOnboardingViewModel(env: env, answered: answered), showsBusy: showsBusy,
                               progress: progress, back: back)
    }
}

/// "Connect Apple Health" as a state machine (`HealthOnboardingMachine`): explain →
/// requesting → granted → firstSync, or denied ("Not now", or the request failed).
/// Both ends finish the intro. Deferring it keeps automatic Apple Health work paused.
@MainActor
@Observable
final class HealthOnboardingViewModel {
    private let env: AppEnvironment
    private(set) var phase: HealthOnboardingPhase = .explain
    @ObservationIgnored private var machine: GKTableMachine<HealthOnboardingPhase>!
    @ObservationIgnored private let answered: @MainActor (OnboardingStepResult) -> Void

    init(env: AppEnvironment, answered: @escaping @MainActor (OnboardingStepResult) -> Void) {
        self.env = env
        self.answered = answered
        resetMachine()
    }

    private func resetMachine() {
        phase = .explain
        machine = HealthOnboardingMachine.make { [weak self] to, _ in
            self?.phase = to
            if to == .denied || to == .firstSync { self?.env.settings.healthIntroDone = true }
        }
    }

    var isRequesting: Bool { phase == .requesting }

    /// The system sheet. HealthKit never says what was allowed for reading, only that it was answered.
    func connect(isCurrent: () -> Bool = { true }) async {
        guard isCurrent(), machine.enter(.requesting) else { return }
        // The step's result goes through the coordinator: only a first run's answer is one (Codex r1, finding 4).
        answered(.continued)
        do {
            env.analytics.track(.healthAccessRequested)
            try await env.health.requestAuthorization()
            guard isCurrent() else { return }
            let answered = await env.health.accessStatus() != .notAsked
            guard isCurrent() else { return }
            machine.enter(answered ? .granted : .denied)
        } catch {
            guard isCurrent() else { return }
            machine.enter(.denied)
        }
        if phase == .granted { machine.enter(.firstSync) }
    }

    func notNow() {
        guard phase == .explain else { return }
        answered(.skipped)
        env.settings.healthIntroDeclined = true
        machine.enter(.denied)
    }

    /// Direction keeps the step open until iOS confirms the request, or the user explicitly defers it.
    func connect(direction: OnboardingCoordinator, isCurrent: () -> Bool = { true }) async {
        guard isCurrent(), machine.enter(.requesting) else { return }
        let owner = AccountBinding(env)
        direction.beginDirectionHealth(owner: owner)
        let access: HealthAccess
        do {
            env.analytics.track(.healthAccessRequested)
            try await env.health.requestAuthorization()
            guard isCurrent(), owner.isCurrent(in: env) else { return }
            access = await env.health.accessStatus()
        } catch {
            access = .notAsked
        }
        guard isCurrent(), owner.isCurrent(in: env) else { return }
        guard access == .asked else {
            // Leave both choices available. Only an explicit Not now is a deferral.
            direction.abandonDirectionHealth(owner: owner)
            resetMachine()
            return
        }
        machine.enter(.granted)
        answered(.continued)
        machine.enter(.firstSync)
    }

    func notNowForDirection() {
        guard phase == .explain else { return }
        env.settings.healthIntroDeclined = true
        answered(.skipped)
        machine.enter(.denied)
    }
}

/// Nocturne (PR 6 A §A-10): the lock-up row, the 72 pt outline mark (its pulse drawn once), the title, the lead, the four
/// points as a card and the policy link; Continue (busy while the system sheet is up: the pill's spinner, the title stays) and
/// Not now pinned under the page.
private struct HealthPermissionScreen: View {
    @State var model: HealthOnboardingViewModel
    let showsBusy: Bool
    let progress: FirstRunProgress?
    let back: (() -> Void)?
    @State private var legal: LegalPage?

    private var isBusy: Bool { model.isRequesting || showsBusy }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    FirstRunHeader(progress: progress, back: back, backDisabled: isBusy)
                    if back == nil {
                        HealthIllustration()
                            .accessibilityHidden(true)
                    }
                    ScreenHeaderTitle(text: Text("Connect Apple Health"))
                        .padding(.top, back == nil ? HealthPermissionSpec.titleGap : 0)
                        .accessibilitySortPriority(2)
                }
                .accessibilityElement(children: .contain)
                if back != nil {
                    HealthIllustration()
                        .accessibilityHidden(true)
                        .padding(.top, HealthPermissionSpec.titleGap)
                }
                Text("RYFT turns what your watch writes to Apple Health into recovery, strain and sleep scores.")
                    .font(.ryft(.body))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, OnboardingSpec.leadGap)
                GroupedCard {
                    OnboardingPoint(symbol: "waveform.path.ecg", title: "What RYFT reads",
                                    text: "Heart rate, HRV, resting heart rate, breathing rate, blood oxygen, VO₂ max, steps, active energy, sleep and workouts. RYFT writes nothing to Apple Health unless you turn on saving strength workouts.")
                    OnboardingPoint(symbol: "server.rack", title: "Where it goes",
                                    text: "To your RYFT account, where the scores are calculated. Never used for advertising, never sold.")
                    OnboardingPoint(symbol: "hand.raised", title: "You decide",
                                    text: "You can change what RYFT reads later in the Health app, and delete your account and data in Profile.")
                    OnboardingPoint(symbol: "switch.2", title: "On the next screen",
                                    text: "iOS lists the data types RYFT can read. Tap Turn On All. If you switch any off, some scores stay empty, and RYFT can't see which ones you refused.")
                        .accessibilityIdentifier("health.nextScreen")
                }
                .padding(.top, HealthPermissionSpec.pointsGap)
                Button { legal = .privacy } label: { Text("Privacy Policy") }
                    .ryftLink()
                    .padding(.top, HealthPermissionSpec.linkGap)
                    .accessibilityIdentifier("health.privacy")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(maxWidth: OnboardingSpec.maxWidth)
            .padding(.horizontal, Theme.Metrics.screenPadding)
            .padding(.bottom, OnboardingSpec.bottomPadding)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .pinnedBar {
            PillButton(Text("Continue"), busy: isBusy) {
                await model.connect()
            }
            .accessibilityIdentifier("health.continue")
            LaterButton(title: "Not now") { model.notNow() }
                .disabled(isBusy)
                .accessibilityIdentifier("health.notNow")
        }
        .safariSheet($legal)
    }
}

/// Connect Apple Health's numbers (A §A-10); the frame is the onboarding steps' (`OnboardingSpec`).
enum HealthPermissionSpec {
    /// The mark → the title 20; the lead → the points 20; the card → the policy link 4.
    static let titleGap: CGFloat = 20, pointsGap: CGFloat = 20, linkGap: CGFloat = 4
}

enum HealthLinks {
    /// The Health app (its Apps list holds RYFT's permissions); Settings if Health is missing.
    @MainActor
    static func open(with openURL: OpenURLAction) {
        if let health = URL(string: "x-apple-health://"), UIApplication.shared.canOpenURL(health) {
            openURL(health)
        } else if let settings = URL(string: UIApplication.openSettingsURLString) {
            openURL(settings)
        }
    }
}

// Dark only (NOCTURNE_STYLE §1).
#Preview("Connect Apple Health") {
    HealthPermissionView(progress: FirstRunProgress(step: 5, count: 7), back: {})
        .environment(\.appEnvironment, .test())
        .preferredColorScheme(.dark)
}

#Preview("Connect Apple Health · busy") {
    HealthPermissionView(showsBusy: true)
        .environment(\.appEnvironment, .test())
        .preferredColorScheme(.dark)
}

#Preview("Connect Apple Health · AX3") {
    HealthPermissionView(progress: FirstRunProgress(step: 5, count: 7), back: {})
        .environment(\.appEnvironment, .test())
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
