import CryptoKit
import Foundation
import SwiftData
import UIKit
import UserNotifications

// MARK: - persistence

/// The SwiftData container behind a seam: on disk in the app, in memory for tests
/// and previews. `TrainStore` is the live one (§3 extends it to every read model).
@MainActor
protocol Persistence: AnyObject {
    var container: ModelContainer { get }
    var context: ModelContext { get }
    /// On disk; false when the store lives in memory only (a recording wouldn't survive the app closing).
    var isDurable: Bool { get }
    /// Advanced first by every `wipe()`: what was started before it doesn't write after it (ADR 0018).
    var epoch: StoreEpoch { get }
    @discardableResult func save() -> Bool
    /// Everything the signed-in user left behind (sign-out, account switch).
    @discardableResult func wipe() -> Bool
    /// Small keyed documents (`CachedDocument`), wiped with the rest.
    func document<T: Decodable>(_ type: T.Type, key: String) -> T?
    func saveDocument<T: Encodable>(_ value: T, key: String, at date: Date)
    /// The same, for a document encoded elsewhere (off the main actor).
    func saveDocumentData(_ data: Data, key: String, at date: Date)
    func removeDocument(key: String)
}

extension TrainStore: Persistence {}

// MARK: - connectivity

/// Whether there's a network path. `ConnectivityMonitor` is the live one; its
/// `preview(online:)` is the fixed one for tests and previews.
@MainActor
protocol Connectivity: AnyObject {
    var isOnline: Bool { get }
}

extension ConnectivityMonitor: Connectivity {}

// MARK: - notifications

/// Local and remote notifications behind a seam: `SystemNotifier` talks to
/// `UNUserNotificationCenter` and APNs registration, `MockNotifier` records.
@MainActor
protocol Notifier: AnyObject {
    func authorizationStatus() async -> UNAuthorizationStatus
    /// `true` when the user allowed alerts.
    func requestAuthorization() async throws -> Bool
    func setCategories(_ categories: Set<UNNotificationCategory>)
    func add(_ request: UNNotificationRequest) async throws
    func removePending(ids: [String])
    /// Every pending request (iOS's `pendingNotificationRequests()`). An enumeration: only `ReminderScheduler`'s first pass
    /// of a process reads it (ADR 0024), never a hot path.
    func pending() async -> [UNNotificationRequest]
    /// The ids in Notification Center. Read only on app active (a journal reminder about a day before yesterday goes).
    func delivered() async -> [String]
    /// Already in Notification Center: a journal day answered meanwhile takes its reminder away from there too.
    func removeDelivered(ids: [String])
    func removeAllPending()
    func removeAllDelivered()
    func registerForRemoteNotifications()
    func unregisterForRemoteNotifications()
}

/// The sign-out wipe's notification step (ADR 0024, design.md §9): everything RYFT has pending or delivered goes, without an
/// enumeration. `UNUserNotificationCenter` is the live one, taken as `.current()` by the wipe itself: the wipe can run inside
/// `AppEnvironment.live`'s `swift_once` and must never read it (ADR 0020).
@MainActor
protocol NotificationWiping: AnyObject {
    func removeAllPendingNotificationRequests()
    func removeAllDeliveredNotifications()
}

extension UNUserNotificationCenter: NotificationWiping {}

final class SystemNotifier: Notifier {
    private var center: UNUserNotificationCenter { .current() }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func setCategories(_ categories: Set<UNNotificationCategory>) { center.setNotificationCategories(categories) }
    func add(_ request: UNNotificationRequest) async throws { try await center.add(request) }
    func removePending(ids: [String]) { center.removePendingNotificationRequests(withIdentifiers: ids) }
    func pending() async -> [UNNotificationRequest] { await center.pendingNotificationRequests() }
    func delivered() async -> [String] { await center.deliveredNotifications().map(\.request.identifier) }
    func removeDelivered(ids: [String]) { center.removeDeliveredNotifications(withIdentifiers: ids) }
    func removeAllPending() { center.removeAllPendingNotificationRequests() }
    func removeAllDelivered() { center.removeAllDeliveredNotifications() }
    func registerForRemoteNotifications() { UIApplication.shared.registerForRemoteNotifications() }
    func unregisterForRemoteNotifications() { UIApplication.shared.unregisterForRemoteNotifications() }
}

