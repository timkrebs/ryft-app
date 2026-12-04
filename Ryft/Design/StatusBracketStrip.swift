// The bracket under a trend chart that spans the days the user marked with a status (design-spec §4.4; RFT-171): a 1 pt
// line in `textSecondary` with 5 pt end ticks pointing up toward the data, the status word under it where it fits. A tick
// is left off a side where the period goes on past the window. Not colour alone: the bracket, its label, the legend and
// VoiceOver carry the marks. The strip is decoration for VoiceOver (the chart's sentence says it).
import SwiftUI

/// One status span as a chart marks it.
struct StatusSpanMark: Equatable, Sendable, Identifiable {
    let id: String
    /// The span's first and last day as indices into the window, oldest 0 (`TrendLine`).
    let start: Int
    let end: Int
    /// The same days as dates (`TrendChart`'s x axis).
    let first: Date
    let last: Date
    /// The period started before the window / runs past it: no tick on that side.
    let continuesBefore: Bool
    let continuesAfter: Bool
    /// The bracket's label: the status word ("Travelling").
    let label: String
    /// The legend's line when the label doesn't fit: "Travelling · 10–14 Nov".
    let legendLabel: String
}

enum StatusBracketSpec {
    /// The line, and the ticks' height on the full strip and on the card's small line.
    static let lineWidth: CGFloat = 1, tick: CGFloat = 5, compactTick: CGFloat = 3
    /// A bracket is at least this wide (a one-day span at 90 days) and keeps 1 pt from its neighbour on each side.
    static let minWidth: CGFloat = 6, inset: CGFloat = 1
    /// From the x axis labels to the strip, and from the line to its label.
    static let topGap: CGFloat = 4, labelGap: CGFloat = 4
    /// A label is shown only if it ends this far before the next bracket.
    static let labelClearance: CGFloat = 6
    /// The card's small line: an 8 pt strip under it.
    static let compactHeight: CGFloat = 8
}

/// Where each bracket sits on the x axis, in the strip's coordinates (`TrendChart` reads them from its `ChartProxy`).
struct StatusBracketPositions: Equatable {
    var spans: [String: ClosedRange<CGFloat>] = [:]
    /// The plot's trailing edge.
    var plotMaxX: CGFloat = 0
}

struct StatusBracketPositionsKey: PreferenceKey {
    static let defaultValue = StatusBracketPositions()
    static func reduce(value: inout StatusBracketPositions, nextValue: () -> StatusBracketPositions) {
        let next = nextValue()
        if next != StatusBracketPositions() { value = next }
    }
}

/// The ids of brackets whose label didn't fit (the legend names them).
struct StatusBracketUnlabelledKey: PreferenceKey {
    static let defaultValue: Set<String> = []
    static func reduce(value: inout Set<String>, nextValue: () -> Set<String>) { value.formUnion(nextValue()) }
}

/// The full strip under `TrendChart`'s axis: the brackets at `positions`, labelled where the word fits before the next
/// bracket (minus 6) or the plot's edge. `labels: false` (from AX1, design-spec §4.4 AX) draws the brackets alone and
/// leaves every name to the legend.
struct StatusBracketStrip: View {
    let marks: [StatusSpanMark]
    let positions: StatusBracketPositions
    var labels = true

    @ScaledMetric(relativeTo: .caption2) private var height: CGFloat = 22

    var body: some View {
        let placed = Self.placed(marks, positions: positions)
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                for item in placed {
                    context.stroke(Self.bracket(item.range, tick: StatusBracketSpec.tick, y: StatusBracketSpec.tick,
                                                ticksBefore: !item.mark.continuesBefore, ticksAfter: !item.mark.continuesAfter),
                                   with: .color(Theme.textSecondary), lineWidth: StatusBracketSpec.lineWidth)
                }
            }
            if labels {
                ForEach(Array(placed.enumerated()), id: \.element.mark.id) { index, item in
                    let limit = index + 1 < placed.count ? placed[index + 1].range.lowerBound : positions.plotMaxX
                    label(item.mark, width: max(limit - StatusBracketSpec.labelClearance - item.range.lowerBound, 0))
                        .offset(x: item.range.lowerBound, y: StatusBracketSpec.tick + StatusBracketSpec.labelGap)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    /// The word on one line when it fits in `width`; otherwise nothing, and the bracket's id goes to the legend.
    private func label(_ mark: StatusSpanMark, width: CGFloat) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(verbatim: mark.label)
                .font(.ryft(.axis))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .fixedSize()
            Color.clear
                .frame(width: 0, height: 0)
                .preference(key: StatusBracketUnlabelledKey.self, value: [mark.id])
        }
        .frame(width: width, alignment: .leading)
    }

