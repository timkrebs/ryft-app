// Shared formatting: API day strings and the display strings every screen uses.
// Anything nil renders as the placeholder "–".
import Foundation
import os

/// `YYYY-MM-DD` day strings in the device's current time zone.
enum DayFormat {
    private static let formatter = makeFormatter(timeZone: .autoupdatingCurrent)

    /// One formatter per time zone, made on first use and never changed after (review A8: a trend card's marks made
    /// several per render). Callers run on any thread: the lock guards the dictionary, and a `DateFormatter` that is never
    /// mutated after it is made is safe to use from several threads at once (iOS 7+), as `formatter` above always was.
    private static let byZone = OSAllocatedUnfairLock(uncheckedState: [String: DateFormatter]())

    private static func makeFormatter(timeZone: TimeZone) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f
    }

    /// The cached formatter for `timeZone` (keyed by its identifier).
    private static func formatter(timeZone: TimeZone) -> DateFormatter {
        byZone.withLockUnchecked { cache in
            if let cached = cache[timeZone.identifier] { return cached }
            let made = makeFormatter(timeZone: timeZone)
            cache[timeZone.identifier] = made
            return made
        }
    }

    static func string(from date: Date) -> String {
        formatter.string(from: date)
    }

    static func string(from date: Date, calendar: Calendar) -> String {
        formatter(timeZone: calendar.timeZone).string(from: date)
    }

    /// Start of the given day (local), or nil for malformed input.
    static func date(from day: String) -> Date? {
        formatter.date(from: day)
    }

    /// Resolve a served Gregorian day on the caller's clock.
    static func date(from day: String, calendar: Calendar) -> Date? {
        let f = formatter(timeZone: calendar.timeZone)
        guard let date = f.date(from: day), f.string(from: date) == day else { return nil }
        return date
    }

    /// `count` consecutive day strings ending with (and including) `end`, oldest first.
    static func days(endingAt end: Date, count: Int, calendar: Calendar = .current) -> [String] {
        (0..<max(0, count)).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: end).map(string(from:))
        }
    }

    static func shift(_ date: Date, days: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }
}

enum Fmt {
    static func sleepDuration(_ total: Int) -> String {
        let (hours, minutes) = total.quotientAndRemainder(dividingBy: 60)
        if hours == 0 { return String(localized: "\(minutes) min") }
        if minutes == 0 { return String(localized: "\(hours) h") }
        return String(localized: "\(hours) h \(minutes) min")
    }

    static let placeholder = "–"

    /// 468 → "7h 48m", 10 → "10m", nil → "–".
    static func duration(minutes: Int?) -> String {
        guard let minutes else { return placeholder }
        let m = abs(minutes)
        let sign = minutes < 0 ? "−" : ""
        if m < 60 { return "\(sign)\(m)m" }
        return "\(sign)\(m / 60)h \(String(format: "%02d", m % 60))m"
    }

    static func duration(seconds: TimeInterval) -> String {
        duration(minutes: Int((seconds / 60).rounded(Rounding.rule)))
    }

    /// A duration as a clock, hours and two-digit minutes (Nocturne's numerals and totals, design.md §P4-4): 468 →
    /// "7:48", 0 → "0:00", 61 → "1:01", −42 → "−0:42", nil → "–". The colon is the same in every locale: the dot numeral
    /// draws it, and "7:48 h" reads as a duration, not a time of day.
    static func clock(minutes: Int?) -> String {
        guard let minutes else { return placeholder }
        let m = abs(minutes)
        return "\(minutes < 0 ? "−" : "")\(m / 60):\(String(format: "%02d", m % 60))"
    }

    /// A duration for VoiceOver, one unit at a time so there is no comma to pause on: 468 → "7 hours 48 minutes",
    /// 60 → "1 hour", 22 → "22 minutes", 0 → "0 minutes"; a negative duration is spoken as its size.
    static func spokenDuration(minutes: Int, locale: Locale = .autoupdatingCurrent) -> String {
        let m = abs(minutes)
        let (hours, rest) = (m / 60, m % 60)
        let parts = [hours > 0 ? Duration.seconds(hours * 3600).formatted(.units(allowed: [.hours], width: .wide).locale(locale)) : nil,
                     rest > 0 || hours == 0
                         ? Duration.seconds(rest * 60).formatted(.units(allowed: [.minutes], width: .wide).locale(locale)) : nil]
        return parts.compactMap(\.self).joined(separator: " ")
    }

    /// Strain: one decimal ("12.4"; "12,4" in German). The default is the user's own locale; a view passes its environment's.
    static func strain(_ v: Double?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let v else { return placeholder }
        return v.formatted(.number.served(digits: 1).locale(locale))
    }

    static func percent(_ v: Int?) -> String {
        guard let v else { return placeholder }
        return "\(v)%"
    }

    static func percent(_ v: Double?) -> String {
        percent(v.map { Int($0.rounded(Rounding.rule)) })
    }

    static func integer(_ v: Double?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let v else { return placeholder }
        return v.formatted(.number.served(digits: 0).locale(locale))
    }

    static func decimal(_ v: Double?, digits: Int = 1, locale: Locale = .autoupdatingCurrent) -> String {
        guard let v else { return placeholder }
        return v.formatted(.number.served(digits: digits).locale(locale))
    }

    /// "23:17" in German, "11:17 PM" in US English: the locale's short time. The default is the
    /// user's own locale, with their 12/24-hour setting; a view passes its environment's. The time zone is the
    /// device's unless a caller (a test) pins one.
    static func time(_ d: Date?, locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) -> String {
        guard let d else { return placeholder }
        return d.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, timeZone: timeZone))
    }

    /// "20 Oct 2026" (the locale's medium date; "20. Okt. 2026" in German). A view passes its environment's locale.
    static func date(_ d: Date?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let d else { return placeholder }
        return d.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale))
    }

    /// "20 October 2026": the same date as VoiceOver reads it (the month in full).
    static func spokenDate(_ d: Date, locale: Locale = .autoupdatingCurrent) -> String {
        d.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: locale))
    }

    /// "5.0 km", "3.1 mi": the locale's road unit and its decimal mark.
    static func distance(meters: Double?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let meters, meters > 0 else { return placeholder }
        let m = Measurement(value: meters, unit: UnitLength.meters)
        return m.formatted(.measurement(width: .abbreviated, usage: .road, numberFormatStyle: .number.served(digits: 1))
            .locale(locale))
    }

    static func kcal(_ v: Double?) -> String {
        guard let v else { return placeholder }
        return "\(Int(v.rounded(Rounding.rule))) kcal"
    }

    /// "Fri, 17 Oct"-style day title; "Today" / "Yesterday" where it applies.
    static func dayTitle(_ date: Date, calendar: Calendar = .current) -> String {
        dayTitle(date, today: .now, calendar: calendar)
    }

    /// Against an explicit "today" (the environment's clock).
    static func dayTitle(_ date: Date, today: Date, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: today) { return String(localized: "Today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
           calendar.isDate(date, inSameDayAs: yesterday) { return String(localized: "Yesterday") }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }
}

extension Int {
    var asHoursMinutes: String { Fmt.duration(minutes: self) }
}
