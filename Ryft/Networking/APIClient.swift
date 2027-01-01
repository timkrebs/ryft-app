// HTTP client for the RYFT platform's two hosts: `POST /v1/sync` goes to ingest
// (`Settings.ingestURL`, never the API host), every other route to the API
// (`Settings.apiURL`); each answers 404 to the other's routes (`root`).
// The bearer is the Supabase access token (AuthService). Status handling follows API.md → Errors:
//   401 → refresh the session once, retry once; a second 401 signs out.
//   403 + code → a gate (invite, consent), reported to `APIStatus`; never "log in again".
//   503 → never sign out; wait `Retry-After`, retry (sync is idempotent).
//   429 → wait `Retry-After`, retry once.
//   413 → thrown; SyncService halves the page size.
// A scheduled read (`singleAttempt`, set by `ReadScheduler`), a settings write (`SettingsWrite`: the body-setting editors,
// Notifications, Journal's habits) and a report (`postFeedback`) make one attempt: no 429/503 loop, `Retry-After` on the
// error, the fail-fast session (ADR 0001).
// A retry never outlives the account it started for (`APIStatus.epoch`). A cancelled request
// throws `CancellationError`; a request without an answer is recorded with status 0.
// Every failure keeps the platform's request ID (`X-Request-ID` / `request_id`).
// Every request carries `X-RYFT-Device-ID` and, when `CFBundleVersion` has the form API.md asks for,
// `X-RYFT-App-Build` (AA1, D247); `X-RYFT-Gate` on any response (a gate in warn mode) is reported like a
// refusal's code.
// Every request but the three App Attest routes carries `X-RYFT-App-Token` once `AppAttestor` has one; a
// `403 app_attest_required` gets one new token and one more try, next to the 401's (ADR 0023).
import Foundation
import os
import zlib

/// An Age `404` with a code this build doesn't know. The in-app card treats it as a failure.
struct CodedAgeNotFound: Error {
    let requestID: String?
}

enum APIError: LocalizedError {
    case notConfigured
    case signedOut
    /// `retryAfter`: the response's `Retry-After` in whole seconds, when it sent one.
    case http(Int, String, requestID: String? = nil, code: APIErrorCode? = nil, retryAfter: Int? = nil)
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return SupabaseConfig.problem ?? String(localized: "This build has no RYFT server configured.")
        case .signedOut: return String(localized: "You're signed out. Log in to continue.")
        case .http(401, _, _, _, _): return String(localized: "Your session has ended. Log in again to continue.")
        case .http(403, _, _, .inviteRequired?, _):
            return String(localized: "RYFT is invite-only during the beta. Enter your invite code to continue.")
        case .http(403, _, _, .consentRequired?, _):
            return String(localized: "RYFT needs your consent before it can sync your health data.")
        // App Attest refused the request again after one new token, or this iPhone can't attest (ADR 0023).
        case .http(403, _, _, .appAttestRequired?, _):
            return String(localized: "RYFT couldn't verify this app on this iPhone. Try again later.")
        // API.md: without a code, a 403 means changing something built in (exercise, plan, behavior).
        case .http(403, _, _, nil, _): return String(localized: "This is built into RYFT and can't be changed.")
        case .http(429, _, _, _, _): return String(localized: "Too many requests. Try again in a minute.")
        case .http(500, _, _, _, _): return String(localized: "Something went wrong on RYFT's side. Try again later.")
        case .http(503, _, _, _, _): return String(localized: "RYFT is catching up. Try again in a moment.")
        case .http(let code, let message, _, _, _):
            return message.isEmpty ? String(localized: "The server returned \(code).") : message
        case .transport(let e): return e.localizedDescription
        }
    }

    var status: Int? {
        if case .http(let code, _, _, _, _) = self { return code }
        return nil
    }

    var requestID: String? {
        if case .http(_, _, let id, _, _) = self { return id }
        return nil
    }

    /// The error body's `code`, if the platform sent one this build knows.
    var code: APIErrorCode? {
        if case .http(_, _, _, let code, _) = self { return code }
        return nil
    }

    /// `Retry-After` in whole seconds, as the response sent it.
    var retryAfter: Int? {
        if case .http(_, _, _, _, let seconds) = self { return seconds }
        return nil
    }

    /// A `403` with a gate code: route to the invite or consent screen, never show it as a failure.
    var gate: APIErrorCode? { status == 403 && code?.isGate == true ? code : nil }

    /// `422`: well-formed but invalid (a field, a value, a day not editable).
    /// Shown inline next to what caused it; never retried, never a sign-out.
    var isFieldError: Bool { status == 422 }

    /// `409` on `POST /v1/behaviors`: the app-generated id belongs to someone
    /// else (distinct from `PUT /v1/sessions`'s 409, which carries the server copy).
    var isIDTaken: Bool { status == 409 }

    /// A route the app knows answered `404`: that feature isn't deployed yet
    /// (`.notLive`), so it hides instead of showing an error.
    var isNotLive: Bool { isNotFound }

    /// The platform doesn't serve this endpoint (yet) — callers degrade gracefully.
    var isNotFound: Bool {
        if case .http(let code, _, _, _, _) = self { return code == 404 || code == 405 || code == 501 }
        return false
    }
}

extension Error {
    var isEndpointMissing: Bool { (self as? APIError)?.isNotFound ?? false }

    /// The caller's task was cancelled (`CancellationError`, or `URLError.cancelled` from a raw
    /// session): nothing failed, so nothing is shown, dropped or counted.
    var isCancellation: Bool { FailureKind.of(self) == .cancelled }

    /// The gate behind a refused call (`403 invite_required` / `consent_required`), if any.
    var gate: APIErrorCode? { (self as? APIError)?.gate }

    /// "HTTP 403 · consent_required · Request ID 01a1…" for an inline message's Details,
    /// or `nil`. The request ID is exactly as the platform sent it: support searches for it.
    var diagnosticDetails: String? {
        guard let e = self as? APIError, let status = e.status else { return nil }
        let head = e.code.map { "HTTP \(status) · \($0.rawValue)" } ?? "HTTP \(status)"
        guard let id = e.requestID else { return head }
        return String(localized: "\(head) · Request ID \(id)")
    }
}

