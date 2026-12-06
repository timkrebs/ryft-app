// The small trend line of an Insights trend card (Nocturne, docs/work/2026-11-16-nocturne/design.md §P5-5.2 and §P5-5.3): the
// series as a 1.4 pt line over its 30-day range, no axes. A missing day breaks the line, a point alone is a 3 pt dot, the y scale
// spans the series and the range with a 2 pt inset. While the series loads (or has no point) it is a flat 1 pt line, no
// spinner. The card around it (name, value, delta, note) is T5.3's; the detailed chart stays `TrendChart`.
import SwiftUI

struct TrendLine: View {
    /// Where the series' last point is against the range: what VoiceOver's sentence ends with.
    enum Ending: Equatable, Sendable {
        case above, within, below
    }

    /// The line: 1.4 pt, round caps and joins. A lone point: a 3 pt dot.
    nonisolated static let lineWidth: CGFloat = 1.4, dotSize: CGFloat = 3
    /// The space kept above the highest and below the lowest value (series or range).
    nonisolated static let inset: CGFloat = 2
    /// The pending line: 1 pt, ink at 22 %, across the middle.
    nonisolated static let pendingWidth: CGFloat = 1, pendingOpacity = 0.22
    /// The range's fill: the line colour at 12 % (`textPrimary` at 6 % for readiness, the caller's `bandOpacity`).
    nonisolated static let bandOpacity = 0.12
    /// The card's chart box at 390: 318 × 48.
    nonisolated static let height: CGFloat = 48

    private let values: [Double?]
    private let band: ClosedRange<Double>?
    private let color: Color
    private let bandOpacity: Double
    private let isPending: Bool
    private let accessibilityLabel: Text
    private let spokenLatest: Text?
    private let statusMask: [Bool]
    private let statusSpans: [StatusSpanMark]

    /// A segment touching a status day: the line's width, dotted (design-spec §4.2).
    nonisolated static let statusDash: [CGFloat] = [0.1, 3]

    /// - Parameters:
    ///   - values: one per day, oldest first; `nil` is a day without a value (the line breaks there).
    ///   - band: the 30-day range drawn behind the line; `nil` draws none (calibrating).
    ///   - color: the line's (`recovery`, `metricSleep`, `metricStrain`, `textPrimary`); the band is the same colour.
    ///   - bandOpacity: 12 %, or 6 % for an ink line.
    ///   - isPending: loading with nothing cached: the flat line, whatever `values` holds.
    ///   - accessibilityLabel: "Readiness over 30 days".
    ///   - spokenLatest: the last value as VoiceOver reads it ("78"), for the sentence's end when there is no band.
    ///   - statusMask: one flag per value, a day the user marked with a status: a segment touching one is dotted, a lone
    ///     point on one is a ring (design-spec §4.2). `[]` marks nothing.
    ///   - statusSpans: the spans an 8 pt strip under the line brackets (no label; the card's VoiceOver says it).
    init(values: [Double?], band: ClosedRange<Double>? = nil, color: Color, bandOpacity: Double = TrendLine.bandOpacity,
         isPending: Bool = false, accessibilityLabel: Text, spokenLatest: Text? = nil, statusMask: [Bool] = [],
         statusSpans: [StatusSpanMark] = []) {
        self.values = values
        self.band = band
        self.color = color
        self.bandOpacity = bandOpacity
        self.isPending = isPending
        self.accessibilityLabel = accessibilityLabel
        self.spokenLatest = spokenLatest
        self.statusMask = statusMask
        self.statusSpans = statusSpans
    }

    /// Flat: loading, or a series without a point.
    private var isFlat: Bool { isPending || !values.contains { $0 != nil } }

    private func isMarked(_ index: Int) -> Bool { statusMask.indices.contains(index) && statusMask[index] }

