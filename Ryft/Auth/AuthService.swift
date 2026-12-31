// Who the caller is. Supabase Auth signs the user in with Apple (native
// ASAuthorization flow, no web view); the SDK persists the session in the
// Keychain and refreshes it, and every platform request carries its access
// token as the bearer (see APIClient). The app never stores tokens itself.
import AuthenticationServices
import CryptoKit
import Foundation
import GameplayKit
import Observation
import os
import UIKit
import UserNotifications
import Auth

// MARK: - SDK seam

/// The Supabase calls the app makes, so tests and previews run without the
/// network. `SupabaseAuthClient` is the live implementation.
protocol AuthClientProtocol: Sendable {
    /// The stored session (possibly expired), read synchronously from the Keychain.
    var currentSession: Session? { get }
    /// Emits `.initialSession` first, then every sign-in, refresh and sign-out.
    var authStateChanges: AsyncStream<(event: AuthChangeEvent, session: Session?)> { get }
    /// A valid session; the SDK refreshes an expired one.
    func validSession() async throws -> Session
    /// Refreshes regardless of expiry (after the platform answered 401).
    func refreshSession() async throws -> Session
    func signInWithApple(idToken: String, nonce: String) async throws -> Session
    func googleAuthorizationURL(linking: Bool) async throws -> URL
    /// Stores the name as `user_metadata.full_name`.
    func setFullName(_ name: String) async throws
    /// `nil` session when the project requires email confirmation first.
    func signUp(email: String, password: String, fullName: String, redirectTo: URL) async throws -> Session?
    func signIn(email: String, password: String) async throws -> Session
    func resendSignUpConfirmation(email: String, redirectTo: URL) async throws
    func resetPassword(email: String, redirectTo: URL) async throws
    func updatePassword(_ password: String) async throws
    /// Completes a confirmation or reset link (PKCE code exchange).
    func session(from url: URL) async throws -> Session
    /// Removes the local session first, then revokes it on the server.
    func signOut() async throws
    /// The account's linked Supabase identities.
    func identities() async throws -> [SignInMethod]
    /// Adds Sign in with Apple to the signed-in account (Supabase "Manual Linking" must be on).
    func linkApple(idToken: String, nonce: String) async throws -> Session
}

/// One way into the account (a Supabase identity), for Profile → Sign-in methods.
struct SignInMethod: Hashable, Identifiable, Sendable {
    /// `apple`, `email`, …
    let provider: String
    /// The identity's email (an Apple private relay address, possibly).
    let email: String?
    let addedAt: Date?
    var id: String { provider + (email ?? "") }

    init(provider: String, email: String?, addedAt: Date?) {
        self.provider = provider
        self.email = email
        self.addedAt = addedAt
    }

    init(_ identity: UserIdentity) {
        var email: String?
        if case .string(let e) = identity.identityData?["email"] { email = e }
        self.init(provider: identity.provider, email: email, addedAt: identity.createdAt)
    }
}

struct SupabaseAuthClient: AuthClientProtocol {
    let client: AuthClient
    private let authURL: URL

    init(config: SupabaseConfig) {
        authURL = config.authURL
        client = AuthClient(url: config.authURL,
                            headers: ["apikey": config.publishableKey],
                            flowType: .pkce,                      // links come back as ryft://auth/callback?code=…
                            redirectToURL: SupabaseConfig.redirectURL,
                            localStorage: KeychainLocalStorage(), // AfterFirstUnlock: readable in background sync
                            emitLocalSessionAsInitialSession: true)
    }

    var currentSession: Session? { client.currentSession }
    var authStateChanges: AsyncStream<(event: AuthChangeEvent, session: Session?)> { client.authStateChanges }
    func validSession() async throws -> Session { try await client.session }
    func refreshSession() async throws -> Session { try await client.refreshSession() }

    func signInWithApple(idToken: String, nonce: String) async throws -> Session {
        try await client.signInWithIdToken(credentials: .init(provider: .apple, idToken: idToken, nonce: nonce))
    }

    func googleAuthorizationURL(linking: Bool) async throws -> URL {
        let redirect = SupabaseConfig.oauthRedirectURL
        let options: [(name: String, value: String?)] = [("prompt", "select_account")]
        let url: URL
        if linking {
            url = try await client.getLinkIdentityURL(provider: .google, redirectTo: redirect, queryParams: options).url
        } else {
            url = try client.getOAuthSignInURL(provider: .google, redirectTo: redirect, queryParams: options)
        }
        guard GoogleOAuth.acceptsAuthorization(url, authURL: authURL) else { throw URLError(.badServerResponse) }
        return url
    }

    func setFullName(_ name: String) async throws {
        _ = try await client.update(user: UserAttributes(data: ["full_name": .string(name)]))
    }

    func signUp(email: String, password: String, fullName: String, redirectTo: URL) async throws -> Session? {
        let response = try await client.signUp(email: email, password: password,
                                               data: ["full_name": .string(fullName)], redirectTo: redirectTo)
        return response.session
    }

    func signIn(email: String, password: String) async throws -> Session {
        try await client.signIn(email: email, password: password)
    }

    func resendSignUpConfirmation(email: String, redirectTo: URL) async throws {
        try await client.resend(email: email, type: .signup, emailRedirectTo: redirectTo)
    }

    func resetPassword(email: String, redirectTo: URL) async throws {
        try await client.resetPasswordForEmail(email, redirectTo: redirectTo)
    }

    func updatePassword(_ password: String) async throws {
        _ = try await client.update(user: UserAttributes(password: password))
    }

    func session(from url: URL) async throws -> Session { try await client.session(from: url) }

    func signOut() async throws { try await client.signOut(scope: .local) }

    func identities() async throws -> [SignInMethod] {
        try await client.userIdentities().map(SignInMethod.init)
    }

    func linkApple(idToken: String, nonce: String) async throws -> Session {
        try await client.linkIdentityWithIdToken(credentials: .init(provider: .apple, idToken: idToken, nonce: nonce))
    }
}

// MARK: - nonce

/// Sign in with Apple replay protection: Apple gets SHA-256(nonce) in the
/// request and echoes it in the ID token; Supabase gets the raw nonce and
/// checks that its hash matches.
enum Nonce {
    // 64 characters (no "W", as in Apple's and Supabase's samples), so a byte maps uniformly.
    private static let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")

    static func random(length: Int = 32) -> String {
        var bytes = [UInt8](repeating: 0, count: length)
        if SecRandomCopyBytes(kSecRandomDefault, length, &bytes) != errSecSuccess {
            var rng = SystemRandomNumberGenerator()
            bytes = bytes.map { _ in rng.next() }
        }
        return String(bytes.map { charset[Int($0) % charset.count] })
    }

    /// Lower-case hex SHA-256, the format Apple's `request.nonce` expects.
    static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - service

@MainActor
@Observable
final class AuthService {
    static let shared = AuthService(client: SupabaseConfig.current.map(SupabaseAuthClient.init(config:)),
                                    ledger: .live, recipientDefaults: PushRecipient.sharedDefaults,
                                    pushFile: livePushFile)

    /// Accounts need at least this many characters (the Supabase project's
    /// minimum must not be higher).
    nonisolated static let minimumPasswordLength = 10

    /// What `RootView` switches on.
    enum State: Equatable {
        /// The SDK hasn't reported the stored session yet: splash, no Welcome flash.
        case restoring
        case signedOut
        case signedIn
    }

    /// Why the account ended, for the one-line notice on Welcome.
    enum SignOutReason: Equatable, Codable {
        case user
        /// A second 401, a revoked refresh token, or a deleted account elsewhere.
        case sessionExpired
        /// `DELETE /v1/me` succeeded; `background` when Supabase still has to finish.
        case accountDeleted(background: Bool)
    }

    /// One wipe of this phone's per-account data, and what it keeps (design.md §8.4).
    struct Wipe: Equatable {
        /// Why the session ended; nil when another account's session replaced it.
        var reason: SignOutReason?
        /// The account that's leaving, when known.
        let account: String?
        /// When this wipe was first owed: parked rows carry it as `parkedAt`, so a retry doesn't restart their 30 days.
        var since = Date()
        /// When the latest session expiry of `account` this wipe carries happened (`WipeLedger.begin`), if it came after
        /// `since`: a second expiry over a refused wipe is a new one, and the workouts it parks date from it, not from
        /// the first. Dated `since`, a workout logged in between would lose those days of its 30 (RFT-124, Codex round 9).
        var expiredAt: Date?

        /// What `TrainStore.wipe` stamps on a workout it parks for the first time. One parked already keeps its date.
        var workoutsParkedAt: Date { expiredAt ?? since }
        /// The device steps are done: a retry runs only the store step.
        var storeOnly = false

        /// Whose activities, manual sleep and privacy zones stay, parked and bound to their account for 30 days:
        /// the leaving account's after a session expiry (it may sign in again), nobody's otherwise.
        var parking: String? { reason == .sessionExpired ? account : nil }

        /// A session expiry ended it, and another account narrowed it since (`narrowed`): its reason is gone, this isn't.
        var expired = false

