import AuthenticationServices
import SwiftUI

// MARK: - sign-in methods

/// Sign-in methods' numbers (Nocturne, PR 6 C §4.9; plain values, so tests assert numbers).
enum SignInMethodsLayout {
    /// The system Sign in with Apple button: 52 high, radius 26 (the page's light pill).
    nonisolated static let appleButtonHeight: CGFloat = 52, appleButtonRadius: CGFloat = 26
    /// While `auth.isWorking`: the button at 35 % (`GroupedListSpec.disabledOpacity`).
    nonisolated static let workingOpacity = 0.35
}

/// Sign-in methods' accessibility identifiers ("before you log out", RFT-195).
enum SignInMethodsID {
    nonisolated static let logOutWarning = "signInMethods.logOutWarning"
    nonisolated static let logOutAnyway = "signInMethods.logOutAnyway"
    nonisolated static let logOutAnywayNote = "signInMethods.logOutAnywayNote"
    nonisolated static let logOut = "signInMethods.logOut"
}

/// Profile → Account → Sign-in methods in Nocturne (PR 6 C §4.9): the account's identities as rows (a ringed glyph, the
/// method, the address), and for an email account the sentence and the system "Continue with Apple" button, so both
/// sign-ins open the same data. With both linked there is nothing to add and no button.
///
/// Before the identities arrive the session's own provider shows as one row; a linking failure shows as a notice under the
/// button. The page has no unlink: the platform offers none (and so no last-method guard to keep).
///
/// `beforeLogOut` (RFT-195): pushed by Profile's Log out when the account has no sign-in this build offers. While that holds
/// (`ProfileViewModel.signInMethodMissing`), the page opens with why, then offers the two ways on, alike in weight: add
/// Apple or Google, or Log out anyway (the usual confirmation). Once one is linked the warning goes and a plain Log out stays.
///
/// `isSheet`: onboarding's warning before another account opens the page as a sheet's root, closed with Done (RFT-195).
struct SignInMethodsView: View {
    @Environment(\.colorScheme) private var scheme
    var beforeLogOut = false
    var isSheet = false
    var directionEntry = false

    @Environment(AuthService.self) private var auth

    var body: some View {
        SubpageScaffold(Text("Sign-in methods"), navigation: isSheet ? .close(label: Text("Done")) : .back(), isSheet: isSheet) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if beforeLogOut { LogOutWarning(directionEntry: directionEntry) }
                if !methods.isEmpty || (!directionEntry && !beforeLogOut) {
                    Text("You can sign in to this account with:")
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    GroupedCard {
                        ForEach(methods) { method in
                            SignInMethodRow(title: Text(Self.title(method.provider)), email: method.email,
                                            systemImage: method.provider == "apple" ? "apple.logo" : "envelope")
                        }
                    }
                }
                if !auth.hasAppleSignIn { addApple }
                if directionEntry || auth.authEntry.googleEnabled, !auth.hasGoogleSignIn { addGoogle }
                if let error = auth.linkError {
                    InlineMessage(message: error, systemImage: "exclamationmark.circle")
                }
                if beforeLogOut { LogOutChoice() }
            }
        }
        .task { await auth.loadSignInMethods() }
    }

    /// Use Apple's contrasting style for the current sheet.
    private var addApple: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            Text("Add Sign in with Apple to open this account with your Apple ID too. Your data stays in this account.")
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            SignInWithAppleButton(.continue) { request in
                auth.prepareLink(request)
            } onCompletion: { result in
                Task { await auth.completeLink(result) }
            }
            .signInWithAppleButtonStyle(scheme == .light ? .black : .white)
            .frame(height: SignInMethodsLayout.appleButtonHeight)
            .clipShape(RoundedRectangle(cornerRadius: SignInMethodsLayout.appleButtonRadius, style: .continuous))
            .disabled(auth.isWorking)
            .opacity(auth.isWorking ? SignInMethodsLayout.workingOpacity : 1)
            .accessibilityIdentifier("signInMethods.addApple")
        }
    }

    private var addGoogle: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            Text("Add Google sign-in to this RYFT account to keep your existing data.")
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            GoogleSignInButton(title: "Add Google sign-in") {
                await auth.continueWithGoogle(linking: true, directionEntry: directionEntry) { try await DirectConnectionWebSession().authorize($0) }
            }
            .disabled(auth.isWorking)
            .accessibilityIdentifier("signInMethods.addGoogle")
        }
    }

    /// Loaded identities; before they arrive, the session's provider.
    private var methods: [SignInMethod] {
        let loaded = auth.signInMethods
        let fallback = auth.provider.map { [SignInMethod(provider: $0, email: auth.user?.email, addedAt: nil)] } ?? []
        return (loaded.isEmpty ? fallback : loaded).filter { method in
            if directionEntry { return method.provider == "apple" || method.provider == "google" }
            return auth.authEntry.emailEnabled || method.provider != "email"
        }
    }

    static func title(_ provider: String) -> String {
        switch provider {
        case "apple": return String(localized: "Apple ID")
        case "google": return String(localized: "Google")
        case "email": return String(localized: "Email and password")
        default: return provider.capitalized
        }
    }
}

