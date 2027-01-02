// How the Direction screens format their inputs: catalog copy with arguments, numbers, signed changes, durations,
// days and clock times. Every screen formats here, with the locale it renders in; producers pass raw values.
import SwiftUI

enum DirectionDetailFormat {
    static func releaseVersion(_ version: String) -> String {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[2] == "0" else { return version }
        return parts.prefix(2).joined(separator: ".")
    }

    static func text(_ key: String.LocalizationValue, _ arguments: CVarArg...) -> String {
        String(format: String(localized: key, table: "Direction"), locale: Locale.current, arguments: arguments)
    }

    /// The key in `locale`'s language, whatever the app's: dynamic keys (`String`) and literals alike.
    static func text(_ key: String, locale: Locale, _ arguments: CVarArg...) -> String {
        String(format: DirectionUnwiredNotice.localized(key, locale: locale), locale: locale, arguments: arguments)
    }

    /// Keep German readings consistent on devices with a US region. Do not change input parsing or the local time zone.
    static func readingLocale(_ locale: Locale) -> Locale {
        locale.language.languageCode == .german ? dateLocale(locale) : locale
    }

    static func syncTime(locale: Locale, timeZone: TimeZone) -> Date.FormatStyle {
        let display = readingLocale(locale)
        let clock = Date.FormatStyle(locale: display, timeZone: timeZone)
        let uses24Hours = display.hourCycle == .zeroToTwentyThree || display.hourCycle == .oneToTwentyFour
        return uses24Hours ? clock.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
            : clock.hour(.defaultDigits(amPM: .abbreviated)).minute(.twoDigits)
    }

    static func syncStamp(_ date: Date, now: Date?, locale: Locale, timeZone: TimeZone) -> String {
        var style = syncTime(locale: locale, timeZone: timeZone)
        if let now {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            if !calendar.isDate(date, inSameDayAs: now) {
                style = style.month(.abbreviated).day()
                if !calendar.isDate(date, equalTo: now, toGranularity: .year) { style = style.year() }
            }
        }
        return date.formatted(style)
    }

    static func sourceStamp(_ date: Date, locale: Locale, timeZone: TimeZone = .autoupdatingCurrent) -> String {
        date.formatted(syncTime(locale: locale, timeZone: timeZone).month().day())
    }

