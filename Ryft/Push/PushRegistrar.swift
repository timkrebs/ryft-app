import Foundation
import Observation
import OSLog
import UserNotifications

/// APNs registration with the platform (`POST` / `DELETE /v1/devices/{id}/push`).
///
/// - The first run explains notifications before iOS asks. Today can offer the same primer after the first sync.
///   "Not now" is remembered per user, with one more chance on Today after 14 days.
/// - Once allowed, the app registers with APNs on every launch. The token,
///   environment and language go to the platform only when one of them (or the
///   account) changed since the last accepted registration, which is kept in
///   SwiftData (`CachedDocument` "push.registration").
/// - Before sign-out and before account deletion the registration is deleted
///   (a failure is logged and ignored).
/// Everything is gated by the `push.enabled` flag.
@MainActor
@Observable
final class PushRegistrar {
    private let env: AppEnvironment

    static let firstSyncKey = "push.firstSyncDone"
    static let dismissedAtKey = "push.prePromptDismissedAt"
    static let dismissCountKey = "push.prePromptDismissals"
    static let primerAnsweredKey = "push.primerAnswered"
    static let recordKey = "push.registration"
    static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "push")
    /// "Not now" brings the question back after this long, once.
    static let askAgainAfter: TimeInterval = 14 * 24 * 3600

    /// What the platform last accepted.
    struct Record: Codable, Equatable {
        let account: String
        let token: String
        let env: PushEnvironment
        let locale: String
    }

    private(set) var status: UNAuthorizationStatus = .notDetermined
    private var hasReadAuthorization = false
    /// The current APNs token (in memory; APNs hands it over on every launch).
    private(set) var token: String?
    private(set) var lastError: String?
    /// The last registration call's outcome, for Profile → Developer.
    private(set) var lastResult: String?
    /// Bumped when a per-user setting changes, so observers re-read the defaults.
    private var revision = 0
    /// The accepted registration was saved or removed: where "not syncing" is said may change (`ReminderScheduler`).
    @ObservationIgnored var onRecordChanged: (@MainActor () -> Void)?
    /// The invite gate as `APIClient` enforces it (the app's shared one by default).
    @ObservationIgnored private let apiStatus: APIStatus

    init(env: AppEnvironment, apiStatus: APIStatus? = nil) {
        self.env = env
        self.apiStatus = apiStatus ?? .shared
    }

    private var defaults: UserDefaults { env.defaults }
    private var account: String? { env.auth.accountID }
    private func key(_ base: String) -> String { "\(base).\(account ?? "signed-out")" }
    private var isEnabled: Bool { env.flags.isOn(.pushEnabled) && !env.isDemo }
    var isAllowed: Bool { Self.allowsNotifications(status) }

    static func allowsNotifications(_ status: UNAuthorizationStatus) -> Bool {
        status == .authorized || status == .provisional || status == .ephemeral
    }

    var hasSynced: Bool {
        _ = revision
        return defaults.bool(forKey: key(Self.firstSyncKey))
    }

    private var primerAnswered: Bool {
        _ = revision
        return defaults.bool(forKey: key(Self.primerAnsweredKey))
    }

    var primerDue: Bool {
        isEnabled && env.auth.isSignedIn && hasReadAuthorization && status == .notDetermined && !primerAnswered
    }

    var showsPrimer: Bool { primerDue && !isInviteBlocked }

    func markPrimerAnswered() {
        guard account != nil else { return }
        defaults.set(true, forKey: key(Self.primerAnsweredKey))
        revision += 1
    }

    static func forgetAnswers(for account: String, in defaults: UserDefaults) {
        for base in [firstSyncKey, dismissedAtKey, dismissCountKey, primerAnsweredKey] {
            defaults.removeObject(forKey: "\(base).\(account)")
        }
    }

    /// Today's question: after a sync, before iOS was asked; after "Not now"
    /// only once more, 14 days later.
    var showsPrePrompt: Bool {
        _ = revision
        guard isEnabled, env.auth.isSignedIn, !isInviteBlocked, hasSynced, hasReadAuthorization,
              status == .notDetermined else { return false }
        switch defaults.integer(forKey: key(Self.dismissCountKey)) {
        case 0: return !primerAnswered
        case 1:
            let at = defaults.object(forKey: key(Self.dismissedAtKey)) as? Date ?? .distantFuture
            return env.clock.now().timeIntervalSince(at) >= Self.askAgainAfter
        default: return false
        }
    }

    // MARK: lifecycle

    func allowsCategory(_ id: String) -> Bool {
        id != NotificationCategory.coachGuardrail.rawValue || env.coachBriefEnabled
    }

    func updateCategories() {
        env.notifier.setCategories(Set(PushCategories.all.filter { allowsCategory($0.identifier) }))
    }

    func readAuthorizationStatus() async {
        status = await env.notifier.authorizationStatus()
        hasReadAuthorization = true
    }

    /// At launch, on every return to the app and after sign-in: picks up a change
    /// in Settings and re-registers, so a new token or language reaches the platform.
    /// Not behind the invite gate, where the platform refuses the `POST` (review S-1).
    func refresh() async {
        await readAuthorizationStatus()
        updateCategories()
        guard isEnabled, env.auth.isSignedIn, isAllowed, !isInviteBlocked else { return }
        env.notifier.registerForRemoteNotifications()
        await send()
    }

    /// The account is behind the invite gate: `APIClient` holds every call but onboarding's, or a refusal stands
    /// (`ConsentState`, also in a process that hasn't sent anything yet). iOS often hands the next account the token an
    /// expired session left registered under the previous one (NT7), so registering here would bring that account's
    /// alerts back with nothing to move the token.
    private var isInviteBlocked: Bool {
        apiStatus.inviteBlocked || env.consent.refusals.contains(.inviteRequired)
    }

    /// The coordinator finished a sync; the question may show from now on.
    func syncSucceeded() {
        guard account != nil, !hasSynced else { return }
        defaults.set(true, forKey: key(Self.firstSyncKey))
        revision += 1
    }

    // MARK: pre-prompt

    /// The system prompt, then APNs if eligible. The primer uses the post-prompt iOS status for its result.
    @discardableResult
    func accept() async -> UNAuthorizationStatus? {
        guard !env.isDemo, env.auth.isSignedIn, !isInviteBlocked else { return nil }
        let binding = AccountBinding(env)
        // `feature_used.notifications_allowed` as before (named by the published policy); the first run's answer also
        // goes to `onboarding_step_result`, which its own policy entry gates.
        await requestPermission()
        guard binding.isCurrent(in: env) else { return nil }
        if isAllowed, isEnabled, !isInviteBlocked {
            env.notifier.registerForRemoteNotifications()
        }
        return status
    }

    /// The system prompt only, for local notifications (the journal reminder): no APNs registration, which stays behind
    /// `push.enabled`, the account and the invite gate (`accept`, `refresh`). Never with Demo data, whose choices must not
    /// change this installation's permission. Returns whether iOS allows notifications now.
    @discardableResult
    func requestPermission() async -> Bool {
        guard !env.isDemo else { return false }
        let binding = AccountBinding(env)
        let granted = (try? await env.notifier.requestAuthorization()) ?? false
        await readAuthorizationStatus()
        if granted, binding.isCurrent(in: env) {
            env.analytics.track(.featureUsed(.notificationsAllowed))
        }
        revision += 1
        return granted
    }

    /// "Not now".
    func dismissPrompt() {
        defaults.set(defaults.integer(forKey: key(Self.dismissCountKey)) + 1, forKey: key(Self.dismissCountKey))
        defaults.set(env.clock.now(), forKey: key(Self.dismissedAtKey))
        revision += 1
    }

    // MARK: APNs callbacks

    func didRegister(deviceToken: Data) async {
        token = Self.hex(deviceToken)
        await send()
    }

    func didFailToRegister(_ error: Error) {
        lastError = error.localizedDescription
    }

    /// `POST /v1/devices/{id}/push`, unless the platform already has exactly this.
    func send() async {
        guard isEnabled, env.auth.isSignedIn, !isInviteBlocked, let token, let account else { return }
        let record = Record(account: account, token: token, env: PushEnvironment.current(), locale: Self.locale())
        guard env.persistence.document(Record.self, key: Self.recordKey) != record else { return }
        do {
            try await env.liveAPI.registerPush(deviceID: env.settings.deviceId,
                                               PushRegistration(token: token, env: record.env, locale: record.locale))
            // The account changed while the request was out (a sign-out's `DELETE` already ran, or another account
            // signed in): the platform has this token under the account that left, and a saved record would say it
            // is the current one's.
            guard account == self.account else {
                Self.log.notice("push registration answered after the account changed: not saved")
                return
            }
            env.persistence.saveDocument(record, key: Self.recordKey, at: env.clock.now())
            onRecordChanged?()
            lastError = nil
            lastResult = "POST 204 · \(record.env.rawValue) · \(record.locale)"
            // Once per accepted registration: on TestFlight (no Developer section) this
            // is how to confirm the build registered with production APNs.
            Self.log.notice("push registration env=\(record.env.rawValue, privacy: .public) locale=\(record.locale, privacy: .public)")
        } catch where error.isCancellation {
            // Not sent: the record isn't saved, so the next trigger sends it.
            return
        } catch {
            lastError = error.localizedDescription
            lastResult = "POST failed · \(error.diagnosticDetails ?? error.localizedDescription)"
            // Refused (the invite gate, a 5xx, offline) with nothing accepted for this account: the token isn't this
            // account's on the platform, and may still be an expired session's (NT7), whose alerts it would bring
            // back. APNs again until a trigger registers and the platform accepts it (`refresh`: launch, app active).
            if account == self.account, env.persistence.document(Record.self, key: Self.recordKey)?.account != account {
                env.notifier.unregisterForRemoteNotifications()
            }
        }
    }

    /// An account-state forgetter (`ScreenModels`), so it runs whenever `AppState` forgets a side: before every account
    /// change is published (a sign-in from signed out too), in every wipe's turn, and on every Demo data switch. The
    /// token APNs handed over goes with it: a wipe ended that registration (`AuthService.notificationStep`), and whoever
    /// is current next sends only the token APNs hands over after `refresh` registers again. A wipe's store took the
    /// accepted record; a Demo switch leaves it.
    func forgetAccount() {
        token = nil
        lastError = nil
        lastResult = nil
        revision += 1
        onRecordChanged?()
    }

    /// Before sign-out and account deletion, while the session still authorises
    /// the `DELETE`. A failure is logged and ignored.
    func signOut() async {
        if env.persistence.document(Record.self, key: Self.recordKey) != nil {
            do {
                try await env.liveAPI.deletePush(deviceID: env.settings.deviceId)
                lastResult = "DELETE 204"
            } catch {
                lastResult = "DELETE failed · \(error.localizedDescription)"
                Self.log.error("DELETE /v1/devices/{id}/push failed, continuing: \(error.localizedDescription, privacy: .public)")
            }
        }
        env.persistence.removeDocument(key: Self.recordKey)
        onRecordChanged?()
        token = nil
        env.notifier.unregisterForRemoteNotifications()
    }

    // MARK: values sent

    /// The app's language with the phone's region, e.g. `de-DE`.
    static func locale(bundle: Bundle = .main, locale: Locale = .current) -> String {
        let language = bundle.preferredLocalizations.first ?? "en"
        guard let region = locale.region?.identifier else { return language }
        return "\(language)-\(region)"
    }

    static func hex(_ token: Data) -> String {
        token.map { String(format: "%02x", $0) }.joined()
    }
}

