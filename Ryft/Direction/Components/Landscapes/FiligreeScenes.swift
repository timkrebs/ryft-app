import SwiftUI

extension FiligreePainter {
    func today() {
        let light = cycle(phase + 0.36)
        dawn(718.5, 199, 131.1, arc: 2.77...6.42, offset: 0.16, light: light)
        wind(530, 72, 76, 0.43)
        glow(655, 422, 143, 42, Ink.sunrise, 0.09 + 0.26 * light)
        ripples(in: CGRect(x: 473, y: 396, width: 316, height: 50), count: 21, seed: 34, tint: Ink.dawnWater)
        ripples(in: CGRect(x: 270, y: 405, width: 210, height: 30), count: 7, seed: 17, tint: Ink.pearl)
        for i in [0.0, 1.0] {
            let t = wrap(phase + 0.31 - 0.047 * i)
            let beat = turn * (t * 10 + i * 0.18 + 0.2 * sin(turn * 3 * t))
            let y = 137 - 89 * t + 12 * i - 14 * sin(t * .pi) + 3 * sin(t * turn * 1.7)
            bird(at: CGPoint(x: 397 + t * 419, y: y), scale: 1.09 - 0.29 * i, beat: beat,
                 tilt: -0.13 + 0.14 * sin(turn * t * 1.75), color: Ink.dawnBird, opacity: 0.83 * envelope(t, 0.19))
        }
        let t = wrap(phase + 0.61)
        glint(441 + 117 * t, 320 - 51 * t - 1.6 * sin(t * .pi), 0.45 * envelope(t, 0.45), 0.8)
    }

    // Centre of the lime lane sampled every 25 units. Catmull-Rom interpolation also gives
    // a continuous tangent for the flare as it rounds the bend.
    private static let lane: [Double] = [
        495, 487.2, 478.5, 471, 464, 458, 452, 447, 441.5, 437, 432, 428, 424,
        420.5, 417, 414, 411, 408.5, 406, 404, 402, 400, 398.5, 397, 396, 395,
        394.5, 394, 393.5, 393.5, 393.5, 393.5, 394, 394.5, 395, 395.7, 396.6, 397.5, 398.5
    ]

    static func laneHeight(at x: Double) -> Double {
        let sample = max(1, min(Double(lane.count) - 2.001, (x - 175) / 25))
        let index = Int(sample)
        let t = sample - Double(index)
        let a = lane[index - 1], b = lane[index], c = lane[index + 1], d = lane[index + 2]
        let quadratic = 2 * a - 5 * b + 4 * c - d
        let cubic = 3 * (b - c) + d - a
        return b + 0.5 * t * (c - a + t * (quadratic + t * cubic))
    }

    func training() {
        dawn(729, 142, 80.4, arc: 2.54...6.69, offset: 0.55, light: cycle(phase))
        wind(505, 61, 83, 0.77)
        let t = wrap(2 * phase + 0.352)
        let fade = envelope(t, 0.12)
        guard fade >= 0.001 else { return }
        let x = 160 + 1140 * t - 90 * t * t
        let start = CGPoint(x: x - 191, y: 0)
        let end = CGPoint(x: x + 12, y: 0)
        let gradient = Gradient(stops: [
            .init(color: Ink.pearl.opacity(0), location: 0), .init(color: Ink.pearl.opacity(0.28 * fade), location: 0.52),
            .init(color: Ink.pearl.opacity(0.98 * fade), location: 0.92), .init(color: Ink.pearl.opacity(0), location: 1)
        ])
        var path = Path()
        path.move(to: CGPoint(x: start.x, y: Self.laneHeight(at: start.x)))
        for point in stride(from: x - 191 + 2.5, through: x + 12, by: 2.5) {
            path.addLine(to: CGPoint(x: point, y: Self.laneHeight(at: point)))
        }
        context.stroke(path, with: .linearGradient(gradient, startPoint: start, endPoint: end), lineWidth: 3.45)
        let angle = atan2(Self.laneHeight(at: x + 3) - Self.laneHeight(at: x - 3), 6)
        var flare = self
        flare.context.translateBy(x: x, y: Self.laneHeight(at: x))
        flare.context.rotate(by: .radians(angle))
        flare.glow(-5, 0, 74, 20, Ink.track, 0.62 * fade)
        flare.glow(0, 0, 21, 10, Ink.pearl, fade)
        flare.thread(0, 0, 38, 2.6, 0.98 * fade)
        flare.dot(0, 0, 3.8, Ink.pearl, 0.98 * fade)
    }

    func nutrition() {
        let light = cycle(phase + 0.23)
        dawn(726, 131.6, 71.8, arc: 2.89...6.50, offset: 0.67, light: light)
        wind(453, 55, 61, 0.38)
        glow(833, 141, 103, 63, Ink.orchard, 0.21 * light)
        for index in 0..<9 {
            let i = Double(index)
            let t = wrap(phase * Double(1 + index % 2) + i * 0.741)
            let x = 613 + 211 * wrap(0.39 * i) - t * 48 + 11 * sin(t * turn * 1.2 + i)
            let y = 243 + 56 * wrap(0.63 * i) - 63 * t + 4 * sin(11 * t + i)
            let opacity = pow(sin(.pi * t), 2) * 0.9
            dot(x, y, 1.15 + 0.44 * Double(index % 4), Ink.pollen, opacity)
            glow(x, y, 8, 7, Ink.gold, 0.35 * opacity)
        }
        leaf(at: wrap(phase + 0.113))
        let t = wrap(phase + 0.021)
        glint(543 + 188 * t, 249 - 47 * t + 18 * t * t, 0.55 * envelope(t, 0.44), 0.88)
    }