        /// Whose unsent workouts stay, parked (`TrainStore.wipe`): the leaving account's after a session expiry, even
        /// once another account narrowed `parking`: an unsent workout is the only copy, and an expiry is nobody's choice
        /// (RFT-124, Codex round 3). `StoreReset` never replaces the file while it's set.
        var trainParking: String? { reason == .sessionExpired || expired ? account : nil }

        /// Another account's arrival: the activities don't park any more (`parking`), the workouts still do.
        func narrowed() -> Wipe {
            var wipe = self
            wipe.expired = trainParking != nil
            wipe.reason = nil
            return wipe
        }
    }

    private(set) var session: Session?
    private(set) var user: Auth.User?
    /// The session's phase (`AuthMachine`): restoring → signedOut / signingIn / signedIn
    /// / refreshing / expired. `state` is the coarser view `RootView` switches on.
    private(set) var phase: AuthPhase = .restoring {
        didSet {
            if oldValue == .restoring, phase != .restoring {
                restoreTimeout?.cancel()
                restoreTimeout = nil
                let waiters = restoreWaiters.values
                restoreWaiters.removeAll()
                for waiter in waiters { waiter.resume() }
            }
        }
    }

    /// Reuse a nonce across launches and token refreshes only while the same
    /// installation and account are active. The binding is excluded from backup.
    struct PushBinding: Codable, Equatable {
        let nonce: UUID
        let address: String

        init(account: String, device: UUID, nonce: UUID = UUID()) {
            self.nonce = nonce
            let input = "ryft.push.v1:\(account):\(device.uuidString):\(nonce.uuidString)"
            address = "i1." + Nonce.sha256(input.lowercased())
        }
    }

    static let livePushFile = URL.applicationSupportDirectory
        .appendingPathComponent("PushBinding", isDirectory: true)
        .appendingPathComponent("push-binding-v1.json")

    private func persistPushBinding(_ binding: PushBinding, to file: URL) throws {
        // Exclude the dedicated directory before writing so atomic replacements
        // stay outside backups. Cache eviction must never rotate a live binding.
        var directory = file.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        try JSONEncoder().encode(binding).write(to: file, options: WipeLedger.writeOptions)
    }

    private let pushFile: URL?
    private(set) var pushBinding: PushBinding?

    private func publishPushBinding() {
        guard let account = accountID else {
            clearPushBinding()
            return
        }
        let cached = pushBinding ?? pushFile.flatMap { url -> PushBinding? in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(PushBinding.self, from: data)
        }
        let binding: PushBinding
        if let cached, cached == PushBinding(account: account, device: settings.deviceId, nonce: cached.nonce) {
            binding = cached
        } else {
            binding = PushBinding(account: account, device: settings.deviceId)
            if let pushFile {
                try? persistPushBinding(binding, to: pushFile)
            }
        }
        pushBinding = binding
        PushRecipient.store(binding.address, in: recipientDefaults)
    }

    private func clearPushBinding() {
        pushBinding = nil
        PushRecipient.store(nil, in: recipientDefaults)
        if let pushFile { try? FileManager.default.removeItem(at: pushFile) }
    }

    private let recipientDefaults: UserDefaults?
    @ObservationIgnored private var restoreTimeout: Task<Void, Never>?
    @ObservationIgnored private var restoreWaiters: [UUID: CheckedContinuation<Void, Never>] = [:]

    /// The push receipt cancels its wait at its own deadline, including during a background launch.
    func awaitRestore() async {
        guard isRestoring else { return }
        let id = UUID()
        await withTaskCancellationHandler {
            await withCheckedContinuation { waiter in
                if Task.isCancelled || !isRestoring { waiter.resume() } else { restoreWaiters[id] = waiter }
            }
        } onCancel: {
            Task { @MainActor in self.restoreWaiters.removeValue(forKey: id)?.resume() }
        }
    }

    @ObservationIgnored private var machine: GKTableMachine<AuthPhase>!
    /// The SDK hasn't reported the stored session yet.
    var isRestoring: Bool { phase == .restoring }
    /// Shown once on Welcome after a sign-out the user didn't ask for (or a deletion).
    var signOutNotice: String?
    /// Runs before a user-initiated sign-out and before account deletion, while
    /// the session still works (RyftApp: delete the push registration).
    @ObservationIgnored var beforeSignOut: (@MainActor () async -> Void)?
    /// Runs when the account changes (signed in, signed out, another account), before the new session (or none) is
    /// published: so before `accountID` observers, the first upload and the first read. `from` and `to` are the
    /// accounts; `reason` says why `from`'s session ended (nil for a sign-in). Activities purge other accounts' rows
    /// by `to` here (design.md §8.4); it doesn't rely on `lastUserKey`, which a sign-out removes unless its wipe failed.
    @ObservationIgnored var onAccountWillChange: (@MainActor (_ from: String?, _ to: String?, _ reason: SignOutReason?) -> Void)?
    /// Runs inside every wipe, right after the local data went: services stop the leaving account's work now, not a
    /// runloop later when the app's account-change handler runs.
    @ObservationIgnored var onWipe: (@MainActor (Wipe) -> Void)?
    /// Why the session is ending, from `signOut(reason:)` until it's applied: the SDK's own `.signedOut` event may
    /// arrive first.
    @ObservationIgnored private var endingReason: SignOutReason?
    /// Runs as an in-app account deletion starts, before the platform is asked: the account's uploads stop.
    @ObservationIgnored var onAccountDeletionStart: (@MainActor () -> Void)?
    /// Runs on every successful `DELETE /v1/me` with the deleted account's ID. Train drops its queued workout erasures.
    @ObservationIgnored var onAccountDeleted: (@MainActor (String) -> Void)?
    /// Runs synchronously as a user's sign-out or an in-app deletion starts, before `beforeSignOut` is awaited, with
    /// `isLeaving` already true: usage analytics closes its gate and drops its queue here, not when the push
    /// deregistration has answered.
    @ObservationIgnored var onLeaveStart: (@MainActor () -> Void)?
    /// User sign-outs and in-app deletions under way (several can overlap).
    private var leavesPending = 0
    /// A sign-out or an in-app deletion has started and not ended: what may only happen for an account staying
    /// (usage analytics) waits. False again once it ended, also when it gave up (another account came meanwhile, a
    /// deletion failed).
    var isLeaving: Bool { leavesPending > 0 }
    /// The account `deleteAccount()` is deleting, while it runs. That account's session ending meanwhile (a
    /// concurrent final 401 or refresh failure) ends as the deletion: nothing of it is parked.
    private var deletingAccount: String?
    // Account-bound requests can suspend before the API client obtains or refreshes their bearer.
    @TaskLocal private static var requestAccountGeneration: Int?
    /// The signed-in account is being deleted: nothing more is uploaded for it. False for another account that
    /// signed in while an earlier one's deletion still runs.
    var isDeletingAccount: Bool { deletingAccount != nil && deletingAccount == accountID }
    /// Counts account changes (sign-in, sign-out, another account): work bound to an account checks it, so A, then
    /// B, then A again while it ran doesn't pass for "still A".
    @ObservationIgnored private(set) var accountChanges = 0
    /// A cancelled provider sheet ends authorization to carry answers across the next sign-in.
    @ObservationIgnored private(set) var signInCancellations = 0
    /// A call that isn't a sign-in is running (reset link, new password, deletion).
    private var otherWork = false
    /// Busy: buttons show a spinner.
    var isWorking: Bool { phase == .signingIn || otherWork }
    /// A call's failure, or else why a sign-in is held. Screens clear the failure as they appear; the hold outlives
    /// that, because at launch Welcome appears after it started.
    var errorMessage: String? {
        get { failureMessage ?? (signInHeld ? AuthMessage.signInHeld : nil) }
        set { failureMessage = newValue }
    }
    private var failureMessage: String?
    /// The SDK has a session this app didn't publish: a wipe is still owed (`hold()`).
    private var signInHeld = false
    /// Status and request ID when a platform call (Delete account) failed.
    private(set) var errorDetails: String?
    /// A password-reset link was opened: show "Set new password".
    var needsNewPassword = false