final class MockNotifier: Notifier {
    var status: UNAuthorizationStatus = .notDetermined
    /// What the user answers when asked.
    var grants = true
    /// Thrown by every `add` (iOS's `UNError.notificationsNotAllowed` while notifications aren't allowed).
    var addError: Error?
    /// Awaited inside each `add`, before the request is pending: a test holds a pass there.
    var beforeAdd: (@MainActor (UNNotificationRequest) async -> Void)?
    /// Awaited inside each `delivered()`, before it answers: a test runs something while a pass waits there.
    var beforeDelivered: (@MainActor () async -> Void)?
    /// Awaited inside `pending()` after the list is taken, before it answers: a test changes iOS while the read is out.
    var afterPending: (@MainActor () async -> Void)?
    /// Awaited inside `requestAuthorization`, before the user answers: a test runs a pass while the system alert is up.
    var beforeAnswer: (@MainActor () async -> Void)?

    /// Pending, in the order added.
    private(set) var requests: [UNNotificationRequest] = []
    /// In Notification Center (`deliver(_:)` moves a pending one there).
    private(set) var deliveredIDs: [String] = []
    private(set) var categories: Set<UNNotificationCategory> = []
    private(set) var registeredForRemote = false
    private(set) var authorizationPrompts = 0
    /// System calls, counted: enumerations of the pending set, adds that reached it, and removal calls (by id or all).
    private(set) var pendingReads = 0
    private(set) var adds = 0
    private(set) var removals = 0
    /// Reads of the authorization status, and of the delivered list.
    private(set) var statusReads = 0
    private(set) var deliveredReads = 0

    func authorizationStatus() async -> UNAuthorizationStatus {
        statusReads += 1
        return status
    }

    func requestAuthorization() async throws -> Bool {
        authorizationPrompts += 1
        if let beforeAnswer { await beforeAnswer() }
        status = grants ? .authorized : .denied
        return grants
    }

    func setCategories(_ categories: Set<UNNotificationCategory>) { self.categories = categories }

    func add(_ request: UNNotificationRequest) async throws {
        if let beforeAdd { await beforeAdd(request) }
        if let addError { throw addError }
        requests.removeAll { $0.identifier == request.identifier }
        requests.append(request)
        adds += 1
    }

    func removePending(ids: [String]) {
        removals += 1
        requests.removeAll { ids.contains($0.identifier) }
    }

    func pending() async -> [UNNotificationRequest] {
        pendingReads += 1
        let taken = requests
        if let afterPending { await afterPending() }
        return taken
    }

    func delivered() async -> [String] {
        deliveredReads += 1
        if let beforeDelivered { await beforeDelivered() }
        return deliveredIDs
    }

    func removeDelivered(ids: [String]) {
        removals += 1
        deliveredIDs.removeAll { ids.contains($0) }
    }

    func removeAllPending() {
        removals += 1
        requests.removeAll()
    }

    func removeAllDelivered() {
        removals += 1
        deliveredIDs.removeAll()
    }

    func registerForRemoteNotifications() { registeredForRemote = true }
    func unregisterForRemoteNotifications() { registeredForRemote = false }

    /// iOS showed `id`: it leaves the pending set for Notification Center. One that isn't pending (a server alert) is
    /// delivered all the same.
    func deliver(_ id: String) {
        requests.removeAll { $0.identifier == id }
        if !deliveredIDs.contains(id) { deliveredIDs.append(id) }
    }
}

extension MockNotifier: NotificationWiping {
    func removeAllPendingNotificationRequests() { removeAllPending() }
    func removeAllDeliveredNotifications() { removeAllDelivered() }
}

// MARK: - feature flags

