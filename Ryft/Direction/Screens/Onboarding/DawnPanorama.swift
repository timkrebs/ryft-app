import SwiftUI

struct DawnPanorama: View {
    let seconds: Double
    let quiet: Bool
    private typealias P = DawnPalette

    static func drift(_ time: Double, duration: Double) -> Double {
        13 * (1 - cos(.pi * time / duration))
    }

    var body: some View {
        Canvas { canvas, size in
            canvas.scaleBy(x: size.width / 380, y: size.height / 360)
            let rise = quiet ? 0 : 45 * pow(1 - min(1, max(0, seconds / 1.6)), 3)
            let sun = Path(ellipseIn: CGRect(x: 238, y: 114 + rise, width: 88, height: 88))
            canvas.fill(sun, with: .color(P.sun))
            let dx = quiet ? 0 : Self.drift(seconds, duration: 10)
            let birds = quiet ? 13 : 26 - Self.drift(seconds, duration: 7)
            canvas.fill(Self.clouds.offsetBy(dx: dx, dy: 0), with: .color(DirectionColor.pure.opacity(0.66)))
            canvas.stroke(Self.birds.offsetBy(dx: birds, dy: 0), with: .color(P.birds), lineWidth: 1.8)
            canvas.fill(Self.peaks, with: .color(P.peaks))
            canvas.fill(Self.snow, with: .color(DirectionColor.pure.opacity(0.68)))
            canvas.fill(Self.hills, with: .color(P.foothills))
            canvas.fill(Self.forest, with: .color(P.forest))
            canvas.fill(Self.lake, with: .color(P.trail.opacity(0.65)))
            canvas.stroke(Self.waves, with: .color(DirectionColor.pure.opacity(0.64)), lineWidth: 3)
            canvas.fill(Self.bank, with: .color(P.pine))
            canvas.fill(Self.pines, with: .color(P.pine))
            canvas.fill(Self.slope, with: .color(P.slope))
            canvas.fill(Self.trail, with: .color(P.trail))
        }
        .background(LinearGradient(gradient: P.sky, startPoint: .top, endPoint: .bottom))
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }

    private static let clouds = Path { p in
        p.move(to: CGPoint(x: 25, y: 168))
        p.addQuadCurve(to: CGPoint(x: 46, y: 159), control: CGPoint(x: 30, y: 158))
        p.addQuadCurve(to: CGPoint(x: 80, y: 158), control: CGPoint(x: 59, y: 132))
        p.addQuadCurve(to: CGPoint(x: 103, y: 168), control: CGPoint(x: 96, y: 156))
        p.closeSubpath()
        p.move(to: CGPoint(x: 284, y: 110))
        p.addQuadCurve(to: CGPoint(x: 296, y: 104), control: CGPoint(x: 289, y: 102))
        p.addQuadCurve(to: CGPoint(x: 317, y: 104), control: CGPoint(x: 305, y: 87))
        p.addQuadCurve(to: CGPoint(x: 331, y: 110), control: CGPoint(x: 327, y: 104))
        p.closeSubpath()
    }

    private static let birds = Path { p in
        p.move(to: CGPoint(x: 115, y: 154))
        p.addQuadCurve(to: CGPoint(x: 125, y: 159), control: CGPoint(x: 121, y: 153))
        p.addQuadCurve(to: CGPoint(x: 135, y: 152), control: CGPoint(x: 128, y: 153))
        p.move(to: CGPoint(x: 134, y: 141))
        p.addQuadCurve(to: CGPoint(x: 142, y: 145), control: CGPoint(x: 139, y: 140))
        p.addQuadCurve(to: CGPoint(x: 150, y: 140), control: CGPoint(x: 145, y: 140))
    }

    private static func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { p in
            p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            p.closeSubpath()
        }
    }

    private static let peaks = polygon([(0,225), (66,172), (95,190), (153,148), (207,195), (232,179),
                                        (283,212), (348,145), (380,167), (380,360), (0,360)])
    private static let snow = Path { p in
        p.addPath(polygon([(119,173), (153,148), (187,178), (156,165), (149,170), (142,165)]))
        p.addPath(polygon([(318,176), (348,145), (380,167), (353,159), (343,168), (338,164)]))
    }
    private static let hills = Path { p in
        p.move(to: CGPoint(x: 0, y: 179))
        p.addQuadCurve(to: CGPoint(x: 170, y: 241), control: CGPoint(x: 80, y: 199))
        for (x,y) in [(287,192), (306,199), (380,166), (380,360), (0,360)] {
            p.addLine(to: CGPoint(x: x, y: y))
        }
    }
    private static let forest = Path { p in
        p.move(to: CGPoint(x: 0, y: 202))
        p.addQuadCurve(to: CGPoint(x: 380, y: 201), control: CGPoint(x: 170, y: 280))
        p.addLine(to: CGPoint(x: 380, y: 360))
        p.addLine(to: CGPoint(x: 0, y: 360))
    }
    private static let lake = Path(CGRect(x: 0, y: 250, width: 380, height: 110))
    private static let waves = Path { p in
        for (x, y, width) in [(121,257,56), (245,264,65), (252,270,21), (52,271,45)] {
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y))
        }
    }
    private static let bank = Path { p in
        p.move(to: CGPoint(x: 0, y: 247))
        p.addQuadCurve(to: CGPoint(x: 220, y: 306), control: CGPoint(x: 77, y: 269))
        p.addLine(to: CGPoint(x: 380, y: 230))
        p.addLine(to: CGPoint(x: 380, y: 360))
        p.addLine(to: CGPoint(x: 0, y: 360))
    }
    private static let pines = Path { p in
        let tree = polygon([(0,-83), (-16,-43), (-8,-45), (-23,-17), (-12,-20), (-28,0),
                            (28,0), (12,-20), (23,-17), (8,-45), (16,-43)])
        let trees: [(CGFloat, CGFloat, CGFloat)] = [(2,258,1.2), (25,265,0.8), (48,272,1), (72,279,0.6),
                                                    (93,286,0.35), (305,281,0.55), (327,271,0.73), (351,261,1.3), (377,251,1)]
        for (x, y, s) in trees {
            p.addPath(tree, transform: CGAffineTransform(translationX: x, y: y).scaledBy(x: s, y: s))
        }
    }
    private static let slope = Path { p in
        p.move(to: CGPoint(x: 0, y: 295))
        p.addQuadCurve(to: CGPoint(x: 196, y: 292), control: CGPoint(x: 96, y: 263))
        p.addQuadCurve(to: CGPoint(x: 380, y: 277), control: CGPoint(x: 296, y: 321))
        p.addLine(to: CGPoint(x: 380, y: 360))
        p.addLine(to: CGPoint(x: 0, y: 360))
    }
    private static let trail = Path { p in
        p.move(to: CGPoint(x: 180, y: 287))
        p.addQuadCurve(to: CGPoint(x: 237, y: 302), control: CGPoint(x: 230, y: 290))
        p.addQuadCurve(to: CGPoint(x: 140, y: 360), control: CGPoint(x: 244, y: 314))
        p.addLine(to: CGPoint(x: 265, y: 360))
        p.addQuadCurve(to: CGPoint(x: 251, y: 298), control: CGPoint(x: 340, y: 322))
        p.addQuadCurve(to: CGPoint(x: 180, y: 287), control: CGPoint(x: 231, y: 290))
    }
}

#if DEBUG
#Preview {
    DawnPanorama(seconds: 2, quiet: true).directionPresented()
}
#endif
