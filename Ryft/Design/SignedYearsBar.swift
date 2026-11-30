// The signed years bar (RFT-142, docs/work/rft-142/ui.md §7.2): what one input is worth in years, drawn from a centre
// line. Younger runs left and older runs right, the direction of the screen's ruler and of its chart (the smaller number
// is the younger one), and the row's words say which: never green and red. The bar follows the confidence marks: solid
// when the input is measured, an outline when it is estimated, and no bar on a dashed track when it is not counted.
import SwiftUI

/// The bar's numbers and its geometry (pure, so the tests pin them).
enum SignedYearsBarSpec {
    /// The view's height: the centre line's.
    static let height: CGFloat = 14
    /// The centre line: 1.5 wide, `textSecondary`.
    static let centreWidth: CGFloat = 1.5
    /// The bar: a 6 pt capsule; an estimated one is its outline, 1.5 pt.
    static let bar: CGFloat = 6
    static let outline: CGFloat = 1.5
    /// The shortest bar drawn for a value that does not round to 0.0, so 0.1 years is still seen.
    static let minBar: CGFloat = 4
    /// The track: 2 pt, `surfaceRaised`; dashed 2 on, 4 off when the input is not counted.
    static let track: CGFloat = 2
    static let dash: [CGFloat] = [2, 4]
    /// The years at the bar's full half width when the caller has no better scale, and the least a shared scale is.
    static let defaultScale = 3.0
    /// Below this a value reads "0.0" and draws no bar.
    static let zeroBelow = 0.05

    /// One scale for a block of rows, so their bars compare: the largest value, rounded up to a whole year, at least 3.
    static func scale(for years: [Double?]) -> Double {
        let largest = years.compactMap { $0 }.filter(\.isFinite).map { abs($0) }.max() ?? 0
        return max(defaultScale, largest.rounded(.up))
    }

    /// True where the value reads "0.0" (or there is none): the centre line alone.
    static func isZero(_ years: Double?) -> Bool {
        guard let years, years.isFinite else { return true }
        return abs(years) < zeroBelow
    }

    /// The share of a half width the bar takes: `|years| / scale`, 0…1. A value past the scale fills the half.
    static func fraction(years: Double?, scale: Double) -> Double {
        guard let years, !isZero(years), scale.isFinite, scale > 0 else { return 0 }
        return min(1, abs(years) / scale)
    }

    /// The bar in a view of `width`: from the centre to the left for a negative value (younger), to the right for a
    /// positive one (older), vertically centred. `nil`: nothing to draw (no value, 0.0, or no room).
    static func barRect(years: Double?, scale: Double, width: CGFloat) -> CGRect? {
        let half = width / 2
        let share = fraction(years: years, scale: scale)
        guard let years, share > 0, half > 0 else { return nil }
        let length = min(half, max(minBar, half * CGFloat(share)))
        let x = years < 0 ? half - length : half
        return CGRect(x: x, y: (height - bar) / 2, width: length, height: bar)
    }

    /// A capsule's corner radius for `rect`: half its shorter side, so the shortest bar (4 wide, 6 high) is still a valid
    /// rounded rectangle.
    static func radius(_ rect: CGRect) -> CGFloat { max(0, min(rect.width, rect.height) / 2) }

    /// The track's runs in a view of `width`: all of it, or what the bar leaves on either side.
    static func trackSegments(width: CGFloat, bar: CGRect?) -> [ClosedRange<CGFloat>] {
        guard width > 0 else { return [] }
        guard let bar else { return [0...width] }
        var segments: [ClosedRange<CGFloat>] = []
        if bar.minX > 0 { segments.append(0...bar.minX) }
        if bar.maxX < width { segments.append(bar.maxX...width) }
        return segments
    }
}

/// `SignedYearsBar(years: -0.6, scale: 3, …)`: a track, a centre line and the bar. `years` is signed as the formula signs
/// it: negative is younger. `quality` picks the bar's form (`.missing` draws the dashed track and no bar, whatever
/// `years` is). 14 pt high, as wide as it is given. One accessibility element: the caller's label names the input and
/// the caller's value is the years in words ("0.6 years younger"), because the direction is never position alone.
/// Nothing moves.
struct SignedYearsBar: View {
    private let years: Double?
    private let scale: Double
    private let quality: ConfidenceLine.Mark
    private let accessibilityLabel: Text
    private let accessibilityValue: Text

    /// - Parameters:
    ///   - scale: the years at the full half width; one value for every row of a block (`SignedYearsBarSpec.scale(for:)`).
    ///   - quality: `.measured` solid, `.estimated` outlined, `.missing` not counted.
    init(years: Double?, scale: Double = SignedYearsBarSpec.defaultScale, quality: ConfidenceLine.Mark = .measured,
         accessibilityLabel: Text, accessibilityValue: Text) {
        self.years = years
        self.scale = scale
        self.quality = quality
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityValue = accessibilityValue
    }

