import SwiftUI
import UIKit

/// "What shapes your scores?" (RFT-194). From a score's ⓘ it opens at that score's section: the section's heading right
/// under the header, which stays pinned so Back is in reach, and VoiceOver on that heading once the push has finished.
/// From the plain row (`opening` nil) it opens at the top, "Readiness and Recovery" first, and VoiceOver starts as on
/// any pushed page.
struct RecoveryScoreGuide: View {
    let content: ScoreGuideContent
    let opening: ScoreGuideSection?

    @Environment(\.designRyft) private var designRyft
    @AccessibilityFocusState private var focusedHeading: ScoreGuideSection?
    @State private var didScroll = false
    @State private var didFocus = false
    /// The last section's and the footer's heights, each with the gap above it, as laid out. Sizes only: a position would
    /// move with the runout it sets and never settle.
    @State private var lastSectionHeight: CGFloat?
    @State private var footerHeight: CGFloat?

    /// From the last section's top to the end of the groups: what the page has under it without the runout.
    private var lastSectionToEnd: CGFloat? {
        guard let lastSectionHeight, let footerHeight else { return nil }
        return lastSectionHeight + footerHeight
    }

    var body: some View {
        ScrollViewReader { proxy in
            SubpageScaffold(Text("What shapes your scores?"), pinsHeader: true) {
                VStack(alignment: .leading, spacing: 0) {
                    groups(proxy)
                    // Opened at a section: room under the last one, so its heading reaches the pinned header like every
                    // other section's (Strain, the last, is short; without a score shorter still). The viewport less what
                    // follows the last section's top and the page's bottom padding; until that is measured, a viewport.
                    if opening != nil {
                        Color.clear
                            .containerRelativeFrame(.vertical) { viewport, _ in
                                max(0, viewport - (lastSectionToEnd ?? 0) - SubpageSpec.bottomPadding)
                            }
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        // VoiceOver moves to the section's heading once the push has finished: earlier, the screen change that ends the
        // push would put it back on Back.
        .background {
            PageDidAppear {
                guard let opening, !didFocus else { return }
                didFocus = true
                focusedHeading = opening
            }
            .accessibilityHidden(true)
        }
        // The guide (t2/t3's explain) is in the Ryft light system (PR 4a) wherever it is pushed from.
        .environment(\.ryftScope, designRyft)
    }

    /// The comparison card, the sections and the footer. Each group carries the gap above it, so a section anchored at the
    /// top keeps that gap under the pinned header's edge (12 of the 18) and its heading is never under it.
    private func groups(_ proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GroupedCard(Text(verbatim: content.comparisonTitle)) {
                ForEach(content.comparison, id: \.self) { prose(Text(verbatim: $0)) }
            }
            ForEach(content.sections, id: \.id) { section in
                sectionGroup(section)
                    .padding(.top, GroupedListSpec.groupSpacing)
                    .id(section.id)
                    // The opening section scrolls to the top once it has been laid out: no guessed delay, and no
                    // animation (Reduce Motion or not, the page opens there).
                    .onGeometryChange(for: Bool.self) { $0.size.height > 0 } action: { laidOut in
                        guard laidOut, section.id == opening, !didScroll else { return }
                        didScroll = true
                        proxy.scrollTo(section.id, anchor: .top)
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                        if section.id == content.sections.last?.id { lastSectionHeight = height }
                    }
            }
            GroupFooter(Text("Nutrition-to-Recovery scores your logged food, timing and fueling around training. Coaching uses these entries to adjust fueling targets and give context to changes in your overnight readings."))
                .padding(.top, GroupedListSpec.groupSpacing)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footerHeight = $0 }
        }
    }

    /// A section: its heading (a header, where VoiceOver lands from the score's ⓘ), 8 below it the card. As `GroupedCard`'s
    /// own title, drawn here so the heading can take the focus.
    private func sectionGroup(_ section: ScoreGuideContent.Section) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            GroupTitle(Text(verbatim: section.id.title))
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($focusedHeading, equals: section.id)
                .accessibilityIdentifier("guide.heading.\(section.id.rawValue)")
                .padding(.bottom, GroupedListSpec.titleGap)
            GroupedCard {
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
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guide.section.\(section.id.rawValue)")
    }

    @ViewBuilder private func prose(_ text: Text, secondary: Bool = false) -> some View {
        if designRyft {
            ryftProse(text, secondary: secondary)
        } else {
            existingProse(text, secondary: secondary)
        }
    }

    /// The Ryft light system (tokens.md → Retired tokens: `textPrimary` → `ink`, `textSecondary` → `muted`): Body 15, the
    /// lead sentence `ink`, the scale and the inputs `muted` (7.10:1 on paper, 6.42:1 on panel). Same insets and rule.
    private func ryftProse(_ text: Text, secondary: Bool) -> some View {
        text.ryftType(.body)
            .foregroundStyle(secondary ? Theme.Ryft.muted : Theme.Ryft.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.textPadding)
            .groupedRowHairline()
    }

    private func existingProse(_ text: Text, secondary: Bool) -> some View {
        text.font(.ryft(.body))
            .foregroundStyle(secondary ? Theme.textSecondary : Theme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.textPadding)
            .groupedRowHairline()
    }
}

/// Calls `action` when the page's controller has appeared: at the end of a push, not at its start as `onAppear`.
private struct PageDidAppear: UIViewControllerRepresentable {
    let action: () -> Void

    func makeUIViewController(context: Context) -> Probe { Probe(action: action) }
    func updateUIViewController(_ controller: Probe, context: Context) { controller.action = action }

    final class Probe: UIViewController {
        var action: () -> Void

        init(action: @escaping () -> Void) {
            self.action = action
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            action()
        }
    }
}

#Preview("Score guide") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: nil)
    }
    .preferredColorScheme(.dark)
}

#Preview("Score guide · from Sleep's ⓘ") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: .sleep)
    }
    .preferredColorScheme(.dark)
}

#Preview("Score guide · from Readiness's ⓘ · AX3") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: .readiness)
    }
    .preferredColorScheme(.dark)
    .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Score guide · Ryft light") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: nil)
    }
    .ryftDesignPreview()
}

#Preview("Score guide · Ryft light · from Strain's ⓘ") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: .strain)
    }
    .ryftDesignPreview()
}

#Preview("Score guide · Ryft light · from Recovery's ⓘ · AX3") {
    NavigationStack {
        RecoveryScoreGuide(content: ScoreGuideContent(score: MockData.todayScore), opening: .recovery)
    }
    .ryftDesignPreview()
    .environment(\.dynamicTypeSize, .accessibility3)
}