    /// `nil` when Supabase isn't configured (see `SupabaseConfig.problem`).
    private let client: AuthClientProtocol?
    private let settings: Settings
    private let defaults: UserDefaults
    /// Per-user local state to drop when the account ends or changes: cached
    /// responses, HealthKit anchors, per-user defaults; after an expiry, all but
    /// what `Wipe.parking` keeps. AppState resets itself on `accountID` changes. False when the store may still hold
    /// the data: the ledger's entry then stays, and no session is published over it.
    private let wipeLocalData: @MainActor (Wipe) -> Bool
    /// The notification step on its own (`liveNotificationStep`), for a wipe the launch leaves for after the first frame.
    private let launchNotificationStep: @MainActor (Wipe) -> Void
    /// The wipe that was started and hasn't finished.
    private let ledger: WipeLedger
    /// Dates the ledger's entries.
    private let now: () -> Date
    /// This launch took an owed wipe up: what a wipe at launch can't reach still has to follow (`finishOwedWipe`).
    @ObservationIgnored private var resumedOwedWipe = false
    /// The ledger's retry had its one try in this process.
    @ObservationIgnored private var triedOwedWipe = false
    /// A pass was refused in this process, so none here can prove a wipe: a batch delete doesn't see a row its context
    /// only inserted, and a later pass can answer true and write it. The debt stands until a later launch's fresh
    /// context or replace.
    @ObservationIgnored private var passRefused = false
    /// An interrupted sign-out's `client.signOut()` hasn't returned. The entry outlives a wipe meanwhile: without it a
    /// kill here would publish the session at the next launch.
    @ObservationIgnored private var endingStoredSession = false
    /// A wipe returned true while that ran, so the entry ends with it.
    @ObservationIgnored private var wipedWhileEnding = false
    /// `DELETE /v1/me`; injected so tests don't need the platform.
    private let deleteRemoteAccount: () async throws -> AccountDeleted
    /// `POST /v1/me/apple-authorization`; injected for tests.
    private let postAppleAuthorization: (String) async throws -> Void
    @ObservationIgnored private var observation: Task<Void, Never>?
    private var pendingNonce: String?
    private var googleOAuthInFlight = false
    @ObservationIgnored private var exchangingGoogleCode = false
    @ObservationIgnored private var discardedGoogleAccount: UUID?
    let authEntry: AuthEntry

    init(client: AuthClientProtocol?, settings: Settings = .shared, defaults: UserDefaults = .standard,
         wipeLocalData: @escaping @MainActor (Wipe) -> Bool = AuthService.wipeSharedLocalData,
         launchNotificationStep: @escaping @MainActor (Wipe) -> Void = AuthService.liveNotificationStep,
         deleteRemoteAccount: @escaping () async throws -> AccountDeleted = { try await APIClient.shared.deleteMe() },
         postAppleAuthorization: @escaping (String) async throws -> Void = { try await APIClient.shared.postAppleAuthorization(code: $0) },
         ledger: WipeLedger? = nil, now: @escaping () -> Date = { Date() }, authEntry: AuthEntry = SupabaseConfig.entry,
         recipientDefaults: UserDefaults? = nil, pushFile: URL? = nil, restoreClock: AppClock = SystemClock()) {
        self.recipientDefaults = recipientDefaults
        self.pushFile = pushFile
        self.client = client
        self.authEntry = authEntry
        self.settings = settings
        self.defaults = defaults
        self.wipeLocalData = wipeLocalData
        self.launchNotificationStep = launchNotificationStep
        self.deleteRemoteAccount = deleteRemoteAccount
        self.postAppleAuthorization = postAppleAuthorization
        self.ledger = ledger ?? WipeLedger(file: nil)
        self.now = now
        #if DEBUG
        if recipientDefaults != nil { observeAPIKeyAccount() }
        #endif
        machine = AuthMachine.make { [weak self] to, _ in self?.phase = to }
        // Read the Keychain synchronously so a relaunch goes straight to Today; the
        // SDK refreshes an expired token in the background. Without a stored session
        // the splash stays until the SDK's first event (or a short timeout).
        // The launch table can clear a ledger entry without a wipe. It still makes the legacy answer ineligible.
        if self.ledger.entry != nil { Analytics.resolveInstallOptIn(defaults: defaults) }
        let (stored, endsStoredSession) = resumeOwedWipe(stored: client?.currentSession)
        apply(stored, restoring: true)
        guard let client else {
            endRestoreSignedOut()
            return
        }
        // Not restoring: an interrupted sign-out's session is never published, whatever the SDK reports for it.
        if endsStoredSession { endRestoreSignedOut() }
        observation = Task { [weak self] in
            // Before the first event, so that none of them can carry the session this ends.
            if endsStoredSession {
                try? await client.signOut()
                self?.storedSessionEnded()
            }
            for await change in client.authStateChanges {
                guard let self else { return }
                if let id = change.session?.user.id {
                    // The Google flow validates the exchange before publishing its SDK session.
                    if self.exchangingGoogleCode { continue }
                    if id == self.discardedGoogleAccount, client.currentSession?.user.id != id { continue }
                }
                if change.event == .initialSession {
                    // Only ends restoring: the stored session was resolved above, and a late initial event must not
                    // undo a sign-out that happened since. It publishes only what the Keychain didn't answer with then.
                    if self.isRestoring, let s = change.session { self.apply(s, restoring: true) }
                    if self.isRestoring { self.endRestoreSignedOut() }
                    continue
                }
                // The SDK ended a session nobody signed out of: it expired. (A sign-out
                // the app started has already left `signedIn`, so it isn't read as one.)
                var reason: SignOutReason?
                if change.session == nil, self.session != nil, self.phase == .signedIn || self.phase == .refreshing {
                    self.signOutNotice = SignOutReason.sessionExpired.notice
                    self.machine.enter(.expired)
                    reason = .sessionExpired
                }
                self.apply(change.session, reason: reason)
            }
        }
        if isRestoring {
            let deadline = restoreClock.uptime() + .seconds(2)
            restoreTimeout = Task { [weak self] in
                do { try await restoreClock.sleep(untilUptime: deadline) } catch { return }
                if self?.isRestoring == true { self?.endRestoreSignedOut() }
            }
        }
    }

    var state: State {
        if isRestoring { return .restoring }
        return isSignedIn ? .signedIn : .signedOut
    }

    deinit {
        observation?.cancel()
        restoreTimeout?.cancel()
    }

    var isConfigured: Bool { client != nil }

    /// A session, or (Debug) API key mode.
    var isSignedIn: Bool { session != nil || staticBearer != nil }

    /// Changes whenever the caller does. Drives bootstrap and AppState resets.
    var accountID: String? {
        if let session { return session.user.id.uuidString }
        return staticBearer == nil ? nil : "apikey"
    }

    /// The wipe still owed, if any (the ledger's entry): Train's reads narrow while it's there (`TrainStore.ReadScope`).
    var owedWipe: OwedWipe? { ledger.entry }

    /// `apple`, `email`, … from the session (`app_metadata.provider`).
    var provider: String? {
        if case .string(let p) = user?.appMetadata["provider"] { return p }
        return nil
    }

    /// Fallback identity when the platform's `User` hasn't loaded: email, else "Apple ID".
    var identityDescription: String {
        if staticBearer != nil { return String(localized: "API key (developer)") }
        if let email = user?.email, !email.isEmpty { return email }
        return String(localized: "Apple ID")
    }

    #if DEBUG
    /// API-key mode changes in Settings without an SDK session event.
    private func observeAPIKeyAccount() {
        withObservationTracking {
            _ = settings.apiKeyMode
            _ = settings.devAPIKey
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if session == nil { publishPushBinding() }
                observeAPIKeyAccount()
            }
        }
    }
    #endif

    private var staticBearer: String? {
        #if DEBUG
        let key = settings.devAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return settings.apiKeyMode && !key.isEmpty ? key : nil
        #else
        return nil
        #endif
    }

    // MARK: Sign in with Apple

    /// `SignInWithAppleButton`'s request hook: scopes plus a fresh hashed nonce.
    func prepare(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Nonce.random()
        pendingNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Nonce.sha256(nonce)
    }