    var body: some View {
        Canvas { context, size in
            let midY = size.height / 2
            let bar = quality == .missing ? nil : SignedYearsBarSpec.barRect(years: years, scale: scale, width: size.width)

            // The track, left and right of the bar (an outlined bar stays hollow).
            var track = Path()
            for segment in SignedYearsBarSpec.trackSegments(width: size.width, bar: bar) {
                track.move(to: CGPoint(x: segment.lowerBound, y: midY))
                track.addLine(to: CGPoint(x: segment.upperBound, y: midY))
            }
            context.stroke(track, with: .color(Theme.surfaceRaised),
                           style: StrokeStyle(lineWidth: SignedYearsBarSpec.track,
                                              dash: quality == .missing ? SignedYearsBarSpec.dash : []))

            if let bar {
                let capsule = Path(roundedRect: bar, cornerRadius: SignedYearsBarSpec.radius(bar))
                switch quality {
                case .measured:
                    context.fill(capsule, with: .color(Theme.textPrimary))
                case .estimated:
                    let inset = bar.insetBy(dx: SignedYearsBarSpec.outline / 2, dy: SignedYearsBarSpec.outline / 2)
                    context.stroke(Path(roundedRect: inset, cornerRadius: SignedYearsBarSpec.radius(inset)),
                                   with: .color(Theme.textPrimary), lineWidth: SignedYearsBarSpec.outline)
                case .missing:
                    break
                }
            }

            // The centre line, over both.
            let centre = CGRect(x: (size.width - SignedYearsBarSpec.centreWidth) / 2, y: 0,
                                width: SignedYearsBarSpec.centreWidth, height: size.height)
            context.fill(Path(roundedRect: centre, cornerRadius: SignedYearsBarSpec.centreWidth / 2),
                         with: .color(Theme.textSecondary))
        }
        .frame(height: SignedYearsBarSpec.height)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
    }
}

// MARK: - previews (dark only; verbatim: the screen owns the strings)

private struct SignedYearsBarPreviewRows: View {
    let sample: MockData.AgeSample

    var body: some View {
        let scale = SignedYearsBarSpec.scale(for: sample.rows.map(\.years))
        VStack(alignment: .leading, spacing: 18) {
            Text(verbatim: "\(sample.person), \(sample.calendarAge)")
                .font(.ryft(.label))
                .foregroundStyle(Theme.textTertiary)
            ForEach(sample.rows, id: \.name) { row in
                VStack(alignment: .leading, spacing: 8) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: row.name).foregroundStyle(Theme.textPrimary)
                            Spacer(minLength: 12)
                            Text(verbatim: row.yearsText).foregroundStyle(Theme.textPrimary).monospacedDigit()
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: row.name).foregroundStyle(Theme.textPrimary)
                            Text(verbatim: row.yearsText).foregroundStyle(Theme.textPrimary).monospacedDigit()
                        }
                    }
                    .font(.ryft(.callout))
                    SignedYearsBar(years: row.years, scale: scale, quality: row.quality,
                                   accessibilityLabel: Text(verbatim: row.name),
                                   accessibilityValue: Text(verbatim: row.yearsText))
                    ConfidenceLine([.init(row.quality, row.detail)])
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("SignedYearsBar · forms", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 16) {
            // Younger and older, measured; the same two estimated; 0.0; past the scale; the smallest drawn; not counted.
            ForEach([-2.3, 0.6], id: \.self) { years in
                SignedYearsBar(years: years, accessibilityLabel: Text(verbatim: "Measured"),
                               accessibilityValue: Text(verbatim: "\(abs(years)) years"))
            }
            ForEach([-1.2, 1.1], id: \.self) { years in
                SignedYearsBar(years: years, quality: .estimated, accessibilityLabel: Text(verbatim: "Estimated"),
                               accessibilityValue: Text(verbatim: "\(abs(years)) years"))
            }
            SignedYearsBar(years: 0, accessibilityLabel: Text(verbatim: "Zero"), accessibilityValue: Text(verbatim: "0.0 years"))
            SignedYearsBar(years: 7.5, accessibilityLabel: Text(verbatim: "Past the scale"),
                           accessibilityValue: Text(verbatim: "7.5 years older"))
            SignedYearsBar(years: -0.1, accessibilityLabel: Text(verbatim: "Smallest"),
                           accessibilityValue: Text(verbatim: "0.1 years younger"))
            SignedYearsBar(years: nil, quality: .missing, accessibilityLabel: Text(verbatim: "Resting heart rate"),
                           accessibilityValue: Text(verbatim: "Not counted"))
        }
    }
}

#Preview("SignedYearsBar · Mara (high)", traits: .sizeThatFitsLayout) {
    DarkPreview { SignedYearsBarPreviewRows(sample: MockData.ageMara) }
}

#Preview("SignedYearsBar · Jonas (medium, estimated rows)", traits: .sizeThatFitsLayout) {
    DarkPreview { SignedYearsBarPreviewRows(sample: MockData.ageJonas) }
}

#Preview("SignedYearsBar · Jonas without a watch (low, rows not counted)", traits: .sizeThatFitsLayout) {
    DarkPreview { SignedYearsBarPreviewRows(sample: MockData.ageJonasNoWatch) }
}

#Preview("SignedYearsBar · on a card", traits: .sizeThatFitsLayout) {
    DarkPreview {
        SignedYearsBarPreviewRows(sample: MockData.ageJonas)
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Metrics.neutralTileRadius))
    }
}

#Preview("SignedYearsBar · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { SignedYearsBarPreviewRows(sample: MockData.ageJonas) }
        .environment(\.dynamicTypeSize, .accessibility3)
}