extension PushEnvironment {
    /// The signed `aps-environment`, read at runtime from the embedded
    /// provisioning profile: `development` → sandbox, `production` → production.
    /// App Store builds carry no profile and use production; the simulator, sandbox.
    static func current(profile: Data? = embeddedProfile()) -> PushEnvironment {
        #if targetEnvironment(simulator)
        return .sandbox
        #else
        guard let profile else { return .production }
        return fromProfile(profile) ?? .production
        #endif
    }

    /// `aps-environment` out of a `.mobileprovision` (CMS data around an XML plist).
    static func fromProfile(_ data: Data) -> PushEnvironment? {
        guard let text = String(data: data, encoding: .isoLatin1),
              let start = text.range(of: "<?xml"), let end = text.range(of: "</plist>", range: start.lowerBound..<text.endIndex),
              let xml = text[start.lowerBound..<end.upperBound].data(using: .isoLatin1),
              let plist = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let aps = entitlements["aps-environment"] as? String else { return nil }
        return aps == "production" ? .production : .sandbox
    }

    private static func embeddedProfile() -> Data? {
        Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision").flatMap { try? Data(contentsOf: $0) }
    }
}

/// The notification categories the app registers. The remote ones come from the platform (`NotificationCategory`);
/// `BEDTIME`, `JOURNAL_REMINDER` and `WAKE` are local.
enum PushCategories {
    static let bedtime = "BEDTIME"
    /// Bedtime & wake's wake notification below iOS 26 (AlarmKit rings from 26 on).
    static let wake = "WAKE"
    /// The journal reminder (local, ADR 0024).
    static let journalReminder = "JOURNAL_REMINDER"
    /// NT1's alert for a scored activity: registered before the platform sends it (design.md §6), so its placeholder is
    /// there when it does. `NotificationCategory` gets the case once API.md publishes it.
    static let activityScored = "ACTIVITY_SCORED"

