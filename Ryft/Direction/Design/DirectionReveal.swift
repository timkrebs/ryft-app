import SwiftUI

/// A transparent drawing layer. LaunchHost owns the clock, cover, interruptions and handoff.
struct D3LogoCanvas: View {
    static let ink = DirectionColor.d3Ink
    static let warmWhite = DirectionColor.color(hex: 0xFAFAF7)
    private static let lime = DirectionColor.color(hex: 0xD3FA36)
    private static let inner = DirectionColor.color(hex: 0xBEE727)
    private static let outer = DirectionColor.color(hex: 0xB0D12B)
    private static let art = DirectionWordmark.size
    private static let word = DirectionWordmark().path(in: CGRect(origin: .zero, size: art))

    let timeline: D3Timeline
    let target: CGRect?

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let scale = D3Timeline.scale(in: size)
            let mark = timeline.mark(in: size, target: target)
            context.translateBy(x: size.width / 2, y: size.height / 2)
            if timeline.echo(1, below: true).opacity > 0 { echoes(context, scale: scale) }
            if timeline.gather == 1 {
                // Both the steady hold and the flight use the unmodified header art.
                context.translateBy(x: mark.center.x - size.width / 2, y: mark.center.y - size.height / 2)
                Self.place(&context, width: mark.width)
                context.fill(Self.word, with: .color(Self.ink))
            } else {
                assemble(context, width: mark.width, scale: scale)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func place(_ context: inout GraphicsContext, width: Double) {
        let factor = width / art.width
        context.scaleBy(x: factor, y: factor)
        context.translateBy(x: -art.width / 2, y: -art.height / 2)
    }

    private func echoes(_ context: GraphicsContext, scale: Double) {
        for below in [false, true] {
            for index in (1...5).reversed() {
                let echo = timeline.echo(index, below: below)
                guard echo.opacity > 0 else { continue }
                var copy = context
                copy.opacity = echo.opacity
                copy.translateBy(x: scale * echo.dx, y: scale * echo.dy)
                Self.place(&copy, width: scale * echo.width)
                // Compensate for the individual word width, preserving the device scale.
                copy.stroke(Self.word, with: .color(index == 1 ? Self.inner : Self.outer),
                            lineWidth: echo.line * Self.art.width / echo.width)
            }
        }
    }

    private func assemble(_ context: GraphicsContext, width: Double, scale: Double) {
        let halfBand = 40 * scale * timeline.gather
        let band = Path(CGRect(x: -width / 2, y: -halfBand, width: width, height: 2 * halfBand))
        for index in 1...3 {
            let letter = timeline.glyph(index)
            guard letter.opacity > 0 else { continue }
            var glyph = context
            glyph.opacity = letter.opacity
            glyph.translateBy(x: 0, y: letter.localY * width / Self.art.width)
            Self.place(&glyph, width: width)
            glyph.fill(DirectionWordmark.letters[index], with: .color(Self.lime))
            if halfBand > 0 {
                var fill = context
                fill.clip(to: band)
                fill.transform = glyph.transform
                fill.opacity = letter.opacity
                fill.fill(DirectionWordmark.letters[index], with: .color(Self.ink))
            }
        }
        // The leg, counter and bowl share one transform and one nonzero fill.
        var r = context
        r.concatenate(initialRTransform(scale: scale))
        r.fill(DirectionWordmark.letters[0], with: .color(Self.ink))
    }

    /// The normalized SVG anchor is (36.5, 30) for the R and (131.5, 30) for RYFT.
    func initialRTransform(scale: Double) -> CGAffineTransform {
        let initial = timeline.initialR()
        let factor = initial.width * scale / 73
        let x = (initial.centerX - 195) * scale
        return CGAffineTransform(a: factor, b: 0, c: 0, d: factor, tx: x - 36.5 * factor, ty: -30 * factor)
    }
}

#if DEBUG
#Preview("Echo Lime") {
    D3LogoCanvas(timeline: D3Timeline(ms: 1280), target: nil).background(D3LogoCanvas.warmWhite).ignoresSafeArea()
}
#endif
