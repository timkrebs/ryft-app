import SwiftUI

/// The two alternating CSS tracks in the 350 × 166 reference, both driven by one foreground clock.
struct HealthLakeMotion: Equatable {
    let clouds: Double
    let reflections: Double

    init(seconds: Double) {
        let time = seconds.isFinite ? max(0, seconds) : 0
        func drift(_ halfPeriod: Double) -> Double {
            let phase = time.truncatingRemainder(dividingBy: halfPeriod * 2) / halfPeriod
            return UnitCurve.easeInOut.value(at: phase > 1 ? 2 - phase : phase)
        }
        clouds = -18 * (1 - drift(12))
        reflections = -18 * drift(6)
    }
}

/// Retain elapsed foreground time across sheets and tab changes without running a catch-up animation.
struct HealthLakeClock {
    private var elapsed = Duration.zero
    private var started: ContinuousClock.Instant?

    mutating func setRunning(_ running: Bool, at now: ContinuousClock.Instant) {
        if running {
            if started == nil { started = now }
        } else if let started {
            elapsed += started.duration(to: now)
            self.started = nil
        }
    }

    func seconds(at now: ContinuousClock.Instant) -> Double {
        (elapsed + (started?.duration(to: now) ?? .zero)) / .seconds(1)
    }
}

private enum LakePaths {
    private static func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    static let sun = Path(ellipseIn: CGRect(x: 212, y: 20, width: 50, height: 50))
    static let clouds = Path { p in
        p.move(to: CGPoint(x: 142, y: 39))
        p.addQuadCurve(to: CGPoint(x: 155, y: 32), control: CGPoint(x: 148, y: 29))
        p.addQuadCurve(to: CGPoint(x: 180, y: 32), control: CGPoint(x: 165, y: 11))
        p.addQuadCurve(to: CGPoint(x: 194, y: 39), control: CGPoint(x: 190, y: 30))
        p.closeSubpath()
        p.move(to: CGPoint(x: 270, y: 27))
        p.addQuadCurve(to: CGPoint(x: 282, y: 21), control: CGPoint(x: 273, y: 19))
        p.addQuadCurve(to: CGPoint(x: 302, y: 21), control: CGPoint(x: 292, y: 3))
        p.addQuadCurve(to: CGPoint(x: 315, y: 27), control: CGPoint(x: 310, y: 19))
        p.closeSubpath()
    }
    static let distant = polygon([(108, 104), (170, 61), (199, 73), (239, 49), (267, 65), (321, 36), (360, 56), (360, 119)])
    static let middle = polygon([(129, 110), (179, 78), (212, 85), (275, 59), (317, 74), (350, 53), (350, 113)])
    static let near = Path { p in
        p.move(to: CGPoint(x: 0, y: 99))
        p.addQuadCurve(to: CGPoint(x: 159, y: 103), control: CGPoint(x: 79, y: 94))
        p.addLine(to: CGPoint(x: 216, y: 107))
        p.addLine(to: CGPoint(x: 350, y: 75))
        p.addLine(to: CGPoint(x: 350, y: 123))
        p.addLine(to: CGPoint(x: 0, y: 123))
        p.closeSubpath()
    }
    static let lake = Path(CGRect(x: 0, y: 105, width: 350, height: 61))
    static let water = Path { p in
        p.move(to: CGPoint(x: 0, y: 115))
        p.addQuadCurve(to: CGPoint(x: 205, y: 113), control: CGPoint(x: 93, y: 100))
        p.addQuadCurve(to: CGPoint(x: 365, y: 115), control: CGPoint(x: 317, y: 126))
        p.addLine(to: CGPoint(x: 365, y: 166))
        p.addLine(to: CGPoint(x: 0, y: 166))
        p.closeSubpath()
    }
    static let reflections = Path { p in
        let lines: [(CGFloat, CGFloat, CGFloat)] = [
            (119, 137, 61), (175, 122, 40), (192, 111, 42), (204, 131, 30),
            (115, 154, 89), (66, 146, 68), (288, 115, 59), (186, 145, 36)
        ]
        for (x, y, length) in lines {
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + length, y: y))
        }
    }
    static let trees = Path { p in
        let tree = polygon([
            (0, -76), (-14, -42), (-9, -42), (-19, -24), (-11, -24), (-22, -6), (-3, -6), (-3, 0),
            (3, 0), (3, -6), (22, -6), (11, -24), (19, -24), (9, -42), (14, -42)
        ])
        for i in 0..<4 {
            let scale = 0.6 + CGFloat(i) * 0.16
            let x: CGFloat = [299, 314, 331, 346][i]
            p.addPath(tree, transform: CGAffineTransform(translationX: x, y: 101).scaledBy(x: scale, y: scale))
        }
    }
    static let bank = Path { p in
        p.move(to: CGPoint(x: 0, y: 127))
        p.addQuadCurve(to: CGPoint(x: 183, y: 166), control: CGPoint(x: 66, y: 130))
        p.addLine(to: CGPoint(x: 0, y: 166))
        p.closeSubpath()
        p.move(to: CGPoint(x: 190, y: 166))
        p.addQuadCurve(to: CGPoint(x: 256, y: 141), control: CGPoint(x: 212, y: 140))
        p.addQuadCurve(to: CGPoint(x: 350, y: 127), control: CGPoint(x: 322, y: 142))
        p.addLine(to: CGPoint(x: 350, y: 166))
        p.closeSubpath()
    }
    static let grass = Path { p in
        p.move(to: CGPoint(x: 201, y: 159))
        p.addQuadCurve(to: CGPoint(x: 274, y: 140), control: CGPoint(x: 221, y: 137))
        p.addLine(to: CGPoint(x: 328, y: 138))
        p.addQuadCurve(to: CGPoint(x: 201, y: 159), control: CGPoint(x: 274, y: 151))
    }
    static let birds = Path { p in
        p.move(to: CGPoint(x: 191, y: 48))
        p.addLine(to: CGPoint(x: 197, y: 51))
        p.addLine(to: CGPoint(x: 202, y: 46))
        p.move(to: CGPoint(x: 259, y: 24))
        p.addLine(to: CGPoint(x: 265, y: 27))
        p.addLine(to: CGPoint(x: 270, y: 22))
    }
}

