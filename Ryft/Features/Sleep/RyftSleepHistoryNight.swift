import SwiftUI

/// One night in the Ryft light sleep history (owner, 2026-12-11: the classic history's stages per night, bed and wake times
/// and quality come back). Built from the served range only: the night's stages and quality, and its `bedtimes` entry (else
/// the night's own start and end). Pure: tests build it without a view.
struct RyftSleepHistoryNight: Equatable, Identifiable {
    /// One block of the night's stage bar: its share of the staged sleep (0…1).
    struct Segment: Equatable {
        let stage: SleepStageKind
        let fraction: Double
    }

    /// The bar, left to right: the asleep stages in the totals' order. Awake is a share of time in bed, not of sleep, so it
    /// is named in the totals line only.
    static let barOrder: [SleepStageKind] = [.deep, .rem, .light]
    /// Between the facts of a line: a line never starts with the dot (as the coach rows).
    static let separator = "\u{00A0}· "

    let day: String
    /// "Wed, 18 Nov" and "Wednesday, November 18".
    let title: String
    let spokenTitle: String
    /// "7 h 48 min", or "No data".
    let total: String
    /// "Bed 10:48 PM · up 6:41 AM", or `nil` without a served bed and wake time.
    let times: String?
    /// "Quality 88%", or `nil` without a served quality.
    let quality: String?
    let isEstimated: Bool
    /// Empty when the watch recorded no stages.
    let segments: [Segment]
    /// "Deep 1 h 35 min", "REM 1 h 35 min", "Light 4 h 22 min", "Awake 23 min"; empty without stages.
    let stageParts: [String]
    /// The parts on one line, "·" between them; `nil` without stages.
    var stageTotals: String? { stageParts.isEmpty ? nil : stageParts.joined(separator: Self.separator) }
    /// VoiceOver: the time asleep, the bed and wake times, the quality, the estimate, then each stage.
    let spoken: String
    var id: String { day }

    init(night: SleepNight, bedtime: SleepBedtime?, locale: Locale = .autoupdatingCurrent,
         timeZone: TimeZone = .autoupdatingCurrent) {
        let bundle = Bundle.strings(for: locale)
        day = night.day
        title = night.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(locale))
        spokenTitle = night.date.formatted(Date.FormatStyle(locale: locale).weekday(.wide).month(.wide).day())
        let noData = String(localized: "No data", bundle: bundle, locale: locale)
        total = night.totalMin.map(Fmt.sleepDuration) ?? noData
        isEstimated = night.sleepEstimated == true

        let bed = bedtime?.bed ?? night.start
        let wake = bedtime?.wake ?? night.end
        var spokenParts = [night.totalMin.map {
            String(localized: "\(Fmt.spokenDuration(minutes: $0, locale: locale)) asleep", bundle: bundle, locale: locale)
        } ?? noData]
        if let bed, let wake {
            let from = Fmt.time(bed, locale: locale, timeZone: timeZone), to = Fmt.time(wake, locale: locale, timeZone: timeZone)
            times = String(localized: "Bed \(from) · up \(to)", bundle: bundle, locale: locale,
                           comment: "Sleep history (Ryft light): one night's bed and wake time, e.g. \"Bed 10:48 PM · up 6:41 AM\".")
            spokenParts.append(String(localized: "In bed at \(from), up at \(to)", bundle: bundle, locale: locale,
                                      comment: "VoiceOver, sleep history: one night's bed and wake time."))
        } else {
            times = nil
            spokenParts.append(Self.noTimes(locale))
        }
        if let value = night.quality {
            let percent = (Double(value) / 100).formatted(.percent.locale(locale))
            let text = String(localized: "Quality \(percent)", bundle: bundle, locale: locale,
                              comment: "Sleep history (Ryft light): one night's sleep quality, e.g. \"Quality 88%\".")
            quality = text
            spokenParts.append(text)
        } else {
            quality = nil
            spokenParts.append(Self.noQuality(locale))
        }
        if isEstimated { spokenParts.append(String(localized: "Estimated from time in bed", bundle: bundle, locale: locale)) }

