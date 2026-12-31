import AuthenticationServices
import SwiftUI

struct DirectionLiveSignIn: View {
    @Environment(AuthService.self) private var auth
    @Environment(ScreenModels.self) private var screens: ScreenModels?
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.launchCoversRoot) private var launchCoversRoot
    @State private var legal: LegalPage?
    @State private var attempt: DawnAttempt

    init(showsAccount: Bool = false) {
        _attempt = State(initialValue: DawnAttempt(path: showsAccount ? [.existing] : []))
    }

    private var busy: Bool { attempt.busy || auth.isWorking || auth.isLeaving || auth.isSignedIn }
    private var path: Binding<[DawnAttempt.Step]> {
        Binding(get: { attempt.path }, set: { update in
            guard !busy, attempt.path.starts(with: update) else { return }
            attempt.path = update
        })
    }

    var body: some View {
        NavigationStack(path: path) {
            welcome
            .environment(\.directionPageVisible, attempt.path.isEmpty && !launchCoversRoot)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DawnAttempt.Step.self) { step in
                page(step)
                    .environment(\.directionPageVisible, attempt.path.last == step && legal == nil && !busy)
                    .background { DirectionBackSwipe().allowsHitTesting(false) }
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
        .safariSheet($legal)
        .onChange(of: attempt.path, initial: true) { previous, current in
            if (previous.last == .signup && current.last != .signup) || current.last == .existing {
                screens?.onboarding.discardDirectionPreview()
            }
            if previous != current && !auth.isSignedIn { auth.errorMessage = nil }
        }
    }

    @ViewBuilder private var welcome: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-RyftCompanions") {
            DawnWelcome(initial: attempt.kind, choose: begin, login: login)
        } else {
            standardWelcome
        }
        #else
        standardWelcome
        #endif
    }

    private var standardWelcome: some View {
        DirectionOnboardingFrame(route: .welcome) {
            DirectionOnboardingWelcome(visible: attempt.path.isEmpty && !launchCoversRoot)
        } actions: {
            VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                DirectionPrimaryButton("get_started") { begin(nil) }
                    .accessibilityIdentifier("direction.welcome.getStarted")
                DirectionQuietButton("i_have_an_account", action: login)
                    .accessibilityIdentifier("direction.welcome.existingAccount")
            }
        }
    }

    private func begin(_ kind: CompanionKind?) {
        guard !busy, attempt.path.isEmpty else { return }
        screens?.onboarding.discardDirectionPreview()
        withTransaction(\.disablesAnimations, reduceMotion) { attempt.begin(kind) }
    }

    private func login() {
        if attempt.path.isEmpty { switchEntry(existing: true) }
    }

    @ViewBuilder private func page(_ step: DawnAttempt.Step) -> some View {
        switch step {
        case .goal:
            DawnGoalPage(kind: attempt.kind, goal: $attempt.goal, next: { advance(step) },
                         back: { back(step) }, deferGoal: { advance(step, skip: true) })
        #if DEBUG
        case .lesson:
            if let kind = attempt.kind {
                DawnXPPage(kind: kind, goal: attempt.goal, stages: { advance(step) },
                           signup: { advance(step, skip: true) }, back: { back(step) })
            }
        case .forms:
            if let kind = attempt.kind {
                DawnStagesPage(kind: kind, goal: attempt.goal, change: {
                    guard !busy, attempt.path.last == step else { return }
                    withTransaction(\.disablesAnimations, reduceMotion) { attempt.path = [] }
                }, signup: { advance(step) }, back: { back(step) })
            }
        #endif
        case .signup, .existing:
            DawnAccount(existing: step == .existing, kind: step == .existing ? nil : attempt.kind, busy: busy,
                        notice: auth.signOutNotice, error: auth.errorMessage ?? SupabaseConfig.problem,
                        steps: attempt.path.count + 1, back: { back(step) }, switchEntry: {
                            if attempt.path.last == step { switchEntry(existing: step == .signup) }
                        }) {
                actions
            }
        }
    }

    private func advance(_ step: DawnAttempt.Step, skip: Bool = false) {
        guard !busy, attempt.path.last == step else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { attempt.advance(from: step, skip: skip) }
        if attempt.path.last == .signup { arm() }
    }

    private func arm() {
        guard attempt.path.last == .signup else { return }
        screens?.onboarding.updateDirectionPreview(attempt.answer, companion: attempt.kind)
        screens?.onboarding.confirmDirectionPreview()
    }

    private func switchEntry(existing: Bool) {
        guard !busy else { return }
        screens?.onboarding.discardDirectionPreview()
        withTransaction(\.disablesAnimations, reduceMotion) { attempt.switchEntry(existing: existing) }
    }

    private func back(_ step: DawnAttempt.Step) {
        guard !busy, attempt.path.last == step else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { _ = attempt.path.popLast() }
    }

    private var actions: some View {
        let metrics = DirectionOnboardingMetrics.self
        return VStack(spacing: metrics.rowGap) {
            providers.disabled(SupabaseConfig.problem != nil || !auth.isConfigured || busy)
            Menu {
                Button(action: { legal = .terms }) { Text("Terms of Use") }
                Button(action: { legal = .privacy }) { Text("Privacy Policy") }
            } label: {
                Text("by_continuing_you_agree_to_the_terms_and_the", tableName: "Direction")
                    .directionText(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(DirectionColor.muted)
                    .padding(.horizontal, metrics.subtitleInset - DirectionSpacing.controlPadding)
                    .frame(maxWidth: .infinity, minHeight: metrics.twoLineCaptionSlot, alignment: .top)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("welcome.legal")
            .padding(.top, metrics.legalTop - metrics.rowGap)
        }
    }

    private func startProvider(_ id: UUID) -> UUID? {
        guard id == attempt.id, !busy, auth.isConfigured, SupabaseConfig.problem == nil,
              attempt.path.last == .signup || attempt.path.last == .existing else { return nil }
        arm()
        let token = UUID()
        attempt.provider = token
        return token
    }

    @ViewBuilder private var providers: some View {
        let owner = AccountBinding(env)
        let id = attempt.id
        SignInWithAppleButton(.signIn) { request in
            guard owner.isCurrent(in: env), startProvider(id) != nil else { return }
            auth.prepare(request)
        } onCompletion: { result in
            guard id == attempt.id, let token = attempt.provider else { return }
            Task {
                defer { if attempt.provider == token { attempt.provider = nil } }
                guard owner.isCurrent(in: env), attempt.provider == token, !auth.isSignedIn, !auth.isLeaving else { return }
                await auth.complete(result, directionEntry: true)
            }
        }
        .signInWithAppleButtonStyle(.black)
        .frame(height: DirectionHeight.primaryButton)
        .clipShape(Capsule())
        .accessibilityIdentifier("welcome.apple")
        DirectionActionButton(text: Text("continue_with_google", tableName: "Direction"), fill: DirectionColor.pure, ink: DirectionColor.carbon,
                              bordered: true, busy: auth.isWorking) {
            guard owner.isCurrent(in: env), let token = startProvider(id) else { return }
            Task {
                defer { if attempt.provider == token { attempt.provider = nil } }
                guard owner.isCurrent(in: env), attempt.provider == token, !auth.isSignedIn, !auth.isLeaving else { return }
                await auth.continueWithGoogle(directionEntry: true) { try await DirectConnectionWebSession().authorize($0) }
            }
        }
        .accessibilityIdentifier("welcome.google")
    }
}