    /// Every category RYFT shows, the server's and the local ones. No actions: a tap already does the one thing each is for
    /// (design.md §7.1).
    static var ids: [String] {
        NotificationCategory.allCases.map(\.rawValue) + [activityScored, bedtime, journalReminder, wake]
    }

    /// With previews hidden iOS shows only this under the app name (no title, no body): what kind it is, never a value, a
    /// name or a number (ui.md §5.5). No category shows its title then.
    static var all: Set<UNNotificationCategory> {
        Set(ids.map {
            UNNotificationCategory(identifier: $0, actions: [], intentIdentifiers: [],
                                   hiddenPreviewsBodyPlaceholder: placeholder($0) ?? "", options: [])
        })
    }

    static func placeholder(_ category: String) -> String? {
        switch category {
        case NotificationCategory.morningScore.rawValue:
            String(localized: "HIDDEN_PREVIEW_MORNING_SCORE", defaultValue: "Your morning score is ready",
                   comment: "Lock screen with previews hidden: a morning score arrived. Shown alone under the app name; no score.")
        case activityScored:
            String(localized: "HIDDEN_PREVIEW_ACTIVITY_SCORED", defaultValue: "Activity scored",
                   comment: "Lock screen with previews hidden: an activity (a run, a ride) was scored. No name, no value.")
        case NotificationCategory.sessionScored.rawValue:
            String(localized: "HIDDEN_PREVIEW_SESSION_SCORED", defaultValue: "Strength session scored",
                   comment: "Lock screen with previews hidden: a logged strength session was scored. No name, no value.")
        case NotificationCategory.pr.rawValue:
            String(localized: "HIDDEN_PREVIEW_PR", defaultValue: "New record",
                   comment: "Lock screen with previews hidden: a new personal record. No exercise, no weight.")
        case NotificationCategory.syncStale.rawValue:
            String(localized: "HIDDEN_PREVIEW_SYNC_STALE", defaultValue: "Your data may be behind",
                   comment: "Lock screen with previews hidden: RYFT hasn't synced for a while (the server's or this iPhone's).")
        case NotificationCategory.coachGuardrail.rawValue:
            String(localized: "HIDDEN_PREVIEW_COACH_GUARDRAIL", defaultValue: "Plan update",
                   comment: "Lock screen with previews hidden: today's coach plan changed (the fuel guardrail). No value, no stance, no number.")
        case journalReminder:
            String(localized: "HIDDEN_PREVIEW_JOURNAL_REMINDER", defaultValue: "Journal reminder",
                   comment: "Lock screen with previews hidden: the journal reminder. No habit names.")
        case bedtime:
            String(localized: "HIDDEN_PREVIEW_BEDTIME", defaultValue: "Bedtime reminder",
                   comment: "Lock screen with previews hidden: the bedtime reminder. No sleep need or goal.")
        case wake:
            String(localized: "HIDDEN_PREVIEW_WAKE", defaultValue: "Wake-up time",
                   comment: "Lock screen with previews hidden: Bedtime & wake's wake notification (below iOS 26). No time.")
        default: nil
        }
    }
}