/// Every flag the app reads (`GET /v1/config` keys are open; these are the ones we know). A raw value is a key
/// the platform accepts: `^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$` (its admin endpoint refuses any other).
enum FeatureFlag: String, CaseIterable, Identifiable, Sendable {
    case trainEnabled = "train.enabled"
    case sleepPlanner = "sleep.planner"
    case todayRedesign = "today.redesign"
    // TODO(coach.enabled): reserved; no coach feature yet.
    case coachEnabled = "coach.enabled"
    case plusEnabled = "plus.enabled"
    case pushEnabled = "push.enabled"
    // TODO(physiology.card): reserved; no physiology card yet.
    case physiologyCard = "physiology.card"
    /// Sync bodies go up gzipped. Off until the platform takes `Content-Encoding: gzip` and
    /// turns this on (`docs/API_REQUESTS.md`); a refusal falls back to plain JSON.
    case syncGzip = "sync.gzip"
    /// "What do you wear?", the setup cards, Profile → Devices & sync, the sync check and the tracker
    /// catalog's download. Dark until the platform turns it on (design.md §3.3).
    case devicesSetup = "devices.setup"
    /// My Day on Today: the card, the full view, Strain's list (design.md §10). On after A1's UI review.
    case todayMyDay = "today.my_day"
    /// Add activity, Add sleep, edit and delete. On once the platform's Activities contract is live (C1).
    case activitiesManual = "activities.manual"
    /// Start activity (GPS), pre-start, the intents. On only in the release PR that adds the location
    /// background mode (design.md §8.5).
    case activitiesRecording = "activities.recording"
    /// Connect heart-rate sensor (Bluetooth), a follow-up PR.
    case activityLiveHR = "activity.live_hr"
    /// Training import from a CSV file (My Plans, Profile → Data, Open in) and its upload. Off, nothing is sent and a
    /// saved import waits (the kill switch). On in the PR that ships the import's "Open in" keys.
    case trainImport = "train.import"
    /// The full Nutrition pilot, including optional HealthKit inputs and coaching.
    case nutritionEnabled = "nutrition.enabled"
    /// The Nutrition diary, catalog and totals without optional health coaching.
    case nutritionDiaryEnabled = "nutrition.diary_enabled"
    /// Hydration sticker setup, drink logging and the daily guide value.
    case hydrationEnabled = "hydration.enabled"
    /// Meal recognition from a photo (D370). Dark until enabled for the account alongside diary access.
    case nutritionRecognition = "nutrition.recognition"
    /// The live session one exercise at a time (Focused). Off or absent, every session is List, whatever Profile says.
    /// The layout holds while the session is on screen; reopening picks up the flag, which suits a rollback (plan.md, L5).
    case focusedSession = "train.focused_session"
    /// Opt-in usage analytics (PostHog EU): the prompt, the Profile row and any sending. The remote `false` is the
    /// kill switch, read at once (`newest`), not on the next screen (analytics design.md, decisions 3–4).
    case analyticsEnabled = "analytics.enabled"
    /// The two new local reminders, the morning journal reminder and this iPhone's "not syncing" fallback (bedtime's isn't
    /// gated): dark until N4's switches ship and the operator opens it (`docs/API_REQUESTS.md`, NT5). Known off removes
    /// what's scheduled; not known yet (no config for the account, a background launch) keeps it (`known`).
    case notificationsReminders = "notifications.reminders"
    /// Fitness and Nutrition tabs, with Profile and Quick log in the tab headers.
    case structureV2 = "app.structure_v2"
    /// Translucent cards, colour tile rims and soft light behind tab content.
    case appGlass = "app.glass"

    /// Morning check-in and session effort for recovery without a watch. Off until opened for the account.
    case recoveryCheckin = "recovery.checkin"

    /// RYFT Age (`GET /v1/age`, D333–D336): an age in years from the last 91 days. Off until the operator opens it for the
    /// account; it also needs a consent to a privacy version that names RYFT Age (`403 consent_required` until then). A
    /// server without the key omits it: the compiled default, off. `404` without a `code` on the route also means off.
    case ageEnabled = "age.enabled"

    /// The coach's daily brief on Today (`GET /v1/coach/brief`): the brief card and its Why sheet. Dark until the platform
    /// serves the brief (A2) and the January privacy version names it. A remote off hides the card at once (`newest`);
    /// `404` without a `code` on the route also hides it.
    case todayRecommendation = "today.recommendation"

    var id: String { rawValue }