/// An error from outside the platform's API (the auth SDK) that knows whether trying again can help.
protocol TransientClassifiable: Error {
    var isTransientFailure: Bool { get }
}

/// What a failed read means for the read pipeline (`ReadScheduler`): retried, ignored, counted,
/// or the user's to act on. Pure; classification table in the refresh-resilience design (§3).
enum FailureKind: String, Codable, Sendable {
    /// No answer, a timeout, `408`, `429`, `5xx` (not `501`): retried, counted after the retries.
    case transient
    /// The task was cancelled (`.refreshable`, `.task(id:)`, sign-out): never retried, recorded or counted.
    case cancelled
    /// A final `401` (after `APIClient`'s refresh-once), or no session.
    case signedOut
    /// `403 invite_required` / `consent_required`: onboarding shows it; never counted.
    case gate
    /// Reserved: `API.md` has no signal for an outdated app yet, so nothing produces it.
    case appTooOld
    /// Anything else (`400`, `404`, `422`, a decoding failure…): not retried, counted.
    case other

    var isActionable: Bool { self == .signedOut || self == .gate || self == .appTooOld }

    static func of(_ error: Error) -> FailureKind {
        if error is CancellationError { return .cancelled }
        if let url = error as? URLError { return url.code == .cancelled ? .cancelled : .transient }
        // The auth SDK's own refresh failing without ending the session (5xx, 408, 429, a refresh
        // another one replaced): try again, like the platform's own transient answers.
        if let classified = error as? any TransientClassifiable { return classified.isTransientFailure ? .transient : .other }
        guard let api = error as? APIError else { return .other }
        switch api {
        case .transport(let inner):
            if inner is CancellationError || (inner as? URLError)?.code == .cancelled { return .cancelled }
            return .transient
        case .signedOut: return .signedOut
        case .notConfigured: return .other
        case .http(let status, _, _, let code, _):
            switch status {
            case 401: return .signedOut
            case 403 where code == .inviteRequired || code == .consentRequired: return .gate
            case 408, 429: return .transient
            case 501: return .other
            case 500...599: return .transient
            default: return .other
            }
        }
    }
}

/// How often and how long a scheduled read waits before trying again (`ReadScheduler`).
/// Full jitter: retry `n` waits `random(0 ... min(maxBackoff, base · 2^(n−1)))`. A `Retry-After`
/// up to `retryAfterCap` is waited out (at least); beyond it there's no retry now.
struct RetryPolicy: Equatable, Sendable {
    var maxRetries: Int
    var base: Duration
    var maxBackoff: Duration
    var retryAfterCap: Duration
    /// Whether a request that timed out is tried again: not in the background, where the system's
    /// time is short (a timeout already took most of it).
    var retriesTimeouts = true

    /// Someone watching: two retries, waits of 0–1 s and 0–2 s, `Retry-After` up to 5 s.
    static let foreground = RetryPolicy(maxRetries: 2, base: .seconds(1), maxBackoff: .seconds(4),
                                        retryAfterCap: .seconds(5))
    /// The system woke the app: one retry (not after a timeout), `Retry-After` up to 2 s.
    static let background = RetryPolicy(maxRetries: 1, base: .seconds(1), maxBackoff: .seconds(2),
                                        retryAfterCap: .seconds(2), retriesTimeouts: false)

    /// Wait before retry `attempt` (1-based), or nil: don't retry (not transient, out of retries,
    /// or a `Retry-After` beyond the cap).
    func delay(before attempt: Int, after error: Error, random: (ClosedRange<Double>) -> Double) -> Duration? {
        guard attempt >= 1, attempt <= maxRetries, FailureKind.of(error) == .transient else { return nil }
        if !retriesTimeouts, Self.isTimeout(error) { return nil }
        let ceiling = min(maxBackoff, base * (1 << min(attempt - 1, 16)))
        let jitter = Duration.seconds(random(0...ceiling.timeInterval))
        guard let seconds = Self.retryAfter(error) else { return jitter }
        let retryAfter = Duration.seconds(seconds)
        guard retryAfter <= retryAfterCap else { return nil }
        return max(retryAfter, jitter)
    }

    /// No answer in time (`URLError.timedOut`, also wrapped in `APIError.transport`).
    static func isTimeout(_ error: Error) -> Bool {
        if let url = error as? URLError { return url.code == .timedOut }
        if case .transport(let inner)? = error as? APIError { return (inner as? URLError)?.code == .timedOut }
        return false
    }

    /// The error's `Retry-After`; a `429` without one counts as 1 s.
    static func retryAfter(_ error: Error) -> Int? {
        guard let api = error as? APIError else { return nil }
        if let seconds = api.retryAfter { return seconds }
        return api.status == 429 ? 1 : nil
    }
}

extension URLError.Code {
    /// "timedOut", "notConnectedToInternet": for diagnostics, never shown as a sentence.
    var name: String {
        switch self {
        case .timedOut: return "timedOut"
        case .notConnectedToInternet: return "notConnectedToInternet"
        case .networkConnectionLost: return "networkConnectionLost"
        case .cannotFindHost: return "cannotFindHost"
        case .cannotConnectToHost: return "cannotConnectToHost"
        case .dnsLookupFailed: return "dnsLookupFailed"
        case .secureConnectionFailed: return "secureConnectionFailed"
        case .serverCertificateUntrusted: return "serverCertificateUntrusted"
        case .dataNotAllowed: return "dataNotAllowed"
        case .internationalRoamingOff: return "internationalRoamingOff"
        case .cancelled: return "cancelled"
        case .badServerResponse: return "badServerResponse"
        default: return "urlError\(rawValue)"
        }
    }
}

