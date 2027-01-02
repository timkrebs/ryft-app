#if DEBUG
import SwiftUI

extension CompanionKind {
    // Star positions in a normalized square, ordered by the stroke of the silhouette.
    var stars: [CGPoint] {
        let pairs: [(Double, Double)]
        switch self {
        case .pli:
            pairs = [(53, 14), (48, 5), (59, 2), (64, 10), (52, 16), (74, 34), (86, 57), (81, 77),
                     (62, 89), (36, 89), (14, 72), (17, 47), (32, 29), (53, 14)]
        case .zip:
            pairs = [(9, 57), (24, 30), (45, 18), (80, 16), (94, 33), (91, 56), (71, 74),
                     (36, 82), (16, 75), (9, 57), (1, 40), (19, 50)]
        case .loop:
            pairs = [(45, 7), (74, 13), (93, 37), (90, 68), (67, 87), (35, 91), (9, 70), (8, 41),
                     (21, 20), (45, 7), (54, 29), (35, 36), (30, 55), (46, 69), (65, 60), (68, 42), (54, 29)]
        case .bloc:
            pairs = [(14, 42), (36, 8), (57, 19), (72, 12), (91, 56), (79, 83), (30, 88), (8, 69),
                     (14, 42), (36, 33), (49, 42), (67, 31), (88, 46)]
        case .moa:
            pairs = [(21, 33), (33, 14), (56, 10), (72, 18), (80, 33), (94, 40), (98, 59),
                     (87, 74), (71, 75), (52, 89), (28, 77), (11, 74), (3, 54), (9, 40), (21, 33)]
        case .pip:
            pairs = [(50, 5), (61, 35), (94, 40), (69, 61), (77, 94), (50, 75),
                     (22, 94), (31, 61), (5, 40), (39, 35), (50, 5)]
        }
        return pairs.map { CGPoint(x: $0.0, y: $0.1) }
    }
}

struct RitualSky {
    let time: Double
    let size: CGSize
    let still: Bool

    func sky(_ context: inout GraphicsContext, card: Bool) {
        if !card {
            let r = min(size.width, size.height) * 0.045
            let center = CGPoint(x: size.width * 0.82, y: size.height * 0.33)
            Self.halo(&context, at: center, radius: r * 2.4)
            let circle = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: circle), with: .color(DirectionColor.lakeSun))
        }
        for index in 0..<46 {
            let x = Double((index * 67 + 11) % 103) / 103 * size.width
            let y = Double((index * index * 17 + 7) % 97) / 97 * size.height * 0.62
            let r = 0.7 + 0.45 * sin(time * 1.7 + Double(index))
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(DirectionColor.lakeSun))
        }
        let t = time.truncatingRemainder(dividingBy: 9) - 1
        guard !still, (0...1).contains(t) else { return }
        let tip = CGPoint(x: size.width * (0.82 - 0.6 * t), y: size.height * (0.05 + 0.31 * t))
        let end = CGPoint(x: tip.x + 58, y: tip.y - 22)
        var trail = Path()
        trail.move(to: tip)
        trail.addLine(to: end)
        let gradient = Gradient(colors: [DirectionColor.pure.opacity(sin(t * .pi)), .clear])
        context.stroke(trail, with: .linearGradient(gradient, startPoint: tip, endPoint: end), lineWidth: 1.8)
    }

    func trace(_ kind: CompanionKind, into context: inout GraphicsContext, card: Bool) {
        let scale = min(size.width * 0.49, size.height * 0.36) / 100
        let points = kind.stars.map {
            CGPoint(x: size.width * (card ? 0.67 : 0.41) + ($0.x - 50) * scale,
                    y: size.height * (card ? 0.04 : 0.22) + $0.y * scale)
        }
        let progress = still ? 1 : min(1, time / 2.8)
        let path = Path { $0.addLines(points) }.trimmedPath(from: 0, to: progress)
        context.stroke(path, with: .color(DirectionColor.lakeSun.opacity(0.82)), lineWidth: 1.2)
        for (index, point) in points.enumerated() {
            let lit = Double(index) <= progress * Double(points.count - 1)
            let radius = lit ? 2.1 + 0.4 * cos(3 * time + Double(index)) : 0.8
            if lit { Self.halo(&context, at: point, radius: 11) }
            context.fill(Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius,
                                               width: radius * 2, height: radius * 2)), with: .color(DirectionColor.lakeSun))
        }
    }

    static func halo(_ context: inout GraphicsContext, at point: CGPoint, radius: Double) {
        let colors = Gradient(colors: [RitualPalette.glow, RitualPalette.sand.opacity(0.32), .clear])
        let bounds = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: bounds), with: .radialGradient(colors, center: point, startRadius: 0, endRadius: radius))
    }
}

#Preview {
    ScrollView {
        ForEach(CompanionKind.allCases) { kind in
            RitualArtwork(kind: kind, level: 1, part: .stars, period: .stars, scene: .today, framing: .story, named: true, stars: true)
                .frame(height: 320)
        }
    }.directionPresented()
}
#endif