/// How a notification shows in the foreground and where its tap goes (design.md §7.1–7.2): one pure function for
/// `willPresent` and `didReceive`. A local request (any trigger but a push's) for another account, or one arriving while
/// Demo data is shown (but the wake notification), isn't presented and its tap opens Today only. Since D429, server alerts
/// and silent refreshes also carry the recipient’s account.
enum PushPresentation {
    enum Route: Equatable {
        case today
        /// "Not syncing": Today, then a sync the user asked for.
        case todayThenSync
        case open(URL)
    }

    /// `ryft.account` of a local notification or a server payload since D429.
    static func account(in userInfo: [AnyHashable: Any]) -> String? {
        PushRecipient.account(in: userInfo)
    }

    /// The notification names the signed-in account (`PushRecipient.isRecipient`, the one account compare).
    static func boundToCurrentAccount(_ account: String?, currentAccount: String?, isLocal: Bool = true) -> Bool {
        PushRecipient.isRecipient(account, current: currentAccount, isLocal: isLocal)
    }

    static func accountMatches(category: String, isLocal: Bool, account: String?, currentAccount: String?,
                               isDemo: Bool) -> Bool {
        // Nobody signed in: nothing here is anyone's (a server alert that arrived after the wipe included).
        guard let currentAccount else { return false }
        guard isLocal || account != nil else { return true }
        // Demo data hides the account's own, but not the wake notification: it carries no data, and the account's wake
        // time stays set while Demo data is shown (review N-2).
        if isDemo, category != PushCategories.wake { return false }
        return PushRecipient.isRecipient(account, current: currentAccount, isLocal: isLocal)
    }

