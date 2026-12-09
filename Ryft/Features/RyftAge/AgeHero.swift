import SwiftUI

struct AgeHero: View {
    let presentation: RyftAgePresentation
    let reading: RyftAgePresentation.Reading

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var calendarSize: CGFloat = 34

    private var copy: RyftAgeCopy { RyftAgeCopy(locale: locale) }

    var body: some View {
        let age = copy.decimal(reading.age)
        let calendar = copy.integer(reading.calendarAge)
        let qualifiers = copy.qualifiers(preliminary: presentation.isPreliminary, confidence: reading.confidence)

        VStack(alignment: .leading, spacing: 0) {
            numerals(age: age, calendar: calendar)
            if !qualifiers.isEmpty {
                chips(qualifiers).padding(.top, 12)
            }
            Text(verbatim: copy.gap(reading.delta))
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
                .padding(.top, 12)
            if presentation.answer.floorApplied {
                Text(verbatim: copy.floor())
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 6)
            }
            AgeRangeBar(age: reading.age, low: reading.interval.low, high: reading.interval.high,
                        reference: Double(reading.calendarAge), referenceLabel: calendar)
                .padding(.top, 14)
            PartsLine(captionParts)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 8)
            if presentation.isPreliminary, let window = reading.window {
                preliminaryProgress(weeks: window.validWeeks).padding(.top, 16)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: copy.spokenReading(reading)))
        .accessibilityValue(Text(verbatim: spokenValue))
        .accessibilityIdentifier("age.hero")
    }

    private func numerals(age: String, calendar: String) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 28))
        return layout {
            VStack(alignment: .leading, spacing: 6) {
                DotNumeral(age, style: .dots, glyphGap: DotNumeral.glyphGapDetail, accessibilityLabel: Text("RYFT Age"))
                    .id(age)
                    .transition(.opacity)
                Text("RYFT Age")
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: calendar)
                    .font(.ryftNumber(size: calendarSize, weight: .light))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("Calendar age")
            }
        }
        .font(.ryft(.label))
        .foregroundStyle(Theme.textSecondary)
    }

    @ViewBuilder private func chips(_ parts: [String]) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) { chipViews(parts) }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { chipViews(parts) }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 8) { chipViews(parts) }
            }
        }
    }

    private func chipViews(_ parts: [String]) -> some View {
        ForEach(parts, id: \.self) { part in
            Text(verbatim: part)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textPrimary)
                .padding(.vertical, 4)
                .padding(.horizontal, 10)
                .background(Theme.surfaceRaised, in: Capsule())
        }
    }

    private var captionParts: [String] {
        var parts = [copy.range(reading.interval, includesUnit: true)]
        if let window = reading.window {
            let date = copy.date(window.to)
            parts.append(String(localized: "\(window.countedDays) days up to \(date)", locale: locale))
        } else if let week = reading.heldWeek {
            parts.append(copy.heldDates(week))
        }
        if presentation.isStale { parts.append(copy.lastUpdated(presentation.updatedAt)) }
        return parts
    }

    private func preliminaryProgress(weeks: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: copy.preliminary(weeks)).font(.ryft(.label))
            ImportProgressBar(fraction: RyftAgeCopy.progress(weeks, toward: RyftAgePresentation.weeksForFull))
            Text(verbatim: copy.weeksToFull(weeks, explainsRange: true)).font(.ryft(.callout))
        }
        .foregroundStyle(Theme.textSecondary)
    }

    private var spokenValue: String {
        var parts: [String] = []
        if reading.confidence != .high { parts.append(copy.confidence(reading.confidence) + ".") }
        let range = copy.range(reading.interval, includesUnit: true)
        if let window = reading.window {
            if presentation.isPreliminary {
                parts.append(String(localized: "Preliminary, \(window.validWeeks) of \(RyftAgePresentation.weeksForFull) weeks.", locale: locale))
            }
            let date = copy.date(window.to, spoken: true)
            parts.append(String(localized: "\(range), from \(window.countedDays) days up to \(date).", locale: locale))
        } else if let week = reading.heldWeek {
            if presentation.isPreliminary { parts.append(String(localized: "Preliminary", locale: locale) + ".") }
            parts.append(range + ".")
            parts.append(copy.heldDates(week, spoken: true) + ".")
        }
        if presentation.isStale { parts.append(copy.lastUpdated(presentation.updatedAt)) }
        if presentation.answer.floorApplied { parts.append(copy.floor()) }
        return parts.joined(separator: " ")
    }
}