    /// Compiled in, used until (and whenever) the platform's answer is missing.
    var compiledDefault: Bool {
        switch self {
        case .trainEnabled, .sleepPlanner: return true
        case .todayRedesign, .coachEnabled, .pushEnabled, .physiologyCard, .syncGzip, .devicesSetup: return false
        case .todayMyDay, .activitiesManual, .activitiesRecording, .activityLiveHR, .trainImport, .focusedSession: return false
        case .analyticsEnabled, .notificationsReminders, .nutritionEnabled, .nutritionDiaryEnabled, .hydrationEnabled,
             .structureV2, .nutritionRecognition, .recoveryCheckin, .ageEnabled, .todayRecommendation, .plusEnabled:
            return false
        // The glass look (slice D, ADR 0029): off until the owner has seen it on his phone; a later PR turns it on.
        case .appGlass: return false
        }
    }
}

/// Where a flag's value came from, for Profile → Developer.
enum FlagSource: String, Sendable {
    case compiled, remote, override
}

@MainActor
protocol FeatureFlagProvider: AnyObject {
    /// What the screens show: a newer answer waits for the next screen (`FlagStore.applyPending()`).
    func isOn(_ flag: FeatureFlag) -> Bool
    func source(of flag: FeatureFlag) -> FlagSource
    /// The newest answer, pending or shown: for what isn't UI and must act at once (analytics' kill switch).
    func newest(_ flag: FeatureFlag) -> Bool
    /// The newest answer's `analytics`, pending or shown.
    var newestAnalytics: AnalyticsConfig? { get }
    var plusConfig: PlusConfig? { get }
    var newestPlus: PlusConfig? { get }
    /// `newest`, or nil while nothing is known: no answer for this account (or Demo data) cached or arrived, and nothing
    /// overrides it. For what must tell "off" from "not known yet" (the local reminders: unknown never removes).
    func known(_ flag: FeatureFlag) -> Bool?
    /// Called whenever `newest` or `newestAnalytics` may have changed: an answer applied (shown or pending), an
    /// account or demo switch, a reset, an override.
    var onNewest: (@MainActor () -> Void)? { get set }
}

enum NutritionAccess: Hashable {
    case unavailable, diary, full
}

extension FeatureFlagProvider {
    var nutritionAccess: NutritionAccess {
        if newest(.nutritionEnabled) { return .full }
        return newest(.nutritionDiaryEnabled) ? .diary : .unavailable
    }
}

/// Compiled defaults plus local overrides: previews, tests, and the fallback before §8's remote flags. Observable as
/// `FlagStore` is, so what watches the flags (`PlusStore`) sees a test change them.
@Observable
final class StaticFlags: FeatureFlagProvider {
    var overrides: [FeatureFlag: Bool] {
        didSet { onNewest?() }
    }
    /// `GET /v1/config` → `analytics` as the test or preview wants it; nil (none) by default.
    var analytics: AnalyticsConfig? {
        didSet { onNewest?() }
    }
    var plus: PlusConfig? {
        didSet { onNewest?() }
    }
    @ObservationIgnored var onNewest: (@MainActor () -> Void)?

    init(_ overrides: [FeatureFlag: Bool] = [:], analytics: AnalyticsConfig? = nil) {
        self.overrides = overrides
        self.analytics = analytics
    }

    func isOn(_ flag: FeatureFlag) -> Bool { overrides[flag] ?? flag.compiledDefault }
    func source(of flag: FeatureFlag) -> FlagSource { overrides[flag] == nil ? .compiled : .override }
    func newest(_ flag: FeatureFlag) -> Bool { isOn(flag) }
    /// Previews and tests: the compiled defaults count as an answer.
    func known(_ flag: FeatureFlag) -> Bool? { isOn(flag) }
    var newestAnalytics: AnalyticsConfig? { analytics }
    var plusConfig: PlusConfig? { plus }
    var newestPlus: PlusConfig? { plus }
}

// MARK: - web content (ryftlab.de)

/// Static website content, not the API: no auth, no cookies, no `APIClient`, no `ReadScheduler` (ADR 0002).
protocol ContentSource: Sendable {
    func fetch(_ path: String, ifNoneMatch etag: String?, maxBytes: Int) async throws -> ContentFetch
}

enum ContentFetch: Equatable, Sendable {
    case notModified
    case fetched(Data, etag: String?)
}

/// Why a download of web content didn't arrive.
enum ContentError: Error, Equatable {
    /// Any status but 200 and 304 (a refused redirect arrives as its 3xx).
    case http(Int)
    /// More than `maxBytes`: the rest isn't read.
    case tooLarge
    case notHTTP
}

