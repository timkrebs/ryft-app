import Foundation
import UserNotifications

/// The notification fields that can disclose another account's data on the lock screen.
protocol PushAlertContent: AnyObject {
    associatedtype Attachment
    var title: String { get set }
    var subtitle: String { get set }
    var body: String { get set }
    var attachments: [Attachment] { get set }
}

/// Shared by the app and the notification service extension.
enum PushRecipient {
    enum SharedRecipient: Equatable {
        case unknown, signedOut, account(String)
    }

    /// What the lock screen may show of a remote alert.
    enum LockScreen: Equatable {
        /// The signed-in account's own alert, while its data is shown: as sent.
        case asSent
        /// The signed-in account's own alert while Demo data is shown: what kind it is (the hidden-preview text), never
        /// a value of the real account.
        case kindOnly
        /// Another account's, one without `ryft.account`, or nobody verified as signed in: the generic text.
        case generic
    }

    static var sharedDefaults: UserDefaults? { UserDefaults(suiteName: "group.dev.timkrebs.ryft") }
    private static let key = "push.recipient"
    private static let demoKey = "push.demo"

    static func account(in userInfo: [AnyHashable: Any]) -> String? {
        guard let value = (userInfo["ryft"] as? [String: Any])?["account"] else { return nil }
        // A malformed field is addressed too. Missing and malformed addresses both fail closed.
        return value as? String ?? ""
    }

    static func isRecipient(_ wire: String?, current: String?, isLocal: Bool) -> Bool {
        guard let wire, let current else { return false }
        if !isLocal {
            return wire == current && wire.utf8.count == 67 && wire.hasPrefix("i1.")
                && wire.utf8.dropFirst(3).allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
        }
        if let addressed = UUID(uuidString: wire), let signedIn = UUID(uuidString: current) {
            return addressed == signedIn
        }
        return wire == current
    }

    static func store(_ account: String?, in defaults: UserDefaults?) {
        guard let defaults else { return }
        PushRotationStore.changeRecipient(to: account, in: defaults) {
            defaults.set(account ?? "", forKey: key)
        }
    }

    static func read(from defaults: UserDefaults?) -> SharedRecipient {
        guard let value = defaults?.string(forKey: key) else { return .unknown }
        return value.isEmpty ? .signedOut : .account(value)
    }

    /// Whether Demo data is shown (`Settings.demoMode`), for the extension: it can't read the app's own defaults.
    static func storeDemo(_ isDemo: Bool, in defaults: UserDefaults?) {
        defaults?.set(isDemo, forKey: demoKey)
    }

    /// Not written yet (an update not launched since): unknown, so treated as on, which shows only the kind.
    static func readDemo(from defaults: UserDefaults?) -> Bool {
        defaults?.object(forKey: demoKey) as? Bool ?? true
    }

    /// Only an alert that names the account verified as signed in shows what it says, and with Demo data on only its
    /// kind. An alert without `ryft.account` could be anyone's, so it shows the generic text too.
    static func lockScreen(userInfo: [AnyHashable: Any], sharedAccount: SharedRecipient, isDemo: Bool) -> LockScreen {
        guard let wire = account(in: userInfo), case .account(let current) = sharedAccount,
              isRecipient(wire, current: current, isLocal: false) else { return .generic }
        return isDemo ? .kindOnly : .asSent
    }

    /// The generic text: no kind, no value.
    static func redact(_ content: some PushAlertContent) {
        content.title = genericTitle
        content.body = String(localized: "PUSH_OTHER_ACCOUNT_BODY", defaultValue: "Open RYFT to see this notification.",
                              comment: "Shown for another account, when signed out, or before the recipient is verified.")
        content.subtitle = ""
        content.attachments = []
    }

    /// The hidden-preview text of its category (what kind it is), or the generic text where the category has none.
    static func showKindOnly(_ content: some PushAlertContent, category: String) {
        guard let kind = placeholder(category) else { return redact(content) }
        content.title = genericTitle
        content.body = kind
        content.subtitle = ""
        content.attachments = []
    }

