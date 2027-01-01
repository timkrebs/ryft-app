import Foundation

extension PushVariants {
    enum LocalKind: Int {
        case journal = 0, bedtime, syncStale1, syncStale2, wake
    }

    private static let localOrder: [PushVariantSlot] = [.a, .d, .g, .c, .f, .b, .e]

    static func localSlot(kind: LocalKind, day: Date, account: String, calendar: Calendar) -> PushVariantSlot {
        // Gregorian Julian day number. March starts the arithmetic year, putting leap day at its end.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: day)
        guard let year = parts.year, let month = parts.month, let date = parts.day else { return .a }
        let janOrFeb = (14 - month) / 12
        let y = year + 4800 - janOrFeb
        let m = month + 12 * janOrFeb - 3
        let number = date + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
        return localSlot(kind: kind, dayNumber: number, account: account)
    }

    /// Julian day zero is a Monday, just like weekday zero in the repeating wake requests.
    static func wakeSlot(index: Int, account: String) -> PushVariantSlot {
        localSlot(kind: .wake, dayNumber: index, account: account)
    }

    private static func localSlot(kind: LocalKind, dayNumber: Int, account: String) -> PushVariantSlot {
        // FNV-1a is stable across launches. Neither the hash nor the sequence needs storage.
        let hash = account.utf8.reduce(UInt64(14_695_981_039_346_656_037)) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
        let count = localOrder.count
        let index = dayNumber % count + kind.rawValue + Int(hash % UInt64(count))
        return localOrder[(index + count) % count]
    }

    /// A request takes both fields from one slot or keeps both of its original localized strings.
    static func localText(_ title: PushVariantID, _ body: PushVariantID, slot: PushVariantSlot, arguments: [Any] = [],
                          bundle: Bundle = .main, locale: Locale = .autoupdatingCurrent) -> (title: String, body: String)? {
        guard let heading = template(stem: title.stem, slot: slot, bundle: bundle),
              let message = template(stem: body.stem, slot: slot, bundle: bundle),
              body != .bedtimeGoalBody || (message.contains("%%") && formatSignature(message) == ["@", "lld", "@"]),
              let renderedTitle = render(template: heading, arguments: [], locale: locale),
              let renderedBody = render(template: message, arguments: arguments, locale: locale) else { return nil }
        return (renderedTitle, renderedBody)
    }
}