/// `https://ryftlab.de/<path>`: an ephemeral session (no URL cache, no cookies), 15 s, no waiting for
/// connectivity, redirects only within ryftlab.de over HTTPS, reading stops past `maxBytes`. 200 → `fetched`,
/// 304 → `notModified`, anything else throws.
final class WebContentSource: ContentSource {
    static let host = "ryftlab.de"
    static let timeout: TimeInterval = 15

    private let session: URLSession

    /// Tests pass a configuration with a stub `URLProtocol`.
    init(configuration: URLSessionConfiguration = .ephemeral) {
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.waitsForConnectivity = false
        configuration.timeoutIntervalForRequest = Self.timeout
        configuration.timeoutIntervalForResource = Self.timeout
        session = URLSession(configuration: configuration)
    }

    func fetch(_ path: String, ifNoneMatch etag: String?, maxBytes: Int) async throws -> ContentFetch {
        guard let url = URL(string: "https://\(Self.host)/\(path)") else { throw ContentError.http(400) }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: Self.timeout)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
        return try await Self.load(request, session: session, maxBytes: maxBytes)
    }

    /// Off the main actor: the bytes are counted as they arrive.
    @concurrent
    private static func load(_ request: URLRequest, session: URLSession, maxBytes: Int) async throws -> ContentFetch {
        let (bytes, response) = try await session.bytes(for: request, delegate: SameHostRedirects.shared)
        // Whatever isn't read stops arriving: a refused status, a body past the limit.
        func stop(_ error: ContentError) -> ContentError {
            bytes.task.cancel()
            return error
        }
        guard let http = response as? HTTPURLResponse else { throw stop(.notHTTP) }
        switch http.statusCode {
        case 304:
            bytes.task.cancel()
            return .notModified
        case 200:
            if http.expectedContentLength > Int64(maxBytes) { throw stop(.tooLarge) }
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > maxBytes { throw stop(.tooLarge) }
            }
            return .fetched(data, etag: http.value(forHTTPHeaderField: "ETag"))
        default:
            throw stop(.http(http.statusCode))
        }
    }

    /// Follows a redirect only to `https://ryftlab.de`; anything else ends the request with its 3xx.
    private final class SameHostRedirects: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        static let shared = SameHostRedirects()

        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? {
            WebContentSource.allows(request.url) ? request : nil
        }
    }

    /// HTTPS on ryftlab.de itself, with no user info and no port.
    static func allows(_ url: URL?) -> Bool {
        guard let url, let c = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return false }
        return c.scheme?.lowercased() == "https" && c.host?.lowercased() == host && c.user == nil && c.password == nil
            && c.port == nil
    }
}

/// Scripted answers, in order, and the requests asked: previews, tests and every graph that isn't live (no
/// network unless told). Unscripted, it answers like a phone without a connection.
final class MockContentSource: ContentSource, @unchecked Sendable {
    struct Request: Equatable, Sendable {
        let path: String
        let etag: String?
        let maxBytes: Int
    }

    private let lock = NSLock()
    private var answers: [Result<ContentFetch, any Error>] = []
    private var asked: [Request] = []

    func script(_ answers: [Result<ContentFetch, any Error>]) {
        lock.withLock { self.answers = answers }
    }

    var requests: [Request] { lock.withLock { asked } }

    func fetch(_ path: String, ifNoneMatch etag: String?, maxBytes: Int) async throws -> ContentFetch {
        let next = lock.withLock { () -> Result<ContentFetch, any Error>? in
            asked.append(Request(path: path, etag: etag, maxBytes: maxBytes))
            return answers.isEmpty ? nil : answers.removeFirst()
        }
        guard let next else { throw URLError(.notConnectedToInternet) }
        return try next.get()
    }
}

