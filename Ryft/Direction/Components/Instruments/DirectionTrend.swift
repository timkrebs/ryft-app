import SwiftUI

struct DirectionTrend: View {
    enum DirectionLine { case smooth, straight }

    private let label: LocalizedStringKey
    private let value: String
    private let samples: [Double]
    private let dailySamples: [Double?]
    private let tint: Color

    private let size: CGSize
    private let areaPoints: [CGPoint]
    private let line: DirectionLine

    init(_ label: LocalizedStringKey, samples: [Double], value: String, tint: Color,
         size: CGSize = DirectionInstrumentMetrics.trendSize, line: DirectionLine = .smooth) {
        self.size = size
        self.line = line
        areaPoints = []
        self.label = label
        self.samples = samples
        dailySamples = []
        self.value = value
        self.tint = tint
    }

    /// The area trend uses the frame's explicit, unevenly spaced knots.
    init(_ label: LocalizedStringKey, areaPoints: [CGPoint], value: String, tint: Color) {
        self.label = label
        line = .smooth
        self.areaPoints = areaPoints
        self.value = value
        self.tint = tint
        samples = []
        dailySamples = []
        size = DirectionTrainMetrics.trendSize
    }

    init(_ label: LocalizedStringKey, dailySamples: [Double?], tint: Color,
         size: CGSize = DirectionInstrumentMetrics.trendSize, value: String = "") {
        self.label = label
        self.dailySamples = dailySamples
        self.tint = tint
        samples = []
        self.size = size
        self.value = value
        areaPoints = []
        line = .smooth
    }

    private func drawDaily(_ context: GraphicsContext, bounds: CGSize) {
        let readings = dailySamples.compactMap { $0 }.filter(\.isFinite)
        guard let low = readings.min(), let high = readings.max() else { return }
        let inset = DirectionInstrumentMetrics.trendInset
        let vertical = DirectionInstrumentMetrics.trendVerticalInset
        let pitch = (bounds.width - 2 * inset) / CGFloat(max(1, dailySamples.count - 1))
        var previous: CGPoint?
        for (index, reading) in dailySamples.enumerated() {
            guard let reading, reading.isFinite else {
                previous = nil
                continue
            }
            let y = high > low ? (high - reading) / (high - low) : 0.5
            let point = CGPoint(x: inset + CGFloat(index) * pitch, y: vertical + y * (bounds.height - 2 * vertical))
            if let previous {
                let segment = Path { path in
                    path.move(to: previous)
                    path.addLine(to: point)
                }
                context.stroke(segment, with: .color(tint), lineWidth: DirectionInstrumentMetrics.trendStroke)
            }
            let radius = DirectionInstrumentMetrics.trendStroke
            context.fill(Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)),
                         with: .color(tint))
            previous = point
        }
    }

    private func plotPoints(in bounds: CGSize) -> [CGPoint] {
        if !areaPoints.isEmpty {
            return areaPoints.map { CGPoint(x: $0.x * bounds.width / size.width, y: $0.y) }
        }
        guard let low = samples.min(), let high = samples.max() else { return [] }
        let inset = DirectionInstrumentMetrics.trendInset
        let vertical = line == .straight ? inset : DirectionInstrumentMetrics.trendVerticalInset
        return samples.enumerated().map { index, sample in
            let x = inset + (bounds.width - 2 * inset) * CGFloat(index) / CGFloat(max(1, samples.count - 1))
            let y = high > low ? (high - sample) / (high - low) : 0.5
            return CGPoint(x: x, y: vertical + y * (bounds.height - 2 * vertical))
        }
    }

    private func trace(_ points: [CGPoint], from first: CGPoint) -> Path {
        Path { curve in
            if line == .straight {
                curve.addLines(points)
                return
            }
            curve.move(to: first)
            // Health and Train use a Catmull–Rom spline with duplicated end points.
            for index in points.indices.dropFirst() {
                let previous = points[index - 1]
                let next = points[index]
                let before = points[max(0, index - 2)]
                let after = points[min(points.count - 1, index + 1)]
                let firstControl = CGPoint(x: previous.x + (next.x - before.x) / 6, y: previous.y + (next.y - before.y) / 6)
                let secondControl = CGPoint(x: next.x - (after.x - previous.x) / 6, y: next.y - (after.y - previous.y) / 6)
                curve.addCurve(to: next, control1: firstControl, control2: secondControl)
            }
        }
    }

    var body: some View {
        Canvas { context, bounds in
            if !dailySamples.isEmpty {
                drawDaily(context, bounds: bounds)
                return
            }
            let points = plotPoints(in: bounds)
            guard let first = points.first, let last = points.last else { return }
            let curve = trace(points, from: first)
            let area = !areaPoints.isEmpty
            if area {
                var fill = curve
                let base = DirectionTrainMetrics.trendBaseline
                fill.addLine(to: CGPoint(x: last.x, y: base))
                fill.addLine(to: CGPoint(x: first.x, y: base))
                fill.closeSubpath()
                context.fill(fill, with: .linearGradient(Gradient(colors: [tint.opacity(DirectionTrainMetrics.trendOpacity), .clear]),
                                                         startPoint: last, endPoint: CGPoint(x: last.x, y: base)))
            }
            let lineStroke = line == .straight ? DirectionInstrumentMetrics.straightTrendStroke : DirectionInstrumentMetrics.trendStroke
            let stroke = area ? DirectionTrainMetrics.trendStroke : lineStroke
            context.stroke(curve, with: .color(tint), style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
            let dotRadius = line == .straight ? DirectionInstrumentMetrics.straightTrendDotRadius : DirectionInstrumentMetrics.trendDotRadius
            let radius = area ? DirectionTrainMetrics.trendDot / 2 : dotRadius
            let dot = Path(ellipseIn: CGRect(x: last.x - radius, y: last.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(area ? DirectionColor.pure : tint))
            if area { context.stroke(dot, with: .color(tint), lineWidth: DirectionTrainMetrics.trendDotStroke) }
        }
        .frame(width: areaPoints.isEmpty ? size.width : nil, height: size.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label, tableName: "Direction"))
        .accessibilityValue(Text(String(value)))
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.trend.preview
}
#endif
