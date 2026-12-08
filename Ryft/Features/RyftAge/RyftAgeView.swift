import SwiftUI

struct RyftAgeView: View {
    let presentation: RyftAgePresentation
    var openProfile: () -> Void = {}

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsMethod = false

    private var copy: RyftAgeCopy { RyftAgeCopy(locale: locale) }

    var body: some View {
        SubpageScaffold(Text("RYFT Age"), navigation: .back()) {
            CircleButton(systemImage: "info", accessibilityLabel: Text(RyftAgeCopy.methodTitle)) { showsMethod = true }
        } content: {
            VStack(alignment: .leading, spacing: Theme.Metrics.sectionSpacing) {
                switch presentation.content {
                case .reading(let reading):
                    readingBlocks(reading)
                    history
                    method
                case .collecting(let progress):
                    AgeLockedView(progress: progress, staleAt: staleAt, openProfile: openProfile).transition(.opacity)
                    method
                    if !presentation.history.isEmpty { history }
                case .birthYear:
                    AgeLockedView(progress: nil, needsBirthYear: true, staleAt: staleAt, openProfile: openProfile).transition(.opacity)
                    method
                }
                InsightsWellnessFooter()
            }
            .contentTransition(.opacity)
            .animation(Theme.Motion.respecting(reduceMotion), value: presentation.answer)
            .animation(Theme.Motion.respecting(reduceMotion), value: presentation.isStale)
        }
        .sheet(isPresented: $showsMethod) {
            AgeMethodSheet(presentation: presentation).presentedRoot()
        }
    }

    private var staleAt: Date? { presentation.isStale ? presentation.updatedAt : nil }

    @ViewBuilder private func readingBlocks(_ reading: RyftAgePresentation.Reading) -> some View {
        AgeHero(presentation: presentation, reading: reading).transition(.opacity)
        confidence(reading.confidence).transition(.opacity)
        if !presentation.isPreliminary, let trend = presentation.answer.trend {
            Card {
                Text(verbatim: copy.trend(trend))
                    .font(.ryft(.body))
                    .foregroundStyle(Theme.textPrimary)
            }
            .transition(.opacity)
        }
        inputs(reading.delta).transition(.opacity)
        let options = RyftAgePresentation.visibleOptions(presentation.answer)
        if !options.isEmpty {
            whatIf(options).transition(.opacity)
        }
    }

    private func confidence(_ confidence: RyftAgeConfidence) -> some View {
        let age = presentation.answer
        let counts = RyftAgeCopy.confidenceCounts(age.components)
        let level: ConfidenceLine.Level = switch confidence {
        case .high: .high
        case .medium: .medium
        case .low: .low
        }
        let reasons = copy.confidenceReasons(age, level: confidence)
        return VStack(alignment: .leading, spacing: GroupedListSpec.footerGap) {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    ConfidenceLine(level, counts: .init(measured: counts.measured, estimated: counts.estimated, missing: counts.missing))
                    if !reasons.isEmpty {
                        Text(verbatim: reasons)
                            .font(.ryft(.callout))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            GroupFooter(Text("Confidence rests on resting heart rate, steps, sleep and heart-zone minutes."))
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func inputs(_ delta: Double) -> some View {
        GroupedCard(Text("What counts"), footer: Text("Each line is what that input is worth, in years. Together they add up to the total.")) {
            ForEach(presentation.answer.components, id: \.input) { component in
                if let row = copy.inputRow(component) {
                    AgeInputRow(row: row, input: component.input)
                }
            }
            AgeTogetherRow(delta: delta)
        }
    }

    private func whatIf(_ options: [RyftAgeOption]) -> some View {
        GroupedCard(Text("If you changed one habit"), footer: Text(
            "A what-if changes one habit and leaves the rest as it is. It leaves out the slower change in resting heart rate that more activity can bring."
        )) {
            ForEach(options, id: \.input) { option in
                AgeOptionRow(option: option)
            }
        }
    }

    private var history: some View {
        let weeks = presentation.history
        return GroupedCard(Text("Last 12 weeks"),
                           footer: Text("Each week ends on a Sunday. A past week can change when late data arrives.")) {
            if let newest = weeks.first {
                let ages = weeks.reversed().map(\.age)
                TrendLine(values: ages.map(Optional.some), color: Theme.textPrimary, bandOpacity: 0.06,
                          accessibilityLabel: Text("RYFT Age over the last 12 weeks"),
                          spokenLatest: Text(verbatim: copy.decimal(newest.age)))
                    .id(ages)
                    .transition(.opacity)
                    .padding(.vertical, 14)
                    .padding(.horizontal, GroupedListSpec.rowInset)
                ForEach(weeks, id: \.weekEnd) { week in
                    AgeHistoryRow(week: week)
                }
            } else {
                Text("Your weekly values appear here. They grow by one each Sunday.")
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(CardSpec.padding)
            }
        }
        .transition(.opacity)
    }

    private var method: some View {
        GroupedCard {
            GroupedRow.push(Text(RyftAgeCopy.methodTitle),
                            value: presentation.answer.modelVersion.map { Text("Model \($0)") },
                            hint: Text("Opens how RYFT Age is calculated"), identifier: "age.method") { showsMethod = true }
        }
    }
}