/// Supplies the bearer token. `AuthService` in the app, a stub in tests.
protocol AccessTokenProvider: AnyObject, Sendable {
    func accessToken() async throws -> String
    /// Forces a refresh, for the retry after a 401.
    func refreshedAccessToken() async throws -> String
    /// Called when the retry was rejected too.
    func rejectedAfterRefresh() async
}

/// Everything the UI reads. `APIClient` talks to the platform; `MockDataSource`
/// serves the realistic history used by previews and the simulator demo mode.
protocol RyftDataSource {
    func me() async throws -> User
    func patchMe(_ p: UserPatch) async throws -> User
    func days(from: Date, to: Date) async throws -> [DailyScore]
    func day(_ date: Date) async throws -> DayDetail
    func sleep(range: SleepRangeKind) async throws -> SleepRange
    func workouts(from: Date, to: Date) async throws -> [Workout]
    func workout(id: UUID) async throws -> WorkoutDetail
    func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries
    func trends(metric: TrendMetric, range: TrendRange, ending: Date) async throws -> TrendSeries
    func insights() async throws -> [Insight]
    /// `GET /v1/age` (RYFT Age, D336, behind `age.enabled`). A `403` reports its gate like every other request.
    func age() async throws -> RyftAge
    func recompute(from: Date, to: Date) async throws
    /// Erases the account (data, then the Supabase user).
    func deleteMe() async throws -> AccountDeleted
}

enum TrendWindowError: Error { case inconsistentResponse }

extension RyftDataSource {
    // Older test doubles only serve a rolling window. Reject a different period.
    func trends(metric: TrendMetric, range: TrendRange, ending: Date) async throws -> TrendSeries {
        let series = try await trends(metric: metric, range: range)
        guard series.to == DayFormat.string(from: ending) else { throw TrendWindowError.inconsistentResponse }
        return series
    }
}

final class APIClient: RyftDataSource {
    static let shared = APIClient(appAttest: .live, allowsFeature: { $0.isAvailable(in: FlagStore.shared) },
                                  fuelEnvironment: { AppEnvironment.live })

    private let fuelEnvironment: (@MainActor @Sendable () -> AppEnvironment)?
    private let fuelWritesPaused: (@MainActor @Sendable () -> Bool)?

    private let allowsFeature: (@MainActor @Sendable (FeatureRoute) -> Bool)?

    private let settings: Settings
    private let session: URLSession
    private let backgroundSession: URLSession
    let mealRecognitionImageSession: URLSession
    private let tokens: AccessTokenProvider?
    private let sleep: @Sendable (Int) async throws -> Void
    /// Replaces the configured API URL (tests).
    private let baseURL: URL?

    /// While P2 is absent only a unit test with an intercepted test host can exercise the new transport.
    var allowsActivityTransport: Bool {
        #if DEBUG
        if AppLauncher.isUnitTestHost, baseURL?.host == "api.test",
           session.configuration.protocolClasses?.isEmpty == false { return true }
        #endif
        return publishesActivities
    }
    /// Replaces the configured ingest URL (tests).
    private let ingestURL: URL?
    /// Where gates, 503 waits and failures are reported; `APIStatus.shared` unless a test injects one.
    private let status: APIStatus?
    /// The app token's owner (`AppAttestor.live` for `shared`); nil: no header and no App Attest retry (tests).
    private let appAttest: AppAttestor?
    /// `X-RYFT-App-Build` (AA1): `CFBundleVersion` once it passed `AppInfo.headerBuild`; nil: no header.
    private let appBuild: String?

    /// 503 retries per request before giving up, and the longest wait honoured.
    static let maxUnavailableRetries = 3
    static let maxUnavailableWait = 30
    static let maxRateLimitWait = 60