    private static var genericTitle: String {
        String(localized: "PUSH_OTHER_ACCOUNT_TITLE", defaultValue: "RYFT",
               comment: "Neutral lock-screen title for a notification addressed to another account.")
    }

    // MARK: categories

    /// The morning push without a night (`MORNING_NO_NIGHT_*`): the extension moves it out of `MORNING_SCORE` so that
    /// with previews hidden it doesn't promise a score that isn't there. The app treats it as `MORNING_SCORE`.
    static let morningNoNight = "MORNING_NO_NIGHT"
    /// The generic text's category: with previews hidden it doesn't say the kind of another account's alert either.
    static let generic = "RYFT_GENERIC"
    private static let noNightKeys: Set<String> = ["MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY"]

    /// The category the lock screen uses for this alert.
    static func lockScreenCategory(_ category: String, userInfo: [AnyHashable: Any]) -> String {
        guard category == "MORNING_SCORE" else { return category }
        let alert = (userInfo["aps"] as? [String: Any])?["alert"] as? [String: Any]
        let keys = [alert?["loc-key"], alert?["title-loc-key"]].compactMap { $0 as? String }
        return keys.contains(where: noNightKeys.contains) ? morningNoNight : category
    }

    /// The category the app routes, presents and counts by.
    static func appCategory(_ category: String) -> String {
        category == morningNoNight ? "MORNING_SCORE" : category
    }

    /// With previews hidden iOS shows only this under the app name (no title, no body): what kind it is, never a value, a
    /// name or a number (ui.md §5.5). `PushCategories` registers it; Demo data shows it too.
    static func placeholder(_ category: String) -> String? {
        switch category {
        case generic:
            String(localized: "PUSH_OTHER_ACCOUNT_BODY", defaultValue: "Open RYFT to see this notification.",
                   comment: "Shown for another account, when signed out, or before the recipient is verified.")
        case "MORNING_SCORE":
            String(localized: "HIDDEN_PREVIEW_MORNING_SCORE", defaultValue: "Your morning scores are ready",
                   comment: "Lock screen with previews hidden: a morning score arrived. Shown alone under the app name; no score.")
        case morningNoNight:
            String(localized: "HIDDEN_PREVIEW_MORNING_NO_NIGHT", defaultValue: "Your daily overview",
                   comment: "Lock screen with previews hidden: the morning push without a night, so without a score. No value.")
        case "ACTIVITY_SCORED":
            String(localized: "HIDDEN_PREVIEW_ACTIVITY_SCORED", defaultValue: "Your activity summary",
                   comment: "Lock screen with previews hidden: an activity (a run, a ride) was scored. No name, no value.")
        case "SESSION_SCORED":
            String(localized: "HIDDEN_PREVIEW_SESSION_SCORED", defaultValue: "Your strength workout summary",
                   comment: "Lock screen with previews hidden: a logged strength session was scored. No name, no value.")
        case "PR":
            String(localized: "HIDDEN_PREVIEW_PR", defaultValue: "New personal record",
                   comment: "Lock screen with previews hidden: a new personal record. No exercise, no weight.")
        case "SYNC_STALE":
            String(localized: "HIDDEN_PREVIEW_SYNC_STALE", defaultValue: "Your data may be out of date",
                   comment: "Lock screen with previews hidden: RYFT hasn't synced for a while (the server's or this iPhone's).")
        case "COACH_GUARDRAIL":
            String(localized: "HIDDEN_PREVIEW_COACH_GUARDRAIL", defaultValue: "Your plan has changed",
                   comment: "Lock screen with previews hidden: today's coach plan changed (the fuel guardrail). No value, no stance, no number.")
        case "JOURNAL_REMINDER":
            String(localized: "HIDDEN_PREVIEW_JOURNAL_REMINDER", defaultValue: "Journal reminder",
                   comment: "Lock screen with previews hidden: the journal reminder. No habit names.")
        case "BEDTIME":
            String(localized: "HIDDEN_PREVIEW_BEDTIME", defaultValue: "Bedtime reminder",
                   comment: "Lock screen with previews hidden: the bedtime reminder. No sleep need or goal.")
        case "WAKE":
            String(localized: "HIDDEN_PREVIEW_WAKE", defaultValue: "Time to wake up",
                   comment: "Lock screen with previews hidden: Bedtime & wake's wake notification (below iOS 26). No time.")
        default: nil
        }
    }

