import Foundation
import UserNotifications

/// Requires Ryft/Push/PushRecipient.swift, Ryft/Push/NotificationRing.swift and the app's Localizable.xcstrings
/// in its target membership, plus the App Group capability for group.dev.timkrebs.ryft.
final class NotificationService: UNNotificationServiceExtension {
    private let lock = NSLock()
    private var pending: ((UNNotificationContent?) -> Void)?

    override func didReceive(_ request: UNNotificationRequest,
                             withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        let original = request.content
        let account = PushRecipient.read(from: PushRecipient.sharedDefaults)
        if PushRecipient.lockScreenRedacts(userInfo: original.userInfo, sharedAccount: account) {
            let content = original.mutableCopy() as? UNMutableNotificationContent ?? UNMutableNotificationContent()
            content.userInfo = original.userInfo
            content.categoryIdentifier = original.categoryIdentifier
            content.threadIdentifier = original.threadIdentifier
            PushRecipient.redact(content)
            contentHandler(content)
            return
        }
        lock.withLock { pending = { contentHandler($0 ?? original) } }
        guard let content = original.mutableCopy() as? UNMutableNotificationContent,
              let ring = NotificationRing.attachment(for: original.userInfo) else {
            finish(nil)
            return
        }
        content.attachments = [ring]
        finish(content)
    }

    override func serviceExtensionTimeWillExpire() {
        finish(nil)
    }

    private func finish(_ content: UNNotificationContent?) {
        let deliver = lock.withLock {
            defer { pending = nil }
            return pending
        }
        deliver?(content)
    }
}