struct HealthLakeScene: View {
    private typealias Paint = HealthLakePalette
    let seconds: Double

    var body: some View {
        Canvas { context, size in
            let drift = HealthLakeMotion(seconds: seconds)
            context.scaleBy(x: size.width / 350, y: size.height / 166)
            context.fill(LakePaths.sun, with: .color(Paint.sun))
            var sky = context
            sky.translateBy(x: drift.clouds, y: 0)
            sky.fill(LakePaths.clouds, with: .color(DirectionColor.pure.opacity(0.79)))
            context.fill(LakePaths.distant, with: .color(Paint.distant))
            context.fill(LakePaths.middle, with: .color(Paint.middle))
            context.fill(LakePaths.near, with: .color(Paint.near))
            context.fill(LakePaths.lake, with: .color(Paint.lake))
            context.fill(LakePaths.water, with: .color(Paint.water))
            var water = context
            water.translateBy(x: drift.reflections, y: 0)
            water.stroke(LakePaths.reflections, with: .color(Paint.ripple), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            context.fill(LakePaths.trees, with: .color(Paint.pines))
            context.fill(LakePaths.bank, with: .color(Paint.bank))
            context.fill(LakePaths.grass, with: .color(Paint.grass))
            context.stroke(LakePaths.birds, with: .color(Paint.birds), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        .background(LinearGradient(colors: [Paint.sky, Paint.horizon], startPoint: .top, endPoint: .init(x: 0.5, y: 0.64)))
        .clipped()
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Lake landscape") {
    HealthLakeScene(seconds: 2).frame(width: 350, height: 166).directionPresented()
}
#endif
