import SwiftUI

/// The four subpaths of the generated SVG, back in its original viewBox. The R's control points are also
/// the destinations of the ring morph, so the still and the animation share one source of truth.
enum DirectionRevealGeometry {
    static let letters = glyphs(in: DirectionWordmark().path(in: CGRect(x: 9, y: 15, width: 284, height: 67)))

    static func glyphs(in wordmark: Path) -> [Path] {
        var paths: [Path] = []
        var path = Path()
        wordmark.forEach { element in
            switch element {
            case .move(let point): path.move(to: point)
            case .line(let point): path.addLine(to: point)
            case .quadCurve(let point, let control): path.addQuadCurve(to: point, control: control)
            case .curve(let point, let first, let second): path.addCurve(to: point, control1: first, control2: second)
            case .closeSubpath:
                path.closeSubpath()
                paths.append(path)
                path = Path()
            }
        }
        return paths
    }

    private static let angles = [110, 180, 270, 337, 403, 470, 470, 410, 375, 351, 326, 270, 187, 110].map { Double($0) * .pi / 180 }

    private static func ring(_ a: Double, _ r: Double) -> CGPoint {
        CGPoint(x: 48 + cos(a) * r, y: 48.5 + sin(a) * r)
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    /// ryft-motion.js morph(t, spin). Straight segments become cubics at thirds, except the radial join at 6.
    static func morph(_ t: Double, spin: Double) -> Path {
        if t >= 1 { return letters[0] }
        let ang = angles.map { $0 + spin }
        var path = Path()
        var previous = CGPoint.zero
        var i = 0
        func pair(_ from: CGPoint, _ to: CGPoint) -> CGPoint {
            let p = mix(from, to, t)
            return CGPoint(x: (p.x * 1000).rounded() / 1000, y: (p.y * 1000).rounded() / 1000)
        }
        func curve(_ end: CGPoint, _ first: CGPoint, _ second: CGPoint) {
            let a = ang[i - 1]
            let b = ang[i]
            let r = i > 5 ? 18.0 : 34.0
            let p = ring(a, r)
            let q = ring(b, r)
            let w = 4 * r / 3 * tan((b - a) / 4)
            let c1 = CGPoint(x: p.x - w * sin(a), y: p.y + w * cos(a))
            let c2 = CGPoint(x: q.x + w * sin(b), y: q.y - w * cos(b))
            path.addCurve(to: pair(q, end), control1: pair(c1, first), control2: pair(c2, second))
        }
        letters[0].forEach { element in
            switch element {
            case .move(let p):
                path.move(to: pair(ring(ang[0], 34), p))
                previous = p
            case .line(let p):
                if i == 6 {
                    path.addLine(to: pair(ring(ang[i], 18), p))
                } else {
                    curve(p, mix(previous, p, 1.0 / 3), mix(previous, p, 2.0 / 3))
                }
                previous = p
            case .curve(let p, let first, let second):
                curve(p, first, second)
                previous = p
            case .closeSubpath: path.closeSubpath()
            case .quadCurve: break // Only F has quadratic segments.
            }
            i += 1
        }
        return path
    }
}

/// A sample of the short form. The source's ring beat scales to the configured entrance.
struct DirectionRevealFrame {
    private typealias Motion = DirectionMotion.Reveal
    let elapsed: Double
    let reduced: Bool
    private var beat: Double { elapsed / Motion.rings * 0.68 }
    var fold: Double { reduced ? 1 : Motion.fold(elapsed) }
    var spread: Double { reduced ? 1 : Motion.spread(elapsed) }
    var entrance: Double { Motion.entrance(elapsed, reduced: reduced) }
    var arcOpacity: Double { reduced ? 0 : Motion.step(0, 0.055, beat) * (1 - Motion.step(0.50, 0.675, beat)) }
    func letter(_ index: Int) -> Double { reduced ? 1 : Motion.letter(index, at: elapsed) }

    private static let strokes = [DirectionColor.carbon, DirectionColor.muted, DirectionColor.carbon]

