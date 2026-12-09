import Foundation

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

    static var sharedDefaults: UserDefaults? { UserDefaults(suiteName: "group.dev.timkrebs.ryft") }
    private static let key = "push.recipient"

    static func account(in userInfo: [AnyHashable: Any]) -> String? {
        guard let value = (userInfo["ryft"] as? [String: Any])?["account"] else { return nil }
        // A malformed field is addressed too. Only a missing field gets legacy handling.
        return value as? String ?? ""
    }

    static func isRecipient(_ wire: String?, current: String?, isLocal: Bool) -> Bool {
        guard let wire, let current else { return false }
        if let addressed = UUID(uuidString: wire), let signedIn = UUID(uuidString: current) {
            return addressed == signedIn
        }
        return isLocal && wire == current
    }

    static func store(_ account: String?, in defaults: UserDefaults?) {
        defaults?.set(account ?? "", forKey: key)
    }

    static func read(from defaults: UserDefaults?) -> SharedRecipient {
        guard let value = defaults?.string(forKey: key) else { return .unknown }
        return value.isEmpty ? .signedOut : .account(value)
    }

    static func lockScreenRedacts(userInfo: [AnyHashable: Any], sharedAccount: SharedRecipient) -> Bool {
        guard let wire = account(in: userInfo) else { return false }
        guard case .account(let current) = sharedAccount else { return true }
        return !isRecipient(wire, current: current, isLocal: false)
    }

    static func redact(_ content: some PushAlertContent) {
        content.title = String(localized: "PUSH_OTHER_ACCOUNT_TITLE", defaultValue: "RYFT",
                               comment: "Neutral lock-screen title for a notification addressed to another account.")
        content.body = String(localized: "PUSH_OTHER_ACCOUNT_BODY", defaultValue: "Open RYFT to see this notification.",
                              comment: "Shown for another account, when signed out, or before the recipient is verified.")
        content.subtitle = ""
        content.attachments = []
    }
}
