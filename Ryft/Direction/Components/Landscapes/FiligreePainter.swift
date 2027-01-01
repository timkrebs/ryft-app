import SwiftUI

/// The animation is a 12-second loop. Fractions wrap separately so the effects never restart together.
struct FiligreePainter {
    typealias Ink = FiligreePalette

    var context: GraphicsContext
    let phase: Double
    let turn = 2 * Double.pi

    init(context: GraphicsContext, seconds: Double) {
        self.context = context
        phase = seconds.isFinite ? max(0, seconds).truncatingRemainder(dividingBy: 12) / 12 : 0
    }

    func wrap(_ value: Double) -> Double { value - floor(value) }
    func cycle(_ value: Double) -> Double { 0.5 - 0.5 * cos(turn * value) }

    func smooth(_ value: Double) -> Double {
        let t = min(1, max(0, value))
        return t * t * (3 - 2 * t)
    }

    func envelope(_ value: Double, _ ramp: Double) -> Double {
        smooth(value / ramp) * smooth((1 - value) / ramp)
    }

    // The paint is fixed by the palette. Only the transform and opacity vary per frame.
    struct Glow {
        static let gold = Glow(Ink.gold)
        static let pearl = Glow(Ink.pearl)
        static let orchard = Glow(Ink.orchard)
        static let reflection = Glow(Ink.reflection)
        static let shadow = Glow(Ink.shadow)
        static let sunrise = Glow(Ink.sunrise)
        static let track = Glow(Ink.track)

        let gradient: Gradient

        private init(_ color: Color) {
            gradient = Gradient(stops: [
                .init(color: color, location: 0), .init(color: color.opacity(0.79), location: 0.24),
                .init(color: color.opacity(0.34), location: 0.54), .init(color: color.opacity(0.07), location: 0.8),
                .init(color: color.opacity(0), location: 1)
            ])
        }
    }

    func glow(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ paint: Glow, _ strength: Double) {
        guard strength >= 0.001 else { return }
        var layer = context
        layer.translateBy(x: x, y: y)
        layer.scaleBy(x: width, y: height)
        layer.opacity *= strength
        layer.fill(Path(CGRect(x: -1, y: -1, width: 2, height: 2)),
                   with: .radialGradient(paint.gradient, center: .zero, startRadius: 0, endRadius: 1))
    }