    /// Instruments (docs/work/2026-11-22-consent-agree-lag/design.md §6.4): an event `attempt` per round trip (method,
    /// the route, status or transport, duration) and the interval `retry-wait` while a `503` is waited out. The route is
    /// public, as a template: no query, no IDs, no days (`signpostRoute`, security review S-1).
    static let signposter = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "api")

    static let defaultConfiguration: URLSessionConfiguration = {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 60
        c.timeoutIntervalForResource = 300 // first backfill can be tens of MB
        c.waitsForConnectivity = true
        // No `Cache.db`: a stored response keeps its request's headers (the bearer, the app token), and no wipe
        // clears it. The platform's `no-store` says the same; the client doesn't rely on it.
        c.urlCache = nil
        return c
    }()

    /// For runs the system woke the app for (HealthKit delivery, BG tasks, silent push):
    /// fail fast instead of waiting for a network, so the run ends before iOS ends it.
    static let backgroundConfiguration: URLSessionConfiguration = {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 20
        c.timeoutIntervalForResource = 25
        c.waitsForConnectivity = false
        c.urlCache = nil
        return c
    }()

    /// Set by `SyncCoordinator` for a background run: its requests use `backgroundSession`.
    @TaskLocal static var runsInBackground = false

    /// One attempt: no `429`/`503` loop (the error carries `Retry-After` instead), the fail-fast
    /// session, no `APIStatus.retryNotice`. Set by `ReadScheduler`, the one retry layer for reads
    /// (ADR 0001), so a scheduled read never sees two; by `postFeedback`, whose queue retries; and by
    /// `SettingsWrite`, so a settings page hears within its deadline and a `429` or `503` is said at
    /// once (the user tries again). The `401` refresh-once stays: that's auth.
    @TaskLocal static var singleAttempt = false
    @TaskLocal static var plusAttemptCheck: (@Sendable () async throws -> Void)?

    /// Recovery can be turned off while a request waits for a bearer or App Attest token, or before a retry.
    @TaskLocal static var recoveryRequestAllowed: (@MainActor @Sendable () -> Bool)? = nil
    /// Mixed-use routes inherit the feature of the outbox item that issued the request.
    @TaskLocal static var uploadFeature: FeatureRoute?
    @TaskLocal static var accountExport = false
    @TaskLocal static var reconcilingPhoto = false
    /// Hydration checks the account and its write or read gate again immediately before dispatch.
    @TaskLocal static var hydrationRequestAllowed: (@MainActor @Sendable () -> Bool)? = nil
    /// Journal edits stay bound to the consent in effect when the user confirmed them.
    @TaskLocal static var journalWriteAllowed: (@MainActor @Sendable () -> Bool)?
    /// The Age screen's read guard, checked after the bearer and App Attest awaits.
    @TaskLocal static var ageRequestAllowed: (@MainActor @Sendable () -> Bool)?
    /// The hydration outbox checks which grant a data write's refusal belongs to.
    @TaskLocal static var deferredConsentGate = false

    /// Rechecks the account, capability and any required consent before each `PATCH /v1/me` attempt, after token and
    /// App Attest awaits or a retry's wait. Set by `AppState.patchUser` for capability-dependent writes.
    @TaskLocal static var userPatchCheck: (@MainActor @Sendable () throws -> Void)? = nil

    static func isUserPatchRoute(_ method: String, _ path: String) -> Bool {
        method == "PATCH" && route(path) == "/v1/me"
    }

    /// `tokens` defaults to `AuthService.shared`, resolved per request on the
    /// main actor. `sleep` waits out `Retry-After` (tests skip the wait).
    /// An injected `session` also serves background runs and image POSTs by default. Each can inject its own session.
    /// `settings` (tests: their own) supplies the hosts `baseURL` / `ingestURL` don't replace, and the device ID.
    /// `appAttest` supplies `X-RYFT-App-Token` (nil: none, as in every test that doesn't give one).
    /// `build` is the raw `CFBundleVersion` (tests: their own); one that fails `AppInfo.headerBuild` is never sent.
    init(session: URLSession? = nil, backgroundSession: URLSession? = nil, mealRecognitionImageSession: URLSession? = nil,
         tokens: AccessTokenProvider? = nil,
         sleep: @escaping @Sendable (Int) async throws -> Void = { try await Task.sleep(for: .seconds($0)) },
         baseURL: URL? = nil, ingestURL: URL? = nil, status: APIStatus? = nil, settings: Settings? = nil,
         appAttest: AppAttestor? = nil, build: String? = AppInfo.bundleBuild,
         allowsFeature: (@MainActor @Sendable (FeatureRoute) -> Bool)? = nil,
         fuelEnvironment: (@MainActor @Sendable () -> AppEnvironment)? = nil,
         fuelWritesPaused: (@MainActor @Sendable () -> Bool)? = nil) {
        self.fuelEnvironment = fuelEnvironment
        self.fuelWritesPaused = fuelWritesPaused
        self.allowsFeature = allowsFeature
        self.session = session ?? URLSession(configuration: APIClient.defaultConfiguration)
        self.backgroundSession = backgroundSession ?? session
            ?? URLSession(configuration: APIClient.backgroundConfiguration)
        self.mealRecognitionImageSession = mealRecognitionImageSession ?? session
            ?? URLSession(configuration: APIClient.mealRecognitionImageConfiguration)
        self.baseURL = baseURL
        self.ingestURL = ingestURL
        self.settings = settings ?? .shared
        self.tokens = tokens
        self.sleep = sleep
        self.status = status
        self.appAttest = appAttest
        self.appBuild = AppInfo.headerBuild(build)
    }

    /// Routes the invite gate leaves open (API.md → Errors): the onboarding calls, and the App Attest routes, which
    /// are outside the beta gate (an invite-gated client needs a token to send its code under `on`).
    static let openBehindInviteGate: Set<String> = [
        "GET /v1/me", "GET /v1/me/sync", "GET /v1/config", "GET /v1/model", "POST /v1/me/invite",
        "GET /v1/me/nutrition-export",
        "DELETE \(recognitionMemoryPath)",
        // The status switch (D332): reading and erasing it stay open; `PUT` is behind the gate.
        "GET /v1/me/status", "DELETE /v1/me/status",
        "POST /v1/me/consent", "DELETE /v1/me/consent", "POST /v1/feedback", "DELETE /v1/me",
        "POST /v1/app-attest/challenge", "POST /v1/app-attest/keys", "POST /v1/app-attest/token",
    ]

    static func isOpenBehindInviteGate(_ method: String, _ path: String) -> Bool {
        openBehindInviteGate.contains("\(method) \(route(path))") || isDirectConnectionDelete(method, path)
    }

    /// The host a request goes to: `POST /v1/sync` to `ingest` (`nil` when there's none: never the API
    /// host, which answers it `404`), every other route to `api`.
    static func root(method: String, path: String, api: URL?, ingest: URL?) -> URL? {
        method == "POST" && route(path) == "/v1/sync" ? ingest : api
    }

    static let coachingConsentRoutes: Set<String> = ["/v1/coaching/daily-briefing", "/v1/nutrition/guidance/current"]

    /// These reads require a policy that covers the feature. Their consent warning or refusal stays local,
    /// while an invite gate still applies to the whole account.
    private static let featureLocalConsentRoutes = coachingConsentRoutes.union(["/v1/age"])

    static func hasFeatureLocalConsent(_ method: String, path: String) -> Bool {
        (method == "GET" && featureLocalConsentRoutes.contains(route(path)))
            || (method == "PUT" && route(path).hasPrefix("/v1/activities/"))
    }

    /// The path without its query.
    static func route(_ path: String) -> String {
        path.split(separator: "?", maxSplits: 1).first.map(String.init) ?? path
    }

    /// The error body's `code`, if it has one this build knows.
    static func errorCode(in data: Data) -> APIErrorCode? {
        (try? jsonDecoder.decode(APIErrorBody.self, from: data))?.code
    }

    /// `X-RYFT-Gate: invite_required, consent_required` (comma-separated, or repeated,
    /// which URLSession joins with commas). Unknown codes are dropped.
    static func gates(_ response: HTTPURLResponse) -> Set<APIErrorCode> {
        guard let value = response.value(forHTTPHeaderField: "X-RYFT-Gate") else { return [] }
        return Set(value.split(separator: ",").compactMap {
            APIErrorCode(rawValue: $0.trimmingCharacters(in: .whitespaces)).flatMap { $0.isGate ? $0 : nil }
        })
    }

    // Go emits RFC3339 with nanoseconds; Foundation's default .iso8601 rejects fractions.
    static let jsonDecoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { decoder in
            let s = try decoder.singleValueContainer().decode(String.self)
            if let date = DateParsing.rfc3339(s) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "bad date \(s)"))
        }
        return d
    }()

    static let jsonEncoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    // MARK: endpoints

    /// `POST /v1/sync` with a body `SyncEngine` encoded off the main actor (and gzipped,
    /// `contentEncoding: "gzip"`, when the platform takes it). `declined` (Not now on Apple Health) is asked right before
    /// every attempt leaves: the first, after the bearer and App Attest awaits, and each retry, after its wait. Declined:
    /// `SyncEngine.HealthDeclined` is thrown and the page is never sent, so its anchor stays (Codex r3 on #181).
    func sync(encoded body: Data, contentEncoding: String?,
              declined: @escaping @Sendable () async throws -> Bool = { false }) async throws -> SyncResponse {
        let answer = try await exchange("POST", path: "/v1/sync", encodedBody: body, contentEncoding: contentEncoding,
                                        beforeAttempt: { if try await declined() { throw SyncEngine.HealthDeclined() } })
        return try Self.decode(SyncResponse.self, from: answer)
    }

    func me() async throws -> User {
        try await send("GET", path: "/v1/me", body: Optional<Int>.none)
    }

    func patchMe(_ p: UserPatch) async throws -> User {
        let answer = try await exchange("PATCH", path: "/v1/me", body: p, reportsGates: !p.carriesBodyDetails)
        return try Self.decode(User.self, from: answer)
    }

    func deleteMe() async throws -> AccountDeleted {
        try await send("DELETE", path: "/v1/me", body: Optional<Int>.none)
    }

    /// `204`. The code is single-use and lives five minutes, so a `503` is retried once only.
    func postAppleAuthorization(code: String) async throws {
        _ = try await exchange("POST", path: "/v1/me/apple-authorization", body: AppleAuthorization(code: code),
                               unavailableRetries: 1)
    }

    func days(from: Date, to: Date) async throws -> [DailyScore] {
        try await send("GET", path: "/v1/days?from=\(Self.dayString(from))&to=\(Self.dayString(to))", body: Optional<Int>.none)
    }

    func day(_ date: Date) async throws -> DayDetail {
        try await send("GET", path: "/v1/days/\(Self.dayString(date))", body: Optional<Int>.none)
    }

    func sleep(range: SleepRangeKind) async throws -> SleepRange {
        try await send("GET", path: "/v1/sleep?range=\(range.rawValue)", body: Optional<Int>.none)
    }

    func workouts(from: Date, to: Date) async throws -> [Workout] {
        try await send("GET", path: "/v1/workouts?from=\(Self.dayString(from))&to=\(Self.dayString(to))", body: Optional<Int>.none)
    }

    func workout(id: UUID) async throws -> WorkoutDetail {
        try await send("GET", path: "/v1/workouts/\(id.uuidString.lowercased())", body: Optional<Int>.none)
    }

    func trends(metric: TrendMetric, range: TrendRange, ending: Date) async throws -> TrendSeries {
        let path = "/v1/trends?metric=\(metric.rawValue)&range=\(range.rawValue)&to=\(Self.dayString(ending))"
        return try await send("GET", path: path, body: Optional<Int>.none)
    }

    func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries {
        try await send("GET", path: "/v1/trends?metric=\(metric.rawValue)&range=\(range.rawValue)", body: Optional<Int>.none)
    }

    func insights() async throws -> [Insight] {
        try await send("GET", path: "/v1/insights", body: Optional<Int>.none)
    }

    /// `GET /v1/age` (RYFT Age, D336). Consent refusals apply only to Age. A bare `404` also hides Age.
    func age() async throws -> RyftAge {
        let allowed = Self.ageRequestAllowed
        return try await send("GET", path: "/v1/age", body: Optional<Int>.none, beforeAttempt: {
            if let allowed, !(await allowed()) { throw CancellationError() }
        })
    }

    /// 202 Accepted; the body (if any) is ignored.
    func recompute(from: Date, to: Date) async throws {
        _ = try await data("POST", path: "/v1/recompute",
                           body: RecomputeRequest(from: Self.dayString(from), to: Self.dayString(to)))
    }

    // MARK: plumbing

    func send<B: Encodable, R: Decodable>(_ method: String, path: String, body: B?, base: URL? = nil,
                                          beforeAttempt: (@Sendable () async throws -> Void)? = nil) async throws -> R {
        try Self.decode(R.self, from: try await exchange(method, path: path, body: body, base: base, beforeAttempt: beforeAttempt))
    }

    /// The answer's body, or — when this build can't read it — an `APIError` that keeps the status
    /// and request ID it came with (a report can find it; never retried, `FailureKind.other`).
    static func decode<R: Decodable>(_ type: R.Type, from answer: Answer) throws -> R {
        do {
            return try jsonDecoder.decode(R.self, from: answer.data)
        } catch is DecodingError {
            throw APIError.http(answer.status, String(localized: "RYFT sent an answer this version of the app can't read."),
                                requestID: answer.requestID)
        }
    }

    /// A served request: its status, body and `X-Request-ID`.
    typealias Answer = (status: Int, data: Data, requestID: String?)

    func data<B: Encodable>(_ method: String, path: String, body: B?, base: URL? = nil) async throws -> Data {
        try await exchange(method, path: path, body: body, base: base).data
    }

    /// Like `data`, but statuses in `accepting` are returned instead of thrown —
    /// e.g. `409` on `PUT /v1/sessions/{id}`, whose body is the server's copy.
    func exchange<B: Encodable>(_ method: String, path: String, body: B?, base: URL? = nil,
                                headers: [String: String] = [:],
                                accepting: Set<Int> = [],
                                unavailableRetries: Int = APIClient.maxUnavailableRetries,
                                reportsGates: Bool = true, beforeAttempt: (@Sendable () async throws -> Void)? = nil) async throws -> Answer {
        try await exchange(method, path: path, encodedBody: body.map { try Self.jsonEncoder.encode($0) }, base: base,
                           headers: headers, accepting: accepting, unavailableRetries: unavailableRetries, reportsGates: reportsGates,
                           beforeAttempt: beforeAttempt)
    }

    /// The request with an already encoded JSON body (or none). It goes to the route's host (`root`), or to
    /// `base` when a caller gives one; without a host it throws `notConfigured` before anything is sent.
    /// `beforeAttempt` runs right before every attempt leaves (the first and each retry); a throw stops the request
    /// unsent.
    /// `allowedBehindInviteGate` is for operations the server serves outside the invite gate, including consent declines.
    func exchange(_ method: String, path: String, encodedBody: Data?, contentEncoding: String? = nil, base: URL? = nil,
                  headers: [String: String] = [:],
                  accepting: Set<Int> = [],
                  unavailableRetries: Int = APIClient.maxUnavailableRetries,
                  retriesRateLimit: Bool = true, reportsGates: Bool = true,
                  allowedBehindInviteGate: Bool = false,
                  sessionOverride: URLSession? = nil,
                  beforeAttempt: (@Sendable () async throws -> Void)? = nil) async throws -> Answer {
        let host = base ?? Self.root(method: method, path: path, api: baseURL ?? settings.apiURL,
                                     ingest: ingestURL ?? settings.ingestURL)
        guard let root = host, root.host != nil,
              let url = URL(string: path, relativeTo: root) else {
            throw APIError.notConfigured
        }
        let status = await statusSink()
        let featureLocalConsent = Self.hasFeatureLocalConsent(method, path: path)
        // What comes back belongs to the account this started for (`APIStatus.forgetRequests`).
        let epoch = await status.epoch
        let controls = await status.controls
        let startedRevision = await controls.revision
        let route = Self.route(path)
        // Behind the invite gate only operations the server leaves open go out.
        if !allowedBehindInviteGate, await status.inviteBlocked, !(await controls.locked), !Self.isOpenBehindInviteGate(method, path) {
            throw APIError.http(403, "invite required", code: .inviteRequired)
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        for (field, value) in headers { req.setValue(value, forHTTPHeaderField: field) }
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        // Exercise names follow it (`de…` → German).
        req.setValue(Self.acceptLanguage, forHTTPHeaderField: "Accept-Language")
        // The install's id (as in POST /v1/sync): GET /v1/me derives `account_hint` from it.
        req.setValue(settings.deviceId.uuidString.lowercased(), forHTTPHeaderField: "X-RYFT-Device-ID")
        // The build (AA1): the platform's App Attest warn line names it. Not a credential, so `base` gets it too.
        req.setValue(appBuild, forHTTPHeaderField: "X-RYFT-App-Build")
        if let encodedBody {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue(contentEncoding, forHTTPHeaderField: "Content-Encoding")
            req.httpBody = encodedBody
        }
        let feature = FeatureRoute.required(method: method, path: path, origin: Self.uploadFeature,
                                            accountExport: Self.accountExport, reconcilingPhoto: Self.reconcilingPhoto, body: encodedBody)
        let storesFuel = FeatureRoute.storesFuel(method: method, path: path)
        let water = Self.route(path).hasPrefix("/v1/hydration/")
        func checkFeature() async throws {
            if storesFuel, let fuelEnvironment {
                try await MainActor.run {
                    let env = fuelEnvironment()
                    if water ? env.waterWritesPaused : env.diaryWritesPaused { throw CancellationError() }
                }
            }
            if storesFuel, let fuelWritesPaused, await fuelWritesPaused() { throw CancellationError() }
            if let feature, let allowsFeature, !(await allowsFeature(feature)) { throw CancellationError() }
        }
        try await checkFeature()
        let tokens = await tokenProvider()
        var bearer = try await tokens.accessToken()
        // The app token, after the bearer (ADR 0023): never on the three routes that mint it, nor to a host a caller
        // chose (`base`). Nil goes without. The routes App Attest exempts carry a token the attestor holds, but never
        // start a renewal or wait for one (sign-out's unregistering mustn't stall, nor renew for the leaving account).
        let attests = appAttest != nil && base == nil && !Self.appAttestRoutes.contains("\(method) \(Self.route(path))")
        let exempt = attests && Self.isAppAttestExempt(method, path)
        var appToken: String?
        if exempt {
            appToken = await appAttest?.heldToken(epoch: epoch)
        } else if attests {
            appToken = await appAttest?.token(epoch: epoch, via: self)
            // The wait for a first token (up to 3 s) may have outlived the account: A's request never goes out after
            // A's wipe.
            guard await status.epoch == epoch else { throw CancellationError() }
        }
        let renews = attests && !exempt
        let single = Self.singleAttempt
        var refreshed = false, rateLimited = false, unavailable = 0, renewedToken = false
        /// A retry's step (its wait, the 401 refresh, the final 401's sign-out): it stops like a cancellation when
        /// the account changed since the request started, so A's body never goes out with B's token and A's late
        /// 401 never signs B out.
        func retryStep<T>(_ step: () async throws -> T) async throws -> T {
            guard await status.epoch == epoch else { throw CancellationError() }
            let value = try await step()
            guard await status.epoch == epoch else { throw CancellationError() }
            return value
        }
        var admittedProbe = false
        while true {
            if !reportsGates, await status.epoch != epoch { throw CancellationError() }
            try await checkFeature()
            guard await status.epoch == epoch, await status.controls === controls else { throw CancellationError() }
            try await controls.check(method, route, body: encodedBody, compressed: contentEncoding == "gzip",
                                     now: .now, admittedProbe: admittedProbe)
            admittedProbe = method == "GET" && route == "/v1/config"
            // Validate the editor's current account and consent after the shared asynchronous gates.
            if let check = Self.userPatchCheck, Self.isUserPatchRoute(method, path) {
                try await check()
            }
            if let allowed = Self.recoveryRequestAllowed, Self.isRecoveryRoute(path), !(await allowed()) {
                throw CancellationError()
            }
            if let allowed = Self.journalWriteAllowed,
               (method == "PUT" && route.hasPrefix("/v1/journal/")) ||
                ((method == "POST" || method == "PATCH") && route == "/v1/behaviors"),
               !(await allowed()) {
                throw CancellationError()
            }
            if let allowed = Self.hydrationRequestAllowed, path.hasPrefix("/v1/hydration/"), !(await allowed()) {
                throw CancellationError()
            }
            // The caller's last word before this attempt leaves (the sync's Not now on Apple Health): nothing awaits
            // between it and the round trip.
            try await beforeAttempt?()
            let started = Date()
            let data: Data, response: HTTPURLResponse?
            do {
                (data, response) = try await perform(req, bearer: bearer, appToken: appToken, sessionOverride: sessionOverride)
            } catch {
                // No response: recorded with its duration and URLError name (status 0), so Sync
                // details and Copy diagnostics show timeouts too. A cancellation isn't a failure.
                let transport = (error as? APIError).flatMap { e -> String? in
                    if case .transport(let inner) = e { return (inner as? URLError)?.code.name ?? "transport" }
                    return nil
                } ?? "cancelled"
                Self.signposter.emitEvent("attempt", "\(method, privacy: .public) \(signpostRoute(path), privacy: .public) 0 \(transport, privacy: .public)")
                if error is CancellationError {
                    await status.cancelled(epoch: epoch)
                } else {
                    await status.record(APIStatus.RequestFailure(date: .now, method: method, path: path, status: 0,
                                                                 requestID: nil, durationMs: Self.milliseconds(since: started),
                                                                 transport: transport), epoch: epoch)
                }
                throw error
            }
            let durationMs = Self.milliseconds(since: started)
            let code = response?.statusCode ?? 0
            Self.signposter.emitEvent("attempt", """
                \(method, privacy: .public) \(signpostRoute(path), privacy: .public) \(code, privacy: .public) \
                \(durationMs, privacy: .public) ms
                """)
            if code == 403 || code == 503,
               let refusal = try? Self.jsonDecoder.decode(LaunchRefusal.self, from: data),
               await status.epoch == epoch, await status.controls === controls,
               await controls.refused(refusal, status: code, scope: LaunchControls.scope(method, route),
                                      retry: response.flatMap(Self.retryAfter), now: .now, jitter: .random(in: 0...0.2)) {
                await status.cancelled(epoch: epoch)
                // Cancellation is the existing non-destructive, quiet stop in each durable queue.
                throw CancellationError()
            }
            if code == 200, method == "GET", route == "/v1/config",
               let config = try? Self.jsonDecoder.decode(RemoteConfig.self, from: data),
               await status.epoch == epoch, await status.controls === controls {
                await controls.config(config, started: startedRevision)
            }
            if (200..<300).contains(code) || accepting.contains(code) {
                // Served, but a gate in warn mode would have refused it: prompt for what's missing.
                if reportsGates, let response {
                    var warned = Self.gates(response)
                    if featureLocalConsent { warned.remove(.consentRequired) }
                    if !warned.isEmpty { await status.observe(warned, enforced: false, epoch: epoch) }
                }
                let requestID = response?.value(forHTTPHeaderField: "X-Request-ID")
                await status.served(.init(date: .now, method: method, path: path, status: code, requestID: requestID,
                                          durationMs: durationMs), epoch: epoch)
                return (code, data, requestID)
            }
            let retryAfter = response.flatMap(Self.retryAfter)
            switch code {
            case 401 where !refreshed:
                // The token may have been revoked or rotated: refresh once, retry once.
                refreshed = true
                bearer = try await retryStep { try await tokens.refreshedAccessToken() }
                continue
            case 401:
                try await retryStep { await tokens.rejectedAfterRefresh() }
            case 403 where renews && !renewedToken && Self.errorCode(in: data) == .appAttestRequired:
                // App Attest refused it before routing and the body, so any method may go again: once, with a new
                // token (the renewal in flight's, if there is one). None to be had: thrown below with its request ID.
                renewedToken = true
                guard let fresh = try await retryStep({
                    try await appAttest?.renewed(after: appToken, epoch: epoch, via: self)
                }) else { break }
                appToken = fresh
                continue
            case 429 where retriesRateLimit && !rateLimited && !single:
                rateLimited = true
                let wait = min(retryAfter ?? 1, Self.maxRateLimitWait)
                APIStatus.log.notice("429 on \(method, privacy: .public) \(signpostRoute(path), privacy: .public); retrying in \(wait) s")
                try await retryStep { try await sleep(wait) }
                continue
            case 503 where unavailable < unavailableRetries && !single:
                // Not a sign-in problem (API.md): keep the session, wait, retry.
                unavailable += 1
                let wait = min(retryAfter ?? 5, Self.maxUnavailableWait)
                let waited = Self.signposter.beginInterval("retry-wait", id: Self.signposter.makeSignpostID(),
                                                           "503 \(wait, privacy: .public) s")
                defer { Self.signposter.endInterval("retry-wait", waited) }
                try await retryStep { try await status.waitForRetry(seconds: wait, epoch: epoch, sleep: sleep) }
                continue
            default:
                break
            }
            let body = try? Self.jsonDecoder.decode(APIErrorBody.self, from: data)
            let message = body?.error
                ?? String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let requestID = response?.value(forHTTPHeaderField: "X-Request-ID") ?? body?.requestId
            let error = APIError.http(code, message, requestID: requestID, code: body?.code, retryAfter: retryAfter)
            APIStatus.log.error("""
                \(code) \(body?.rawCode ?? "", privacy: .public) on \(method, privacy: .public) \
                \(signpostRoute(path), privacy: .public), request \(requestID ?? "-", privacy: .public)
                """)
            if storesFuel, let fuelEnvironment, code == 404 || error.gate == .consentRequired {
                await MainActor.run {
                    guard status.epoch == epoch else { return }
                    fuelEnvironment().consent.invalidatePurpose(water: water)
                }
            }
            if reportsGates, let gate = error.gate,
               !(gate == .consentRequired
                 && (featureLocalConsent || (Self.deferredConsentGate && path.hasPrefix("/v1/hydration/")))) {
                await status.observe([gate], enforced: true, epoch: epoch)
            }
            await status.record(.init(date: .now, method: method, path: path, status: code,
                                      code: body?.rawCode, requestID: requestID, durationMs: durationMs), epoch: epoch)
            // Preserve only the two P1 refusals after App Attest renewal and shared account gates.
            if code == 403, method == "PUT", route.hasPrefix("/v1/activities/"),
               body?.rawCode == "activities_not_enabled" || body?.code == .consentRequired {
                throw ActivityWriteRefusal(data: data)
            }
            if code == 412, body?.code == .preconditionFailed,
               path == Self.goalProfilePath, method == "PUT" || method == "DELETE",
               let conflict = try? Self.jsonDecoder.decode(GoalProfilePreconditionFailed.self, from: data) {
                throw conflict
            }
            if code == 404, body?.rawCode != nil, body?.code == nil {
                if path == Self.plusTokenPath || path == Self.plusTransactionsPath {
                    throw CodedPlusNotFound(requestID: requestID)
                }
                if path == "/v1/age" { throw CodedAgeNotFound(requestID: requestID) }
            }
            throw error
        }
    }

    private static func milliseconds(since start: Date) -> Int {
        max(0, Int((Date().timeIntervalSince(start) * 1000).rounded()))
    }

    /// `Retry-After` in whole seconds (the platform never sends an HTTP date).
    static func retryAfter(_ response: HTTPURLResponse) -> Int? {
        response.value(forHTTPHeaderField: "Retry-After")
            .flatMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .map { max(0, $0) }
    }

    /// One round trip. A scheduled read (`singleAttempt`) uses the fail-fast session like a background
    /// run: 20 s, and no waiting for a network that isn't there (the scheduler retries). A cancelled
    /// task's `URLError.cancelled` comes back as `CancellationError`: cancelling isn't failing.
    /// `appToken`: `X-RYFT-App-Token`, set on each attempt (the 403 retry sends a new one).
    private func perform(_ request: URLRequest, bearer: String, appToken: String?,
                         sessionOverride: URLSession?) async throws -> (Data, HTTPURLResponse?) {
        var req = request
        req.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        req.setValue(appToken, forHTTPHeaderField: "X-RYFT-App-Token")
        let failFast = Self.runsInBackground || Self.singleAttempt
        let requestSession = sessionOverride ?? (failFast ? backgroundSession : session)
        do {
            let (data, resp) = try await requestSession.data(for: req)
            return (data, resp as? HTTPURLResponse)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw APIError.transport(error)
        }
    }

    private func tokenProvider() async -> AccessTokenProvider {
        if let tokens { return tokens }
        return await AuthService.shared
    }

    @MainActor func statusSink() -> APIStatus {
        status ?? .shared
    }

    /// Match translated Platform names to the app language. Unsupported languages fall back to English.
    static var acceptLanguage: String {
        languageCode(Bundle.main.preferredLocalizations.first ?? Locale.current.identifier)
    }

    static func languageCode(_ identifier: String) -> String {
        Locale(identifier: identifier).language.languageCode?.identifier == "de" ? "de" : "en"
    }

    static func dayString(_ d: Date) -> String {
        DayFormat.string(from: d)
    }
}

