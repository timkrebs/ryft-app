import AuthenticationServices
import SwiftUI

struct DirectionLiveSignIn: View {
    @Environment(AuthService.self) private var auth
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.launchCoversRoot) private var launchCoversRoot
    @State private var path: [DirectionOnboardingRoute] = []
    @State private var page: DirectionWelcomePage
    @State private var legal: LegalPage?

    init(initialPage: DirectionWelcomePage = .recovery, showsAccount: Bool = false) {
        _page = State(initialValue: initialPage)
        _path = State(initialValue: showsAccount ? [.account] : [])
    }

    var body: some View {
        let showsWelcome = path.isEmpty && !launchCoversRoot
        NavigationStack(path: $path) {
            DirectionOnboardingFrame(route: .welcome) {
                DirectionOnboardingWelcome(page: $page, waitForAdvance: showsWelcome ? waitForWelcomePage : nil)
            } actions: {
                VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                    DirectionPrimaryButton("get_started", action: openAccount)
                        .accessibilityIdentifier("direction.welcome.getStarted")
                    DirectionQuietButton("i_have_an_account", action: openAccount)
                        .accessibilityIdentifier("direction.welcome.existingAccount")
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DirectionOnboardingRoute.self) { _ in
                account
                    .background { DirectionBackSwipe().allowsHitTesting(false) }
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
        .safariSheet($legal)
    }

    private func waitForWelcomePage(_ duration: Duration) async throws {
        let clock = env.clock
        try await clock.sleep(untilUptime: clock.uptime() + duration)
    }

    private func openAccount() {
        guard path.isEmpty, !auth.isSignedIn, !auth.isLeaving else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { path.append(.account) }
    }

    private var account: some View {
        DirectionOnboardingFrame(route: .account, back: {
            auth.errorMessage = nil
            withTransaction(\.disablesAnimations, reduceMotion) { _ = path.popLast() }
        }) {
            DirectionOnboardingRows(items: DirectionOnboardingCopy.accountPromises)
            if let notice = auth.signOutNotice {
                DirectionGateNote(text: Text(String(notice))).accessibilityIdentifier("welcome.notice")
            }
            DirectionGateError(message: auth.errorMessage ?? SupabaseConfig.problem)
        } actions: {
            let metrics = DirectionOnboardingMetrics.self
            VStack(spacing: metrics.rowGap) {
                providers.disabled(SupabaseConfig.problem != nil || !auth.isConfigured || auth.isWorking || auth.isLeaving)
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
        .accessibilityIdentifier("direction.signIn")
    }

    @ViewBuilder private var providers: some View {
        let owner = AccountBinding(env)
        SignInWithAppleButton(.signIn) { auth.prepare($0) } onCompletion: { result in
            Task {
                guard owner.isCurrent(in: env), !auth.isSignedIn, !auth.isLeaving else { return }
                await auth.complete(result, directionEntry: true)
            }
        }
        .signInWithAppleButtonStyle(.black)
        .frame(height: DirectionHeight.primaryButton)
        .clipShape(Capsule())
        .accessibilityIdentifier("welcome.apple")
        DirectionActionButton(text: Text("continue_with_google", tableName: "Direction"), fill: DirectionColor.pure, ink: DirectionColor.carbon,
                              bordered: true, busy: auth.isWorking) {
            Task {
                guard owner.isCurrent(in: env), !auth.isSignedIn, !auth.isLeaving else { return }
                await auth.continueWithGoogle(directionEntry: true) { try await DirectConnectionWebSession().authorize($0) }
            }
        }
        .accessibilityIdentifier("welcome.google")
    }
}
