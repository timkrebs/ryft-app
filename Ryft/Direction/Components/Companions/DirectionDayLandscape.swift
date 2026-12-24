#if DEBUG
import SwiftUI

/// A clock-lit backdrop. Only the clouds and stars use elapsed animation time.
struct DirectionDayLandscape: View {
    let palette: DirectionDayPalette
    let seconds: Double
    let quiet: Bool
    let detail: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    init(minute: Double, seconds: Double, quiet: Bool) {
        self.init(palette: DirectionDayPalette(minute: minute), seconds: seconds, quiet: quiet)
    }

    init(palette: DirectionDayPalette, seconds: Double, quiet: Bool, detail: Bool = false) {
        self.palette = palette
        self.seconds = seconds
        self.quiet = quiet
        self.detail = detail
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let sx = size.width / 350
            let sy = size.height / 112
            context.scaleBy(x: sx, y: sy)
            context.fill(Self.bounds, with: .linearGradient(palette.sky, startPoint: .zero, endPoint: CGPoint(x: 0, y: 82)))
            let aspect = sx / sy
            if palette.night > 0 { drawNight(context, aspect: aspect) }
            if palette.night < 1 { drawDay(context, aspect: aspect) }
            drawTerrain(&context, aspect: aspect)
            let edge: CGFloat = (detail || typeSize.isAccessibilitySize) ? 230 : 208
            context.fill(Self.bounds, with: .linearGradient(palette.paper, startPoint: CGPoint(x: 142, y: 0),
                                                           endPoint: CGPoint(x: edge, y: 0)))
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawNight(_ context: GraphicsContext, aspect: CGFloat) {
        for star in Self.stars {
            var layer = context
            layer.translateBy(x: star.position.x, y: star.position.y)
            layer.scaleBy(x: 1, y: aspect)
            let twinkle = quiet ? 0 : sin(seconds * star.rate + star.phase)
            layer.opacity = palette.night * (0.6 + 0.38 * twinkle)
            layer.fill(star.path, with: .color(DirectionColor.pure))
        }
        var moon = context
        moon.opacity = palette.night
        moon.translateBy(x: palette.moon.x, y: palette.moon.y)
        moon.scaleBy(x: min(detail ? 1.38 : 1, 1 / aspect), y: min(1, aspect * (detail ? 1.38 : 1)))
        moon.fill(Self.halo, with: .color(DirectionDayPalette.halo))
        moon.fill(Self.innerHalo, with: .color(DirectionDayPalette.innerHalo))
        moon.fill(Self.moon, with: .color(DirectionDayPalette.moonlight))
    }

    private func drawDay(_ context: GraphicsContext, aspect: CGFloat) {
        var sun = context
        sun.opacity = 1 - palette.night
        sun.translateBy(x: palette.sun.x, y: palette.sun.y)
        sun.scaleBy(x: min(detail ? 1.38 : 1, 1 / aspect), y: min(1, aspect * (detail ? 1.38 : 1)))
        sun.fill(Self.glow, with: .radialGradient(DirectionDayPalette.glow, center: .zero, startRadius: 8, endRadius: 60))
        sun.fill(Self.sun, with: .color(DirectionDayPalette.sunlight))
        for (index, y) in Self.cloudHeights.enumerated() {
            var cloud = context
            cloud.opacity = 0.78 * (1 - palette.night)
            let x = Self.cloudX(index, minute: palette.minute, seconds: quiet ? 0 : seconds)
            cloud.translateBy(x: x, y: y)
            cloud.scaleBy(x: 0.66 + CGFloat(index % 3) * 0.22, y: 0.72 * aspect)
            cloud.fill(Self.cloud, with: .color(DirectionColor.pure))
        }
    }

    private func drawTerrain(_ context: inout GraphicsContext, aspect: CGFloat) {
        context.fill(Self.far, with: .color(palette.far))
        context.fill(Self.snow, with: .color(DirectionColor.pure.opacity(0.4)))
        context.fill(Self.mid, with: .color(palette.mid))
        context.fill(Self.near, with: .color(palette.near))
        context.fill(Self.trees, with: .color(palette.ground))
        context.fill(Self.ground, with: .color(palette.ground))
        var shadow = context
        shadow.translateBy(x: Self.anchor.x, y: Self.anchor.y)
        shadow.scaleBy(x: 1, y: aspect)
        shadow.fill(Self.shadow, with: .color(DirectionDayPalette.shadow))
    }

    static let anchor = CGPoint(x: 289, y: 98)
    static let cloudHeights: [CGFloat] = [32, 18, 42, 12]

    static func cloudX(_ index: Int, minute: Double, seconds: Double) -> Double {
        let start = Double(index * 91 + 40) + minute * 0.115
        let travel = seconds * (2 + Double(index) * 0.4)
        return 109 + (start + travel).truncatingRemainder(dividingBy: 321)
    }

    struct Star {
        let path: Path
        let position: CGPoint
        let rate: Double
        let phase: Double

        init(_ index: Int) {
            let x = 135 + index * 73 % 220
            let y = 4 + (index * index * 17 + index * 31) % 75
            position = CGPoint(x: x, y: y)
            rate = 1.2 + Double(index % 3) * 0.45
            phase = Double(index * 2)
            let radius = 0.4 + CGFloat(index % 4) * 0.19
            var star = Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2))
            if index.isMultiple(of: 10) {
                star.addRect(CGRect(x: -2.6, y: -0.38, width: 5.2, height: 0.76))
                star.addRect(CGRect(x: -0.38, y: -2.6, width: 0.76, height: 5.2))
            }
            path = star
        }
    }

    static let stars = (0..<52).map(Star.init)
}

