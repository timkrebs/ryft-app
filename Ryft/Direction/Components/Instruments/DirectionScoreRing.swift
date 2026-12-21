import SwiftUI

struct DirectionScoreRing: View {
    @ScaledMetric(relativeTo: .largeTitle) private var diameter = DirectionInstrumentMetrics.scoreDiameter
    private let label: LocalizedStringKey
    private let state: String?
    private let score: Int
    private let fraction: Double
    private let tint: Color
    private var compact: (value: String?, spoken: String, decimal: Bool)?

    init(_ label: LocalizedStringKey, score: Int, fraction: Double, tint: Color, state: String? = nil) {
        self.state = state
        let size = state == nil ? DirectionInstrumentMetrics.scoreDiameter : DirectionDetailMetrics.nutritionDiameter
        _diameter = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
        self.label = label
        self.score = score
        self.fraction = Self.clampedFraction(fraction)
        self.tint = tint
    }

    static func clampedFraction(_ fraction: Double) -> Double { min(1, max(0, fraction)) }

    /// Static Intro artwork. A nil numeral is the decorative 32 pt explanation arc.
    init(compact label: LocalizedStringKey, value: String? = nil, spoken: String = "", decimal: Bool = false,
         fraction: Double, tint: Color) {
        self.init(label, score: 0, fraction: fraction, tint: tint)
        compact = (value, spoken, decimal)
    }

    var body: some View {
        if let compact {
            let width: CGFloat = compact.value == nil ? 5 : 9
            let size: CGFloat = compact.value == nil ? 32 : 88
            let circle = Circle().inset(by: width / 2)
            ZStack {
                circle.stroke(DirectionColor.hairline, lineWidth: width)
                circle.trim(from: 0, to: fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: width, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if let value = compact.value {
                    Text(String(value)).directionText(compact.decimal ? .titleSheet : .scoreS)
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.2)
                        .padding(.horizontal, 12)
                }
            }
            .frame(width: size, height: size)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(label, tableName: "Direction"))
            .accessibilityValue(Text(String(compact.spoken)))
            .accessibilityHidden(compact.value == nil)
        } else {
            standard
        }
    }

    private var standard: some View {
        let width = DirectionInstrumentMetrics.arcWidth
        let circle = Circle().inset(by: width / 2)
        return ZStack {
            ZStack {
                circle.stroke(DirectionColor.hairline, lineWidth: width)
                circle.trim(from: 0, to: fraction)
                    .stroke(tint, style: StrokeStyle(lineWidth: width, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .directionValueAnimation(fraction)
            }
            .frame(width: diameter, height: diameter)
            VStack(spacing: 0) {
                Text(String(score.formatted())).directionText(.scoreM).directionNumericTransition(Double(score))
                if let state { DirectionDetailState(state, tint: DirectionColor.recovery, style: .caption) }
            }
            .foregroundStyle(DirectionColor.carbon)
            .offset(y: state == nil ? DirectionInstrumentMetrics.numeralOffset : DirectionDetailMetrics.nutritionNumberOffset)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String([score.formatted(), state].compactMap { $0 }.joined(separator: " "))))
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.scoreRing.preview
}
#endif