    /// `SignInWithAppleButton`'s completion hook.
    func complete(_ result: Result<ASAuthorization, Error>, directionEntry: Bool = false) async {
        guard !googleOAuthInFlight else { return }
        errorMessage = nil
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code == .canceled {
                if directionEntry { signInCancellations += 1 }
            } else {
                errorMessage = AuthMessage.text(for: error, during: directionEntry ? .socialSignIn : .signIn)
            }
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8),
                  let nonce = pendingNonce else {
                errorMessage = String(localized: "Apple didn't return a sign-in token. Please try again.")
                return
            }
            pendingNonce = nil
            let code = credential.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
            await signInWithApple(idToken: idToken, nonce: nonce, fullName: credential.fullName, authorizationCode: code,
                                  directionEntry: directionEntry)
        }
    }

    /// Exchanges Apple's ID token for a Supabase session. Apple sends the name
    /// only on the very first authorisation, so it's saved then as
    /// `full_name`. `signInWithIdToken` has no metadata parameter, so it goes
    /// through `update(user:)`, then a refresh puts it into the access token
    /// the platform reads.
    func signInWithApple(idToken: String, nonce: String, fullName: PersonNameComponents?,
                         authorizationCode: String? = nil, directionEntry: Bool = false) async {
        var signedIn = false
        await run(directionEntry ? .socialSignIn : .signIn) { client in
            var session = try await client.signInWithApple(idToken: idToken, nonce: nonce)
            if let name = Self.displayName(fullName) {
                do {
                    try await client.setFullName(name)
                    session = try await client.refreshSession()
                } catch {
                    // Not fatal: the platform shows the email until a name is known.
                }
            }
            try self.publish(session)
            signedIn = true
        }
        if signedIn, let authorizationCode { await sendAppleAuthorization(authorizationCode) }
    }

    /// `POST /v1/me/apple-authorization`, once per sign-in, right away: the code is
    /// single-use and valid for five minutes. It lets account deletion revoke the
    /// Apple grant. `422` (expired, used, other Apple ID) and `501` (not configured)
    /// are fine to ignore; APIClient retries a `503` once. Never logged.
    func sendAppleAuthorization(_ code: String) async {
        do {
            try await postAppleAuthorization(code)
        } catch {
            let status = (error as? APIError)?.status.map(String.init) ?? "-"
            APIStatus.log.notice("Apple authorization not stored (\(status, privacy: .public))")
        }
    }

    static func displayName(_ components: PersonNameComponents?) -> String? {
        guard let components else { return nil }
        let name = PersonNameComponentsFormatter().string(from: components)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    // MARK: Google sign-in and authenticated linking

    @discardableResult
    func continueWithGoogle(linking: Bool = false, directionEntry: Bool = false,
                            open: @MainActor (URL) async throws -> URL) async -> Bool {
        guard authEntry.googleEnabled || directionEntry, !isWorking, let client else { return false }
        let owner = session?.user.id
        let generation = accountChanges
        guard linking == (owner != nil), client.currentSession?.user.id == owner else { return false }
        if linking { linkError = nil } else { errorMessage = nil }
        googleOAuthInFlight = true
        otherWork = true
        defer {
            exchangingGoogleCode = false
            googleOAuthInFlight = false
            otherWork = false
        }
        do {
            let url = try await client.googleAuthorizationURL(linking: linking)
            try checkGoogleOwner(owner, generation: generation, client: client)
            let callback = try await open(url)
            try checkGoogleOwner(owner, generation: generation, client: client)
            // The Google identity is already another account's: Supabase redirects with that error and no code. Say so;
            // nothing is exchanged, and this account stays as it is.
            if linking, GoogleOAuth.isIdentityConflict(callback) {
                linkError = AuthMessage.googleIdentityConflict
                return false
            }
            guard GoogleOAuth.accepts(callback) else {
                Self.log.notice("google sign-in callback rejected: \(GoogleOAuth.callbackShape(callback), privacy: .public)")
                throw GoogleSignInFailure.invalidCallback
            }
            exchangingGoogleCode = true
            let result = try await client.session(from: callback)
            // The SDK stores its result before returning. Discard a callback that changed the
            // account during linking or finished after the original account ended.
            if (linking && result.user.id != owner) || accountChanges != generation || Task.isCancelled {
                discardedGoogleAccount = result.user.id
                if client.currentSession?.user.id == result.user.id { await signOut(reason: .sessionExpired) }
                throw CancellationError()
            }
            try publish(result)
            exchangingGoogleCode = false
            if linking { await loadSignInMethods() }
            return true
        } catch is SignInHeld {
            // `hold()` cleared the failure, so `errorMessage` says why the sign-in waits (`AuthMessage.signInHeld`), as
            // `run(_:)` leaves it for Apple. `clearTheWay` logged which guard held it.
            Self.log.notice("google sign-in: held")
            return false
        } catch {
            Self.log.notice("google sign-in failed: \(Self.reasonCode(error), privacy: .public)")
            if error.isCancellation, directionEntry, !linking, accountChanges == generation { signInCancellations += 1 }
            if !error.isCancellation, accountChanges == generation {
                if linking {
                    linkError = AuthMessage.googleLinkText(for: error)
                } else {
                    errorMessage = AuthMessage.text(for: error, during: directionEntry ? .socialSignIn : .signIn)
                }
            }
            return false
        }
    }

    static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "auth")

    /// A reason code for the device log: the error's type and domain code, never its text (which may name the account).
    static func reasonCode(_ error: Error) -> String {
        if error.isCancellation { return "cancelled" }
        if case GoogleSignInFailure.invalidCallback? = error as? GoogleSignInFailure { return "invalid_callback" }
        let ns = error as NSError
        return "\(String(describing: type(of: error))) \(ns.domain) \(ns.code)"
    }

    private func checkGoogleOwner(_ owner: UUID?, generation: Int, client: AuthClientProtocol) throws {
        try Task.checkCancellation()
        guard accountChanges == generation, session?.user.id == owner, client.currentSession?.user.id == owner else {
            throw CancellationError()
        }
    }

    private enum GoogleSignInFailure: Error { case invalidCallback }

    // MARK: sign-in methods (Profile → Account)

    /// The account's sign-in methods, once loaded.
    private(set) var signInMethods: [SignInMethod] = []
    /// Why adding a sign-in method failed, in one sentence.
    private(set) var linkError: String?
    private var pendingLinkNonce: String?

    var hasAppleSignIn: Bool { signInMethods.contains { $0.provider == "apple" } || provider == "apple" }
    var hasGoogleSignIn: Bool { signInMethods.contains { $0.provider == "google" } || provider == "google" }

    /// A build that offers only Apple and Google (`AuthEntry.social`) couldn't sign this account in again: it has neither
    /// (loaded, else the session's provider). Every sign-out a person starts asks first while this holds (RFT-195):
    /// Profile's Log out, onboarding's "Use another account" and the account hint's "Use the other account".
    var signInMethodMissing: Bool { signInMethodMissing(directionEntry: false) }

    func signInMethodMissing(directionEntry: Bool) -> Bool {
        isSignedIn && (authEntry == .social || directionEntry) && !hasAppleSignIn && !hasGoogleSignIn
    }

    /// Whether a sign-out the person starts has to ask first. An account already known to have Apple or Google keeps it
    /// (the platform has no unlink), so it loads nothing; otherwise it loads the methods first, and when they can't load,
    /// an email session counts as having neither (fails safe). Never signs out.
    func signOutNeedsSignInMethod(directionEntry: Bool = false) async -> Bool {
        guard signInMethodMissing(directionEntry: directionEntry) else { return false }
        await loadSignInMethods()
        return signInMethodMissing(directionEntry: directionEntry)
    }

    func loadSignInMethods() async {
        guard let client, let account = accountID else { return }
        let methods = try? await client.identities()
        // Another account meanwhile: those were the previous one's.
        guard let methods, accountID == account else { return }
        signInMethods = methods
    }

    /// "Add Sign in with Apple"'s request hook: no scopes (the account has its name), a fresh nonce.
    func prepareLink(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Nonce.random()
        pendingLinkNonce = nonce
        request.requestedScopes = []
        request.nonce = Nonce.sha256(nonce)
    }

    /// Links the Apple ID to this account, so either sign-in opens the same data.
    @discardableResult
    func completeLink(_ result: Result<ASAuthorization, Error>) async -> Bool {
        guard !googleOAuthInFlight else { return false }
        linkError = nil
        guard let client else { return false }
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                linkError = AuthMessage.text(for: error, during: .link)
            }
            return false
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let idToken = String(data: tokenData, encoding: .utf8),
                  let nonce = pendingLinkNonce else {
                linkError = String(localized: "Apple didn't return a sign-in token. Please try again.")
                return false
            }
            pendingLinkNonce = nil
            otherWork = true
            defer { otherWork = false }
            do {
                try publish(try await client.linkApple(idToken: idToken, nonce: nonce))
                await loadSignInMethods()
                if let code = credential.authorizationCode.flatMap({ String(data: $0, encoding: .utf8) }) {
                    await sendAppleAuthorization(code)
                }
                return true
            } catch {
                linkError = AuthMessage.linkText(for: error)
                return false
            }
        }
    }

    // MARK: email + password

    enum SignUpOutcome: Equatable {
        case signedIn
        /// The project requires confirmation: show "Check your inbox".
        case confirmEmail
    }

    /// `nil` on failure (`errorMessage` says why).
    func signUp(name: String, email: String, password: String) async -> SignUpOutcome? {
        var outcome: SignUpOutcome?
        await run(.signUp) { client in
            let session = try await client.signUp(email: Self.normalized(email), password: password,
                                                  fullName: name.trimmingCharacters(in: .whitespacesAndNewlines),
                                                  redirectTo: SupabaseConfig.redirectURL)
            if let session {
                try self.publish(session)
                outcome = .signedIn
            } else {
                outcome = .confirmEmail
            }
        }
        return outcome
    }

    @discardableResult
    func logIn(email: String, password: String) async -> Bool {
        var ok = false
        await run(.signIn) { client in
            try self.publish(try await client.signIn(email: Self.normalized(email), password: password))
            ok = true
        }
        return ok
    }

    @discardableResult
    func resendConfirmation(email: String) async -> Bool {
        var ok = false
        await run(.emailLink) { client in
            try await client.resendSignUpConfirmation(email: Self.normalized(email), redirectTo: SupabaseConfig.redirectURL)
            ok = true
        }
        return ok
    }

    /// Sends the reset link. Reports success for unknown addresses too, so the
    /// screen never reveals whether an account exists.
    @discardableResult
    func sendPasswordReset(email: String) async -> Bool {
        var ok = false
        await run(.emailLink) { client in
            // PKCE links don't say they are for recovery; remember it until the link comes back.
            self.defaults.set(Date.now, forKey: Self.recoveryKey)
            try await client.resetPassword(email: Self.normalized(email), redirectTo: SupabaseConfig.redirectURL)
            ok = true
        }
        return ok
    }

    @discardableResult
    func updatePassword(_ password: String) async -> Bool {
        // `social` builds offer no password sign-in, so they set no password either.
        guard authEntry.emailEnabled else {
            needsNewPassword = false
            return false
        }
        var ok = false
        await run(.newPassword) { client in
            try await client.updatePassword(password)
            self.needsNewPassword = false
            ok = true
        }
        return ok
    }

    // MARK: deep links

    /// `ryft://auth/callback?code=…` from a confirmation or reset email.
    /// Returns whether the URL was ours.
    @discardableResult
    func handle(_ url: URL, allowsLegacySignIn: Bool = true) async -> Bool {
        if GoogleOAuth.isReturnPath(url) { return true }
        guard SupabaseConfig.isAuthCallback(url) else { return false }
        // The SDK has a single PKCE verifier. An unrelated link must not consume an active Google flow's verifier.
        guard allowsLegacySignIn, !googleOAuthInFlight, authEntry.emailEnabled else { return true }
        await run(.link) { client in
            let session = try await client.session(from: url)
            // Written first: a held link's session is published at a later launch, which `publish` tells by this.
            if Self.isRecoveryLink(url) || self.recoveryRequestedRecently {
                self.defaults.set(session.user.id.uuidString, forKey: Self.recoveringKey)
            }
            try self.publish(session)
        }
        return true
    }

    private static let recoveryKey = "auth.recoveryRequestedAt"
    /// The account a recovery link signed in, until its session is published: `recoveryKey` can't say a link was opened.
    private static let recoveringKey = "auth.recoveringAccount"

    /// Supabase reset links are valid for an hour by default.
    private var recoveryRequestedRecently: Bool {
        guard let at = defaults.object(forKey: Self.recoveryKey) as? Date else { return false }
        return Date.now.timeIntervalSince(at) < 3600
    }

    private static func isRecoveryLink(_ url: URL) -> Bool {
        URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
            .contains { $0.name == "type" && $0.value == "recovery" } ?? false
    }

    private static func normalized(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    // MARK: log out, delete

    /// Log out: drops the session, cached responses, HealthKit anchors and
    /// per-user defaults, so another account on this phone starts from scratch.
    func signOut(reason: SignOutReason = .user) async {
        _ = await signOut(reason: reason, beforeWipe: { true })
    }

    /// Profile can veto a user logout after push unregister. Keep the final check synchronous with
    /// the first irreversible step. Expiry and account deletion never depend on a UI confirmation.
    func signOut(reason: SignOutReason, beforeWipe: @MainActor () -> Bool) async -> Bool {
        // Still authorised: let the app clean up remotely (the push registration).
        // An expired session can't; a deleted account took everything with it.
        // `isLeaving` from here until the session is gone (or this gives up), not only until the push deregistration
        // answered.
        let userLeaves = reason == .user && isSignedIn
        if userLeaves { beginLeave() }
        defer { if userLeaves { endLeave() } }
        if userLeaves {
            let generation = accountChanges
            await beforeSignOut?()
            guard generation == accountChanges, beforeWipe() else { return false }
        }
        clearPushBinding()
        // Leave `signedIn` first, so the SDK's own `.signedOut` event isn't read as an expiry.
        machine.enter(reason == .sessionExpired ? .expired : .signedOut)
        signOutNotice = reason.notice
        endingReason = reason
        defer { endingReason = nil }
        #if DEBUG
        if settings.apiKeyMode {
            settings.apiKeyMode = false
            perform(Wipe(reason: reason, account: nil))
        }
        #endif
        // Written down while the session is still stored: from here a kill leaves a debt. Without a session `apply`
        // won't wipe, so nothing would ever end an entry.
        if let leaving = session?.user.id.uuidString {
            ledger.begin(Wipe(reason: leavingReason(reason, of: leaving), account: leaving), at: now())
        }
        // The SDK drops the local session before calling /logout, so this also works offline.
        try? await client?.signOut()
        apply(nil, reason: reason)
        return true
    }

    /// `isLeaving` turns true, then `onLeaveStart` runs, both before anything is awaited.
    private func beginLeave() {
        leavesPending += 1
        onLeaveStart?()
    }

    private func endLeave() {
        leavesPending -= 1
    }

    /// `DELETE /v1/me` (data, then the Supabase user), then the same as log out.
    /// The platform answers 503 when nothing was deleted; APIClient retries
    /// that after `Retry-After`. On failure the account stays signed in.
    @discardableResult
    func deleteAccount() async -> Bool {
        let account = session?.user.id.uuidString
        let changesAtStart = accountChanges
        errorMessage = nil
        errorDetails = nil
        otherWork = true
        defer { otherWork = false }
        beginLeave()
        defer { endLeave() }
        await beforeSignOut?()
        guard accountChanges == changesAtStart else { return false }
        // From here this account's session ending for any reason ends as this deletion (no parking), and its uploads
        // stop.
        deletingAccount = account
        defer { deletingAccount = nil }
        onAccountDeletionStart?()
        let result: AccountDeleted
        do {
            result = try await Self.$requestAccountGeneration.withValue(changesAtStart) {
                try await deleteRemoteAccount()
            }
        } catch {
            // The account changed meanwhile, or the call was cancelled (a switch cuts its retries short): whoever is
            // here now didn't ask, so no message.
            guard !error.isCancellation, accountChanges == changesAtStart else { return false }
            // 503 (after APIClient's retries) means nothing was deleted.
            errorMessage = (error as? APIError)?.status == 503
                ? String(localized: "RYFT couldn't delete your account just now. Nothing was deleted. Try again in a moment.")
                : error.localizedDescription
            errorDetails = error.diagnosticDetails
            return false
        }
        let reason = SignOutReason.accountDeleted(background: !result.authUserDeleted)
        // Both only once `DELETE /v1/me` succeeded, and before the sign-out below: Train purges the deleted account's
        // queued erasures, and its analytics answer and withdrawal markers go (an expiry during this request can run a
        // deletion wipe before the platform answered).
        if let account {
            onAccountDeleted?(account)
            defaults.removeObject(forKey: Analytics.answerKey(account))
            defaults.removeObject(forKey: ConsentState.unresolvedWithdrawalKey(account))
            defaults.removeObject(forKey: ConsentState.analyticsWithdrawalHoldKey(account))
        }
        if session == nil {
            // The session ended while the platform deleted (a concurrent final 401), and nothing else happened since:
            // the deletion's notice and wipe. If another account came and went meanwhile, the notice isn't its, and a
            // wipe would take what it parked: the deleted account's data already went when its session ended.
            if accountChanges == changesAtStart + 1 {
                signOutNotice = reason.notice
                wipeLeaving(Wipe(reason: reason, account: account))
            }
        } else if session?.user.id.uuidString == account {
            await signOut(reason: reason)
        }
        // Otherwise another account signed in meanwhile (`DELETE /v1/me` retries 503s for up to about 90 s): the
        // deleted account's data went when its session ended as this deletion; the new account stays signed in, with
        // its data and without the notice.
        return true
    }

    // MARK: state

    private func endRestoreSignedOut() {
        Analytics.resolveInstallOptIn(defaults: defaults)
        machine.enter(.signedOut)
    }

    /// Runs one Supabase call with the busy flag and calm error copy.
    private func run(_ context: AuthMessage.Context, _ body: (AuthClientProtocol) async throws -> Void) async {
        guard let client else {
            errorMessage = SupabaseConfig.problem ?? String(localized: "Sign-in isn't set up in this build.")
            return
        }
        errorMessage = nil
        // Sign-ins move the session machine; other calls only make the screen busy.
        let signsIn: Bool
        switch context {
        case .signIn, .socialSignIn, .signUp, .link: signsIn = true
        default: signsIn = false
        }
        if signsIn { machine.enter(.signingIn) } else { otherWork = true }
        defer {
            if signsIn {
                if phase == .signingIn { machine.enter(isSignedIn ? .signedIn : .signedOut) }
            } else {
                otherWork = false
            }
        }
        do {
            try await body(client)
        } catch is SignInHeld {
            // `errorMessage` says why; `clearTheWay` logged which guard held it.
            Self.log.notice("sign-in held")
        } catch {
            Self.log.notice("sign-in failed: \(Self.reasonCode(error), privacy: .public)")
            errorMessage = AuthMessage.text(for: error, during: context)
        }
    }

    /// What the SDK reported or the launch restored. A sign-in the user is waiting for goes through `publish`, which
    /// says when it's held. `reason`: why a session that ends here ended. Without one (the SDK ended it on its own) it's
    /// an expiry, which keeps the account's unsent activities parked rather than deleting them.
    private func apply(_ newSession: Session?, reason: SignOutReason? = nil, restoring: Bool = false) {
        if let newSession {
            try? publish(newSession, restoring: restoring)
            return
        }
        if !restoring { Analytics.resolveInstallOptIn(defaults: defaults) }
        // The recovery link's session has gone, so that question has no account to ask any more.
        if client?.currentSession == nil { defaults.removeObject(forKey: Self.recoveringKey) }
        let leaving = session?.user.id.uuidString
        let ending = leavingReason(reason ?? endingReason ?? .sessionExpired, of: leaving)
        if session != nil {
            // Logged out (by the user, account deleted, or the session expired).
            wipeLeaving(Wipe(reason: ending, account: leaving))
            needsNewPassword = false
        }
        replaceSession(with: nil, ending: ending)
    }

    /// The one way to `session`. `AccountScope` follows it, so per-account state is always the published account's.
    private func publish(_ newSession: Session, restoring: Bool = false) throws {
        let account = newSession.user.id.uuidString
        // The previous owner is still recorded here. A fresh sign-in can't adopt the legacy answer.
        let ownsLegacyAnswer = restoring && ledger.entry == nil && defaults.string(forKey: Self.lastUserKey) == account
        if newSession.user.id != session?.user.id { try clearTheWay(for: newSession.user.id) }
        Analytics.resolveInstallOptIn(defaults: defaults, account: ownsLegacyAnswer ? account : nil)
        if session == nil { signOutNotice = nil }
        signInHeld = false
        defaults.set(account, forKey: Self.lastUserKey)
        if defaults.string(forKey: Self.recoveringKey) == account {
            // A build without email sign-in (`social`) has no password form: the marker is spent without asking.
            if authEntry.emailEnabled { needsNewPassword = true }
            defaults.removeObject(forKey: Self.recoveryKey)
        }
        defaults.removeObject(forKey: Self.recoveringKey)
        replaceSession(with: newSession, ending: nil)
    }

    /// No session over an owed wipe (design.md §4, At sign-in). Reads the ledger as well as the owner: a debt can stand
    /// with no owner left, after a wipe that returned true during a sign-out's SDK call or that a deletion repeated.
    private func clearTheWay(for incoming: UUID) throws {
        // The entry stands until the SDK call returns, whatever a wipe answers: a kill now would resume it over this
        // session. The call may take this session with it too, so it's neither tried nor published.
        guard !endingStoredSession else { throw held("ending_stored_session") }
        if ledger.entry?.scrubOnly == true { ledger.clear() }
        let owed = ledger.entry
        let owner = session?.user.id ?? defaults.string(forKey: Self.lastUserKey).flatMap(UUID.init(uuidString:))
        if let owed, owed.wipe.account == incoming.uuidString {
            // What the launch table's `.forget` does, for a launch that couldn't read either: its rows are live work.
            // A process with a refused pass doesn't end the debt, and the rows are no less its own.
            if owed.publishedOver, owner == nil || owner == incoming {
                if !passRefused { ledger.clear() }
                return
            }
            // A late `.initialSession`: the launch couldn't read the session or the entry, so this is a sign-out a kill
            // interrupted, not a sign-in. The next launch's table ends it.
            if isRestoring { throw held("restoring_over_owed_wipe") }
            if isReturn(owed, of: incoming, owner: owner) {
                // One attempt, then the rows are its work again, and a true pass has ended the debt. After a refusal
                // it stands, marked as published over: as it was, the next launch would read an interrupted sign-out
                // and take this account's live work. If the disk won't take the mark, no file is safer than that one,
                // and this process still has the entry.
                retry(owed)
                if !ledger.update({ $0.publishedOver = true }) { ledger.removeFile() }
                return
            }
        }
        // A different account on this phone starts from scratch.
        guard owed != nil || (owner != nil && owner != incoming) else { return }
        guard !passRefused else { throw held("pass_refused_earlier") }
        let leaving = owner?.uuidString ?? owed?.wipe.account
        var clearing = Wipe(reason: nil, account: leaving)
        // The last account's session is gone and nothing says why: a sign-out and a deletion write the ledger before
        // the SDK drops the session, an expiry only after it, so a kill in between leaves exactly this. Its unsent
        // workouts park as an expiry's would (RFT-124, residual risk 1).
        if owed == nil, session == nil, owner != nil { clearing.expired = true }
        guard wipe(clearing) else {
            throw held(ledger.storeStepLeftFiles ? "wipe_refused_store_left_files" : "wipe_refused_steps")
        }
    }

    /// `hold()`, with which guard held it in the device log (a reason code only, no account).
    private func held(_ reason: StaticString) -> SignInHeld {
        Self.log.notice("sign-in held: \(String(describing: reason), privacy: .public)")
        return hold()
    }

    /// The entry's account coming back to its own rows. Its name alone doesn't say that. Another owner's rows are in the
    /// store if `lastUserKey` names someone else, or if a build before the hold wrote the entry and may have published
    /// someone over it. And a deletion's entry isn't a return: the account is going, and so are its rows.
    private func isReturn(_ owed: OwedWipe, of incoming: UUID, owner: UUID?) -> Bool {
        (owner == nil || owner == incoming) && owed.endsOwnSession && owed.wipe.reason?.isDeletion != true
    }

    /// Nothing runs under a held account: `accountID` stays nil, and the SDK keeps its session for the next launch to
    /// publish. A published account's session ends here, hooks included, because a wiped account can't stay on screen.
    /// After a refused pass the next launch lets it in. Otherwise its next SDK event comes back through `publish`.
    @discardableResult
    private func hold() -> SignInHeld {
        Analytics.resolveInstallOptIn(defaults: defaults)
        signInHeld = true
        needsNewPassword = false
        replaceSession(with: nil, ending: nil)
        machine.enter(.signedOut)
        return SignInHeld()
    }

    /// `ending`: why the leaving session ended; nil for a sign-in.
    private func replaceSession(with newSession: Session?, ending: SignOutReason?) {
        if newSession?.user.id != session?.user.id {
            // Sign-in methods belong to the account they were loaded for.
            signInMethods = []
            linkError = nil
            accountChanges += 1
            onAccountWillChange?(session?.user.id.uuidString, newSession?.user.id.uuidString, ending)
        }
        session = newSession
        publishPushBinding()
        user = newSession?.user
        // The machine follows the session (sign-outs set their phase before getting here).
        if newSession != nil {
            machine.enter(.signedIn)
        } else if phase == .signedIn || phase == .refreshing {
            machine.enter(.signedOut)
        }
    }

    private static let lastUserKey = AccountScope.defaultsKey

    /// While its deletion runs, the account's session ending for any reason ends as the deletion (its outcome isn't
    /// known yet; `Wipe.parking` is what matters). A deletion's own reason keeps its `background`.
    private func leavingReason(_ real: SignOutReason, of leaving: String?) -> SignOutReason {
        deletingAccount != nil && deletingAccount == leaving ? real.asDeletion : real
    }

    /// Written down first. A wipe that returned false leaves the entry.
    @discardableResult
    private func wipe(_ wipe: Wipe) -> Bool {
        let at = now()
        ledger.begin(wipe, at: at)
        // An entry this wipe doesn't park with is another debt, and its date isn't this wipe's.
        var stamped = wipe
        // A merged wipe keeps the workout parking of the entry it merges (`WipeLedger.merged`): B's sign-in settling
        // A's owed expiry parks A's unsent workouts as the launch's pass would (RFT-124, Codex round 4).
        if let merged = ledger.entry?.wipe, merged.account == wipe.account, merged.trainParking != nil {
            stamped.expired = true
        }
        stamped.since = ledger.entry.flatMap { $0.wipe.parking == wipe.parking ? $0.since : nil } ?? at
        // The latest expiry's date, as `begin` wrote it: only ever this account's.
        stamped.expiredAt = ledger.entry.flatMap { $0.wipe.account == wipe.account ? $0.wipe.expiredAt : nil }
        // Another account's device steps aren't done by these: that account's own state is still there.
        stamped.storeOnly = ledger.entry.map { $0.deviceStepsDone && $0.wipe.account == wipe.account } ?? false
        return settled(stamped)
    }

    /// The entry as it stands, with no new `begin`: its date is the first attempt's whatever the clock says now.
    private func retry(_ owed: OwedWipe) {
        var wipe = owed.wipe
        wipe.storeOnly = owed.deviceStepsDone
        if settled(wipe) { forgetOwner() }
    }

    /// One pass. True ends the entry, and false leaves it with the device steps marked done, so a retry skips them.
    /// Files the replace left mean false, whatever the store answers, and so does any pass after a refused one.
    private func settled(_ wipe: Wipe) -> Bool {
        if !perform(wipe) || ledger.storeStepLeftFiles { passRefused = true }
        let wiped = !passRefused
        if wiped, !endingStoredSession {
            endDebt()
        } else {
            ledger.update { $0.deviceStepsDone = true }
        }
        wipedWhileEnding = wiped && endingStoredSession
        return wiped
    }

    private func storedSessionEnded() {
        endingStoredSession = false
        if wipedWhileEnding { endDebt() }
    }

    /// A hold ends with the debt only if nobody is left to publish: a stored session still comes in at the next launch.
    private func endDebt() {
        ledger.clear()
        if client?.currentSession == nil { signInHeld = false }
    }

    @discardableResult
    private func perform(_ wipe: Wipe) -> Bool {
        clearPushBinding()
        // The upload hold ends even when the wipe runs before onboarding. Analytics keeps its hold for this account.
        if let account = wipe.account { ConsentState.clearUploadWithdrawalOnAccountChange(of: account, defaults: defaults) }
        // The check-in erasures this iPhone still owes RYFT are kept per account, beside it, through a sign-out and an
        // expiry: that account sends them when it's back (`RecoveryCheckinStore.deletesKey`). Its deletion erased them.
        if let account = wipe.account, wipe.reason?.isDeletion == true {
            defaults.removeObject(forKey: RecoveryCheckinStore.deletesKey(account))
            defaults.removeObject(forKey: RecoveryCheckinStore.erasuresKey(account))
            defaults.removeObject(forKey: HydrationStore.deletesKey(account))
        }
        Analytics.clearInstallOptIn(defaults: defaults)
        let wiped = wipeLocalData(wipe)
        if wiped, let account = wipe.account { defaults.removeObject(forKey: HydrationStore.refusalKey(account)) }
        onWipe?(wipe)
        return wiped
    }

    /// A wipe that leaves nobody signed in. Failed, the debt is the ledger's.
    private func wipeLeaving(_ wipe: Wipe) {
        if self.wipe(wipe) { forgetOwner() }
    }

    private func forgetOwner() {
        defaults.removeObject(forKey: Self.lastUserKey)
    }

    /// The launch table (design.md §4), before anything is published. Runs ahead of the store, which reads what it
    /// leaves in `forStoreStep`; a wipe here is what first opens it. Returns the session to publish, and whether the
    /// stored one is ended instead: an interrupted sign-out. A session whose wipe failed here is held. `passRefused` then
    /// stops the SDK's events, a sign-in and `finishOwedWipe` from trying again. A return and a leaving account still run
    /// a pass, and none can end the debt.
    private func resumeOwedWipe(stored: Session?) -> (publish: Session?, endsStored: Bool) {
        // First, so the pass below opens the store on a resolved ledger (the launch order, `TrainStore.shared`).
        ledger.resolvedAtLaunch = true
        guard let owed = ledger.entry else { return (stored, false) }
        switch WipeResume.decide(owed, stored: stored?.user.id.uuidString, now: now()) {
        case .forget:
            ledger.clear()
            return (stored, false)
        case .scrub:
            ledger.forStoreStep = owed
            return (nil, false)
        case .wipeAfterFirstFrame(let endSession):
            ledger.forStoreStep = owed
            resumedOwedWipe = true
            endingStoredSession = endSession
            // The parked rows wait for the first frame; the notification step touches none of them, so it runs now,
            // unless it ran before the kill (review N-1). A background launch shows no frame, and would otherwise keep
            // the ended session's notifications and APNs registration until a foreground one. The retry after the frame
            // runs the device steps again with the rest, this one included: it's idempotent.
            if !owed.deviceStepsDone { launchNotificationStep(owed.wipe) }
            return (endSession ? nil : stored, endSession)
        case .wipeNow(let narrow, let endSession):
            if narrow { ledger.update { $0.wipe = $0.wipe.narrowed() } }
            ledger.forStoreStep = ledger.entry
            resumedOwedWipe = true
            triedOwedWipe = true
            endingStoredSession = endSession
            if let entry = ledger.entry { retry(entry) }
            if endSession { return (nil, true) }
            guard stored == nil || ledger.entry == nil else {
                _ = held(ledger.storeStepLeftFiles ? "launch_wipe_refused_store_left_files" : "launch_wipe_refused_steps")
                return (nil, false)
            }
            return (stored, false)
        }
    }

    /// After the first frame, and in the nightly compaction. An owed wipe taken up changes no account, so `onChange`
    /// doesn't run: a kill left the account's reminders and alarms scheduled, and its open workout on a row that's gone.
    func finishOwedWipe(train: TrainCoordinator, bedtime: BedtimePlanner) async {
        guard finishOwedWipe() else { return }
        train.accountChanged()
        // The resumed wipe's notification step (every notification, the owner key, APNs) has run: before the kill, or at
        // this launch (`resumeOwedWipe`, review N-1). The retry just now ran any device step the kill left (it's
        // `storeOnly` only when they had all run). The reminders drop this side's ledger and plan for whoever is
        // current; the owner check takes anything another account's that's left (design.md §9.3).
        await bedtime.reminders.accountChanged()
        await bedtime.accountChanged()
    }

    /// The parked wipe the launch left, or a retry of one that failed. True when a wipe was taken up, at this launch or
    /// now. Never over a session: a published one's rows are its own, and a stored one the launch couldn't read (the
    /// entry too, before the first unlock) goes through the launch table at the next launch. One this launch is ending
    /// isn't in the way. Never after a refused pass: the next sign-in would be published over what it left.
    @discardableResult
    func finishOwedWipe() -> Bool {
        defer { resumedOwedWipe = false }
        guard session == nil, endingStoredSession || client?.currentSession == nil, !triedOwedWipe, !passRefused,
              let owed = ledger.entry else { return resumedOwedWipe }
        guard !owed.scrubOnly else {
            if !ledger.storeStepLeftFiles { ledger.clear() }
            return resumedOwedWipe
        }
        triedOwedWipe = true
        retry(owed)
        return true
    }

    /// Live wipe: cached API responses, HealthKit anchors (the next account
    /// re-syncs the full backfill) and per-user UserDefaults. False when the store may still hold the data.
    static func wipeSharedLocalData(_ wipe: Wipe) -> Bool {
        steps(of: wipe, before: {
            HealthKitManager.shared.stopBodyMass()
            HealthKitManager.shared.resetAnchors()
            SyncEngineState.wipe(defaults: .standard)
            Settings.shared.clearPerUserState()
            // The App Attest key is the account's: its Keychain item now, then its token and any renewal (ADR 0023).
            AppAttestor.live.wipe()
            liveNotificationStep(wipe)
            #if canImport(AlarmKit)
            if #available(iOS 26.0, *) { AlarmKitWake.cancelAll() }
            #endif
        }, store: wipeStoreStep, after: {
            RestActivityController.shared.end()
            // Bedtime & wake's schedules and planned nights (its reminders and alarms go with the
            // account change: `BedtimePlanner.accountChanged`).
            BedtimePlanner.wipe(defaults: .standard)
            // Whether to save workouts to Apple Health is the account's choice.
            WorkoutHealthExport.wipe(defaults: .standard)
            // So are the route default, auto-pause and recent sports.
            ActivityPreferences.wipe(defaults: .standard)
            // A sign-out while the export's share sheet is open (a final 401, or the account deleted): the file holds
            // all of the account's data.
            DataExport.removeFiles()
        })
    }

    /// The wipe's notification step, for every reason (design.md §9.1): every notification of the account's, pending and
    /// delivered (its server alerts in Notification Center too, its wake notifications below iOS 26), and whose they were
    /// (`ReminderScheduler.wipe`), and the journal reminder's settings, but a session expiry's account keeps its own (review
    /// S-4); then APNs: this iPhone gets no remote notification until the app registers again. That ends nothing on the
    /// platform. A sign-out sent `DELETE /v1/devices/{id}/push` before this (a failure is ignored), and an expired session
    /// can't, so the platform may still hold this iPhone's token for the account that left. iOS often hands the next
    /// registration the same token, and the platform moves it only on an accepted `POST`: until then that account's
    /// alerts can reach this iPhone again (review S-1, API_REQUESTS NT7). `PushRegistrar` doesn't register behind the
    /// invite gate, and unregisters again after a refused `POST`. The accepted registration's record goes with the
    /// store. AlarmKit's wake alarms go beside it (iOS 26).
    static func notificationStep(_ wipe: Wipe, center: NotificationWiping, defaults: UserDefaults, unregister: () -> Void) {
        ReminderScheduler.wipe(center, defaults: defaults, parking: wipe.parking)
        unregister()
    }

    /// The step on the app's own centre and defaults: in every wipe's device step, and at launch for a wipe resumed after
    /// the first frame. Never through `AppEnvironment.live` (ADR 0020).
    static func liveNotificationStep(_ wipe: Wipe) {
        notificationStep(wipe, center: UNUserNotificationCenter.current(), defaults: .standard,
                         unregister: { UIApplication.shared.unregisterForRemoteNotifications() })
    }

    /// A retry (`storeOnly`) leaves the device steps alone, so it doesn't restart the backfill.
    static func steps(of wipe: Wipe, before: () -> Void, store: (Wipe) -> Bool, after: () -> Void) -> Bool {
        if wipe.storeOnly { return store(wipe) }
        before()
        let wiped = store(wipe)
        after()
        return wiped
    }

    private static func wipeStoreStep(_ wipe: Wipe) -> Bool {
        storeStep(wipe, store: { TrainStore.shared.wipe($0) }, memory: {
            // Its replay stops now, not when the app's account-change handler runs a runloop later.
            TrainSyncService.shared.accountChanged()
            TrainLibrary.shared.wipe()
            // And nothing draws the deleted rows again before that handler: on iOS 18 and 26 that's a fatal error.
            TrainCoordinator.existing?.releaseRows()
        })
    }

    /// The store, and what shows or holds its rows: every pass runs this, a retry too. The first pass's clear doesn't
    /// last when its store refused: `onWipe` can write the widget again from the row that survived.
    static func storeStep(_ wipe: Wipe, widget: URL? = ReadinessSnapshot.sharedFile, store: (Wipe) -> Bool,
                          memory: () -> Void) -> Bool {
        // The lock screen must not keep showing this account's readiness.
        ReadinessSnapshot.clear(widget)
        // Cached read models, logged sessions, the offline library and queued uploads are per account; after an
        // expiry the account's unconfirmed activities stay, parked (design.md §8.4).
        let wiped = store(wipe)
        memory()
        return wiped
    }
}