/// The tracker catalog every screen reads (`env.trackerCatalog`): the bundled copy, or the newest valid copy
/// of `https://ryftlab.de/trackers.json` (design.md §2.6, ADR 0002).
///
/// - **Behind `devices.setup`:** with the flag off the bundled copy serves and nothing else is read or asked.
/// - **One attempt when due:** 24 h after the last 200 or 304, 1 h after a failure; on app active after the
///   first frame and when a tracker screen opens. Never in demo mode or offline. No retry loop: the next due
///   time is the retry.
/// - **Untrusted:** a download is used only when `TrackerCatalog.decode` accepts it (off the main actor) and
///   it isn't older than what's shown. A refusal keeps the current copy, records why, and stores no ETag.
/// - **Crash-guarded:** a marker with the body's SHA-256 exists while a copy is decoded. Left over at launch,
///   the last run died decoding: the cache goes, and that body is refused unread from then on. The refused
///   hashes live in a file of their own beside the marker, which sign-out doesn't wipe.
/// - **Cached** as `CachedDocument` "content.trackers" (body, ETag, when it was checked), re-validated at
///   launch; sign-out wipes it and the bundled copy serves until the next check.
@MainActor
@Observable
final class TrackerCatalogStore {
    enum Origin: Equatable, Sendable {
        case bundled(String)
        case remote(String, etag: String?, checkedAt: Date)
    }

    /// What's kept between launches.
    struct Cached: Codable, Equatable, Sendable {
        /// The newest valid download, as it came; nil after a refusal of the cached copy.
        var body: Data?
        var etag: String?
        /// The last 200 or 304.
        var checkedAt: Date?
        var failedAt: Date?
        var failure: String?
    }

    static let ttl: TimeInterval = 86_400
    static let retryAfterFailure: TimeInterval = 3_600
    static let path = "trackers.json"
    static let maxBytes = TrackerCatalog.maxBytes
    static let documentKey = "content.trackers"
    /// While a copy is decoded: `contentDirectory/trackers.decoding`, holding the body's SHA-256.
    static let markerName = "trackers.decoding"
    /// SHA-256 of bodies the decoder died on, one per line, newest last (at most `maxRefused`): never decoded
    /// again. App-only (`contentDirectory`), and kept through sign-out and account deletion.
    static let refusedName = "trackers.refused"
    nonisolated static let maxRefused = 8
    /// An ETag longer than this, or with anything but visible ASCII, isn't kept.
    nonisolated static let maxETag = 128

    /// Weak: the environment owns its store.
    @ObservationIgnored private weak var env: AppEnvironment?
    /// A valid download newer than the bundled copy (or the cache's, at launch).
    private var remote: TrackerCatalog?
    /// "invalid text.markup at trackers[3].setup_steps.de[2]", "http 404", "crashed"; nil after a good answer.
    private(set) var lastFailure: String?
    private(set) var checkedAt: Date?
    @ObservationIgnored private var etag: String?
    @ObservationIgnored private var body: Data?
    @ObservationIgnored private var failedAt: Date?
    @ObservationIgnored private var refused: [String] = []
    @ObservationIgnored private var loading: Task<Void, Never>?
    @ObservationIgnored private var inFlight: (task: Task<Void, Never>, force: Bool)?

    init(env: AppEnvironment) {
        self.env = env
    }

    private var isOn: Bool { env?.flags.isOn(.devicesSetup) ?? false }

    /// The bundled copy, unless `devices.setup` is on and a newer valid download arrived.
    var current: TrackerCatalog { isOn ? remote ?? .bundled : .bundled }

    var origin: Origin {
        guard isOn, let remote else { return .bundled(TrackerCatalog.bundled.version) }
        return .remote(remote.version, etag: etag, checkedAt: checkedAt ?? .distantPast)
    }

    /// The bundled copy decoded off the main actor; with the flag on, then the cached download, re-validated
    /// (the rules may have tightened since): the newer of the two is shown. The cache once; later calls wait
    /// for the first, and a call while the flag is off leaves it for the next.
    func load() async {
        _ = await TrackerCatalog.loadBundled()
        guard isOn else { return }
        if loading == nil { loading = Task { await self.loadCache() } }
        await loading?.value
    }

    /// Asks ryftlab.de when due (`force`: whenever; Debug → Feature flags → Reload tracker catalog). One request
    /// at a time: a call waits for the one running, and a forced one then makes its own attempt.
    func refreshIfDue(force: Bool = false) async {
        if let running = inFlight {
            await running.task.value
            guard force, !running.force else { return }
            // Another attempt started meanwhile (not the one just awaited, which may not have cleared itself yet).
            if let again = inFlight, again.task != running.task { return await again.task.value }
        }
        let task = Task { await self.refresh(force: force) }
        inFlight = (task, force)
        await task.value
        if inFlight?.task == task { inFlight = nil }
    }

