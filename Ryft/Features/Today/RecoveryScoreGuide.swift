import SwiftUI

struct RecoveryScoreGuide: View {
    let content: ScoreGuideContent
    let opening: ScoreGuideSection?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var didScroll = false

    var body: some View {
        ScrollViewReader { proxy in
            SubpageScaffold(Text("What shapes your scores?")) {
                VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                    GroupedCard(Text(verbatim: content.comparisonTitle)) {
                        ForEach(content.comparison, id: \.self) { prose(Text(verbatim: $0)) }
                    }
                    ForEach(content.sections, id: \.id) { section in
                        GroupedCard(Text(verbatim: section.id.title)) {
                            // What it measures leads; the scale, what moves it and the notes are read after it.
                            prose(Text(verbatim: section.measures))
                            prose(Text(verbatim: section.scale), secondary: true)
                            prose(Text(verbatim: section.inputs), secondary: true)
                            ForEach(section.notes, id: \.self) { prose(Text(verbatim: $0), secondary: true) }
                            ForEach(section.values, id: \.title) { value in
                                GroupedRow.value(Text(verbatim: value.title), value: Text(verbatim: value.text),
                                                 detail: value.detail.map { Text(verbatim: $0) })
                            }
                        }
                        .accessibilityIdentifier("guide.section.\(section.id.rawValue)")
                        .id(section.id)
                    }
                    GroupFooter(Text("Nutrition-to-Recovery scores your logged food, timing and fueling around training. Coaching uses these entries to adjust fueling targets and give context to changes in your overnight readings."))
                }
            }
            .task {
                // Readiness stays at the top: "Readiness and Recovery" is read first, its section right under it.
                guard let opening, opening != .readiness, !didScroll else { return }
                // Give the scaffold's scroll view a layout pass before targeting a card (a yield alone can still
                // land before the pushed page's first layout).
                try? await Task.sleep(for: .milliseconds(80))
                guard !Task.isCancelled, !didScroll else { return }
                didScroll = true
                withAnimation(Theme.Motion.respecting(reduceMotion, Theme.Motion.quick)) {
                    proxy.scrollTo(opening, anchor: .top)
                }
            }
        }
    }

    private func prose(_ text: Text, secondary: Bool = false) -> some View {
        text.font(.ryft(.body))
            .foregroundStyle(secondary ? Theme.textSecondary : Theme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.textPadding)
            .groupedRowHairline()
    }
}

#Preview("Score guide") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: nil)
    }
    .preferredColorScheme(.dark)
}
