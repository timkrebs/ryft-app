import SwiftUI

struct ProfileCabinPhase: Equatable {
    let sunY: Double
    let clouds: Double
    let stars: Double

    init(seconds: Double, quiet: Bool) {
        let time = seconds.isFinite ? max(0, seconds) : 0
        func cycle(_ half: Double) -> Double {
            let phase = time.truncatingRemainder(dividingBy: 2 * half) / half
            return UnitCurve.easeInOut.value(at: phase <= 1 ? phase : 2 - phase)
        }
        sunY = quiet ? 50 : 50 + 29 * (1 - UnitCurve.easeOut.value(at: min(1, time / 1.65)))
        clouds = quiet ? 0 : -22 * cycle(9)
        stars = quiet ? 1 : 0.25 + 0.75 * cycle(3.2)
    }
}

/// Accumulate visible time only, even when the profile stays mounted behind a destination.
struct ProfileCabinClock {
    private var elapsed = Duration.zero
    private var start: ContinuousClock.Instant?

    mutating func setVisible(_ active: Bool, now: ContinuousClock.Instant) {
        if active {
            if start == nil { start = now }
        } else if let start {
            elapsed += start.duration(to: now)
            self.start = nil
        }
    }

    mutating func skipIntroduction() {
        elapsed = max(elapsed, .milliseconds(1650))
    }

    func seconds(_ now: ContinuousClock.Instant) -> Double {
        (elapsed + (start?.duration(to: now) ?? .zero)) / .seconds(1)
    }
}

/// Panorama.svg keeps its original 350 × 177 coordinate space, including the 163 pt crop.
private enum CabinPaths {
    static func lines(_ points: [(CGFloat, CGFloat)], closed: Bool = true) -> Path {
        Path { p in
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            if closed { p.closeSubpath() }
        }
    }

    static let sun = Path(ellipseIn: CGRect(x: 217, y: -29, width: 58, height: 58))
    static let mist = Path { p in
        p.move(to: CGPoint(x: 149, y: 49))
        p.addQuadCurve(to: CGPoint(x: 161, y: 43), control: CGPoint(x: 154, y: 40))
        p.addQuadCurve(to: CGPoint(x: 185, y: 43), control: CGPoint(x: 171, y: 24))
        p.addQuadCurve(to: CGPoint(x: 197, y: 49), control: CGPoint(x: 195, y: 41))
        p.closeSubpath()
        p.move(to: CGPoint(x: 271, y: 30))
        p.addQuadCurve(to: CGPoint(x: 282, y: 25), control: CGPoint(x: 275, y: 23))
        p.addQuadCurve(to: CGPoint(x: 303, y: 25), control: CGPoint(x: 294, y: 9))
        p.addQuadCurve(to: CGPoint(x: 314, y: 30), control: CGPoint(x: 310, y: 23))
        p.closeSubpath()
    }
    static let stars = Path { p in
        let crosses: [(CGFloat, CGFloat, CGFloat)] = [(217, 21, 4), (330, 45, 5), (173, 18, 3)]
        for (x, y, radius) in crosses {
            p.move(to: CGPoint(x: x - radius, y: y))
            p.addLine(to: CGPoint(x: x + radius, y: y))
            p.move(to: CGPoint(x: x, y: y - radius))
            p.addLine(to: CGPoint(x: x, y: y + radius))
        }
    }
    static let distant = lines([(20, 148), (170, 76), (202, 87), (259, 57), (284, 72), (350, 46), (350, 177), (0, 177)])
    static let peaks = lines([(0, 128), (134, 97), (195, 119), (286, 77), (351, 105), (351, 177), (0, 177)])
    static let hills = Path { p in
        p.move(to: CGPoint(x: 0, y: 124))
        p.addQuadCurve(to: CGPoint(x: 180, y: 134), control: CGPoint(x: 85, y: 100))
        p.addQuadCurve(to: CGPoint(x: 350, y: 100), control: CGPoint(x: 253, y: 102))
        p.addLine(to: CGPoint(x: 350, y: 177))
        p.addLine(to: CGPoint(x: 0, y: 177))
        p.closeSubpath()
    }
    static let wall = lines([(270, 114), (270, 86), (295, 62), (321, 86), (321, 110)])
    static let roof = lines([(265, 89), (295, 59), (326, 89)], closed: false)
    static let light = Path { p in
        p.addRect(CGRect(x: 281, y: 89, width: 13, height: 13))
        p.addRect(CGRect(x: 302, y: 89, width: 8, height: 8))
    }
    static let trees = Path { p in
        let tree = lines([(0, -57), (-13, -24), (-7, -24), (-19, -3), (-2, -3), (-2, 2),
                          (2, 2), (2, -3), (19, -3), (7, -24), (13, -24)])
        let group: [(CGFloat, CGFloat, CGFloat)] = [(165, 140, 0.7), (187, 140, 1), (207, 140, 0.65), (334, 115, 1.3), (348, 115, 1)]
        for (x, y, scale) in group {
            p.addPath(tree, transform: CGAffineTransform(translationX: x, y: y).scaledBy(x: scale, y: scale))
        }
    }
    static let ground = Path { p in
        p.move(to: CGPoint(x: 0, y: 147))
        p.addQuadCurve(to: CGPoint(x: 274, y: 147), control: CGPoint(x: 154, y: 120))
        p.addLine(to: CGPoint(x: 350, y: 107))
        p.addLine(to: CGPoint(x: 350, y: 177))
        p.addLine(to: CGPoint(x: 0, y: 177))
        p.closeSubpath()
    }
    static let path = Path { p in
        p.move(to: CGPoint(x: 160, y: 177))
        p.addQuadCurve(to: CGPoint(x: 350, y: 157), control: CGPoint(x: 237, y: 136))
    }
}

struct ProfileCabinScene: View {
    private typealias Paint = ProfileCabinPalette
    let phase: ProfileCabinPhase

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 350, y: size.height / 177)
            var sky = context
            sky.translateBy(x: 0, y: phase.sunY)
            sky.fill(CabinPaths.sun, with: .color(Paint.sun))
            var mist = context
            mist.translateBy(x: phase.clouds, y: 0)
            mist.fill(CabinPaths.mist, with: .color(Paint.mist.opacity(0.8)))
            context.stroke(CabinPaths.stars, with: .color(DirectionColor.pure.opacity(phase.stars)), lineWidth: 2)
            context.fill(CabinPaths.distant, with: .color(Paint.distant))
            context.fill(CabinPaths.peaks, with: .color(Paint.peaks))
            context.fill(CabinPaths.hills, with: .color(Paint.hills))
            context.fill(CabinPaths.wall, with: .color(Paint.wall))
            context.stroke(CabinPaths.roof, with: .color(Paint.roof), lineWidth: 6)
            context.fill(CabinPaths.light, with: .color(Paint.light))
            context.fill(CabinPaths.trees, with: .color(Paint.trees))
            context.fill(CabinPaths.ground, with: .color(Paint.ground))
            context.stroke(CabinPaths.path, with: .color(Paint.path), lineWidth: 3)
        }
        .background(LinearGradient(stops: Paint.sky, startPoint: .init(x: 0.3, y: 0), endPoint: .init(x: 0.7, y: 1)))
        .clipped()
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Cabin landscape") {
    ProfileCabinScene(phase: ProfileCabinPhase(seconds: 2, quiet: false))
        .frame(width: 350, height: 163).directionPresented()
}
#endif
