import Auth
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// RFT-195, PR #187 review finding 2: a build without email sign-in (`AuthEntry.social`) never lets an email-only account
/// log out unwarned. Log out pushes Sign-in methods first; Log out anyway opens the usual confirmation; once Apple or
/// Google is linked, Log out is as before. Other builds and accounts with Apple or Google log out as they always did.
/// Synthetic data only.
@MainActor
@Suite("Log out: a sign-in method first (RFT-195)", .serialized)
struct LogOutSignInMethodTests {
    nonisolated static let account = UUID(uuidString: "0000000A-0000-4000-8000-0000000195A1") ?? UUID()
    nonisolated static let callback = URL(string: "ryft://auth/oauth/callback?code=test-code")

    /// Profile's models over one session in a build of `entry`.
    @MainActor
    struct Graph {
        let suite: String
        let client: MockAuthClient
        let auth: AuthService
        let state: AppState
        let sync: SyncService
        let screens: ScreenModels

        var model: ProfileViewModel { screens.profile }

        func page(_ route: ProfileRoute? = nil) -> AnyView {
            AnyView(ProfileView(initialRoute: route)
                .environment(\.appEnvironment, state.env)
                .environment(screens)
                .environment(state.env.settings)
                .environment(auth)
                .environment(sync)
                .environment(state)
                .environment(TrainPreview.library)
                .environment(TrainPreview.sync)
                .environment(TrainPreview.coordinator)
                .environment(state.env.connectivityMonitor)
                .environment(\.locale, Locale(identifier: "en_US"))
                .toggleStyle(.ryft)
                .tint(Theme.textPrimary))
        }

        func tearDown() { UserDefaults.standard.removePersistentDomain(forName: suite) }
    }