/// gzip (RFC 1952) for upload bodies, `Content-Encoding: gzip`: a sync page's JSON repeats
/// the same keys and source names in every record and shrinks about tenfold.
enum Gzip {
    enum Failure: Error, Equatable { case zlib(Int32) }

    static func compress(_ data: Data) throws -> Data {
        var stream = z_stream()
        // 15 + 16: a gzip header and trailer instead of zlib's.
        var status = deflateInit2_(&stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, 15 + 16, 8, Z_DEFAULT_STRATEGY,
                                   ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
        guard status == Z_OK else { throw Failure.zlib(status) }
        defer { deflateEnd(&stream) }
        var output = Data(count: Int(deflateBound(&stream, uLong(data.count))))
        try data.withUnsafeBytes { (input: UnsafeRawBufferPointer) in
            try output.withUnsafeMutableBytes { (out: UnsafeMutableRawBufferPointer) in
                stream.next_in = UnsafeMutablePointer(mutating: input.bindMemory(to: Bytef.self).baseAddress)
                stream.avail_in = uInt(input.count)
                stream.next_out = out.bindMemory(to: Bytef.self).baseAddress
                stream.avail_out = uInt(out.count)
                status = deflate(&stream, Z_FINISH)
                guard status == Z_STREAM_END else { throw Failure.zlib(status) }
            }
        }
        output.count = Int(stream.total_out)
        return output
    }

    static func decompress(_ data: Data) throws -> Data {
        var stream = z_stream()
        // 15 + 32: gzip or zlib, whichever the header says.
        var status = inflateInit2_(&stream, 15 + 32, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
        guard status == Z_OK else { throw Failure.zlib(status) }
        defer { inflateEnd(&stream) }
        var output = Data()
        var chunk = [UInt8](repeating: 0, count: 64 * 1024)
        try data.withUnsafeBytes { (input: UnsafeRawBufferPointer) in
            stream.next_in = UnsafeMutablePointer(mutating: input.bindMemory(to: Bytef.self).baseAddress)
            stream.avail_in = uInt(input.count)
            repeat {
                try chunk.withUnsafeMutableBufferPointer { out in
                    stream.next_out = out.baseAddress
                    stream.avail_out = uInt(out.count)
                    status = inflate(&stream, Z_NO_FLUSH)
                    guard status == Z_OK || status == Z_STREAM_END else { throw Failure.zlib(status) }
                    output.append(out.baseAddress!, count: out.count - Int(stream.avail_out))
                }
            } while status != Z_STREAM_END
        }
        return output
    }
}