/// The ledger's file format. `since` has no safe default, and an entry without one is no entry.
extension AuthService.Wipe: Codable {
    private enum CodingKeys: String, CodingKey { case reason, account, since, storeOnly, expired, expiredAt }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        reason = try values.decodeIfPresent(AuthService.SignOutReason.self, forKey: .reason)
        account = try values.decodeIfPresent(String.self, forKey: .account)
        since = try values.decode(Date.self, forKey: .since)
        storeOnly = try values.decodeIfPresent(Bool.self, forKey: .storeOnly) ?? false
        expired = try values.decodeIfPresent(Bool.self, forKey: .expired) ?? false
        // An entry from before it: every workout dates from `since`, as it did.
        expiredAt = try values.decodeIfPresent(Date.self, forKey: .expiredAt)
    }
}

extension AuthService.SignOutReason {
    var isDeletion: Bool {
        if case .accountDeleted = self { return true }
        return false
    }

    /// The reason as a deletion: a deletion's own as it is, any other end of a session being deleted as one.
    var asDeletion: Self { isDeletion ? self : .accountDeleted(background: false) }

    /// The one line Welcome shows, or nil for an ordinary log out.
    var notice: String? {
        switch self {
        case .user: return nil
        case .sessionExpired: return String(localized: "You were signed out. Log in again to continue.")
        case .accountDeleted(let background):
            return background
                ? String(localized: "Your RYFT data is deleted. Removing the sign-in will finish in the background.")
                : String(localized: "Your RYFT account and data are deleted.")
        }
    }
}

