// Status days in a trend (design note §3, design-spec §4; RFT-171): which days of a card's window the user marked with a
// status (`Trend.status_periods`), the spans a chart brackets, and the window's Avg, Min and Max without them. Pure, so the
// rules are tested without a view. Status days are drawn (dotted or outlined), never counted: they are left out of Avg, Min, Max, the
// usual range and "vs 7 d" (lead decision, one rule). With no status day holding a value in the window the served figures
// stay verbatim, so most cards read exactly what the platform sent (CB11 asks the platform to serve them).
import Foundation

struct TrendStatusDays: Equatable {
    /// One period clipped to the window: what a chart brackets.
    struct Span: Equatable, Identifiable {
        /// The status to show (an unknown one shows as `on_break`, API.md).
        let status: AthleteStatus
        /// The period as served, unclipped (its own dates name it in the legend and VoiceOver).
        let period: StatusPeriod
        /// Its first and last day inside the window, `YYYY-MM-DD`.
        let first: String
        let last: String
        /// The same as indices into the window (oldest 0).
        let start: Int
        let end: Int

        var id: String { period.from }
        /// The period started before the window: the bracket has no tick on that side.
        var continuesBefore: Bool { period.from < first }
        /// The period runs past the window (or has no end): no tick on that side.
        var continuesAfter: Bool { period.until.map { $0 > last } ?? true }
    }

    /// Avg, Min and Max as the card shows them.
    struct Stats: Equatable {
        let avg: Double?
        let min: Double?
        let max: Double?
        /// Every valued day in the window has a status: no average, "–" in the stats.
        let allMarked: Bool
    }

    /// The window's days, oldest first.
    let window: [String]
    /// The spans, oldest first, never overlapping.
    let spans: [Span]
    /// Every marked day in the window.
    let days: Set<String>

    static let none = TrendStatusDays(periods: [], window: [])

    var isEmpty: Bool { spans.isEmpty }

    /// `periods` as served (unclipped, any order); `window` the card's days, oldest first. A period that is `normal` (never
    /// served) is skipped. If two ever overlap (the contract says they don't), the later `from` owns the shared days.
    init(periods: [StatusPeriod], window: [String]) {
        self.window = window
        guard let low = window.first, let high = window.last else {
            spans = []
            days = []
            return
        }
        let index = Dictionary(window.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        var spans: [Span] = []
        for period in periods.filter({ !$0.status.isNormal }).sorted(by: { $0.from < $1.from }) {
            let first = max(period.from, low)
            var last = min(period.until ?? high, high)
            guard first <= last, let start = index[first] else { continue }
            // The later `from` owns a shared day: an earlier span ends the day before.
            if let previous = spans.last, previous.end >= start {
                spans.removeLast()
                if start - 1 >= previous.start {
                    spans.append(Span(status: previous.status, period: previous.period, first: previous.first,
                                      last: window[start - 1], start: previous.start, end: start - 1))
                }
            }
            guard let end = index[last] else { continue }
            last = window[end]
            spans.append(Span(status: period.status.resolved, period: period, first: first, last: last, start: start, end: end))
        }
        self.spans = spans
        days = Set(spans.flatMap { window[$0.start...$0.end] })
    }

    /// One flag per window day, oldest first: marked or not (aligned with `TrendCardContent.values`).
    var mask: [Bool] { window.map { days.contains($0) } }

    /// Whether any period covers `day` (for a series whose window isn't this one: the 30-day series behind a usual range).
    static func covers(_ periods: [StatusPeriod], _ day: String) -> Bool {
        periods.contains { !$0.status.isNormal && $0.covers(day) }
    }

    // MARK: stats

    /// The served Avg, Min and Max verbatim while no marked day holds a value; else the same three from the unmarked
    /// days' values, the average to one decimal by the platform's rule (`Rounding.rule`, half away from zero).
    static func stats(points: [TrendPoint], avg: Double?, min: Double?, max: Double?, marked: Set<String>) -> Stats {
        let valued = points.filter { $0.value != nil }
        guard valued.contains(where: { marked.contains($0.day) }) else {
            return Stats(avg: avg, min: min, max: max, allMarked: false)
        }
        let counted = valued.filter { !marked.contains($0.day) }.compactMap(\.value)
        guard let low = counted.min(), let high = counted.max() else {
            return Stats(avg: nil, min: nil, max: nil, allMarked: true)
        }
        let mean = counted.reduce(0, +) / Double(counted.count)
        return Stats(avg: mean.servedRounded(toPlaces: 1), min: low, max: high, allMarked: false)
    }

    // MARK: words

    /// "Marked days have a status and are left out of Avg, Min and Max." Marked, not outlined: a line chart draws the days
    /// dotted, a bar chart outlined (review A10).
    static func legend(locale: Locale = .current) -> String {
        String(localized: "trend.status.legend", defaultValue: "Marked days have a status and are left out of Avg, Min and Max.",
               bundle: .strings(for: locale), locale: locale,
               comment: "Insights, an open trend card with status days: the legend under the chart.")
    }

    /// "Status day": a collapsed card's change when its newest value is on a marked day (generic on purpose, D12).
    static func dayNote(locale: Locale = .current) -> String {
        String(localized: "trend.status.dayNote", defaultValue: "Status day", bundle: .strings(for: locale), locale: locale,
               comment: "Insights trend card: shown instead of the change when the newest value is on a day with a status.")
    }

    /// "No average: every day has a status".
    static func allMarkedNote(locale: Locale = .current) -> String {
        String(localized: "trend.status.allMarked", defaultValue: "No average: every day has a status", bundle: .strings(for: locale),
               locale: locale, comment: "Insights trend card note: every valued day in the range has a status, so there is no average.")
    }

    /// "Travelling · 10–14 Nov", "On a break · since 2 Dec": the legend's line for a bracket whose label didn't fit.
    static func legendLabel(_ span: Span, locale: Locale = .current, calendar: Calendar = .current) -> String {
        let name = AthleteStatusWords.name(span.status, locale: locale)
        let bundle = Bundle.strings(for: locale)
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).day().month(.abbreviated)
        guard let from = DayFormat.date(from: span.period.from, calendar: calendar) else { return name }
        guard let until = span.period.until.flatMap({ DayFormat.date(from: $0, calendar: calendar) }) else {
            let since = from.formatted(style)
            return String(localized: "trend.status.span.open", defaultValue: "\(name) · since \(since)", bundle: bundle, locale: locale,
                          comment: "Insights trend legend: a status with no end (the user's own word, e.g. On a break) and its first day, e.g. 2 Dec.")
        }
        let days = until > from
            ? (from..<until).formatted(Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .day().month(.abbreviated))
            : from.formatted(style)
        return String(localized: "trend.status.span", defaultValue: "\(name) · \(days)", bundle: bundle, locale: locale,
                      comment: "Insights trend legend: a status (the user's own word, e.g. Travelling) and its days, e.g. 10–14 Nov.")
    }