    // MARK: the extension

    /// The notification service extension's one delivery. Until the alert is verified, the answer is the generic text:
    /// if the time runs out first (`serviceExtensionTimeWillExpire`), that is what shows, never the original.
    final class Delivery: @unchecked Sendable {
        private let lock = NSLock()
        private var handler: ((UNNotificationContent) -> Void)?
        private let fallback: UNNotificationContent

        init(original: UNNotificationContent, handler: @escaping (UNNotificationContent) -> Void) {
            let content = PushRecipient.copy(original)
            PushRecipient.redact(content)
            content.categoryIdentifier = PushRecipient.generic
            fallback = content
            self.handler = handler
        }

        /// Timeout can win until the final hand-off. Only the winner commits, taking the delivery lock
        /// before the store lock. Never call the system handler while either lock is held.
        func finish(for original: UNNotificationContent, shared: UserDefaults?, ring: () -> UNNotificationAttachment?,
                    stage: () -> PushRotation.Staged?) {
            let (treatment, content) = PushRecipient.content(
                for: original, sharedAccount: PushRecipient.read(from: shared), isDemo: PushRecipient.readDemo(from: shared),
                ring: ring)
            func mayShow() -> Bool {
                PushRecipient.lockScreen(userInfo: original.userInfo, sharedAccount: PushRecipient.read(from: shared),
                                         isDemo: PushRecipient.readDemo(from: shared)) == .asSent
            }
            while true {
                let staged = treatment == .asSent ? stage() : nil
                var redact = treatment == .asSent && !mayShow()
                lock.lock()
                guard let handler else {
                    lock.unlock()
                    return
                }
                if !redact, let staged {
                    switch staged.draw.commit() {
                    case .committed(let rollback):
                        if mayShow() {
                            content.title = staged.title
                            content.body = staged.body
                        } else {
                            rollback()
                            redact = true
                        }
                    case .recipientChanged:
                        redact = true
                    case .retry:
                        // A parallel delivery won this slot. Stage again and repeat the privacy check.
                        lock.unlock()
                        continue
                    }
                }
                self.handler = nil
                lock.unlock()
                handler(redact ? fallback : content)
                return
            }
        }

        /// `nil`: the generic text. Only the first call delivers.
        func finish(_ content: UNNotificationContent?) {
            let deliver = lock.withLock {
                defer { handler = nil }
                return handler
            }
            deliver?(content ?? fallback)
        }
    }

    /// What the lock screen shows of `original`, read against the App Group now. `.asSent` gets its ring from `ring`.
    static func content(for original: UNNotificationContent, sharedAccount: SharedRecipient, isDemo: Bool,
                        ring: () -> UNNotificationAttachment? = { nil }) -> (LockScreen, UNMutableNotificationContent) {
        let content = copy(original)
        let treatment = lockScreen(userInfo: original.userInfo, sharedAccount: sharedAccount, isDemo: isDemo)
        switch treatment {
        case .asSent:
            if let ring = ring() { content.attachments = [ring] }
        case .kindOnly:
            showKindOnly(content, category: content.categoryIdentifier)
        case .generic:
            redact(content)
            content.categoryIdentifier = generic
        }
        return (treatment, content)
    }

    private static func copy(_ original: UNNotificationContent) -> UNMutableNotificationContent {
        let content = original.mutableCopy() as? UNMutableNotificationContent ?? UNMutableNotificationContent()
        content.userInfo = original.userInfo
        content.threadIdentifier = original.threadIdentifier
        content.categoryIdentifier = lockScreenCategory(original.categoryIdentifier, userInfo: original.userInfo)
        return content
    }
}