// MARK: - messages

/// A sign-in the SDK accepted and the app won't publish: a wipe is still owed (design.md §4).
struct SignInHeld: Error {}

/// Calm, inline error copy. Never says whether an email has an account.
enum AuthMessage {
    static var signInHeld: String {
        String(localized: "RYFT couldn't finish removing the previous account from this iPhone. Close RYFT and open it again to continue.",
               comment: "Welcome and Log in: the new sign-in has to wait until the last account's data is gone from this phone.")
    }

    /// Adding Sign in with Apple to an account.
    static func linkText(for error: Error) -> String {
        if error is URLError || (error as NSError).domain == NSURLErrorDomain {
            return String(localized: "No connection. Check your internet and try again.")
        }
        guard case .api(_, let code, _, _) = error as? AuthError else {
            return String(localized: "Something went wrong. Please try again.")
        }
        switch code {
        case .identityAlreadyExists:
            return String(localized: "This Apple ID already belongs to another RYFT account. Log out and continue with Apple to use that one.")
        case .manualLinkingDisabled:
            return String(localized: "Adding Sign in with Apple isn't switched on for RYFT yet. Try again later.")
        default:
            return String(localized: "Something went wrong. Please try again.")
        }
    }

    static var googleIdentityConflict: String {
        String(localized: "This Google account is already linked to a RYFT account. Contact support if you need help keeping your data.")
    }

