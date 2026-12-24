import SwiftUI

/// The signal is decorative. Its rhythm is independent of every measurement.
struct DirectionFocusSignal: View {
    let metric: DirectionFocusMetric
    let seconds: Double

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 166, size.height / 109)
            guard scale > 0 else { return }
            context.translateBy(x: size.width / 2, y: size.height / 2 + 0.5 * scale)
            context.scaleBy(x: scale, y: scale)
            let pose = Pose(metric: metric, seconds: seconds)
            for index in 0..<Pose.ringCount {
                let ring = pose.ring(index)
                var layer = context
                layer.rotate(by: .degrees(ring.angle))
                let bounds = CGRect(x: -ring.rx, y: -ring.ry, width: 2 * ring.rx, height: 2 * ring.ry)
                layer.stroke(Path(ellipseIn: bounds), with: .color(DirectionFocusPalette.ring.opacity(ring.opacity)), lineWidth: 1.1)
            }
            context.fill(Self.disc, with: .color(DirectionFocusPalette.disc))
            drawSymbol(&context, pose: pose)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawSymbol(_ context: inout GraphicsContext, pose: Pose) {
        if metric == .sleep {
            context.translateBy(x: 0, y: 2.8 * pose.wave)
            context.rotate(by: .degrees(-8 * pose.wave))
        }
        context.scaleBy(x: pose.scale, y: pose.scale)
        context.translateBy(x: -83, y: -55)
        let outline = GraphicsContext.Shading.color(DirectionFocusPalette.outline)
        switch metric {
        case .hrv:
            context.stroke(Self.pulse, with: outline, style: Self.stroke)
            // The polyline measures 9 + 13 + 25 + 13 + 9 points, normalised to 100 in the SVG.
            let unit: CGFloat = 69.0 / 100
            let dash = StrokeStyle(lineWidth: 3.3, lineCap: .round, lineJoin: .round,
                                   dash: [17 * unit, 110 * unit], dashPhase: (18 - 182 * pose.phase) * unit)
            let opacity = min(1, 12 * pose.phase, 12 * (1 - pose.phase))
            context.stroke(Self.pulse, with: .color(DirectionFocusPalette.tracer.opacity(opacity)), style: dash)
        case .rhr:
            context.stroke(Self.heart, with: outline, style: Self.stroke)
        case .sleep:
            context.stroke(Self.moon, with: outline, style: Self.stroke)
            context.fill(Self.stars, with: .color(DirectionFocusPalette.stars.opacity(0.52 + 0.47 * cos(pose.angle))))
        case .spo2:
            context.stroke(Self.drop, with: outline, style: Self.stroke)
            context.fill(Self.water(pose), with: .color(DirectionFocusPalette.water.opacity(0.34 - 0.16 * pose.wave)))
        }
    }

    struct Ring: Equatable {
        let rx: Double
        let ry: Double
        let angle: Double
        let opacity: Double
    }

    struct Pose {
        static let ringCount = 15
        let phase: Double
        let angle: Double
        let wave: Double
        let scale: Double
        private let orbit: Double
        private let offset: Double
        private let width: Double

        init(metric: DirectionFocusMetric, seconds: Double) {
            let time = max(0, seconds).truncatingRemainder(dividingBy: 6)
            let period: Double
            switch metric {
            case .hrv: (period, offset, width) = (2, 0.30, 0.105)
            case .rhr: (period, offset, width) = (1.5, 0.23, 0.115)
            case .sleep: (period, offset, width) = (6, 0.10, 0.26)
            case .spo2: (period, offset, width) = (3, 0.40, 0.18)
            }
            orbit = time * 2 * .pi / 6
            let p = (time / period).truncatingRemainder(dividingBy: 1)
            phase = p
            angle = p * 2 * .pi
            wave = sin(angle)
            func peak(_ center: Double, _ spread: Double) -> Double {
                let distance = (p - center) / spread
                return exp(-distance * distance)
            }
            switch metric {
            case .hrv: scale = 1 + 0.08 * peak(0.31, 0.09)
            case .rhr:
                let beat = peak(0.23, 0.055) + 0.62 * peak(0.405, 0.065)
                scale = 1 + 0.16 * beat - 0.03 * peak(0.32, 0.055)
            case .sleep: scale = 0.95 + 0.045 * wave
            case .spo2: scale = 1 - 0.045 * wave
            }
        }

        func ring(_ index: Int) -> Ring {
            let j = Double(index)
            let radius = j / Double(Self.ringCount)
            let delta = phase - 0.58 * radius - offset
            let distance = (delta - delta.rounded()) / width
            let strength = exp(-distance * distance)
            return Ring(rx: 28 + 4.4 * j + strength * (1.9 + 2 * radius),
                        ry: 27 + 2.7 * j + 1.6 * strength,
                        angle: -2 * j + sin(orbit + 2 * radius) * j * 0.46,
                        opacity: (0.36 + 0.60 * strength) * pow(1 - radius, 1.26))
        }
    }
}

