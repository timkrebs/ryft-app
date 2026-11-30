// The confidence line (RFT-142, docs/work/rft-142/ui.md §7.1): how each part of a result was obtained, as a mark and a
// word. A filled dot is measured, a ring is estimated, a dash is missing. The three differ by shape, not colour: all are
// `textPrimary`. RYFT Age's header and its input rows use it; the coach's brief card takes the same line, one item per
// pillar. Never a percentage.
import SwiftUI

/// The line's numbers.
enum ConfidenceLineSpec {
    /// The mark's box at the default text size; it grows with `.caption` up to `maxMark`.
    static let mark: CGFloat = 8
    static let maxMark: CGFloat = 14
    /// The ring's stroke and the dash's height in a mark of `mark`; both scale with it.
    static let stroke: CGFloat = 1.5
    /// A mark to its word, an item to the next on the line, a line to the next when the items wrap.
    static let markToWord: CGFloat = 6
    static let itemGap: CGFloat = 14
    static let lineGap: CGFloat = 4
    /// From AX1 the items stand one per line, this far apart.
    static let stackedGap: CGFloat = 8

    /// The stroke in a mark of `side`.
    static func stroke(side: CGFloat) -> CGFloat { stroke * side / mark }
}

/// One of the three marks, 8 pt, in `textPrimary`. Decoration: the word beside it (or the row it sits in) says it.
struct ConfidenceMark: View {
    private let mark: ConfidenceLine.Mark

    @ScaledMetric(relativeTo: .caption) private var scaledSide: CGFloat = ConfidenceLineSpec.mark

    init(_ mark: ConfidenceLine.Mark) {
        self.mark = mark
    }

    var body: some View {
        let side = min(scaledSide, ConfidenceLineSpec.maxMark)
        let stroke = ConfidenceLineSpec.stroke(side: side)
        ZStack {
            switch mark {
            case .measured: Circle().fill(Theme.textPrimary)
            case .estimated: Circle().strokeBorder(Theme.textPrimary, lineWidth: stroke)
            case .missing: Capsule().fill(Theme.textPrimary).frame(height: stroke)
            }
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// `ConfidenceLine([.init(.measured, "4 measured"), .init(.estimated, "2 estimated")])`: the items side by side, 14 apart,
/// wrapping onto further lines where they don't fit; from AX1 one per line. `caption` in `textSecondary`. One accessibility
/// element: the items' texts joined with commas, or the caller's `spoken` sentence. Not a button.
struct ConfidenceLine: View {
    /// How a value was obtained. `word` is the mark's own word, lower case, for a legend or after a subject
    /// ("Recovery estimated").
    enum Mark: Sendable, Equatable, CaseIterable {
        case measured, estimated, missing

        var word: String {
            switch self {
            case .measured:
                return String(localized: "measured",
                              comment: "Confidence line: a device measured this value. Lower case, after a subject or a count.")
            case .estimated:
                return String(localized: "estimated",
                              comment: "Confidence line: this value is an estimate (e.g. from the morning check-in). Lower case.")
            case .missing:
                return String(localized: "missing",
                              comment: "Confidence line: there is no value for this. Lower case, after a subject or a count.")
            }
        }
    }

    /// A mark and its text, already localized: "Training measured", "4 measured". Without a text, the mark's word.
    struct Item: Equatable, Sendable {
        let mark: Mark
        let text: String

        init(_ mark: Mark, _ text: String? = nil) {
            self.mark = mark
            self.text = text ?? mark.word
        }
    }

    private let items: [Item]
    private let spoken: String

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter spoken: what VoiceOver hears; nil: the items' texts, comma-separated.
    init(_ items: [Item], spoken: String? = nil) {
        self.items = items
        self.spoken = spoken ?? Self.spoken(items)
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: ConfidenceLineSpec.stackedGap) { rows }
            } else {
                FlowLayout(spacing: ConfidenceLineSpec.itemGap, lineSpacing: ConfidenceLineSpec.lineGap) { rows }
            }
        }
        .font(.ryft(.caption))
        .foregroundStyle(Theme.textSecondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    private var rows: some View {
        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
            HStack(alignment: .center, spacing: ConfidenceLineSpec.markToWord) {
                ConfidenceMark(item.mark)
                Text(verbatim: item.text)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// "4 measured, 2 estimated": the texts in order, empty ones left out.
    static func spoken(_ items: [Item]) -> String {
        items.map(\.text).filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

// MARK: - previews (dark only; verbatim: the screens own the sentences, the three words are the catalog's)

private struct ConfidenceLinePreviewBoard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // The legend: the three marks with their own words.
            ConfidenceLine(ConfidenceLine.Mark.allCases.map { ConfidenceLine.Item($0) })
            // RYFT Age: Mara (high), Jonas (medium), Jonas without a watch (low).
            ConfidenceLine(MockData.ageMara.confidenceItems)
            ConfidenceLine(MockData.ageJonas.confidenceItems)
            ConfidenceLine(MockData.ageJonasNoWatch.confidenceItems)
            // The coach's brief card: one item per pillar.
            ConfidenceLine([.init(.measured, "Training measured"), .init(.estimated, "Recovery estimated"),
                            .init(.missing, "Fuel missing")])
            // One item, and none (draws nothing).
            ConfidenceLine([.init(.estimated, "estimated from your morning check-in")])
            ConfidenceLine([])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("ConfidenceLine", traits: .sizeThatFitsLayout) {
    DarkPreview { ConfidenceLinePreviewBoard() }
}

#Preview("ConfidenceLine · on a card", traits: .sizeThatFitsLayout) {
    DarkPreview {
        ConfidenceLinePreviewBoard()
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Metrics.neutralTileRadius))
    }
}

#Preview("ConfidenceLine · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { ConfidenceLinePreviewBoard() }
        .environment(\.dynamicTypeSize, .accessibility3)
}