    private func rings(_ context: GraphicsContext) {
        let start = Double.pi * (-0.6 + 1.35 * Motion.ease(beat / 0.82))
        let enter = Motion.ease((beat + 0.05) / 0.55)
        let width = 11.8 + 9 * Motion.step(0.425, 0.65, beat)
        for (index, color) in Self.strokes.enumerated() {
            let i = Double(index)
            let u = Motion.unit((beat + 0.03 - i * 0.054) / 0.64)
            guard u > 0 else { continue }
            let radius = (57 - i * 15.3) * (0.87 + 0.13 * enter) + (i - 1) * 15.3 * Motion.step(0.375, 0.68, beat)
            let angle = start + 0.64 * i
            var path = Path()
            path.addRelativeArc(center: .zero, radius: radius, startAngle: .radians(angle), delta: .radians(2 * .pi * Motion.sweep(u)))
            var arc = context
            arc.opacity *= min(1, u * 7) * arcOpacity
            arc.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }
    }

    func canvasTransform(size: CGSize) -> CGAffineTransform {
        let unit = min(size.width, size.height) / 430
        return CGAffineTransform(translationX: size.width / 2, y: size.height * 0.492).scaledBy(x: unit, y: unit)
    }

    /// All glyphs share the source viewBox. Only the wipe and the short slide are local to Y, F and T.
    func wordTransform(glyph: Int) -> CGAffineTransform {
        let slide = glyph == 0 ? 0 : 1 - letter(glyph - 1)
        let size = 1.6 - 0.6 * spread + 0.056 * sin(.pi * fold) + 0.025 * sin(.pi * spread)
        return CGAffineTransform(translationX: -103 * spread - 15 * slide, y: 4 * slide)
            .scaledBy(x: size, y: size)
            .translatedBy(x: -48, y: -48.5)
    }

    private func word(_ context: GraphicsContext) {
        let active = reduced ? 1 : Motion.step(0.46, 0.625, beat)
        guard active > 0 else { return }
        var mark = context
        mark.concatenate(wordTransform(glyph: 0))
        mark.opacity *= active
        mark.fill(DirectionRevealGeometry.morph(fold, spin: -0.64 * (1 - fold)), with: .color(DirectionColor.carbon))
        for (index, offset) in [93.0, 143.0, 221.0].enumerated() {
            let u = letter(index)
            guard u > 0 else { continue }
            var glyph = context
            glyph.concatenate(wordTransform(glyph: index + 1))
            glyph.opacity *= Motion.step(0.05, 0.63, u)
            if u < 1 {
                var clip = Path()
                clip.addLines([CGPoint(x: -2, y: 8), CGPoint(x: -2 + 105 * u, y: 8),
                               CGPoint(x: -32 + 105 * u, y: 86), CGPoint(x: -32, y: 86)])
                clip.closeSubpath()
                glyph.clip(to: clip.offsetBy(dx: offset, dy: 0))
            }
            glyph.fill(DirectionRevealGeometry.letters[index + 1], with: .color(DirectionColor.carbon))
        }
    }

    /// Clear the word before revealing a possible centred splash tile. Keep drawing even on a very early tap.
    func opacities(exit: Double, overSplash: Bool) -> (word: Double, ground: Double) {
        let opacity = Motion.exitOpacity(exit, overSplash: overSplash)
        return (opacity.word * (reduced ? entrance : 1), opacity.ground)
    }

    func draw(_ context: inout GraphicsContext, size: CGSize, cloud: Color, exit: Double, overSplash: Bool) {
        let rect = Path(CGRect(origin: .zero, size: size))
        let opacity = opacities(exit: exit, overSplash: overSplash)
        // The system launch surface continues through both variants and fades directly into the root.
        context.fill(rect, with: .color(cloud.opacity(opacity.ground)))
        context.opacity = opacity.word
        context.concatenate(canvasTransform(size: size))
        if arcOpacity > 0 { rings(context) }
        word(context)
    }
}