    static func decimal(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.served(digits: 1).locale(readingLocale(locale))).replacingOccurrences(of: "-", with: "−")
    }

    static func breathingRate(_ value: Double, locale: Locale) -> String {
        decimal(value, locale: locale) + " " + text("per_minute", locale: locale)
    }

    static func signed(_ value: Int, locale: Locale) -> String {
        let style = IntegerFormatStyle<Int>(locale: readingLocale(locale)).sign(strategy: .always(includingZero: false))
        return value.formatted(style).replacingOccurrences(of: "-", with: "−")
    }

    static func percentChange(_ value: Int, locale: Locale) -> String {
        value.formatted(.percent.scale(1).sign(strategy: .always()).locale(readingLocale(locale)))
    }

    static func integer(_ value: Int, locale: Locale) -> String {
        value.formatted(IntegerFormatStyle<Int>(locale: readingLocale(locale)))
    }

    static func percent(_ value: Int, locale: Locale) -> String { value.formatted(.percent.scale(1).locale(readingLocale(locale))) }

    // The stage and debt rows use compact h/m unit labels in both frame languages.
    static func duration(minutes: Int, locale: Locale, includeZeroHours: Bool = false) -> String {
        let remainder = integer(minutes % 60, locale: locale)
        if minutes < 60, !includeZeroHours { return text("compact_minutes", locale: locale, remainder) }
        return text("compact_hours_minutes", locale: locale, integer(minutes / 60, locale: locale), remainder)
    }

    static func duration(_ duration: Duration, locale: Locale) -> String {
        self.duration(minutes: Int(duration.components.seconds / 60), locale: locale)
    }

    /// Add activity uses spaced units and the same nearest-minute rounding as the spoken duration.
    static func activityDuration(_ duration: Duration, locale: Locale) -> String {
        let total = Int((duration / .seconds(60)).rounded(.toNearestOrEven))
        let (hours, minutes) = total.quotientAndRemainder(dividingBy: 60)
        var parts: [String] = []
        if hours > 0 { parts.append(integer(hours, locale: locale) + " " + text("unit_h", locale: locale)) }
        if minutes > 0 || hours == 0 { parts.append(integer(minutes, locale: locale) + " " + UnitDuration.minutes.symbol) }
        return parts.joined(separator: " ")
    }

    /// The frames' dates are German or US English, whatever the region.
    static func dateLocale(_ locale: Locale) -> Locale {
        Locale(identifier: locale.language.languageCode == .german ? "de_DE" : "en_US")
    }

    /// Fixture days are stored at UTC midnight.
    static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// "Sat, Dec 12" / "Sa., 12. Dez."
    static func dayLabel(_ day: Date, locale: Locale, calendar: Calendar = utcCalendar) -> String {
        let format: Date.FormatString = locale.language.languageCode == .german
            ? "\(weekday: .abbreviated), \(day: .defaultDigits). \(month: .abbreviated)"
            : "\(weekday: .abbreviated), \(month: .abbreviated) \(day: .defaultDigits)"
        return day.formatted(.verbatim(format, locale: dateLocale(locale), timeZone: calendar.timeZone, calendar: calendar))
    }

    /// "Dec 12" / "12. Dez." for a calendar day in UTC.
    static func monthDay(_ day: Date, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.locale = dateLocale(locale)
        formatter.timeZone = .gmt
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter.string(from: day)
    }

    /// "17 Dec 2026" / "17. Dez. 2026" with the day, "December 2026" without it.
    static func releaseDate(_ day: Date, locale: Locale, includesDay: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = dateLocale(locale)
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .gmt
        formatter.dateFormat = includesDay ? (locale.language.languageCode == .german ? "d. MMM yyyy" : "d MMM yyyy") : "MMMM yyyy"
        return formatter.string(from: day)
    }

    /// A time of day, 24-hour with two digits ("07:12"), independent of the host's time zone.
    static func clock(_ time: DateComponents) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let midnight = Date(timeIntervalSince1970: 0)
        let date = calendar.date(byAdding: time, to: midnight) ?? midnight
        let format: Date.FormatString = "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)"
        return date.formatted(.verbatim(format, locale: .current, timeZone: .gmt, calendar: calendar))
    }

    /// A time of day given in minutes after midnight.
    static func clock(minutes: Int) -> String {
        clock(DateComponents(hour: minutes / 60, minute: minutes % 60))
    }
}

struct DirectionDetailMetric {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let value: String
    let unit: String
    let delta: String
    let state: DirectionMetricState?
    let numericValue: Double?

    // Explicit, since other files build it (ci-quality trap 12).
    // swiftlint:disable:next unneeded_synthesized_initializer
    init(title: LocalizedStringKey, icon: DirectionIcon, value: String, unit: String, delta: String, state: DirectionMetricState?, numericValue: Double? = nil) {
        self.title = title
        self.icon = icon
        self.value = value
        self.unit = unit
        self.delta = delta
        self.state = state
        self.numericValue = numericValue
    }

    /// The breathing-rate tile that Recovery and Sleep share. "Stable" only from K2's `position: within` (frame 133:841);
    /// the tile draws its state text only through `delta`, so the word goes there, once, without a second spoken state.
    static func respiration(_ rate: Double?, locale: Locale, stable: Bool = false) -> Self {
        .init(title: "resp_rate", icon: .wind, value: rate.map { DirectionDetailFormat.decimal($0, locale: locale) } ?? "—",
              unit: rate == nil ? "" : DirectionDetailFormat.text("per_minute", locale: locale),
              delta: stable ? DirectionDetailFormat.text("stable", locale: locale) : "", state: nil, numericValue: rate)
    }
}

/// The same visual placeholder and spoken state wherever a server measurement is absent.
struct DirectionMeasurementText: View {
    let value: String?
    let numericValue: Double?
    let placeholder: String

    init(value: String?, numericValue: Double? = nil, placeholder: String = "—") {
        self.value = value
        self.numericValue = numericValue
        self.placeholder = placeholder
    }

    var body: some View {
        Text(String(value ?? placeholder))
            .directionNumericTransition(numericValue)
            .accessibilityLabel(value.map { Text(String($0)) } ?? Text("live_not_available", tableName: "Direction"))
    }
}
