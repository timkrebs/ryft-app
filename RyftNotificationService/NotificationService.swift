import Foundation
import UserNotifications

/// Target members from Ryft/Push: PushRecipient.swift, NotificationRing.swift, PushVariants.swift and PushRotation.swift.
/// Include Localizable.xcstrings and RYFT-Push.xcstrings and the App Group capability for group.dev.timkrebs.ryft.
final class NotificationService: UNNotificationServiceExtension {
    private let lock = NSLock()
    private var delivery: PushRecipient.Delivery?

    override func didReceive(_ request: UNNotificationRequest,
                             withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void) {
        // From here on a timeout shows the generic text, never the original.
        let delivery = PushRecipient.Delivery(original: request.content, handler: contentHandler)
        lock.withLock { self.delivery = delivery }
        let shared = PushRecipient.sharedDefaults
        delivery.finish(for: request.content, shared: shared,
                        ring: { NotificationRing.attachment(for: request.content.userInfo) },
                        stage: { PushRotation(defaults: shared).stage(request.content) })
    }

    override func serviceExtensionTimeWillExpire() {
        lock.withLock { delivery }?.finish(nil)
    }
}
