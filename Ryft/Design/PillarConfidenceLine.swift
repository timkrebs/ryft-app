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

    @Environment(\.dynamicTypeSize) private var typeSize
    /// Mark to words: 4 at the default size, growing with the caption so the marks never touch their text at AX sizes.
    @ScaledMetric(relativeTo: .caption) private var markGap: CGFloat = 4

    init(_ content: PillarConfidenceContent) { self.content = content }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    // MARK: Ryft light (ADR 0031)

    /// Sicherheit 97:629: a wrapping group, 14 pt between items across and down; each item (97:630) the square status mark
    /// (`RyftStatusMark`, 97:8964), 6 pt, its words in Utility Caps `muted` (97:632). Measured is the filled mark, estimated
    /// the `ink` outline, missing the `muted` outline; the words say which.
    nonisolated static let ryftItemGap: CGFloat = 14, ryftMarkGap: CGFloat = 6

    private var ryftBody: some View {
        VStack(alignment: .leading, spacing: Self.progressGap) {
            FlowLayout(spacing: Self.ryftItemGap, lineSpacing: Self.ryftItemGap) {
                ForEach(Array(content.items.enumerated()), id: \.offset) { _, item in
                    HStack(spacing: Self.ryftMarkGap) {
                        RyftStatusMark(state: Self.ryftState(item.kind))
                        Text(verbatim: item.text)
                            .ryftType(.utilityCaps)
                            .foregroundStyle(Theme.Ryft.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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

    static func ryftState(_ kind: ConfidenceKind) -> RyftStatusMark.State {
        switch kind {
        case .measured: .measured
        case .estimated: .pending
        case .missing: .missing
        }
    }

    private var existingBody: some View {
        VStack(alignment: .leading, spacing: Self.progressGap) {
            if typeSize.isAccessibilitySize {
                stacked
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

#Preview("PillarConfidenceLine · Ryft light", traits: .sizeThatFitsLayout) {
    PillarConfidencePreviewBoard()
        .padding(20)
        .frame(width: 393)
        .environment(\.locale, MockCoach.locale)
        .ryftDesignPreview()
}

#Preview("PillarConfidenceLine · German", traits: .sizeThatFitsLayout) {
    DarkPreview { PillarConfidencePreviewBoard() }.environment(\.locale, Locale(identifier: "de"))
}

#Preview("PillarConfidenceLine · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { PillarConfidencePreviewBoard() }
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
