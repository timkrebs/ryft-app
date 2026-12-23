import AuthenticationServices
import SwiftUI

/// What the signed-out stack pushes: the preview ("Your first week", its four stages in one view) and the account page.
/// `[]` Welcome · `[.preview]` · `[.preview, .account]` after the preview · `[.account]` for "I have an account" and a
/// forced sign-in.
enum DirectionSignInRoute: Hashable, CaseIterable { case preview, account }

/// The signed-out stack's taps as values: the path each one leads to, or nil where it does nothing.
enum DirectionSignInMove: Equatable {
    /// "Get started". `holdsChoice`: the preview's answers have an owner (not in a bare host, not in Demo data).
    /// Without one the account page opens, as it did before the preview.
    case getStarted(holdsChoice: Bool)
    /// "I have an account".
    case existingAccount
    /// "Sign in and start" on the result, and "Choose later" on the goal question.
    case previewToAccount
    /// Back on the preview's first stage.
    case exitPreview
    /// Back on the account page: Welcome, or the preview it was opened from.
    case backFromAccount

    func path(from path: [DirectionSignInRoute]) -> [DirectionSignInRoute]? {
        switch self {
        case .getStarted(let holdsChoice): path.isEmpty ? [holdsChoice ? .preview : .account] : nil
        case .existingAccount: path.isEmpty ? [.account] : nil
        case .previewToAccount: path == [.preview] ? [.preview, .account] : nil
        case .exitPreview: path == [.preview] ? [] : nil
        case .backFromAccount: path.last == .account ? Array(path.dropLast()) : nil
        }
    }
}

struct DirectionLiveSignIn: View {
    @Environment(AuthService.self) private var auth
    // The preview's answers live in the onboarding coordinator, in memory only: this view is re-created and dropped
    // around a sign-in. Nothing of them is read from or written to the environment before there is an account.
    @Environment(ScreenModels.self) private var screens: ScreenModels?
    @Environment(\.appEnvironment) private var env
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.launchCoversRoot) private var launchCoversRoot
    @State private var path: [DirectionSignInRoute] = []
    @State private var legal: LegalPage?

    init(showsAccount: Bool = false) {
        _path = State(initialValue: showsAccount ? [.account] : [])
    }

    var body: some View {
        let showsWelcome = path.isEmpty && !launchCoversRoot
        NavigationStack(path: $path) {
            DirectionOnboardingFrame(route: .welcome) {
                DirectionOnboardingWelcome(visible: showsWelcome)
            } actions: {
                VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                    DirectionPrimaryButton("get_started", action: openPreview)
                        .accessibilityIdentifier("direction.welcome.getStarted")
                    DirectionQuietButton("i_have_an_account", action: openExistingAccount)
                        .accessibilityIdentifier("direction.welcome.existingAccount")
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: DirectionSignInRoute.self) { route in
                Group {
                    switch route {
                    case .preview: preview
                    case .account: account
                    }
                }
                .background { DirectionBackSwipe().allowsHitTesting(false) }
                .toolbar(.hidden, for: .navigationBar)
            }
        }
        .safariSheet($legal)
    }

    /// "Get started": the preview, with the answers and the stage it was left on.
    private func openPreview() {
        guard path.isEmpty, !auth.isSignedIn, !auth.isLeaving else { return }
        let onboarding = screens?.onboarding
        onboarding?.updateDirectionPreview(DirectionPreviewFlow.normalized(onboarding?.directionPreview ?? DirectionPreviewChoice()))
        go(.getStarted(holdsChoice: onboarding?.directionPreview != nil))
    }

    /// "I have an account": nothing chosen in the preview is carried into it.
    private func openExistingAccount() {
        guard path.isEmpty, !auth.isSignedIn, !auth.isLeaving else { return }
        screens?.onboarding.discardDirectionPreview()
        go(.existingAccount)
    }

    private func openAccountFromPreview() {
        guard !auth.isSignedIn, !auth.isLeaving else { return }
        screens?.onboarding.confirmDirectionPreview()
        go(.previewToAccount)
    }

    private func go(_ move: DirectionSignInMove) {
        guard let next = move.path(from: path) else { return }
        withTransaction(\.disablesAnimations, reduceMotion) { path = next }
    }

    @ViewBuilder private var preview: some View {
        if let onboarding = screens?.onboarding {
            let choice = Binding<DirectionPreviewChoice>(
                get: { onboarding.directionPreview ?? DirectionPreviewChoice() },
                set: { onboarding.updateDirectionPreview($0) })
            // Leaving the preview either way keeps its answers: Back from the account page returns to the stage it left.
            DirectionPreviewView(choice: choice, actions: DirectionPreviewActions(
                finish: openAccountFromPreview, skipGoal: openAccountFromPreview, exit: { go(.exitPreview) }))
        }
    }

    private var account: some View {
        DirectionOnboardingFrame(route: .account, back: {
            auth.errorMessage = nil
            go(.backFromAccount)
        }, showsProgress: false) {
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