    func dot(_ x: Double, _ y: Double, _ radius: Double, _ color: Color, _ opacity: Double) {
        guard opacity >= 0.002 else { return }
        let bounds = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: bounds), with: .color(color.opacity(opacity)))
    }

    /// Taper both ends instead of drawing a uniformly thick dash.
    func thread(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ opacity: Double, color: Color = Ink.pearl) {
        guard opacity >= 0.005 else { return }
        var layer = context
        layer.translateBy(x: x, y: y)
        layer.scaleBy(x: width, y: height)
        layer.fill(Self.threadPath, with: .color(color.opacity(opacity)))
    }

    private static let threadPath = Path { p in
        p.move(to: CGPoint(x: -1, y: 0))
        p.addCurve(to: CGPoint(x: 1, y: 0), control1: CGPoint(x: -0.25, y: -1), control2: CGPoint(x: 0.2, y: -1))
        p.addCurve(to: CGPoint(x: -1, y: 0), control1: CGPoint(x: 0.25, y: 1), control2: CGPoint(x: -0.23, y: 1))
    }

    func wind(_ x: Double, _ y: Double, _ width: Double, _ offset: Double) {
        let t = wrap(phase + offset)
        let fade = envelope(t, 0.31)
        thread(x + 131 * (t - 0.5), y - 2 * sin(t * .pi), width * (0.76 + fade * 0.24), 1.1, 0.78 * fade)
        thread(x + 99 * (t - 0.51) - 26, y + 5, 35, 0.65, 0.57 * fade)
    }

    func glint(_ x: Double, _ y: Double, _ intensity: Double, _ scale: Double) {
        glow(x, y, 16 * scale, 13 * scale, .pearl, intensity * 0.72)
        thread(x, y, 11 * scale, 1.3 * scale, intensity)
        var vertical = self
        vertical.context.translateBy(x: x, y: y)
        vertical.context.rotate(by: .radians(.pi / 2))
        vertical.thread(0, 0, 7 * scale, 1.4 * scale, intensity)
        dot(x, y, 1.8 * scale, Ink.pearl, intensity)
    }

    // Rotate the same short sun trail in all four panoramas. Storing the offsets keeps
    // the original clipping rule when the glint has just crossed the horizon.
    private static let trail = (0..<18).map { index in
        let offset = 0.019 * Double(index)
        var path = Path()
        path.addArc(center: .zero, radius: 1, startAngle: .radians(-offset), endAngle: .radians(0.02 - offset), clockwise: false)
        return (offset: offset, path: path, opacity: pow(1 - Double(index) / 18, 1.4))
    }

    func dawn(_ x: Double, _ y: Double, _ radius: Double, arc: ClosedRange<Double>, offset: Double, light: Double) {
        glow(x, y, 1.45 * radius, 1.4 * radius, .gold, 0.04 + 0.18 * light)
        let t = wrap(phase + offset)
        let angle = arc.lowerBound + (arc.upperBound - arc.lowerBound) * t
        let fade = envelope(t, 0.23)
        var ring = context
        ring.translateBy(x: x, y: y)
        ring.rotate(by: .radians(angle))
        ring.scaleBy(x: radius, y: radius)
        let stroke = StrokeStyle(lineWidth: 2.2 / radius, lineCap: .round)
        for segment in Self.trail {
            guard angle - segment.offset >= arc.lowerBound else { break }
            ring.stroke(segment.path, with: .color(Ink.pearl.opacity(fade * segment.opacity)), style: stroke)
        }
        let intensity = 0.94 * fade * (0.64 + 0.36 * cycle(4 * t))
        glint(x + radius * cos(angle), y + radius * sin(angle), intensity, 1.18)
    }

    func bird(at point: CGPoint, scale: Double, beat: Double, tilt: Double, color: Color, opacity: Double) {
        guard opacity >= 0.002 else { return }
        var layer = context
        layer.translateBy(x: point.x, y: point.y)
        layer.rotate(by: .radians(tilt))
        layer.scaleBy(x: scale, y: scale)
        let flap = sin(beat)
        let lift = sin(beat - 0.65)
        let span = 13 + 1.5 * cos(beat)
        let wings = Path { p in
            p.move(to: CGPoint(x: 0, y: 1.4))
            p.addCurve(to: CGPoint(x: -span, y: -3.7 - lift * 5.9),
                       control1: CGPoint(x: -3, y: -2.6 - flap * 3.1), control2: CGPoint(x: -7, y: -3.3 - lift * 4.5))
            p.addCurve(to: CGPoint(x: 0, y: -1.7),
                       control1: CGPoint(x: -7, y: -5.7 - lift * 4.6), control2: CGPoint(x: -4, y: -4.4 - flap * 3))
            p.addCurve(to: CGPoint(x: span, y: -4.5 - lift * 6.4),
                       control1: CGPoint(x: 3, y: -4.8 - flap * 3), control2: CGPoint(x: 8, y: -6.2 - lift * 4.6))
            p.addCurve(to: CGPoint(x: 0, y: 1.4),
                       control1: CGPoint(x: 7, y: -4.2 - lift * 4.5), control2: CGPoint(x: 2, y: -2.7 - flap * 3))
        }
        layer.fill(wings, with: .color(color.opacity(opacity)))
    }

    func ripples(in area: CGRect, count: Int, seed: Int, tint: Color) {
        for index in 0..<count {
            let n = Double(index + seed)
            let t = wrap(Double(2 + (index + seed) % 3) * phase + n * 0.618)
            let strength = pow(sin(.pi * t), 2)
            let d = wrap(n * 0.3811)
            let x = area.midX + area.width / 2 * (0.32 + 0.68 * d) * sin(n * 31.12) + 29 * (t - 0.5)
            let y = area.minY + d * area.height + t * (2 + 4 * d)
            let half = (9 + 24 * cycle(0.419 * n)) * (0.32 + 0.68 * strength)
            let opacity = strength * (0.35 + 0.63 * cycle(Double(index) * 0.423))
            thread(x, y, half, 0.72 + 0.7 * strength, opacity, color: tint)
            if index.isMultiple(of: 4) {
                glint(x + half * 0.27, y, 0.82 * pow(strength, 3), 0.6 + d * 0.19)
            }
        }
    }
}

#if DEBUG
#Preview("Filigree · birds and reflections") {
    FiligreeLandscape(scene: .today, seconds: 2.4)
        .aspectRatio(1010 / FiligreeScene.today.height, contentMode: .fit)
        .directionPresented()
}
#endif