    /// Older servers sent silent refreshes without a recipient.
    static func refreshAllowed(account: String?, currentAccount: String?, isDemo: Bool) -> Bool {
        guard let account else { return true }
        return !isDemo && PushRecipient.isRecipient(account, current: currentAccount, isLocal: false)
    }

    static func options(category: String, isLocal: Bool, accountMatches: Bool) -> UNNotificationPresentationOptions {
        guard accountMatches else { return [] }
        switch category {
        case NotificationCategory.morningScore.rawValue, PushCategories.bedtime, PushCategories.wake:
            return [.banner, .list, .sound]
        case NotificationCategory.syncStale.rawValue:
            // The open app syncs, so this iPhone's hint has moved instead; the server's still says it (the gap is data).
            return isLocal ? [] : [.banner, .list]
        default:
            return [.banner, .list]
        }
    }

    static func route(message: PushMessage?, category: String, accountMatches: Bool) -> Route {
        guard accountMatches else { return .today }
        if category == NotificationCategory.syncStale.rawValue { return .todayThenSync }
        guard case .alert(_, let url?) = message else { return .today }
        switch AppRoute(url: url) {
        // A notification never opens the sign-in callback or an invite: those come from Safari and Mail.
        case .authCallback?, .invite?: return .today
        default: return .open(url)
        }
    }
}

/// What the app does with a notification's `userInfo`.
enum PushMessage: Equatable {
    /// The silent push: refresh that day, no upload.
    case refresh(day: String)
    /// An alert; tapping it opens `url` (if any).
    case alert(category: NotificationCategory?, url: URL?)

    init?(userInfo: [AnyHashable: Any]) {
        guard let raw = userInfo["ryft"],
              JSONSerialization.isValidJSONObject(raw),
              let data = try? JSONSerialization.data(withJSONObject: raw),
              let info = try? APIClient.jsonDecoder.decode(RyftPushInfo.self, from: data) else { return nil }
        if info.kind == "refresh" {
            self = .refresh(day: info.day)
        } else {
            self = .alert(category: info.category.flatMap(NotificationCategory.init(rawValue:)),
                          url: info.url.flatMap(URL.init(string:)))
        }
    }
}
