#if DEBUG
import SwiftUI

struct DirectionScoreRing: View {
    @ScaledMetric(relativeTo: .largeTitle) private var diameter = DirectionInstrumentMetrics.scoreDiameter
    private let label: LocalizedStringKey
    private let score: Int
    private let fraction: Double
    private let tint: Color

    init(_ label: LocalizedStringKey, score: Int, fraction: Double, tint: Color) {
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
                if fraction > 0 {
                    circle.trim(from: 0, to: fraction)
                        .stroke(tint, style: StrokeStyle(lineWidth: width, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
            }
            .frame(width: diameter, height: diameter)
            Text(String(score.formatted())).directionText(.scoreM)
                .foregroundStyle(DirectionColor.carbon).offset(y: DirectionInstrumentMetrics.numeralOffset)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(score.formatted())))
    }
}

#Preview {
    DirectionComponentSpecimen.scoreRing.preview
}
#endif