    /// Each mark with its x range: at least `minWidth`, centred on a narrower span, 1 pt in from each side; marks without a
    /// position are left out.
    static func placed(_ marks: [StatusSpanMark], positions: StatusBracketPositions) -> [(mark: StatusSpanMark, range: ClosedRange<CGFloat>)] {
        marks.compactMap { mark in
            guard let range = positions.spans[mark.id] else { return nil }
            return (mark, widened(range))
        }
        .sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    static func widened(_ range: ClosedRange<CGFloat>) -> ClosedRange<CGFloat> {
        let inset = StatusBracketSpec.inset
        var low = range.lowerBound + inset, high = range.upperBound - inset
        if high - low < StatusBracketSpec.minWidth {
            let mid = (range.lowerBound + range.upperBound) / 2
            low = mid - StatusBracketSpec.minWidth / 2
            high = mid + StatusBracketSpec.minWidth / 2
        }
        return low...high
    }

    /// The line at `y` from one end to the other, with a tick of `tick` up from each end that ends the period.
    static func bracket(_ range: ClosedRange<CGFloat>, tick: CGFloat, y: CGFloat, ticksBefore: Bool, ticksAfter: Bool) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: range.lowerBound, y: ticksBefore ? y - tick : y))
        if ticksBefore { path.addLine(to: CGPoint(x: range.lowerBound, y: y)) }
        path.addLine(to: CGPoint(x: range.upperBound, y: y))
        if ticksAfter { path.addLine(to: CGPoint(x: range.upperBound, y: y - tick)) }
        return path
    }
}

/// The legend under an open trend with status days (design-spec §4.5): the rule sentence, then one line naming the brackets
/// whose label didn't fit.
struct StatusBracketLegend: View {
    let sentence: String
    let unlabelled: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: sentence)
            if !unlabelled.isEmpty {
                Text(verbatim: unlabelled.joined(separator: "\u{00A0} · \u{00A0}"))
            }
        }
        .font(.ryft(.caption))
        .foregroundStyle(Theme.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - previews (dark only; verbatim: the screens own the strings)

private struct StatusBracketPreview: View {
    private static func mark(_ id: String, _ label: String, before: Bool = false, after: Bool = false) -> StatusSpanMark {
        StatusSpanMark(id: id, start: 0, end: 0, first: .now, last: .now, continuesBefore: before, continuesAfter: after,
                       label: label, legendLabel: "\(label) · 10–14 Nov")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StatusBracketStrip(marks: [Self.mark("a", "Travelling"), Self.mark("b", "Sick", after: true)],
                               positions: StatusBracketPositions(spans: ["a": 20...120, "b": 122...200], plotMaxX: 320))
            // A one-day span at 90 days, and a word too long for the space before the next bracket.
            StatusBracketStrip(marks: [Self.mark("c", "On a break", before: true), Self.mark("d", "Injured")],
                               positions: StatusBracketPositions(spans: ["c": 0...30, "d": 150...150], plotMaxX: 320))
            StatusBracketLegend(sentence: "Outlined days have a status and are left out of Avg, Min and Max.",
                                unlabelled: ["On a break · since 2 Dec"])
        }
    }
}

#Preview("StatusBracketStrip", traits: .sizeThatFitsLayout) {
    DarkPreview { StatusBracketPreview() }
}

#Preview("StatusBracketStrip · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { StatusBracketPreview() }
        .environment(\.dynamicTypeSize, .accessibility3)
}
