import SwiftUI

struct DirectionScoreRing: View {
    @ScaledMetric(relativeTo: .largeTitle) private var diameter = DirectionInstrumentMetrics.scoreDiameter
    private let label: LocalizedStringKey
    private let state: String?
    private let score: Int
    private let fraction: Double
    private let tint: Color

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

    var body: some View {
        let width = DirectionInstrumentMetrics.arcWidth
        let circle = Circle().inset(by: width / 2)
        ZStack {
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
