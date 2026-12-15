import Foundation
import UserNotifications

/// Requires Ryft/Push/PushRecipient.swift, Ryft/Push/NotificationRing.swift and the app's Localizable.xcstrings
/// in its target membership, plus the App Group capability for group.dev.timkrebs.ryft.
final class NotificationService: UNNotificationServiceExtension {
    private let lock = NSLock()
    private var delivery: PushRecipient.Delivery?

    override func didReceive(_ request: UNNotificationRequest,
                             withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        // From here on a timeout shows the generic text, never the original.
        let delivery = PushRecipient.Delivery(original: request.content, handler: contentHandler)
        lock.withLock { self.delivery = delivery }
        let shared = PushRecipient.sharedDefaults
        let (treatment, content) = PushRecipient.content(
            for: request.content, sharedAccount: PushRecipient.read(from: shared),
            isDemo: PushRecipient.readDemo(from: shared),
            ring: { NotificationRing.attachment(for: request.content.userInfo) })
        // Drawing the ring takes time: the account or Demo data may have changed since the first read.
        if treatment == .asSent,
           PushRecipient.lockScreen(userInfo: request.content.userInfo, sharedAccount: PushRecipient.read(from: shared),
                                    isDemo: PushRecipient.readDemo(from: shared)) != .asSent {
            delivery.finish(nil)
            return
        }
        delivery.finish(content)
    }

    override func serviceExtensionTimeWillExpire() {
        lock.withLock { delivery }?.finish(nil)
    }
}
