// How sure the coach's brief is, per pillar (RFT-171, design-spec §5): "● Training measured  ◐ Recovery estimated  ○ Fuel
// missing", with `ConfidenceMark`'s shapes (D1). Never a percentage; the overall level is not shown. While the baselines
// calibrate, the counts still short of their need follow as `TickRow`s inside the same element (D9).
import SwiftUI

struct PillarConfidenceContent: Equatable, Sendable {
    struct Item: Equatable, Sendable {
        let kind: ConfidenceKind
        /// "Training measured".
        let text: String
    }

    /// A baseline count still short of its need ("Load", 9 of 21, "9/21").
    struct Progress: Equatable, Sendable {
        let label: String
        let count: Int
        let needed: Int
        let value: String
    }

    let items: [Item]
    let progress: [Progress]
    /// "Confidence. Training missing, recovery estimated, fuel missing. Baseline building: load day 9 of 21, night 4 of 7."
    let accessibilityLabel: String
}

/// The three items on one line when they fit, else (and from AX1) one per line; the progress rows under them, 8 apart. One
/// VoiceOver element.
struct PillarConfidenceLine: View {
    nonisolated static let itemSpacing: CGFloat = 16, progressGap: CGFloat = 8

    private let content: PillarConfidenceContent
    private let wraps: Bool

    @Environment(\.dynamicTypeSize) private var typeSize
    /// Mark to words: 4 at the default size, growing with the caption so the marks never touch their text at AX sizes.
    @ScaledMetric(relativeTo: .caption) private var markGap: CGFloat = 4

    init(_ content: PillarConfidenceContent, wraps: Bool = false) {
        self.content = content
        self.wraps = wraps
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.progressGap) {
            if typeSize.isAccessibilitySize {
                stacked
            } else if wraps {
                FlowLayout(spacing: 14, lineSpacing: 14) { items }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Self.itemSpacing) { items }
                        .fixedSize(horizontal: true, vertical: false)
                    stacked
                }
            }
            if !content.progress.isEmpty {
                VStack(alignment: .leading, spacing: TickRow.rowSpacing) {
                    ForEach(Array(content.progress.enumerated()), id: \.offset) { _, row in
                        TickRow(label: Text(verbatim: row.label), minutes: Double(row.count), scaleMax: Double(row.needed),
                                value: Text(verbatim: row.value), accessibilityLabel: Text(verbatim: ""))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 6) { items }
    }

    @ViewBuilder private var items: some View {
        ForEach(Array(content.items.enumerated()), id: \.offset) { _, item in
            HStack(spacing: markGap) {
                ConfidenceMark(item.kind)
                Text(verbatim: item.text)
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - previews (dark only)

private struct PillarConfidencePreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([MockCoach.Scenario.mara, .jonas, .calibrating], id: \.self) { s in
                Card { PillarConfidenceLine(MockCoach.presentation(s, locale: locale).confidence) }
            }
        }
    }
}

#Preview("PillarConfidenceLine", traits: .sizeThatFitsLayout) {
    DarkPreview { PillarConfidencePreviewBoard() }.environment(\.locale, MockCoach.locale)
}

#Preview("PillarConfidenceLine · German", traits: .sizeThatFitsLayout) {
    DarkPreview { PillarConfidencePreviewBoard() }.environment(\.locale, Locale(identifier: "de"))
}

#Preview("PillarConfidenceLine · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { PillarConfidencePreviewBoard() }
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
