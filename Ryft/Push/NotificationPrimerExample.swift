import SwiftUI

/// The example keeps both lines safe for a locked phone. Its clock follows the current locale.
enum NotificationPrimerExample {
    static var title: String { String(localized: "Your morning scores are ready") }
    static var message: String { String(localized: "See how well you recovered overnight in RYFT.") }

    static func mock(style: LockScreenMock.Style, on day: Date) -> LockScreenMock {
        let clock = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0, of: day) ?? day
        let title = Self.title
        let message = Self.message
        return LockScreenMock(style: style, clock: clock, title: title, message: message, timeLabel: String(localized: "now"),
                              accessibilityLabel: String(localized: "Example notification from RYFT. \(title). \(message)"))
    }
}