    /// A clock that went back makes an answer or failure "in the future": then it no longer holds anything back.
    func isDue(at now: Date) -> Bool {
        if let failedAt, now >= failedAt, now.timeIntervalSince(failedAt) < Self.retryAfterFailure { return false }
        if let checkedAt, now >= checkedAt, now.timeIntervalSince(checkedAt) < Self.ttl { return false }
        return true
    }

    /// Signed out or another account: the cache went with the store, so nothing of it stays in memory. Bodies
    /// that crashed the decoder stay refused.
    func accountChanged() {
        remote = nil
        etag = nil
        body = nil
        checkedAt = nil
        failedAt = nil
        lastFailure = nil
        loading = nil
    }

    /// Copy diagnostics: "catalog remote 2026-10-22.1 etag W/"5f2" checked 2026-10-22T08:12:03Z failure -".
    var diagnosticLine: String {
        let kind: String
        switch origin {
        case .bundled(let version): kind = "bundled \(version)"
        case .remote(let version, _, _): kind = "remote \(version)"
        }
        return "catalog \(kind) etag \(etag ?? "-") checked \(checkedAt.map { $0.ISO8601Format() } ?? "-") failure \(lastFailure ?? "-")"
    }

    // MARK: private

    private var marker: URL? { env?.contentDirectory.appendingPathComponent(Self.markerName) }
    private var refusedFile: URL? { env?.contentDirectory.appendingPathComponent(Self.refusedName) }

    /// What's in memory, joined with the file (a sign-out may have emptied the memory, never the file).
    private func readRefused() {
        guard let refusedFile else { return }
        refused = Self.merged(refused, Self.refusedHashes(at: refusedFile))
    }

    private func loadCache() async {
        guard let env else { return }
        let cached = env.persistence.document(Cached.self, key: Self.documentKey)
        etag = cached?.etag
        body = cached?.body
        checkedAt = cached?.checkedAt
        failedAt = cached?.failedAt
        lastFailure = cached?.failure
        readRefused()
        // The last run died decoding a copy: the cache goes unread, and that body is never decoded again.
        if let marker, let hash = Self.leftover(marker) {
            refuse(hash)
            body = nil
            etag = nil
            checkedAt = nil
            failedAt = env.clock.now()
            lastFailure = "crashed"
            await save()
            return
        }
        guard let body else { return }
        switch await decode(body) {
        case .success(let catalog):
            if TrackerCatalog.isNewer(catalog.version, than: TrackerCatalog.bundled.version) { remote = catalog }
        case .failure(let error):
            // Refused now: dropped with its ETag and its check, so the next check downloads afresh.
            self.body = nil
            etag = nil
            checkedAt = nil
            lastFailure = "cache \(Self.describe(error))"
            await save()
        }
    }

    private func refresh(force: Bool) async {
        await load()
        guard let env, !env.isDemo, env.connectivity.isOnline else { return }
        guard force || (isOn && isDue(at: env.clock.now())) else { return }
        do {
            switch try await env.content.fetch(Self.path, ifNoneMatch: etag, maxBytes: Self.maxBytes) {
            case .notModified:
                await answered(note: nil)
            case .fetched(let data, let newTag):
                readRefused()
                guard !refused.contains(Self.hash(data)) else { return await failed("crashed") }
                let shown = remote ?? .bundled
                switch await decode(data) {
                case .success(let catalog) where !TrackerCatalog.isNewer(shown.version, than: catalog.version):
                    remote = catalog
                    body = data
                    etag = Self.storable(newTag)
                    await answered(note: nil)
                case .success(let catalog):
                    // Valid but older than what's shown: never a rollback, and no ETag for it. (The version passed
                    // the validator's pattern.)
                    await answered(note: "older \(catalog.version)")
                case .failure(let error):
                    await failed(Self.describe(error))
                }
            }
        } catch {
            await failed(Self.describe(error))
        }
    }

