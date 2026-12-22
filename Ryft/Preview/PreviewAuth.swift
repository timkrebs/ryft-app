// An in-memory AuthClientProtocol for previews and unit tests: no network,
// no Keychain. Tests script it (errors, events) and read back what was called.
import Foundation
import Auth

final class MockAuthClient: AuthClientProtocol, @unchecked Sendable {
    private let lock = NSLock()
    private let sendsInitialSession: Bool
    private var stored: Session?
    private var continuations: [AsyncStream<(event: AuthChangeEvent, session: Session?)>.Continuation] = []

    // Scripted behaviour.
    var signInSession: Session
    var validSessionError: Error?
    var refreshError: Error?
    var refreshedToken = "refreshed-token"
    /// Sign in with Apple failures.
    var signInError: Error?
    /// Email sign-in/sign-up/reset/link failures.
    var emailError: Error?
    /// `true` models a project with "Confirm email" on: sign-up returns no session.
    var requiresEmailConfirmation = false
    /// The account's sign-in methods; linking Apple adds one.
    var methods = [SignInMethod(provider: "email", email: "alex@example.com", addedAt: nil)]
    /// Loading the sign-in methods fails (offline, a 5xx).
    var identitiesError: Error?
    /// Linking failures (`identity_already_exists`, `manual_linking_disabled`).
    var linkError: Error?
    /// Runs inside `signOut()`, before the session is dropped; a test can hold the call here.
    var onSignOut: (@Sendable () async -> Void)?
    /// `signOut()` returns with a session still stored: a sign-in that came after the SDK dropped the last one.
    var onSignOutLeavesTheSession = false

    // What happened.
    private(set) var refreshCount = 0
    private(set) var signOutCount = 0
    private(set) var savedFullNames: [String] = []
    private(set) var signUps: [(email: String, fullName: String)] = []
    private(set) var resetEmails: [String] = []
    private(set) var resentEmails: [String] = []
    private(set) var updatedPasswords: [String] = []
    private(set) var openedLinks: [URL] = []
    private(set) var googleLinkRequests: [Bool] = []

    init(session: Session? = nil, signInSession: Session = .preview(), sendsInitialSession: Bool = true) {
        self.sendsInitialSession = sendsInitialSession
        stored = session
        self.signInSession = signInSession
    }

    var currentSession: Session? { locked { stored } }

    var authStateChanges: AsyncStream<(event: AuthChangeEvent, session: Session?)> {
        let (stream, continuation) = AsyncStream<(event: AuthChangeEvent, session: Session?)>.makeStream()
        locked {
            continuations.append(continuation)
            if sendsInitialSession { continuation.yield((.initialSession, stored)) }
        }
        return stream
    }

    /// The Keychain answers after the first unlock: a session is there, with no event.
    func unlock(_ session: Session?) { locked { stored = session } }

    /// Simulates the SDK reporting a change (e.g. a revoked refresh token → `.signedOut`).
    func emit(_ event: AuthChangeEvent, _ session: Session?) {
        let targets = locked { () -> [AsyncStream<(event: AuthChangeEvent, session: Session?)>.Continuation] in
            stored = session
            return continuations
        }
        for c in targets { c.yield((event, session)) }
    }

    func validSession() async throws -> Session {
        try locked {
            if let validSessionError { throw validSessionError }
            guard let stored else { throw AuthError.sessionMissing }
            return stored
        }
    }