// MARK: - before you log out (RFT-195)

/// Why the page opened from Log out, first on the page (and first for VoiceOver); gone once Apple or Google is linked.
private struct LogOutWarning: View {
    let directionEntry: Bool
    @Environment(ScreenModels.self) private var screens

    var body: some View {
        if screens.profile.signInMethodMissing {
            Group {
                if directionEntry {
                    Text("Add Apple or Google so you can open this account again after you sign out.")
                } else {
                    Text("This account signs in with email and password, which this version of RYFT doesn't offer. Add Apple or Google sign-in now so you can open this account again after you log out.",
                 comment: "Sign-in methods, opened from Log out: an email-only account in a build without email sign-in.")
                }
            }
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(SignInMethodsID.logOutWarning)
        }
    }
}

/// The other way on: Log out anyway (a full secondary pill, as heavy as the add buttons) and what it means, or, once a
/// method is linked, a plain Log out. Both open Profile's usual confirmation; neither signs out itself. Held and busy as
/// Profile's own Log out is.
private struct LogOutChoice: View {
    @Environment(ScreenModels.self) private var screens
    @Environment(ProfilePrompts.self) private var prompts

    var body: some View {
        let model = screens.profile
        let missing = model.signInMethodMissing
        VStack(alignment: .leading, spacing: GroupedListSpec.footerGap) {
            PillButton(missing ? Text("Log out anyway", comment: "Log out despite what it costs: the activities and nights not at RYFT yet (the log-out confirmation), or signing back in without Apple or Google sign-in (Sign-in methods).")
                               : Text("Log out"),
                       style: .secondary, busy: prompts.sendsFirst || model.loggingOut) {
                prompts.confirmLogOut(model)
            }
            .disabled(model.withdrawingConsent)
            .accessibilityHint(prompts.logOutHint(model))
            .accessibilityIdentifier(missing ? SignInMethodsID.logOutAnyway : SignInMethodsID.logOut)
            if missing {
                Text("Without Apple or Google sign-in, you can't sign back in to this account yourself.",
                     comment: "Sign-in methods, opened from Log out: under Log out anyway.")
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier(SignInMethodsID.logOutAnywayNote)
            }
        }
        .padding(.top, GroupedListSpec.groupSpacing)
    }
}

/// One identity: the ringed glyph, the method and the address under it. The address is the one text that may truncate (in
/// the middle, at the default sizes); from AX1 it wraps. VoiceOver reads "Email and password, alex@example.com", whole.
private struct SignInMethodRow: View {
    let title: Text
    let email: String?
    let systemImage: String

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .center, spacing: GroupedListSpec.rowSpacing) {
            IconDisc(systemImage: systemImage)
            VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                title
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let email {
                    Text(verbatim: email)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .truncationMode(.middle)
                        .fixedSize(horizontal: false, vertical: typeSize.isAccessibilitySize)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, GroupedListSpec.textPadding)
        .padding(.horizontal, GroupedListSpec.rowInset)
        .frame(maxWidth: .infinity, minHeight: GroupedListSpec.rowMinHeight, alignment: .leading)
        .groupedRowHairline()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(email.map { Text(verbatim: $0) } ?? Text(verbatim: ""))
    }
}

// MARK: - previews (dark only)

#Preview("Sign-in methods · email") {
    NavigationStack { SignInMethodsView() }
        .environment(AuthService.preview(provider: "email"))
        .preferredColorScheme(.dark)
}

#Preview("Sign-in methods · AX3") {
    NavigationStack { SignInMethodsView() }
        .environment(AuthService.preview(provider: "email"))
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}

#if DEBUG
// Opened from Log out: an email-only session (`AuthService.preview(provider: "email", authEntry: .social)`) on Profile's
// stack, which brings the prompts and the confirmation.
#Preview("Sign-in methods · before log out") {
    ProfilePreview.page(.emailOnlySocial, route: .signInMethodsBeforeLogOut)
}

#Preview("Sign-in methods · before log out · AX3") {
    ProfilePreview.page(.emailOnlySocial, route: .signInMethodsBeforeLogOut, ax3: true)
}
#endif