    var body: some View {
        VStack(spacing: 0) {
            line
            if !statusSpans.isEmpty, !isFlat {
                strip
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(spokenValue)
    }

    private var line: some View {
        Canvas { context, size in
            if isFlat {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: size.height / 2))
                line.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                context.stroke(line, with: .color(Theme.textPrimary.opacity(Self.pendingOpacity)), lineWidth: Self.pendingWidth)
                return
            }
            let geometry = TrendLineGeometry(values: values, band: band, size: size)
            if let rect = geometry.bandRect {
                context.fill(Path(rect), with: .color(color.opacity(bandOpacity)))
            }
            let solid = StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round, lineJoin: .round)
            var dotted = solid
            dotted.dash = Self.statusDash
            for (run, indices) in zip(geometry.runs, geometry.indexRuns) {
                if run.count == 1, let point = run.first, let index = indices.first {
                    let r = Self.dotSize / 2
                    let dot = Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: Self.dotSize, height: Self.dotSize))
                    if isMarked(index) {
                        context.stroke(dot, with: .color(color), lineWidth: 1)
                    } else {
                        context.fill(dot, with: .color(color))
                    }
                    continue
                }
                // Pieces of the run with one style each: solid only between two unmarked days.
                for piece in Self.pieces(indices, marked: { isMarked($0) }) {
                    var path = Path()
                    path.addLines(piece.range.map { run[$0] })
                    context.stroke(path, with: .color(color), style: piece.dotted ? dotted : solid)
                }
            }
        }
        .frame(height: Self.height)
    }

    /// The spans under the line: a 1 pt line with 3 pt end ticks, as far as each span reaches on the line's x.
    private var strip: some View {
        Canvas { context, size in
            let n = values.count
            func x(_ i: Int) -> CGFloat { n > 1 ? size.width * CGFloat(i) / CGFloat(n - 1) : size.width / 2 }
            let y = StatusBracketSpec.compactHeight - 2
            for span in statusSpans {
                let range = StatusBracketStrip.widened(x(span.start)...x(span.end))
                let path = StatusBracketStrip.bracket(range, tick: StatusBracketSpec.compactTick, y: y,
                                                      ticksBefore: !span.continuesBefore, ticksAfter: !span.continuesAfter)
                context.stroke(path, with: .color(Theme.textSecondary), lineWidth: StatusBracketSpec.lineWidth)
            }
        }
        .frame(height: StatusBracketSpec.compactHeight)
    }

    /// A run's consecutive segments grouped by style, as ranges of positions in the run: a segment is dotted when either
    /// of its two days is marked.
    nonisolated static func pieces(_ indices: [Int], marked: (Int) -> Bool) -> [(range: ClosedRange<Int>, dotted: Bool)] {
        guard indices.count > 1 else { return [] }
        var pieces: [(range: ClosedRange<Int>, dotted: Bool)] = []
        for k in 0..<(indices.count - 1) {
            let dotted = marked(indices[k]) || marked(indices[k + 1])
            if let last = pieces.last, last.dotted == dotted, last.range.upperBound == k {
                pieces[pieces.count - 1] = (last.range.lowerBound...(k + 1), dotted)
            } else {
                pieces.append((k...(k + 1), dotted))
            }
        }
        return pieces
    }

    private var spokenValue: Text {
        if isPending { return Text("Loading…") }
        if let ending = Self.ending(values: values, band: band) { return Text(Self.spoken(ending)) }
        if let spokenLatest { return Text("ending at \(spokenLatest)", comment: "VoiceOver: a trend line without a range ends at this value.") }
        return Text("No data")
    }

    /// The last value against the range: above it, within it (its bounds included) or below; `nil` without a range or a value.
    nonisolated static func ending(values: [Double?], band: ClosedRange<Double>?) -> Ending? {
        guard let band, let last = values.compactMap({ $0 }).last else { return nil }
        if last > band.upperBound { return .above }
        if last < band.lowerBound { return .below }
        return .within
    }

    /// "ending above its usual range" (§P5-5.2's VoiceOver: the card reads "Readiness over 30 days, ending above its usual range").
    static func spoken(_ ending: Ending) -> String {
        switch ending {
        case .above: return String(localized: "ending above its usual range", comment: "VoiceOver: the end of a trend line's sentence.")
        case .within: return String(localized: "ending within its usual range", comment: "VoiceOver: the end of a trend line's sentence.")
        case .below: return String(localized: "ending below its usual range", comment: "VoiceOver: the end of a trend line's sentence.")
        }
    }
}

/// Where a trend line draws, as values (tests read it): the y scale over the series and the band with the 2 pt inset, the runs of
/// consecutive days as points, and the band's rectangle.
struct TrendLineGeometry: Equatable, Sendable {
    /// The values' span: the series' values and the band's bounds; `nil` without a value.
    let domain: ClosedRange<Double>?
    /// Runs of consecutive days with a value, as points; a run of one is a dot.
    let runs: [[CGPoint]]
    /// The same runs as indices into `values` (which days a run's points are).
    let indexRuns: [[Int]]
    /// The band across the whole width; `nil` without one.
    let bandRect: CGRect?