    private func leaf(at t: Double) {
        let opacity = envelope(t, 0.095) * (1 - smooth((t - 0.72) / 0.18))
        guard opacity > 0 else { return }
        let v = DirectionMotion.Nutrition.leafProgress(t)
        let landed = smooth((v - 0.79) / 0.21)
        let swing = 2 * turn * v
        let x = 843 - 104 * v - 31 * sin(swing) * (1 - landed)
        let y = 135 + 194 * v - 5.8 * sin(2 * swing) * (1 - landed)
        let angle = (0.82 * cos(swing) + 0.51) * (1 - landed) - 0.28 * landed
        let twist = cos(swing + 0.2)
        let scale = 0.8 + 0.15 * v
        glow(x, 332, 20, 3.5, Ink.shadow, opacity * landed * 0.31)
        var layer = context
        layer.translateBy(x: x, y: y)
        layer.rotate(by: .radians(angle))
        layer.scaleBy(x: scale, y: scale * (0.18 + 0.82 * abs(twist)))
        layer.opacity *= opacity
        var top = Path()
        top.move(to: CGPoint(x: -15, y: 0))
        top.addCurve(to: CGPoint(x: 15, y: -2), control1: CGPoint(x: -7, y: -9), control2: CGPoint(x: 4, y: -10))
        var outline = top
        outline.addCurve(to: CGPoint(x: -15, y: 0), control1: CGPoint(x: 6, y: 7), control2: CGPoint(x: -4, y: 9))
        layer.fill(outline, with: .color(twist > 0 ? Ink.leaf : Ink.leafBack))
        top.addQuadCurve(to: CGPoint(x: -15, y: 0), control: CGPoint(x: -4, y: -2))
        layer.fill(top, with: .color(twist > 0 ? Ink.leafLight : Ink.leafBackLight))
        var vein = Path()
        vein.move(to: CGPoint(x: -17, y: 0.5))
        vein.addQuadCurve(to: CGPoint(x: 11, y: -1.7), control: CGPoint(x: -5, y: -1.5))
        layer.stroke(vein, with: .color(Ink.vein), style: StrokeStyle(lineWidth: 0.92, lineCap: .round))
    }

    func health() {
        let breath = phase < 0.41 ? smooth(phase / 0.41) : 1 - smooth((phase - 0.41) / 0.59)
        dawn(704, 166, 95.8, arc: 2.73...6.54, offset: 0.81, light: breath)
        wind(500, 78, 79, 0.18)
        var sky = context
        sky.clip(to: Self.skyline)
        for i in [0.0, 1.0] {
            let q = wrap(phase + 0.23 - 0.098 * i)
            var arc = Path()
            arc.addArc(center: CGPoint(x: 704, y: 166), radius: 99 + 51 * smooth(q),
                       startAngle: .radians(2.51), endAngle: .radians(6.81), clockwise: false)
            sky.stroke(arc, with: .color(Ink.air.opacity(0.49 * pow(sin(q * .pi), 1.5))), lineWidth: 1.23)
            let t = wrap(phase + 0.213 + i * 0.021)
            let y = 165 - t * 82 - 17 * i - 23 * sin(.pi * t) + 4 * sin(10 * t)
            let beat = turn * (9 * t + 0.12 * sin(14 * t) + 0.22 * i)
            bird(at: CGPoint(x: 440 + t * 337 + i * 31, y: y), scale: 0.99 - 0.23 * i, beat: beat,
                 tilt: -0.17 + 0.18 * cos(t * 13), color: Ink.lakeBird, opacity: 0.89 * envelope(t, 0.22))
        }
        glow(713, 346, 95 + 25 * breath, 30 + 17 * breath, Ink.reflection, 0.14 + 0.26 * breath)
        ripples(in: CGRect(x: 576, y: 314, width: 234, height: 53), count: 16, seed: 19, tint: Ink.sunlitLake)
        ripples(in: CGRect(x: 315, y: 332, width: 192, height: 39), count: 7, seed: 6, tint: Ink.lake)
        for i in [0.0, 1.0, 2.0] {
            let q = wrap(2 * phase + 0.208 - 0.096 * i)
            let fade = smooth(q / 0.07) * pow(1 - q, 1.85)
            let radius = 3 + 113 * (1 - pow(1 - q, 1.62))
            let h = 0.128 * radius
            let rect = CGRect(x: 556 - radius, y: 381 - h, width: 2 * radius, height: 2 * h)
            context.stroke(Path(ellipseIn: rect.offsetBy(dx: 0, dy: 1.35)), with: .color(Ink.rippleShade.opacity(fade * 0.47)), lineWidth: 1.95)
            context.stroke(Path(ellipseIn: rect), with: .color(Ink.ripple.opacity(fade * 0.9)), lineWidth: 1.55)
        }
    }

    private static let skyline = Path { p in
        p.addLines([CGPoint(x: 496, y: 191), CGPoint(x: 603, y: 220), CGPoint(x: 713, y: 165),
                    CGPoint(x: 806, y: 202), CGPoint(x: 858, y: 182), CGPoint(x: 858, y: 0), CGPoint(x: 495, y: 0)])
        p.closeSubpath()
    }
}

#if DEBUG
#Preview("Filigree · narrow cards") {
    VStack(spacing: DirectionSpacing.cardGap) {
        ForEach(FiligreeScene.allCases, id: \.self) { scene in
            FiligreeLandscape(scene: scene, seconds: 3.75)
                .frame(width: 280, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
        }
    }
    .preferredColorScheme(.light)
}
#endif