    func refreshSession() async throws -> Session {
        try locked {
            refreshCount += 1
            if let refreshError { throw refreshError }
            guard var s = stored else { throw AuthError.sessionMissing }
            s.accessToken = refreshedToken
            stored = s
            return s
        }
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> Session {
        if !idToken.isEmpty, let e = locked({ signInError }) { throw e }
        let s = locked { stored = signInSession; return signInSession }
        emit(.signedIn, s)
        return s
    }

    func googleAuthorizationURL(linking: Bool) async throws -> URL {
        try locked {
            googleLinkRequests.append(linking)
            if let linkError { throw linkError }
            return URL(string: "https://auth.example.invalid/authorize")!
        }
    }

    func setFullName(_ name: String) async throws {
        locked { savedFullNames.append(name) }
    }

    func signUp(email: String, password: String, fullName: String, redirectTo: URL) async throws -> Session? {
        try locked { () throws -> Void in
            if let emailError { throw emailError }
            signUps.append((email, fullName))
        }
        if requiresEmailConfirmation { return nil }
        return try await signInWithApple(idToken: "", nonce: "")
    }

    func signIn(email: String, password: String) async throws -> Session {
        if let e = locked({ emailError }) { throw e }
        return try await signInWithApple(idToken: "", nonce: "")
    }

    func resendSignUpConfirmation(email: String, redirectTo: URL) async throws {
        try locked {
            if let emailError { throw emailError }
            resentEmails.append(email)
        }
    }

    func resetPassword(email: String, redirectTo: URL) async throws {
        try locked {
            if let emailError { throw emailError }
            resetEmails.append(email)
        }
    }

    func updatePassword(_ password: String) async throws {
        try locked {
            if let emailError { throw emailError }
            updatedPasswords.append(password)
        }
    }

    func session(from url: URL) async throws -> Session {
        try locked { () throws -> Void in
            openedLinks.append(url)
            if let emailError { throw emailError }
        }
        return try await signInWithApple(idToken: "", nonce: "")
    }

    func signOut() async throws {
        let hook = locked { () -> (@Sendable () async -> Void)? in
            signOutCount += 1
            return onSignOut
        }
        await hook?()
        if !locked({ onSignOutLeavesTheSession }) { emit(.signedOut, nil) }
    }

    func identities() async throws -> [SignInMethod] {
        try locked {
            if let identitiesError { throw identitiesError }
            return methods
        }
    }

    func linkApple(idToken: String, nonce: String) async throws -> Session {
        try locked {
            if let linkError { throw linkError }
            methods.append(SignInMethod(provider: "apple", email: "alex@privaterelay.appleid.com", addedAt: .now))
            guard let stored else { throw AuthError.sessionMissing }
            return stored
        }
    }

    private func locked<T>(_ body: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try body()
    }
}

extension Session {
    /// A non-expiring fake session for previews and tests.
    static func preview(id: UUID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                        email: String? = "alex@privaterelay.appleid.com",
                        accessToken: String = "preview-token", provider: String = "apple") -> Session {
        let user = Auth.User(id: id, appMetadata: ["provider": .string(provider)],
                             userMetadata: ["full_name": "Alex Doe"], aud: "authenticated",
                             email: email, createdAt: .now, updatedAt: .now)
        return Session(accessToken: accessToken, tokenType: "bearer", expiresIn: 3600,
                       expiresAt: Date.distantFuture.timeIntervalSince1970, refreshToken: "preview-refresh",
                       user: user)
    }
}

extension AuthService {
    /// Signed in with a fake session (or signed out, for onboarding previews). `authEntry` defaults to the build's.
    static func preview(signedIn: Bool = true, provider: String = "apple",
                        authEntry: AuthEntry = SupabaseConfig.entry) -> AuthService {
        AuthService(client: MockAuthClient(session: signedIn ? .preview(provider: provider) : nil),
                    defaults: UserDefaults(suiteName: "ryft.preview.auth") ?? .standard,
                    wipeLocalData: { _ in true },
                    deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                    postAppleAuthorization: { _ in }, authEntry: authEntry)
    }

    /// A sign-in held over an owed wipe (design.md §4, At sign-in), reached the way a launch reaches it: another
    /// account's wipe is owed, this phone refuses it again, and the stored session isn't published. Its ledger is in
    /// memory and its wipe touches nothing.
    static func previewHeld() -> AuthService {
        let ledger = WipeLedger(file: nil)
        ledger.begin(Wipe(reason: .user, account: "0000000A-0000-4000-8000-00000000000A"),
                     at: Date(timeIntervalSince1970: 1_800_000_000))
        return AuthService(client: MockAuthClient(session: .preview()),
                           defaults: UserDefaults(suiteName: "ryft.preview.auth.held") ?? .standard,
                           wipeLocalData: { _ in false },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in }, ledger: ledger)
    }
}