    init(values: [Double?], band: ClosedRange<Double>?, size: CGSize) {
        let present = values.compactMap { $0 }
        var all = present
        if let band { all += [band.lowerBound, band.upperBound] }
        let domain = all.min().flatMap { lo in all.max().map { lo...$0 } }
        self.domain = domain
        let n = values.count
        func x(_ i: Int) -> CGFloat {
            n > 1 ? size.width * CGFloat(i) / CGFloat(n - 1) : size.width / 2
        }
        func y(_ v: Double) -> CGFloat { Self.y(v, domain: domain, height: size.height) }
        var runs: [[CGPoint]] = []
        var indexRuns: [[Int]] = []
        var current: [CGPoint] = []
        var currentIndices: [Int] = []
        for (i, value) in values.enumerated() {
            if let value {
                current.append(CGPoint(x: x(i), y: y(value)))
                currentIndices.append(i)
            } else if !current.isEmpty {
                runs.append(current)
                indexRuns.append(currentIndices)
                current = []
                currentIndices = []
            }
        }
        if !current.isEmpty {
            runs.append(current)
            indexRuns.append(currentIndices)
        }
        self.runs = runs
        self.indexRuns = indexRuns
        if let band {
            let top = y(band.upperBound), bottom = y(band.lowerBound)
            bandRect = CGRect(x: 0, y: top, width: size.width, height: max(bottom - top, 0))
        } else {
            bandRect = nil
        }
    }

    /// `v`'s y in a box `height` high: the domain's top at 2, its bottom at `height` − 2; a domain of one value (a flat series
    /// without a band) at mid height.
    static func y(_ v: Double, domain: ClosedRange<Double>?, height: CGFloat) -> CGFloat {
        guard let domain, domain.upperBound > domain.lowerBound else { return height / 2 }
        let inset = TrendLine.inset
        let t = (v - domain.lowerBound) / (domain.upperBound - domain.lowerBound)
        return inset + (height - 2 * inset) * CGFloat(1 - t)
    }
}

// MARK: previews

private struct TrendLinePreview: View {
    /// 30 days around 62 with a gap of three days, the last day `last`.
    private func series(last: Double, gap: Bool = true) -> [Double?] {
        (0..<30).map { i -> Double? in
            if gap, (12...14).contains(i) { return nil }
            if i == 29 { return last }
            return 62 + 6 * sin(Double(i) / 3)
        }
    }

    private func card(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: title).font(.ryft(.label)).foregroundStyle(Theme.textSecondary)
            content()
        }
        .padding(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    var body: some View {
        VStack(spacing: 12) {
            card("Readiness · ending above (ink, 6 % band)") {
                TrendLine(values: series(last: 74), band: 56...68, color: Theme.textPrimary, bandOpacity: 0.06,
                          accessibilityLabel: Text(verbatim: "Readiness over 30 days"))
            }
            card("HRV · within, broken") {
                TrendLine(values: series(last: 63), band: 56...68, color: Theme.recovery,
                          accessibilityLabel: Text(verbatim: "HRV over 30 days"))
            }
            card("Sleep · below") {
                TrendLine(values: series(last: 50, gap: false), band: 56...68, color: Theme.metricSleep,
                          accessibilityLabel: Text(verbatim: "Sleep over 30 days"))
            }
            card("Strain · no band, a lone point") {
                TrendLine(values: [nil, nil, 9, nil, 11, 12, 10, nil, 14], color: Theme.metricStrain,
                          accessibilityLabel: Text(verbatim: "Strain over 9 days"), spokenLatest: Text(verbatim: "14"))
            }
            card("Pending") {
                TrendLine(values: [], color: Theme.recovery, isPending: true, accessibilityLabel: Text(verbatim: "HRV over 30 days"))
            }
            card("HRV · status days 20–24 (dotted, bracket), and the last day alone") {
                let mask = (0..<30).map { (20...24).contains($0) || $0 == 29 }
                TrendLine(values: series(last: 55, gap: false), band: 56...68, color: Theme.recovery,
                          accessibilityLabel: Text(verbatim: "HRV over 30 days"), statusMask: mask,
                          statusSpans: [Self.span("a", 20, 24), Self.span("b", 29, 29, after: true)])
            }
        }
    }

    private static func span(_ id: String, _ start: Int, _ end: Int, after: Bool = false) -> StatusSpanMark {
        StatusSpanMark(id: id, start: start, end: end, first: .now, last: .now, continuesBefore: false, continuesAfter: after,
                       label: "Sick", legendLabel: "Sick · 20–24 Nov")
    }
}

#Preview("TrendLine", traits: .sizeThatFitsLayout) {
    DarkPreview { TrendLinePreview() }
}

#Preview("TrendLine · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { TrendLinePreview() }
        .environment(\.dynamicTypeSize, .accessibility3)
}
