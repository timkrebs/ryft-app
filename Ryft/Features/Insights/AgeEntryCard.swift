import SwiftUI

struct AgeEntryCard: View {
    let presentation: RyftAgePresentation
    var openAge: () -> Void = {}
    var openProfile: () -> Void = {}

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var copy: RyftAgeCopy { RyftAgeCopy(locale: locale) }
    private var staleLine: String? { presentation.isStale ? copy.lastUpdated(presentation.updatedAt) : nil }

    var body: some View {
        Group {
            switch presentation.content {
            case .reading(let reading):
                let parts = qualifiers(reading)
                actionCard(label: copy.spokenReading(reading), details: speech(qualifiers(reading, spoken: true))) {
                    readingContent(reading, parts: parts)
                }
            case .collecting(let progress):
                let label = String(localized: "RYFT Age: not yet", locale: locale)
                let details = [progress.map { copy.weeks($0, spoken: true) }, staleLine].compactMap { $0 }
                actionCard(label: label, details: speech(details)) {
                    if let progress {
                        collecting(progress)
                    } else {
                        Text("Not enough data yet").font(.ryft(.callout)).foregroundStyle(Theme.textSecondary)
                        if let staleLine {
                            Text(verbatim: staleLine).font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
                        }
                    }
                }
            case .birthYear:
                birthYear
            }
        }
        .contentTransition(.opacity)
        .animation(Theme.Motion.respecting(reduceMotion), value: presentation.answer)
        .animation(Theme.Motion.respecting(reduceMotion), value: presentation.isStale)
    }

    private func actionCard<Content: View>(label: String, details: String, @ViewBuilder content: () -> Content) -> some View {
        Button(action: openAge) {
            card {
                header(showsChevron: true)
                content()
            }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityValue(Text(verbatim: details))
        .accessibilityHint(Text("Opens RYFT Age"))
        .accessibilityIdentifier("insights.age")
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: InsightsLayout.headToValue, content: content)
            .fixedSize(horizontal: false, vertical: true)
            .padding(InsightsLayout.trendCardPadding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: InsightsLayout.trendCardRadius))
            .contentShape(RoundedRectangle(cornerRadius: InsightsLayout.trendCardRadius))
    }

    private func header(showsChevron: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("RYFT Age").font(.ryft(.label))
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: InsightsLayout.chevron, weight: .regular))
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(Theme.textSecondary)
    }

    private func readingContent(_ reading: RyftAgePresentation.Reading, parts: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            readingValue(reading)
            PartsLine(parts)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 6)
            Text(verbatim: copy.gap(reading.delta))
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
                .padding(.top, 8)
            if presentation.isPreliminary, let window = reading.window {
                Text(verbatim: copy.weeksToFull(window.validWeeks, explainsRange: false))
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 6)
            }
        }
    }

    private func readingValue(_ reading: RyftAgePresentation.Reading) -> some View {
        let age = Text(verbatim: copy.decimal(reading.age)).font(.ryft(.metric)).foregroundStyle(Theme.textPrimary)
        let years = Text("years").font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
        let calendar = Text("Calendar age \(copy.integer(reading.calendarAge))")
            .font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)

        return Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: InsightsLayout.unitGap) {
                    age
                    years
                    calendar
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: InsightsLayout.deltaGap) {
                        HStack(alignment: .firstTextBaseline, spacing: InsightsLayout.unitGap) {
                            age
                            years
                        }
                        calendar
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: InsightsLayout.unitGap) {
                        HStack(alignment: .firstTextBaseline, spacing: InsightsLayout.unitGap) {
                            age
                            years
                        }
                        calendar
                    }
                }
            }
        }
    }

    private func qualifiers(_ reading: RyftAgePresentation.Reading, spoken: Bool = false) -> [String] {
        var parts = [copy.range(reading.interval, includesUnit: false)]
        let qualifiers = copy.qualifiers(preliminary: presentation.isPreliminary, confidence: reading.confidence)
        parts += spoken ? Array(qualifiers.reversed()) : qualifiers
        if let week = reading.heldWeek { parts.append(copy.heldDates(week, spoken: spoken)) }
        if presentation.answer.floorApplied { parts.append(copy.floor(inSentence: false)) }
        if let staleLine { parts.append(staleLine) }
        return parts
    }

    private func speech(_ parts: [String]) -> String {
        parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " ")
    }

    private func collecting(_ progress: RyftAgeProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            let count = String(localized: "\(progress.validWeeks) of \(progress.weeksForPreliminary)", locale: locale)
            let weeks = Text("weeks").font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
            let number = Text(verbatim: count).font(.ryft(.metric)).foregroundStyle(Theme.textPrimary)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: InsightsLayout.unitGap))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: InsightsLayout.unitGap))
            layout {
                number
                weeks
            }
            ImportProgressBar(fraction: RyftAgeCopy.progress(progress.validWeeks, toward: progress.weeksForPreliminary))
            PartsLine([copy.collecting(progress, explainsRange: false)] + [staleLine].compactMap { $0 })
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
        }
    }

    private var birthYear: some View {
        card {
            VStack(alignment: .leading, spacing: InsightsLayout.headToValue) {
                header(showsChevron: false)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Add your birth year to see your RYFT Age.")
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                    Text(RyftAgeCopy.birthYearCaption)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textTertiary)
                    if let staleLine {
                        Text(verbatim: staleLine).font(.ryft(.caption)).foregroundStyle(Theme.textTertiary)
                    }
                }
            }
            .accessibilityElement(children: .combine)
            Button("Add birth year", action: openProfile)
                .ryftLink()
                .accessibilityHint(Text(RyftAgeCopy.profileHint))
                .accessibilityIdentifier("insights.age.link")
                .padding(.top, 4)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("insights.age")
    }
}

#Preview("Insights card · full") { RyftAgePreview.card(MockRyftAge.ok) }
#Preview("Insights card · low confidence") { RyftAgePreview.card(MockRyftAge.checkInOnly) }
#Preview("Insights card · preliminary") { RyftAgePreview.card(MockRyftAge.preliminary) }
#Preview("Insights card · floor") { RyftAgePreview.card(MockRyftAge.floor) }
#Preview("Insights card · stale") { RyftAgePreview.card(MockRyftAge.ok, stale: true) }
#Preview("Insights card · locked, 1 of 2 weeks") { RyftAgePreview.card(MockRyftAge.lockedNotEnoughData) }
#Preview("Insights card · locked, birth year") { RyftAgePreview.card(MockRyftAge.lockedBirthYearMissing) }
#Preview("Insights card · AX3") {
    ScrollView {
        VStack(spacing: Theme.Metrics.sectionSpacing) {
            RyftAgePreview.card(MockRyftAge.checkInOnly)
            RyftAgePreview.card(MockRyftAge.lockedNotEnoughData)
            RyftAgePreview.card(MockRyftAge.lockedBirthYearMissing)
        }
    }
    .background(Theme.background.ignoresSafeArea())
    .environment(\.dynamicTypeSize, .accessibility3)
    .preferredColorScheme(.dark)
}