    static func googleLinkText(for error: Error) -> String {
        if case .api(_, .identityAlreadyExists, _, _) = error as? AuthError { return googleIdentityConflict }
        if case .api(_, .manualLinkingDisabled, _, _) = error as? AuthError {
            return String(localized: "Adding Google sign-in is unavailable. Try again later.")
        }
        return text(for: error, during: .signIn)
    }

    enum Context { case signIn, socialSignIn, signUp, emailLink, newPassword, link }

    static func text(for error: Error, during context: Context) -> String {
        if error is URLError || (error as NSError).domain == NSURLErrorDomain {
            return String(localized: "No connection. Check your internet and try again.")
        }
        if context == .socialSignIn {
            return String(localized: "Sign-in didn't work. Try again.", comment: "Generic Apple or Google sign-in failure in Direction.")
        }
        if context == .link {
            return String(localized: "This link has expired or was already used. Request a new one.")
        }
        guard case .api(_, let code, _, let response) = error as? AuthError else {
            return String(localized: "Something went wrong. Please try again.")
        }
        switch code {
        case .invalidCredentials:
            return String(localized: "Email or password is wrong.")
        case .emailNotConfirmed:
            return String(localized: "Confirm your email first: open the link we sent you.")
        case .weakPassword:
            return String(localized: "Choose a stronger password with at least \(AuthService.minimumPasswordLength)\u{00A0}characters.")
        case .samePassword:
            return String(localized: "Choose a password you haven't used before.")
        case .userAlreadyExists, .emailExists:
            return String(localized: "This email can't be used for a new account. Log in instead, or reset your password.")
        case .signupDisabled:
            return String(localized: "New accounts can't be created right now.")
        case .overRequestRateLimit, .overEmailSendRateLimit:
            return String(localized: "Too many attempts. Wait a minute and try again.")
        case .validationFailed where context == .signUp || context == .emailLink:
            return String(localized: "Check the email address.")
        default:
            if response.statusCode == 429 { return String(localized: "Too many attempts. Wait a minute and try again.") }
            if context == .signIn && response.statusCode == 400 { return String(localized: "Email or password is wrong.") }
            return String(localized: "Something went wrong. Please try again.")
        }
    }
}