    /// Validation off the main actor, inside the crash marker.
    private func decode(_ data: Data) async -> Result<TrackerCatalog, CatalogError> {
        let now = env?.clock.now() ?? .now
        guard let marker else { return await Self.validate(data, now: now) }
        Self.mark(marker, hash: Self.hash(data))
        defer { try? FileManager.default.removeItem(at: marker) }
        return await Self.validate(data, now: now)
    }

    private func refuse(_ hash: String) {
        readRefused()
        refused = Self.merged(refused, [hash])
        guard let refusedFile else { return }
        try? FileManager.default.createDirectory(at: refusedFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data(refused.joined(separator: "\n").utf8).write(to: refusedFile, options: .atomic)
    }

    private func answered(note: String?) async {
        checkedAt = env?.clock.now()
        failedAt = nil
        lastFailure = note
        await save()
    }

    private func failed(_ reason: String) async {
        failedAt = env?.clock.now()
        lastFailure = reason
        await save()
    }

    /// Encoded off the main actor (the body is up to 256 KiB), then stored.
    private func save() async {
        guard let env else { return }
        let cached = Cached(body: body, etag: body == nil ? nil : etag, checkedAt: checkedAt, failedAt: failedAt,
                            failure: lastFailure)
        guard let data = await Self.encode(cached) else { return }
        env.persistence.saveDocumentData(data, key: Self.documentKey, at: env.clock.now())
    }

    @concurrent
    private static func encode(_ cached: Cached) async -> Data? { WireCoding.encode(cached) }

    /// Validation off the main actor (up to 256 KiB of JSON and every rule).
    @concurrent
    nonisolated static func validate(_ data: Data, now: Date) async -> Result<TrackerCatalog, CatalogError> {
        do throws(CatalogError) {
            return .success(try TrackerCatalog.decode(data, now: now))
        } catch {
            return .failure(error)
        }
    }

    /// `a` then whatever of `b` is new, newest last, at most `maxRefused`.
    nonisolated static func merged(_ a: [String], _ b: [String]) -> [String] {
        var seen = Set<String>()
        let all = (a + b).reversed().filter { seen.insert($0).inserted }.reversed()
        return Array(all.suffix(maxRefused))
    }

    /// The refused hashes on disk (64 hex characters each; anything else is ignored).
    nonisolated static func refusedHashes(at url: URL) -> [String] {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").map(String.init)
            .filter { $0.count == 64 && $0.allSatisfy { "0123456789abcdef".contains($0) } }
    }

    nonisolated static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// The marker before a decode, written atomically (never `UserDefaults`, which may not reach the disk
    /// before a crash).
    nonisolated static func mark(_ url: URL, hash: String) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? Data(hash.utf8).write(to: url, options: .atomic)
    }

    /// A marker the last run left (its hash), removed.
    nonisolated static func leftover(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        try? FileManager.default.removeItem(at: url)
        return String(data: data, encoding: .utf8).map(clean)
    }

    /// An ETag worth sending back: at most 128 visible ASCII characters, no spaces.
    nonisolated static func storable(_ etag: String?) -> String? {
        guard let etag, !etag.isEmpty, etag.count <= maxETag,
              etag.unicodeScalars.allSatisfy({ (0x21...0x7E).contains($0.value) }) else { return nil }
        return etag
    }

    /// For `lastFailure` and diagnostics: never the body, never a URL; anything from outside cut down to
    /// letters, digits and `_.[]`, at most 80 characters.
    nonisolated static func describe(_ error: any Error) -> String {
        switch error {
        case let e as CatalogError:
            switch e {
            case .tooLarge: return "too large"
            case .notJSON: return "not json"
            case .schema(let n): return "schema \(n)"
            case .invalid(let rule, let path): return "invalid \(clean(rule)) at \(clean(path))"
            }
        case let e as ContentError:
            switch e {
            case .http(let status): return "http \(status)"
            case .tooLarge: return "too large"
            case .notHTTP: return "not http"
            }
        case let e as URLError:
            return e.code == .notConnectedToInternet ? "offline" : "network \(e.code.rawValue)"
        default:
            return "error"
        }
    }

    nonisolated static func clean(_ text: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.[]")
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: text.unicodeScalars.filter { allowed.contains($0) }.prefix(80))
        return String(kept)
    }
}
