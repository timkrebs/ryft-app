#if DEBUG
import SwiftUI

struct DirectionTrend: View {
    private let label: LocalizedStringKey
    private let value: String
    private let samples: [Double]
    private let tint: Color

    init(_ label: LocalizedStringKey, samples: [Double], value: String, tint: Color) {
        self.label = label
        self.samples = samples
        self.value = value
        self.tint = tint
    }

    var body: some View {
        Canvas { context, size in
            guard let low = samples.min(), let high = samples.max() else { return }
            let inset = DirectionInstrumentMetrics.trendInset
            let vertical = DirectionInstrumentMetrics.trendVerticalInset
            let width = max(0, size.width - 2 * inset)
            let height = max(0, size.height - 2 * vertical)
            let points = samples.enumerated().map { index, sample in
                let x = inset + width * CGFloat(index) / CGFloat(max(1, samples.count - 1))
                let y = high > low ? (high - sample) / (high - low) : 0.5
                return CGPoint(x: x, y: vertical + y * height)
            }
            guard let first = points.first, let last = points.last else { return }
            var curve = Path()
            curve.move(to: first)
            // The read uses a Catmull–Rom spline with duplicated end points.
            for index in points.indices.dropFirst() {
                let previous = points[index - 1]
                let next = points[index]
                let before = points[max(0, index - 2)]
                let after = points[min(points.count - 1, index + 1)]
                let firstControl = CGPoint(x: previous.x + (next.x - before.x) / 6, y: previous.y + (next.y - before.y) / 6)
                let secondControl = CGPoint(x: next.x - (after.x - previous.x) / 6, y: next.y - (after.y - previous.y) / 6)
                curve.addCurve(to: next, control1: firstControl, control2: secondControl)
            }
            context.stroke(curve, with: .color(tint), style: StrokeStyle(lineWidth: DirectionInstrumentMetrics.trendStroke, lineCap: .round, lineJoin: .round))
            let radius = DirectionInstrumentMetrics.trendDotRadius
            let dot = CGRect(x: last.x - radius, y: last.y - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: dot), with: .color(tint))
        }
        .frame(width: DirectionInstrumentMetrics.trendSize.width, height: DirectionInstrumentMetrics.trendSize.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
    }
}

#Preview {
    DirectionComponentSpecimen.trend.preview
}
#endif