// MARK: - bearer for APIClient

extension AuthService: AccessTokenProvider {
    /// The SDK refreshes an expired token. An auth failure (refresh token
    /// revoked, session missing) signs out, which shows onboarding.
    func accessToken() async throws -> String {
        try await token { try await $0.validSession() }
    }

    /// After a 401: one forced refresh, in the `refreshing` phase.
    func refreshedAccessToken() async throws -> String {
        machine.enter(.refreshing)
        defer { if phase == .refreshing { machine.enter(.signedIn) } }
        return try await token { try await $0.refreshSession() }
    }

    /// The platform rejected even a freshly refreshed token.
    func rejectedAfterRefresh() async {
        guard staticBearer == nil else { return } // a wrong dev key: surface the 401, stay in API key mode
        await signOut(reason: .sessionExpired)
    }

    func withBoundAccount<Result>(_ binding: AccountBinding, operation: () async throws -> Result) async throws -> Result {
        guard !binding.demo, let account = binding.account, account == accountID, binding.changes == accountChanges else {
            throw CancellationError()
        }
        return try await Self.$requestAccountGeneration.withValue(binding.changes) {
            try await operation()
        }
    }

    private func token(_ fetch: (AuthClientProtocol) async throws -> Session) async throws -> String {
        let generation = accountChanges
        if let requiredGeneration = Self.requestAccountGeneration, requiredGeneration != generation {
            throw CancellationError()
        }
        if let staticBearer { return staticBearer }
        guard let client, let owner = session?.user.id else { throw APIError.signedOut }
        // The SDK can store a new session before its event reaches the app.
        if let storedOwner = client.currentSession?.user.id, storedOwner != owner { throw CancellationError() }
        do {
            let fetched = try await fetch(client)
            guard accountChanges == generation, fetched.user.id == owner else { throw CancellationError() }
            return fetched.accessToken
        } catch let error as AuthError where error.endsSession {
            guard accountChanges == generation else { throw CancellationError() }
            if let storedOwner = client.currentSession?.user.id, storedOwner != owner { throw CancellationError() }
            await signOut(reason: .sessionExpired)
            throw APIError.signedOut
        }
    }
}

/// A refresh failure that keeps the session (`endsSession` false) is transient for the read
/// pipeline: retried and counted like a `503`, never "something went wrong".
extension AuthError: TransientClassifiable {
    var isTransientFailure: Bool { !endsSession }
}

extension AuthError {
    /// Whether the session is unusable, as opposed to Supabase being briefly
    /// unreachable or overloaded (keep the session and try again later).
    var endsSession: Bool {
        switch self {
        case .refreshDiscarded:
            return false // a concurrent refresh replaced the session; it's still valid
        case .api(_, _, _, let response):
            return (400..<500).contains(response.statusCode) && ![408, 429].contains(response.statusCode)
        default:
            return true
        }
    }
}
