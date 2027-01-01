import SwiftUI

/// The clock is scoped to the illustration. Values and controls above it never update per frame.
struct TrainingLandscape: View {
    var paused = false
    @State private var entered = false
    @Environment(\.directionPageVisible) private var pageVisible

    var body: some View {
        DirectionSceneClock(stopped: paused) { elapsed, still in
            TrainingLandscapeFrame(seconds: still ? 3 : elapsed, settled: entered)
                .onChange(of: still, initial: true) { _, stop in
                    if stop { entered = true }
                }
        }
        .onChange(of: pageVisible) { _, visible in
            if !visible { entered = true }
        }
        .onDisappear { entered = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct TrainingLandscapeFrame: View {
    let seconds: Double
    var settled = false

    var sunY: Double {
        if settled { return 44 }
        let remaining = 1 - DirectionMotion.Reveal.unit(seconds / 1.6)
        return 44 + 36 * remaining * remaining * remaining
    }

    var cloudX: Double { -13 + 13 * cos(seconds * 0.55) }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            // Project the corners onto the reference 155° gradient axis.
            let angle = CGFloat.pi * 25 / 180
            let half = (size.width * sin(angle) + size.height * cos(angle)) / 2
            let dx = half * sin(angle)
            let dy = half * cos(angle)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                TrainingPanoramaPalette.sky,
                startPoint: CGPoint(x: size.width / 2 - dx, y: size.height / 2 - dy),
                endPoint: CGPoint(x: size.width / 2 + dx, y: size.height / 2 + dy)
            ))
            let sx = size.width / 350
            let sy = size.height / 201
            context.scaleBy(x: sx, y: sy)
            var sky = context
            sky.translateBy(x: 259, y: sunY)
            sky.scaleBy(x: 1, y: min(1, sx / sy))
            sky.fill(Self.sun, with: .color(TrainingPanoramaPalette.sun))
            var clouds = context
            clouds.translateBy(x: cloudX, y: 0)
            clouds.fill(Self.clouds, with: .color(DirectionColor.pure.opacity(0.8)))
            context.fill(Self.far, with: .color(TrainingPanoramaPalette.distant))
            context.fill(Self.mid, with: .color(TrainingPanoramaPalette.peaks))
            context.fill(Self.hills, with: .color(TrainingPanoramaPalette.hills))
            context.fill(Self.track, with: .color(TrainingPanoramaPalette.surface))
            context.stroke(Self.lanes, with: .color(TrainingPanoramaPalette.lanes), lineWidth: 1.6)
            context.stroke(Self.line, with: .color(TrainingPanoramaPalette.line), lineWidth: 3)
        }.clipped()
    }

    private static let sun = Path(ellipseIn: CGRect(x: -23, y: -23, width: 46, height: 46))
    private static let clouds = Path { p in
        p.move(to: CGPoint(x: 174, y: 43))
        p.addQuadCurve(to: CGPoint(x: 187, y: 34), control: CGPoint(x: 177, y: 32))
        p.addQuadCurve(to: CGPoint(x: 214, y: 34), control: CGPoint(x: 200, y: 9))
        p.addQuadCurve(to: CGPoint(x: 230, y: 43), control: CGPoint(x: 227, y: 33))
        p.closeSubpath()
        p.move(to: CGPoint(x: 289, y: 30))
        p.addQuadCurve(to: CGPoint(x: 301, y: 24), control: CGPoint(x: 293, y: 22))
        p.addQuadCurve(to: CGPoint(x: 321, y: 24), control: CGPoint(x: 311, y: 5))
        p.addQuadCurve(to: CGPoint(x: 336, y: 30), control: CGPoint(x: 332, y: 22))
        p.closeSubpath()
    }
    private static let far = Path { p in
        p.addLines([CGPoint(x: 82, y: 187), CGPoint(x: 174, y: 96), CGPoint(x: 201, y: 107),
                    CGPoint(x: 264, y: 60), CGPoint(x: 313, y: 98), CGPoint(x: 350, y: 67),
                    CGPoint(x: 350, y: 201), CGPoint(x: 82, y: 201)])
        p.closeSubpath()
    }
    private static let mid = Path { p in
        p.addLines([CGPoint(x: 60, y: 196), CGPoint(x: 195, y: 119), CGPoint(x: 218, y: 124),
                    CGPoint(x: 257, y: 98), CGPoint(x: 310, y: 118), CGPoint(x: 350, y: 86),
                    CGPoint(x: 350, y: 201), CGPoint(x: 60, y: 201)])
        p.closeSubpath()
    }
    private static let hills = Path { p in
        p.move(to: CGPoint(x: 0, y: 166))
        p.addQuadCurve(to: CGPoint(x: 200, y: 146), control: CGPoint(x: 112, y: 189))
        p.addQuadCurve(to: CGPoint(x: 350, y: 128), control: CGPoint(x: 288, y: 103))
        p.addLine(to: CGPoint(x: 350, y: 201))
        p.addLine(to: CGPoint(x: 0, y: 201))
        p.closeSubpath()
    }
    private static let track = Path { p in
        p.move(to: CGPoint(x: 0, y: 184))
        p.addQuadCurve(to: CGPoint(x: 350, y: 151), control: CGPoint(x: 120, y: 139))
        p.addLine(to: CGPoint(x: 350, y: 201))
        p.addLine(to: CGPoint(x: 0, y: 201))
        p.closeSubpath()
    }
    private static let lanes = Path { p in
        p.move(to: CGPoint(x: 30, y: 201))
        p.addQuadCurve(to: CGPoint(x: 350, y: 163), control: CGPoint(x: 173, y: 155))
        p.move(to: CGPoint(x: 165, y: 201))
        p.addQuadCurve(to: CGPoint(x: 350, y: 175), control: CGPoint(x: 243, y: 172))
        p.move(to: CGPoint(x: 260, y: 201))
        p.addQuadCurve(to: CGPoint(x: 350, y: 190), control: CGPoint(x: 293, y: 191))
    }
    private static let line = Path { p in
        p.move(to: CGPoint(x: 134, y: 201))
        p.addQuadCurve(to: CGPoint(x: 350, y: 171), control: CGPoint(x: 218, y: 165))
    }
}

#Preview {
    TrainingLandscape()
        .frame(width: 350, height: 170)
        .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner))
        .directionPresented()
}
