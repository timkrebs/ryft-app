import SwiftUI

/// The host supplies elapsed visible time. All geometry is in the panorama's 350 × 170 space.
struct DirectionNightSky: View {
    let seconds: Double
    let quiet: Bool

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            drawBackground(&context, size: size)
            // Fit to the right so enlarged type never pushes the moon into the score.
            let scale = min(size.width / 350, size.height / 170)
            context.translateBy(x: size.width - 350 * scale, y: (size.height - 170 * scale) / 2)
            context.scaleBy(x: scale, y: scale)

            let rise = quiet ? 1 : DirectionMotion.Reveal.step(0, 2.5, seconds)
            for star in Self.stars {
                let shimmer = quiet ? 0 : sin(seconds * star.rate + star.phase)
                let opacity = (0.63 + 0.35 * shimmer) * (0.4 + 0.6 * rise)
                context.fill(star.path, with: .color(DirectionColor.pure.opacity(opacity)))
            }
            drawMoon(context, rise: rise)
            drawMeteor(context)
            for ridge in Self.ridges {
                var layer = context
                let progress = quiet ? 1 : DirectionMotion.Reveal.step(0, ridge.duration, seconds)
                layer.translateBy(x: 0, y: ridge.offset * (1 - progress))
                layer.fill(ridge.path, with: .color(ridge.color))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func drawBackground(_ context: inout GraphicsContext, size: CGSize) {
        // CSS 165° projects the rectangle's opposite corners onto this axis.
        let angle = CGFloat.pi / 12
        let half = (size.width * sin(angle) + size.height * cos(angle)) / 2
        let dx = half * sin(angle)
        let dy = half * cos(angle)
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
            DirectionNightPalette.sky,
            startPoint: CGPoint(x: size.width / 2 - dx, y: size.height / 2 - dy),
            endPoint: CGPoint(x: size.width / 2 + dx, y: size.height / 2 + dy)
        ))
    }

    private func drawMoon(_ context: GraphicsContext, rise: Double) {
        var layer = context
        layer.translateBy(x: -15 * (1 - rise), y: 62 * (1 - rise))
        let pulse = quiet ? 0 : sin(seconds * 1.77)
        let moon = DirectionNightPalette.moon
        layer.fill(Self.outerGlow, with: .color(moon.opacity(0.055 + 0.037 * pulse)))
        layer.fill(Self.innerGlow, with: .color(moon.opacity(0.115 + 0.046 * pulse)))
        layer.fill(Self.crescent, with: .color(moon))
    }

    private func drawMeteor(_ context: GraphicsContext) {
        guard !quiet, seconds > 3.10, seconds < 4.34 else { return }
        var layer = context
        let progress = (seconds - 3.10) / 1.24
        layer.translateBy(x: 235 - 114 * progress, y: 10 + 51 * progress)
        layer.opacity = 0.82 * sin(.pi * progress)
        layer.fill(Self.trail, with: .color(DirectionNightPalette.trail.opacity(0.58)))
        layer.fill(Self.head, with: .color(DirectionColor.pure))
    }
}

private extension DirectionNightSky {
    struct Star {
        let path: Path
        let rate: Double
        let phase: Double
    }

    static let stars: [Star] = (0..<43).map { index in
        let x = Double(100 + index * 103 % 250)
        let y = Double(22 + index * index * 11 % 83)
        let radius = 0.4 + Double(index % 4) * 0.19
        return Star(path: disc(x, y, radius), rate: 1.15 + Double(index % 5) * 0.41, phase: Double(index) * 2.7)
    }

    static func disc(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    static let outerGlow = disc(278, 69, 36)
    static let innerGlow = disc(278, 69, 27)
    static let head = disc(0, 0, 1.4)
    static let trail = polygon([(0, 0), (42, -19), (1, 1)])
    static let crescent = Path { path in
        // SVG arcs between (284,52) and (295,77) converted to centre and sweep angles.
        path.addRelativeArc(center: CGPoint(x: 278.767, y: 69.2225), radius: 18,
                            startAngle: .radians(-1.275814), delta: .radians(-4.560572))
        path.addRelativeArc(center: CGPoint(x: 301.5912, y: 59.1799), radius: 19,
                            startAngle: .radians(1.925064), delta: .radians(1.604043))
        path.closeSubpath()
        path.addPath(polygon([(221, 58), (222, 63), (226, 64), (222, 65),
                              (221, 70), (220, 65), (216, 64), (220, 63)]))
        path.addPath(polygon([(319, 45), (319.8, 48), (322.8, 48.8), (319.8, 49.6),
                              (319, 52.6), (318.2, 49.6), (315.2, 48.8), (318.2, 48)]))
    }

    static func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    struct Ridge {
        let path: Path
        let color: Color
        let offset: Double
        let duration: Double
    }

    // Extend the two front ridges beyond the artboard to cover wide and tall card footers.
    static let ridges: [Ridge] = [
        Ridge(path: polygon([
            (115, 141), (171, 112), (182, 114), (206, 96), (222, 102), (241, 88),
            (261, 99), (274, 96), (301, 108), (350, 71), (350, 170), (0, 170)
        ]), color: DirectionNightPalette.distant, offset: 11, duration: 2.2),
        Ridge(path: polygon([
            (0, 151), (170, 131), (203, 107), (234, 117), (248, 107), (272, 114),
            (307, 88), (318, 91), (350, 68), (350, 170), (0, 170)
        ]), color: DirectionNightPalette.peaks, offset: 8, duration: 1.9),
        Ridge(path: polygon([
            (-2048, 112), (0, 112), (86, 129), (140, 124), (169, 132), (200, 116), (238, 130),
            (277, 119), (304, 110), (350, 87), (350, 170), (-2048, 170)
        ]), color: DirectionNightPalette.foothills, offset: 5, duration: 1.6),
        Ridge(path: Path { path in
            path.move(to: CGPoint(x: -2048, y: 126))
            path.addLine(to: CGPoint(x: 0, y: 126))
            path.addQuadCurve(to: CGPoint(x: 130, y: 134), control: CGPoint(x: 54, y: 118))
            path.addQuadCurve(to: CGPoint(x: 269, y: 128), control: CGPoint(x: 206, y: 150))
            path.addLine(to: CGPoint(x: 350, y: 104))
            path.addLine(to: CGPoint(x: 350, y: 2048))
            path.addLine(to: CGPoint(x: -2048, y: 2048))
            path.closeSubpath()
        }, color: DirectionNightPalette.foreground, offset: 2, duration: 1.3)
    ]
}

#Preview {
    VStack {
        ForEach([0.0, 2.75, 3.85], id: \.self) { time in
            DirectionNightSky(seconds: time, quiet: false)
                .frame(width: 350, height: 170)
                .clipShape(RoundedRectangle(cornerRadius: 23))
        }
    }
    .directionPresented()
}