private extension DirectionFocusSignal {
    static let disc = Path(ellipseIn: CGRect(x: -25, y: -25, width: 50, height: 50))
    static let stroke = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
    static let pulse = Path { path in
        path.addLines([CGPoint(x: 66, y: 54), CGPoint(x: 75, y: 54), CGPoint(x: 80, y: 42),
                       CGPoint(x: 87, y: 66), CGPoint(x: 92, y: 54), CGPoint(x: 101, y: 54)])
    }
    static let heart = Path { path in
        path.move(to: CGPoint(x: 83, y: 69))
        path.addCurve(to: CGPoint(x: 65, y: 47), control1: CGPoint(x: 79, y: 65), control2: CGPoint(x: 65, y: 57))
        path.addQuadCurve(to: CGPoint(x: 83, y: 44), control: CGPoint(x: 67, y: 33))
        path.addQuadCurve(to: CGPoint(x: 101, y: 47), control: CGPoint(x: 98, y: 33))
        path.addCurve(to: CGPoint(x: 83, y: 69), control1: CGPoint(x: 101, y: 57), control2: CGPoint(x: 87, y: 66))
        path.closeSubpath()
    }
    static let moon = Path { path in
        // The two SVG arcs join at (89,38) and (100,59).
        path.addRelativeArc(center: CGPoint(x: 83.705206, y: 54.154416), radius: 17,
                            startAngle: .radians(-1.254069), delta: .radians(-4.740074))
        path.addRelativeArc(center: CGPoint(x: 104.020114, y: 43.513274), radius: 16,
                            startAngle: .radians(1.824775), delta: .radians(1.668608))
        path.closeSubpath()
    }
    static let stars = Path { path in
        path.addLines([CGPoint(x: 97, y: 34), CGPoint(x: 98.5, y: 39), CGPoint(x: 103.5, y: 40.5), CGPoint(x: 98.5, y: 42),
                       CGPoint(x: 97, y: 47), CGPoint(x: 95.5, y: 42), CGPoint(x: 90.5, y: 40.5), CGPoint(x: 95.5, y: 39)])
        path.closeSubpath()
        path.move(to: CGPoint(x: 88, y: 46))
        path.addLines([CGPoint(x: 88, y: 46), CGPoint(x: 89, y: 49), CGPoint(x: 92, y: 50), CGPoint(x: 89, y: 51),
                       CGPoint(x: 88, y: 54), CGPoint(x: 87, y: 51), CGPoint(x: 84, y: 50), CGPoint(x: 87, y: 49)])
        path.closeSubpath()
    }
    static let drop = Path { path in
        path.move(to: CGPoint(x: 83, y: 35))
        path.addQuadCurve(to: CGPoint(x: 69, y: 57), control: CGPoint(x: 69, y: 52))
        path.addRelativeArc(center: CGPoint(x: 83, y: 57), radius: 14, startAngle: .degrees(180), delta: .degrees(-180))
        path.addQuadCurve(to: CGPoint(x: 83, y: 35), control: CGPoint(x: 97, y: 52))
        path.closeSubpath()
        path.move(to: CGPoint(x: 75, y: 56))
        path.addQuadCurve(to: CGPoint(x: 81, y: 64), control: CGPoint(x: 75, y: 63))
    }

    static func water(_ pose: Pose) -> Path {
        let y = 56 + 4 * pose.wave
        let crest = 5 * cos(pose.angle)
        return Path { path in
            path.move(to: CGPoint(x: 72, y: y))
            path.addQuadCurve(to: CGPoint(x: 83, y: y), control: CGPoint(x: 78, y: y + crest))
            path.addQuadCurve(to: CGPoint(x: 94, y: y), control: CGPoint(x: 88, y: y - crest))
            path.addQuadCurve(to: CGPoint(x: 83, y: 68), control: CGPoint(x: 94, y: 68))
            path.addQuadCurve(to: CGPoint(x: 72, y: y), control: CGPoint(x: 72, y: 68))
            path.closeSubpath()
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        ForEach(DirectionFocusMetric.allCases, id: \.self) { metric in
            DirectionFocusSignal(metric: metric, seconds: 0.61).frame(width: 166, height: 109)
        }
    }
    .background(DirectionColor.pure)
    .directionPresented()
}