        let staged = Self.barOrder.compactMap { stage in night.stages.first { $0.stage == stage && $0.min > 0 } }
        guard night.hasStages, !staged.isEmpty else {
            segments = []
            stageParts = []
            spokenParts.append(Self.noStages(locale))
            spoken = spokenParts.joined(separator: ". ")
            return
        }
        segments = Self.segments(staged)
        let named = SleepHypnogramContent.totalsOrder.compactMap { stage in night.stages.first { $0.stage == stage && $0.min > 0 } }
        // A stage keeps its name and duration together (no-break spaces); the line breaks only after a "·".
        stageParts = named.map { "\($0.stage.title) \(Fmt.sleepDuration($0.min))".replacingOccurrences(of: " ", with: "\u{00A0}") }
        spokenParts.append(named.map { "\($0.stage.title), \(RyftSleepStages.spokenValue($0, locale: locale))" }.joined(separator: "; "))
        spoken = spokenParts.joined(separator: ". ")
    }

    /// Lengths from the served percentages, scaled so the asleep stages fill the bar; minutes when a share is missing one.
    static func segments(_ shares: [StageShare]) -> [Segment] {
        let percents = shares.compactMap(\.pct)
        let percentTotal = percents.reduce(0, +)
        if percents.count == shares.count, percentTotal > 0 {
            return shares.map { Segment(stage: $0.stage, fraction: ($0.pct ?? 0) / percentTotal) }
        }
        let minutes = Double(max(1, shares.map(\.min).reduce(0, +)))
        return shares.map { Segment(stage: $0.stage, fraction: Double($0.min) / minutes) }
    }

    /// Newest first, as the classic history listed them.
    static func nights(_ range: SleepRange, locale: Locale = .autoupdatingCurrent,
                       timeZone: TimeZone = .autoupdatingCurrent) -> [Self] {
        let bedtimes = Dictionary(range.bedtimes.map { ($0.day, $0) }, uniquingKeysWith: { _, last in last })
        return range.days.reversed().map { Self(night: $0, bedtime: bedtimes[$0.day], locale: locale, timeZone: timeZone) }
    }

    /// The range's mean quality: "82%", or "No data".
    static func averageQuality(_ range: SleepRange, locale: Locale = .autoupdatingCurrent) -> String {
        range.avgQuality.map { (Double($0) / 100).formatted(.percent.locale(locale)) }
            ?? String(localized: "No data", bundle: .strings(for: locale), locale: locale)
    }

    static func noTimes(_ locale: Locale) -> String {
        String(localized: "No bed or wake time", bundle: .strings(for: locale), locale: locale,
               comment: "Sleep history (Ryft light): the night has no served bed and wake time.")
    }

    static func noQuality(_ locale: Locale) -> String {
        String(localized: "No quality score", bundle: .strings(for: locale), locale: locale,
               comment: "Sleep history (Ryft light): the night has no served sleep quality.")
    }

    static func noStages(_ locale: Locale) -> String {
        String(localized: "No stages recorded", bundle: .strings(for: locale), locale: locale,
               comment: "Sleep history (Ryft light): the watch recorded no sleep stages for this night, only the total.")
    }
}

/// A night's row in the history's "Nights" card: the date and the time asleep, the bed and wake times and the quality, then
/// the stages as one bar (the night page's marks: Sleep primary with an ink edge) with their durations under it. One
/// VoiceOver element.
struct RyftSleepHistoryNightRow: View {
    let night: RyftSleepHistoryNight
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(2)) {
            head
            Text(verbatim: [night.times ?? RyftSleepHistoryNight.noTimes(locale),
                            night.quality ?? RyftSleepHistoryNight.noQuality(locale)].joined(separator: RyftSleepHistoryNight.separator))
                .ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                .fixedSize(horizontal: false, vertical: true)
            if night.isEstimated {
                Text("Estimated from time in bed").ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
            }
            if let totals = night.stageTotals {
                bar
                // From AX1 one stage per line: a stage is kept whole, and at that size it may fill the line.
                Text(verbatim: typeSize.isAccessibilitySize ? night.stageParts.joined(separator: "\n") : totals)
                    .ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(verbatim: RyftSleepHistoryNight.noStages(locale)).ryftType(.utility).foregroundStyle(Theme.Ryft.muted)
            }
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .padding(.vertical, Theme.Ryft.space(3))
        .frame(maxWidth: .infinity, minHeight: Theme.Ryft.buttonMinHeight, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: night.spokenTitle))
        .accessibilityValue(Text(verbatim: night.spoken))
        .accessibilityIdentifier("sleep.history.night.\(night.day)")
        .groupedRowHairline()
    }

    @ViewBuilder private var head: some View {
        let title = Text(verbatim: night.title).ryftType(.body)
        let total = Text(verbatim: night.total).ryftType(.body)
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Theme.Ryft.grid) {
                title
                total
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Ryft.space(2)) {
                title
                Spacer(minLength: 0)
                total
            }
        }
    }

    /// Deep, REM and Light side by side, each as long as its served share; an ink edge between them.
    private var bar: some View {
        Canvas { context, size in
            var x: CGFloat = 0
            for segment in night.segments {
                let width = size.width * segment.fraction
                context.fillSleepMark(CGRect(x: x, y: 0, width: width, height: size.height))
                x += width
            }
        }
        .frame(height: Theme.Ryft.space(3))
        .accessibilityHidden(true)
    }
}

#Preview("History night") {
    let range = MockData.sleepRange(.week)
    VStack(spacing: 0) {
        ForEach(RyftSleepHistoryNight.nights(range).prefix(2)) { RyftSleepHistoryNightRow(night: $0) }
    }
    .ryftDesignPreview()
}