    /// "3 days with a status are left out of the average.", then one sentence per span: "Travelling from Tue 10 Nov to Sat
    /// 14 Nov." / "On a break since Wed 2 Dec, no end date." `spans: false` gives the first sentence only (the collapsed card).
    func spoken(locale: Locale = .current, calendar: Calendar = .current, spans includeSpans: Bool = true) -> String? {
        guard !isEmpty else { return nil }
        let bundle = Bundle.strings(for: locale)
        let count = days.count
        var sentences = [String(localized: "trend.status.a11y.days",
                                defaultValue: "\(count) days with a status are left out of the average.",
                                bundle: bundle, locale: locale,
                                comment: "VoiceOver, Insights trend: how many days in the range have a status and are not counted (plural).")]
        guard includeSpans else { return sentences[0] }
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.abbreviated).day().month(.abbreviated)
        for span in spans {
            let name = AthleteStatusWords.name(span.status, locale: locale)
            guard let from = DayFormat.date(from: span.period.from, calendar: calendar)?.formatted(style) else { continue }
            if let until = span.period.until.flatMap({ DayFormat.date(from: $0, calendar: calendar) })?.formatted(style) {
                sentences.append(String(localized: "trend.status.a11y.span", defaultValue: "\(name) from \(from) to \(until).",
                                        bundle: bundle, locale: locale,
                                        comment: "VoiceOver, Insights trend: a status (the user's own word, e.g. Travelling) and its first and last day."))
            } else {
                sentences.append(String(localized: "trend.status.a11y.span.open", defaultValue: "\(name) since \(from), no end date.",
                                        bundle: bundle, locale: locale,
                                        comment: "VoiceOver, Insights trend: a status with no end (the user's own word, e.g. On a break) and its first day."))
            }
        }
        return sentences.joined(separator: " ")
    }

    /// The spans as the charts mark them (`StatusSpanMark`), with their labels in `locale`.
    func marks(locale: Locale = .current, calendar: Calendar = .current) -> [StatusSpanMark] {
        spans.compactMap { span in
            guard let first = DayFormat.date(from: span.first, calendar: calendar),
                  let last = DayFormat.date(from: span.last, calendar: calendar) else { return nil }
            return StatusSpanMark(id: span.id, start: span.start, end: span.end, first: first, last: last,
                                  continuesBefore: span.continuesBefore, continuesAfter: span.continuesAfter,
                                  label: AthleteStatusWords.name(span.status, locale: locale),
                                  legendLabel: Self.legendLabel(span, locale: locale, calendar: calendar))
        }
    }

    /// Day → status word, for a chart's scrub readout on a marked day.
    func names(locale: Locale = .current) -> [String: String] {
        var names: [String: String] = [:]
        for span in spans {
            let name = AthleteStatusWords.name(span.status, locale: locale)
            for day in window[span.start...span.end] { names[day] = name }
        }
        return names
    }
}
