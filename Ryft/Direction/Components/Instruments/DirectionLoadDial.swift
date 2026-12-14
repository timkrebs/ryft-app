#if DEBUG
import SwiftUI

struct DirectionLoadDial: View {
    @ScaledMetric(relativeTo: .largeTitle) private var diameter = DirectionInstrumentMetrics.loadDiameter
    private let tint: Color
    private let compact: Bool
    private let label: LocalizedStringKey
    private let value: String
    private let position: Double
    private let domain: ClosedRange<Double>
    private let optimal: ClosedRange<Double>

    init(_ label: LocalizedStringKey, value: String, position: Double, domain: ClosedRange<Double>, optimal: ClosedRange<Double>,
         tint: Color = DirectionColor.strain, compact: Bool = false) {
        self.tint = tint
        self.compact = compact
        _diameter = ScaledMetric(wrappedValue: compact ? DirectionDetailMetrics.loadDiameter : DirectionInstrumentMetrics.loadDiameter, relativeTo: .largeTitle)
        self.label = label
        self.value = value
        self.position = position
        self.domain = domain
        self.optimal = optimal
    }

    static func degrees(_ value: Double, in domain: ClosedRange<Double>) -> Double {
        guard domain.upperBound > domain.lowerBound else { return 150 }
        let fraction = (value - domain.lowerBound) / (domain.upperBound - domain.lowerBound)
        return 150 + 240 * min(1, max(0, fraction))
    }

    var body: some View {
        ZStack {
            Canvas { context, size in
                let width = DirectionInstrumentMetrics.arcWidth
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                func arc(_ start: Double, _ end: Double, _ color: Color) {
                    let first = Self.degrees(start, in: domain)
                    let last = Self.degrees(end, in: domain)
                    guard last > first else { return }
                    var path = Path()
                    path.addArc(center: center, radius: center.x - width / 2, startAngle: .degrees(first), endAngle: .degrees(last), clockwise: false)
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }
                arc(domain.lowerBound, domain.upperBound, DirectionColor.hairline)
                arc(optimal.lowerBound, optimal.upperBound, tint.opacity(DirectionInstrumentMetrics.optimalOpacity))
                arc(domain.lowerBound, position, tint)
            }
            .frame(width: diameter, height: diameter)
            Text(String(value)).directionText(compact ? .scoreS : .scoreM).foregroundStyle(DirectionColor.carbon)
                .offset(y: compact ? DirectionDetailMetrics.loadNumberOffset : DirectionInstrumentMetrics.numeralOffset)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
    }
}

#Preview {
    DirectionComponentSpecimen.dial.preview
}
#endif