private extension DirectionDayLandscape {
    static let bounds = Path(CGRect(x: 0, y: 0, width: 350, height: 112))
    static let shadow = Path(ellipseIn: CGRect(x: -37, y: -3, width: 74, height: 6))
    static let sun = Path(ellipseIn: CGRect(x: -15, y: -15, width: 30, height: 30))
    static let glow = Path(ellipseIn: CGRect(x: -60, y: -60, width: 120, height: 120))
    static let halo = Path(ellipseIn: CGRect(x: -26, y: -26, width: 52, height: 52))
    static let innerHalo = Path(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40))

    static let moon = Path { path in
        // Centre angles for the two SVG arcs from (4,-13) to (13,6) and back.
        path.addRelativeArc(center: CGPoint(x: 0.143479, y: 0.458352), radius: 14,
                            startAngle: .radians(-1.291722), delta: .radians(-4.584490))
        path.addRelativeArc(center: CGPoint(x: 18.170417, y: -8.080724), radius: 15,
                            startAngle: .radians(1.922710), delta: .radians(1.553018))
        path.closeSubpath()
    }
    static let cloud = Path { path in
        path.move(to: CGPoint(x: -29, y: 4))
        path.addQuadCurve(to: CGPoint(x: -17, y: -2), control: CGPoint(x: -26, y: -3))
        path.addCurve(to: CGPoint(x: 7, y: -5), control1: CGPoint(x: -16, y: -14), control2: CGPoint(x: 2, y: -17))
        path.addQuadCurve(to: CGPoint(x: 19, y: -1), control: CGPoint(x: 17, y: -8))
        path.addQuadCurve(to: CGPoint(x: 32, y: 4), control: CGPoint(x: 30, y: -1))
        path.closeSubpath()
    }

    static func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    static let far = polygon([
        (101, 112), (142, 87), (169, 73), (185, 78), (222, 45), (235, 55),
        (255, 40), (270, 57), (312, 29), (335, 43), (350, 38), (350, 112)
    ])
    static let snow = Path { path in
        path.addPath(polygon([(196, 68), (222, 45), (235, 55), (222, 50), (215, 58), (213, 56)]))
        path.addPath(polygon([(291, 43), (312, 29), (335, 43), (316, 36), (311, 39), (309, 35)]))
    }
    static let mid = polygon([
        (124, 112), (175, 82), (197, 86), (244, 60), (275, 72), (296, 56), (322, 65), (350, 45), (350, 112)
    ])
    static let near = Path { path in
        path.move(to: CGPoint(x: 138, y: 112))
        path.addQuadCurve(to: CGPoint(x: 210, y: 83), control: CGPoint(x: 180, y: 98))
        path.addLine(to: CGPoint(x: 245, y: 91))
        path.addLine(to: CGPoint(x: 266, y: 79))
        path.addLine(to: CGPoint(x: 298, y: 89))
        path.addLine(to: CGPoint(x: 350, y: 61))
        path.addLine(to: CGPoint(x: 350, y: 112))
        path.closeSubpath()
    }
    static let trees = Path { path in
        let tree = polygon([
            (0, 0), (0, -5), (-7, -5), (-3, -12), (-6, -12), (-2, -18), (-4, -18),
            (0, -27), (4, -18), (2, -18), (6, -12), (3, -12), (7, -5), (1, -5), (1, 0)
        ])
        for x in [198, 205, 209, 329, 339, 346] {
            let scale = CGFloat(x % 5) * 0.18 + 0.59
            let origin = CGAffineTransform(translationX: CGFloat(x), y: x < 250 ? 96 : 86)
            path.addPath(tree, transform: origin.scaledBy(x: scale, y: scale))
        }
    }
    static let ground = Path { path in
        path.move(to: CGPoint(x: 106, y: 112))
        path.addQuadCurve(to: CGPoint(x: 237, y: 92), control: CGPoint(x: 182, y: 93))
        path.addQuadCurve(to: CGPoint(x: 350, y: 80), control: CGPoint(x: 292, y: 91))
        path.addLine(to: CGPoint(x: 350, y: 112))
        path.closeSubpath()
    }
}

#Preview {
    VStack {
        ForEach([420.0, 645, 910, 1050, 1185, 1335], id: \.self) { minute in
            DirectionDayLandscape(minute: minute, seconds: 0, quiet: true)
                .frame(width: 350, height: 112)
                .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner))
        }
    }
    .directionPresented()
}
#endif
