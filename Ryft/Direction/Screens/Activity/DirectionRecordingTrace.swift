import SwiftUI

/// A temporary, north-up silhouette. The page never stores the fixes or draws a line across a pause.
struct DirectionRecordingTrace {
    private let path: Path
    private let bounds: CGRect
    private let end: CGPoint

    init?<Point>(_ segments: [[Point]], latitude: KeyPath<Point, Double>, longitude: KeyPath<Point, Double>) {
        var path = Path()
        var origin: CGPoint?
        var last: CGPoint?
        var eastScale = 1.0
        for segment in segments {
            var previous: CGPoint?
            var drawing = false
            for sample in segment {
                let lat = sample[keyPath: latitude]
                let lon = sample[keyPath: longitude]
                guard (-90...90).contains(lat), (-180...180).contains(lon) else {
                    previous = nil
                    drawing = false
                    continue
                }
                if origin == nil {
                    origin = CGPoint(x: lon, y: lat)
                    eastScale = cos(lat * .pi / 180)
                }
                guard let origin else { continue }
                // Follow the shorter longitude difference even on a route across the date line.
                let east = (lon - Double(origin.x)).remainder(dividingBy: 360) * eastScale
                let point = CGPoint(x: east, y: Double(origin.y) - lat)
                if let previous, point != previous {
                    if !drawing { path.move(to: previous) }
                    path.addLine(to: point)
                    drawing = true
                    last = point
                }
                previous = point
            }
        }
        guard let last else { return nil }
        self.path = path
        bounds = path.boundingRect
        end = last
    }

    /// Keep a uniform scale even for a straight north/south or east/west line.
    func fitted(in size: CGSize) -> (path: Path, end: CGPoint) {
        let scale = min(size.width / max(bounds.width, .ulpOfOne), size.height / max(bounds.height, .ulpOfOne))
        let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -bounds.midX, y: -bounds.midY)
        return (path.applying(transform), end.applying(transform))
    }
}

/// Observe route mutations here, independently of the clock. No tiles, geocoding or location labels.
struct DirectionRecordingRoute: View {
    let trace: () -> DirectionRecordingTrace?

    var body: some View {
        if let trace = trace() {
            DirectionCard {
                Canvas { context, size in
                    let inset = DirectionSpacing.cardGap
                    context.translateBy(x: inset, y: inset)
                    let drawing = trace.fitted(in: CGSize(width: max(0, size.width - 2 * inset), height: max(0, size.height - 2 * inset)))
                    let style = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                    context.stroke(drawing.path, with: .color(DirectionColor.carbon), style: style)
                    let dot = CGRect(origin: drawing.end, size: .zero).insetBy(dx: -6, dy: -6)
                    context.fill(Path(ellipseIn: dot), with: .color(DirectionColor.volt))
                    context.stroke(Path(ellipseIn: dot), with: .color(DirectionColor.carbon), lineWidth: DirectionStroke.selected)
                }
                .frame(height: 160)
                .padding(DirectionSpacing.titlePadding)
            }
            .privacySensitive()
            .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Recording route · interrupted signal") {
    DirectionRecordingRoute {
        DirectionRecordingTrace([[SIMD2(0.0, 0.0), SIMD2(0.5, 0.2)], [SIMD2(0.7, 0.3), SIMD2(1.0, 0.8)]],
                                latitude: \.x, longitude: \.y)
    }
    .directionPresented()
}
#endif