    static func graph(_ entry: AuthEntry, provider: String = "email", directionConsent: Bool = false) async throws -> Graph {
        let suite = "ryft.test.logout-sign-in.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        let session = Session.preview(id: account, email: "alex@example.com", provider: provider)
        let client = MockAuthClient(session: session, signInSession: session)
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in }, authEntry: entry)
        let api = MockPlatformAPI()
        if directionConsent { api.accountConsent = nil }
        let state = AppState(env: .test(api: api, auth: auth, flags: [.designDirection: directionConsent], defaults: defaults))
        state.user = MockData.user
        let sync = SyncService.ungated(env: state.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: state.env.clock)
        let screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: TrainPreview.store,
                                   library: TrainPreview.library, apiStatus: APIStatus())
        try #require(await eventually { auth.isSignedIn }, "the session is published")
        return Graph(suite: suite, client: client, auth: auth, state: state, sync: sync, screens: screens)
    }

    /// The session is still the account's, and nothing signed out.
    private func sessionSurvives(_ g: Graph) -> Bool {
        g.auth.isSignedIn && g.auth.accountID == Self.account.uuidString && g.client.signOutCount == 0
    }

    // MARK: the decision (ProfileViewModel)

    @Test("Social build, email-only session: Log out needs a sign-in method first, and nothing signs out")
    func socialEmailOnlyNeedsASignInMethod() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        #expect(await g.model.logOutNeedsSignInMethod())
        #expect(g.model.signInMethodMissing)
        #expect(sessionSurvives(g))
    }

    @Test("Social build, email session with Google or Apple linked: Log out as before", arguments: ["google", "apple"])
    func socialWithALinkedMethodNeedsNone(_ linked: String) async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        g.client.methods.append(SignInMethod(provider: linked, email: "alex@example.com", addedAt: nil))
        #expect(await g.model.logOutNeedsSignInMethod() == false)
        #expect(!g.model.signInMethodMissing && sessionSurvives(g))
    }

    @Test("Legacy and transition builds, email-only session: Log out as before", arguments: [AuthEntry.legacy, .transition])
    func otherBuildsNeverAsk(_ entry: AuthEntry) async throws {
        let g = try await Self.graph(entry)
        defer { g.tearDown() }
        #expect(!g.model.logOutMayNeedSignInMethod)
        #expect(await g.model.logOutNeedsSignInMethod() == false)
        #expect(!g.model.signInMethodMissing && sessionSurvives(g))
    }

    @Test("The methods can't load: an email session counts as having no Apple or Google (fails safe)")
    func aFailedLoadFailsSafe() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        g.client.identitiesError = URLError(.notConnectedToInternet)
        #expect(await g.model.logOutNeedsSignInMethod())
        #expect(sessionSurvives(g))
    }

    @Test("The methods can't load, a Google session: its own provider counts")
    func aFailedLoadKeepsTheSessionsProvider() async throws {
        let g = try await Self.graph(.social, provider: "google")
        defer { g.tearDown() }
        g.client.identitiesError = URLError(.notConnectedToInternet)
        #expect(await g.model.logOutNeedsSignInMethod() == false)
    }

    @Test("Linking Google on the page keeps the account's UUID and ends the warning")
    func linkingGoogleEndsTheWarning() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        #expect(await g.model.logOutNeedsSignInMethod())
        let callback = try #require(Self.callback)
        let client = g.client
        // Supabase adds the Google identity during the OAuth round trip; the session stays the email account's.
        let linked = await g.auth.continueWithGoogle(linking: true) { _ in
            client.methods.append(SignInMethod(provider: "google", email: "alex@gmail.example", addedAt: nil))
            return callback
        }
        #expect(linked)
        #expect(g.client.googleLinkRequests == [true])
        #expect(g.auth.accountID == Self.account.uuidString && g.auth.hasGoogleSignIn)
        #expect(!g.model.signInMethodMissing)
        #expect(await g.model.logOutNeedsSignInMethod() == false)
        #expect(sessionSurvives(g))
    }

    // MARK: the tap (ProfilePrompts)

    @Test("Legacy build: Log out opens the confirmation at once, with no check", arguments: [AuthEntry.legacy, .transition])
    func otherBuildsConfirmAtOnce(_ entry: AuthEntry) async throws {
        let g = try await Self.graph(entry)
        defer { g.tearDown() }
        let prompts = ProfilePrompts()
        prompts.requestLogOut(g.model)
        #expect(prompts.showLogOutConfirm && prompts.pushedRoute == nil && prompts.logOutCheck == nil)
        #expect(!prompts.checkingSignInMethods && sessionSurvives(g))
    }

    @Test("Social build, email-only: Log out pushes Sign-in methods, not the dialog")
    func socialEmailOnlyPushesSignInMethods() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        let prompts = ProfilePrompts()
        prompts.requestLogOut(g.model)
        #expect(prompts.checkingSignInMethods, "busy while the methods load")
        await prompts.logOutCheck?.value
        #expect(prompts.pushedRoute == .signInMethodsBeforeLogOut)
        #expect(!prompts.showLogOutConfirm && !prompts.checkingSignInMethods)
        #expect(sessionSurvives(g))
    }

    @Test("Social build, Apple linked: Log out opens the confirmation after the check")
    func socialLinkedConfirms() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        g.client.methods.append(SignInMethod(provider: "apple", email: "alex@privaterelay.appleid.com", addedAt: nil))
        let prompts = ProfilePrompts()
        prompts.requestLogOut(g.model)
        await prompts.logOutCheck?.value
        #expect(prompts.showLogOutConfirm && prompts.pushedRoute == nil && sessionSurvives(g))
    }

    // MARK: the page, hosted

    private func node(_ w: HostedWindow, id: String) -> HostedWindow.Node? {
        w.nodes().first { $0.identifier == id }
    }

    @Test("Profile's Log out pushes the page: the reason first, then Add Google and Log out anyway; once linked, Log out",
          .timeLimit(.minutes(1)))
    func thePageFromLogOut() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        try await HostedWindow.run(width: 390, height: 4400, g.page()) { w in
            try await w.wait("Profile's Log out", timeout: .seconds(15)) { node(w, id: ProfileButton.logOut.identifier) != nil }
            #expect(node(w, id: ProfileButton.logOut.identifier)?.activate() == true)
            try await w.wait("the warning", timeout: .seconds(15)) { node(w, id: SignInMethodsID.logOutWarning) != nil }
            try await w.settle()

            // VoiceOver: the reason, then the ways on.
            let ids = w.nodes().map { $0.identifier ?? "" }
            let warning = try #require(ids.firstIndex(of: SignInMethodsID.logOutWarning))
            let google = try #require(ids.firstIndex(of: "signInMethods.addGoogle"))
            let anyway = try #require(ids.firstIndex(of: SignInMethodsID.logOutAnyway))
            #expect(warning < google && google < anyway, "\(ids)")
            #expect(node(w, id: SignInMethodsID.logOutAnywayNote) != nil)
            #expect(w.presentedView == nil, "no dialog yet")

            // Log out anyway: the usual confirmation, nothing signed out.
            #expect(node(w, id: SignInMethodsID.logOutAnyway)?.activate() == true)
            try await w.wait("the log-out confirmation", timeout: .seconds(15)) { w.presentedView != nil }
            #expect(sessionSurvives(g))
            w.host.dismiss(animated: false)
            try await w.wait("the confirmation gone", timeout: .seconds(15)) { w.presentedView == nil }

            // Google linked: the warning goes, a plain Log out stays.
            g.client.methods.append(SignInMethod(provider: "google", email: "alex@gmail.example", addedAt: nil))
            await g.auth.loadSignInMethods()
            try await w.wait("the warning gone", timeout: .seconds(15)) {
                node(w, id: SignInMethodsID.logOutWarning) == nil && node(w, id: SignInMethodsID.logOut) != nil
            }
            #expect(node(w, id: SignInMethodsID.logOutAnyway) == nil && node(w, id: SignInMethodsID.logOutAnywayNote) == nil)
            #expect(sessionSurvives(g))
        }
    }

    // MARK: onboarding's account switch (PR #187 Codex r2, finding 1)

    @Test("Social build, email-only, the invite gate: Use another account warns and keeps the session until confirmed")
    func inviteGateWarnsFirst() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        let onboarding = g.screens.onboarding
        await onboarding.requestAccountSwitch(.invite)
        #expect(onboarding.switchWarning == .invite && onboarding.checkingSwitch == nil)
        #expect(sessionSurvives(g), "nothing signs out before the answer")
        await onboarding.confirmAccountSwitch(.invite)
        #expect(!g.auth.isSignedIn && onboarding.switchWarning == nil)
    }

    @Test("Social build, email-only, the account hint: Use the other account warns, the hint stays until confirmed")
    func accountHintWarnsFirst() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        let onboarding = g.screens.onboarding
        await onboarding.useOtherAccount()
        #expect(onboarding.switchWarning == .hint && sessionSurvives(g))
        // Cancel: the alert's binding clears the warning; still signed in.
        onboarding.switchWarning = nil
        #expect(sessionSurvives(g))
        await onboarding.useOtherAccount()
        #expect(onboarding.switchWarning == .hint && sessionSurvives(g))
        await onboarding.confirmAccountSwitch(.hint)
        #expect(!g.auth.isSignedIn)
    }

    @Test func consentBackWarnsEmailOnlyAccount() async throws {
        let g = try await Self.graph(.legacy, directionConsent: true)
        defer { g.tearDown() }
        let onboarding = g.screens.onboarding
        await onboarding.check()
        try #require(onboarding.flowStep == .consent && onboarding.ownsCurrentAccount)
        let owner = AccountBinding(g.state.env)
        var returns = 0
        let returnToAccount: @MainActor () -> Void = { returns += 1 }

        await onboarding.backFromConsent(for: owner, returnToAccount: returnToAccount)
        #expect(sessionSurvives(g))
        #expect(onboarding.switchWarning == .consent && onboarding.checkingSwitch == nil)
        #expect(returns == 0)

        onboarding.switchWarning = nil
        #expect(sessionSurvives(g) && returns == 0)
        await onboarding.backFromConsent(for: owner, returnToAccount: returnToAccount)
        #expect(onboarding.switchWarning == .consent)
        await onboarding.confirmAccountSwitch(.consent, returnToAccount: returnToAccount)
        #expect(!g.auth.isSignedIn && g.client.signOutCount == 1)
        #expect(onboarding.switchWarning == nil && returns == 1)
    }

    @Test func consentBackSignsOutAccountWithApple() async throws {
        let g = try await Self.graph(.legacy, directionConsent: true)
        defer { g.tearDown() }
        g.client.methods.append(SignInMethod(provider: "apple", email: "alex@privaterelay.appleid.com", addedAt: nil))
        let onboarding = g.screens.onboarding
        await onboarding.check()
        try #require(onboarding.flowStep == .consent && onboarding.ownsCurrentAccount)
        var returnedToAccount = false

        await onboarding.backFromConsent(for: AccountBinding(g.state.env)) {
            returnedToAccount = true
        }

        #expect(!g.auth.isSignedIn && g.client.signOutCount == 1)
        #expect(onboarding.switchWarning == nil && returnedToAccount)
    }

    @Test("Social build with Google linked, and legacy builds: onboarding's switch signs out at once",
          arguments: [(AuthEntry.social, true), (.legacy, false), (.transition, false)])
    func switchWithoutWarning(_ entry: AuthEntry, googleLinked: Bool) async throws {
        let g = try await Self.graph(entry)
        defer { g.tearDown() }
        if googleLinked { g.client.methods.append(SignInMethod(provider: "google", email: "alex@gmail.example", addedAt: nil)) }
        let onboarding = g.screens.onboarding
        await onboarding.requestAccountSwitch(.invite)
        #expect(onboarding.switchWarning == nil && !g.auth.isSignedIn)
    }

    @Test("The invite gate, hosted: tapping Use another account shows the warning and the session survives",
          .timeLimit(.minutes(1)))
    func inviteGateHosted() async throws {
        let g = try await Self.graph(.social)
        defer { g.tearDown() }
        let onboarding = g.screens.onboarding
        onboarding.inviteCode = "RYFT-7K3M-QX9P"
        try await HostedWindow.run(width: 390, height: 1400, InviteCodeView(model: onboarding).previewEnvironment(g.state)) { w in
            try await w.wait("Use another account", timeout: .seconds(15)) {
                node(w, id: AccountSwitchID.inviteUseAnother) != nil
            }
            #expect(node(w, id: AccountSwitchID.inviteUseAnother)?.activate() == true)
            try await w.wait("the warning", timeout: .seconds(15)) { w.presentedView != nil }
            #expect(onboarding.switchWarning == .invite)
            #expect(sessionSurvives(g))
        }
    }

    @Test("The account hint never says to log in with email in a build without it")
    func hintTextFollowsTheBuild() {
        let hint = AccountHint(kind: "other_account_on_device", otherProvider: "email", otherLastSync: .now)
        let social = AccountHintSheet.text(for: hint, emailSignIn: false)
        #expect(!social.contains("log in with email") && social.contains("Apple or Google"))
        #expect(AccountHintSheet.text(for: hint, emailSignIn: true).contains("log in with email"))
    }

    /// The page as 3x PNGs, default and AX3, when `PROFILE_SHOTS_DIR` is set (`TEST_RUNNER_PROFILE_SHOTS_DIR=<dir>`); for
    /// comparing with the brand board, not a golden-file test.
    @Test func writeShots() async throws {
        guard let dir = ProcessInfo.processInfo.environment["PROFILE_SHOTS_DIR"] else { return }
        for (size, typeSize, category) in [("default", DynamicTypeSize.large, UIContentSizeCategory.large),
                                           ("ax3", .accessibility3, .accessibilityExtraLarge)] {
            let g = try await Self.graph(.social)
            try await HostedWindow.run(width: 390, height: 844, bottomInset: 34, typeSize: typeSize, category: category,
                                       g.page(.signInMethodsBeforeLogOut)) { w in
                try await w.wait("the warning", timeout: .seconds(15)) { node(w, id: SignInMethodsID.logOutWarning) != nil }
                try await w.settle()
                let image = try await PagedWindowShot.image(w)
                let data = try #require(image.pngData())
                try data.write(to: URL(fileURLWithPath: "\(dir)/sign-in-methods-before-log-out-\(size).png"))
            }
            g.tearDown()
        }
    }
}
