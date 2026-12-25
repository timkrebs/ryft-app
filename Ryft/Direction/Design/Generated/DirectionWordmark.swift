// Regenerate with make direction-icons.
import SwiftUI

struct DirectionWordmark: Shape {
    static let size = CGSize(width: 263, height: 60)

    // SVG order. The counter winds opposite to the bowl, the leg overlaps it in the same direction.
    static let paths: [Path] = [
        Path { path in
            path.move(to: CGPoint(x: 0, y: 60))
            path.addLine(to: CGPoint(x: 13, y: 0))
            path.addLine(to: CGPoint(x: 52, y: 0))
            path.addCurve(to: CGPoint(x: 72, y: 24), control1: CGPoint(x: 68, y: 0), control2: CGPoint(x: 76, y: 10))
            path.addCurve(to: CGPoint(x: 44, y: 42), control1: CGPoint(x: 69, y: 37), control2: CGPoint(x: 58, y: 42))
            path.addLine(to: CGPoint(x: 32, y: 42))
            path.addLine(to: CGPoint(x: 20, y: 60))
            path.closeSubpath()
            path.move(to: CGPoint(x: 24, y: 34))
            path.addLine(to: CGPoint(x: 31, y: 25))
            path.addLine(to: CGPoint(x: 47, y: 25))
            path.addCurve(to: CGPoint(x: 49, y: 15), control1: CGPoint(x: 56, y: 25), control2: CGPoint(x: 58, y: 15))
            path.addLine(to: CGPoint(x: 28, y: 15))
            path.closeSubpath()
        },
        Path { path in
            path.move(to: CGPoint(x: 75, y: 0))
            path.addLine(to: CGPoint(x: 96, y: 0))
            path.addLine(to: CGPoint(x: 103, y: 21))
            path.addLine(to: CGPoint(x: 120, y: 0))
            path.addLine(to: CGPoint(x: 143, y: 0))
            path.addLine(to: CGPoint(x: 110, y: 39))
            path.addLine(to: CGPoint(x: 105.45, y: 60))
            path.addLine(to: CGPoint(x: 86, y: 60))
            path.addLine(to: CGPoint(x: 90.55, y: 39))
            path.closeSubpath()
        },
        Path { path in
            path.move(to: CGPoint(x: 146, y: 0))
            path.addLine(to: CGPoint(x: 201, y: 0))
            path.addLine(to: CGPoint(x: 197.75, y: 15))
            path.addLine(to: CGPoint(x: 162, y: 15))
            path.addLine(to: CGPoint(x: 160.05, y: 24))
            path.addLine(to: CGPoint(x: 190, y: 24))
            path.addLine(to: CGPoint(x: 186.8, y: 39))
            path.addLine(to: CGPoint(x: 156.8, y: 39))
            path.addLine(to: CGPoint(x: 152.25, y: 60))
            path.addLine(to: CGPoint(x: 133, y: 60))
            path.closeSubpath()
        },
        Path { path in
            path.move(to: CGPoint(x: 205, y: 0))
            path.addLine(to: CGPoint(x: 263, y: 0))
            path.addLine(to: CGPoint(x: 259.75, y: 15))
            path.addLine(to: CGPoint(x: 240.5, y: 15))
            path.addLine(to: CGPoint(x: 230.75, y: 60))
            path.addLine(to: CGPoint(x: 211.25, y: 60))
            path.addLine(to: CGPoint(x: 221, y: 15))
            path.addLine(to: CGPoint(x: 201.75, y: 15))
            path.closeSubpath()
        },
        Path { path in
            path.move(to: CGPoint(x: 31, y: 25))
            path.addLine(to: CGPoint(x: 49, y: 25))
            path.addLine(to: CGPoint(x: 71, y: 60))
            path.addLine(to: CGPoint(x: 49, y: 60))
            path.addLine(to: CGPoint(x: 35, y: 37))
            path.addQuadCurve(to: CGPoint(x: 24, y: 34), control: CGPoint(x: 29, y: 29))
            path.closeSubpath()
        },
    ]

    static let letters: [Path] = {
        var r = paths[0]
        r.addPath(paths[4])
        return [r, paths[1], paths[2], paths[3]]
    }()

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for part in Self.paths { path.addPath(part) }
        let transform = CGAffineTransform(a: rect.width / 263, b: 0, c: 0, d: rect.height / 60,
                                          tx: rect.minX, ty: rect.minY)
        return path.applying(transform)
    }
}
