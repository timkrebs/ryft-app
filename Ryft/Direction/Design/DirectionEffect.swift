// The Direction prototype's effects (handover §1, figma/effects.md, D-L7): Glass (tab bar, circle buttons, search
// pill), Sheet and the notification's Float. Values are Figma's; the conversion to SwiftUI happens in one place each:
// - background blur: Figma's radius is twice the CSS standard deviation (export `backdrop-blur 12` for Figma 24), and
//   SwiftUI's `blur(radius:)` takes the latter, so Glass blurs at 12 pt and Sheet at 15 pt (D-L7);
// - drop shadow: Figma's blur is the CSS box-shadow blur, twice the Gaussian deviation that `shadow(radius:)` takes.
// No system material: glass is a blurred copy of the content behind, with the fill, the edge and the shadow on top.
import SwiftUI

struct DirectionShadow: Equatable {
    /// `0xRRGGBB`; every exported shadow uses `DirectionColor.shadowInkHex`.
    let ink: UInt32
    let opacity: Double
    let x: CGFloat
    let y: CGFloat
    /// Figma's (and CSS's) blur.
    let blur: CGFloat

    var color: Color { DirectionColor.color(hex: ink).opacity(opacity) }
    /// The radius SwiftUI's `shadow(color:radius:x:y:)` takes: half of Figma's blur.
    var radius: CGFloat { blur / 2 }

    /// The active segment of `Segmented`: y 1, blur 4 at 10 % (figma/effects.md; not in handover §1).
    static let segmentedActive = DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.10, x: 0, y: 1, blur: 4)
    /// The search pill on Select activity (`133:1408`): y 8, blur 24 at 12 %, the frame's exception to Glass (D-L7).
    static let searchPill = DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.12, x: 0, y: 8, blur: 24)
}

struct DirectionEffect: Equatable {
    let fill: DirectionColorToken
    let fillOpacity: Double
    /// The white edge, 1 pt (`DirectionStroke.glassEdge`), inside the shape; nil = no edge.
    let edgeOpacity: Double?
    /// Figma's background blur radius (Glass 24, Sheet 30); 0 = none.
    let backgroundBlur: CGFloat
    let shadow: DirectionShadow

    /// The radius SwiftUI's `blur(radius:)` takes: half of Figma's (D-L7).
    var blurRadius: CGFloat { backgroundBlur / 2 }

    /// How far the backdrop reaches past the shape on every side: 3 × the blur radius, so the blur near an edge samples
    /// the content outside the glass instead of repeating the edge's own pixels.
    var backdropOutset: CGFloat { blurRadius * 3 }

    /// Where the backdrop is laid out, for a surface at `frame` in the content's coordinates: the frame grown by
    /// `backdropOutset` on every side. A backdrop drawn from an origin takes this rect's origin.
    func backdropFrame(around frame: CGRect) -> CGRect {
        frame.insetBy(dx: -backdropOutset, dy: -backdropOutset)
    }

    /// `Direction/Glass`: pure 72 %, 1 pt pure 90 % edge, background blur 24, shadow y 10 blur 28 at 14 %.
    static let glass = DirectionEffect(
        fill: .pure, fillOpacity: 0.72, edgeOpacity: 0.90, backgroundBlur: 24,
        shadow: DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.14, x: 0, y: 10, blur: 28)
    )
    /// `Direction/Sheet`: cloud 94 %, background blur 30, shadow y −10 blur 36 at 16 %.
    static let sheet = DirectionEffect(
        fill: .cloud, fillOpacity: 0.94, edgeOpacity: nil, backgroundBlur: 30,
        shadow: DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.16, x: 0, y: -10, blur: 36)
    )
    /// The notification's floating surface: pure 90 %, no blur, shadow y 6 blur 18 at 10 % (D-L7: Float takes the
    /// layer's own exported values; no read names `Direction/Float`).
    static let notificationFloat = DirectionEffect(
        fill: .pure, fillOpacity: 0.90, edgeOpacity: nil, backgroundBlur: 0,
        shadow: DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.10, x: 0, y: 6, blur: 18)
    )
}

extension View {
    /// Glass behind this view, in `shape`. `backdrop` is the content behind the glass, laid out over
    /// `DirectionEffect.glass.backdropFrame(around:)` of the glass: its top leading corner sits `backdropOutset` above and
    /// left of the glass's, and it reaches as far past every other edge. Draw it from that rect's origin in the content
    /// so the blurred copy lines up.
    func directionGlass<Backdrop: View>(backdrop: Backdrop, in shape: some Shape, shadowUnderFill: Bool = false) -> some View {
        background {
            DirectionEffectSurface(effect: .glass, backdrop: backdrop, shape: shape, shadowUnderFill: shadowUnderFill)
        }
    }

    /// Any Direction effect behind this view, over a blurred copy of `backdrop` (see `directionGlass`).
    func directionEffect<Backdrop: View>(_ effect: DirectionEffect, backdrop: Backdrop, in shape: some Shape,
                                         shadowUnderFill: Bool = false) -> some View {
        background {
            DirectionEffectSurface(effect: effect, backdrop: backdrop, shape: shape, shadowUnderFill: shadowUnderFill)
        }
    }

    /// A Direction effect with nothing to blur (the notification's Float): fill, edge and shadow only.
    func directionEffect(_ effect: DirectionEffect, in shape: some Shape) -> some View {
        background {
            DirectionEffectSurface(effect: effect, backdrop: EmptyView?.none, shape: shape)
        }
    }

    /// Full-width sheets over a dimmed live page. Diffuse the scrim and the page below the sheet tint.
    func directionDimmedSheet(in shape: some Shape) -> some View {
        directionEffect(.sheet, in: shape)
            .background {
                shape.fill(.ultraThinMaterial)
                    .overlay { shape.fill(DirectionColor.carbon.opacity(0.36)) }
            }
    }
}

/// Bottom to top: the shadow (outside the shape only, as Figma's and CSS's box shadow), the blurred backdrop, the
/// fill, the edge.
private struct DirectionEffectSurface<Backdrop: View, S: Shape>: View {
    let effect: DirectionEffect
    let backdrop: Backdrop?
    let shape: S
    var shadowUnderFill = false

    var body: some View {
        ZStack {
            DirectionOuterShadow(shadow: effect.shadow, shape: shape)
            if let backdrop {
                // Laid out and blurred over the outset rect, then clipped: the blur's opaque edge lies `backdropOutset`
                // outside the shape, where it no longer reaches the glass.
                backdrop
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .blur(radius: effect.blurRadius, opaque: true)
                    .padding(-effect.backdropOutset)
                    .clipShape(shape)
            }
            if shadowUnderFill {
                // 131:542 and the circle disks. The saved 144:1547 SVG composites its shadow
                // below the translucent SourceGraphic. The lower glass in both set PNGs shows this shading.
                Canvas { context, size in
                    let shadow = effect.shadow
                    context.addFilter(.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y, options: .shadowOnly))
                    context.fill(shape.path(in: CGRect(origin: .zero, size: size)), with: .color(DirectionColor.carbon))
                }
                .clipShape(shape)
            }
            shape.fill(effect.fill.color.opacity(effect.fillOpacity))
            if let edge = effect.edgeOpacity {
                // Twice the width, clipped to the shape: a 1 pt edge inside, as Figma's inside stroke.
                shape.stroke(DirectionColor.pure.opacity(edge), lineWidth: DirectionStroke.glassEdge * 2)
                    .clipShape(shape)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// The shadow of the opaque shape, cut out where the shape is, so a translucent fill never darkens over its own
/// shadow.
private struct DirectionOuterShadow<S: Shape>: View {
    let shadow: DirectionShadow
    let shape: S

    var body: some View {
        let reach = shadow.blur * 2 + abs(shadow.x) + abs(shadow.y)
        shape.fill(DirectionColor.carbon)
            .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
            .mask {
                ZStack {
                    Rectangle().padding(-reach)
                    shape.fill(DirectionColor.carbon).blendMode(.destinationOut)
                }
                .compositingGroup()
            }
    }
}

/// Diagonal stripes in five tokens on cloud, drawn from `origin` so a copy for a glass backdrop lines up with the
/// original. Diagonal, so the colours change across every edge of a surface, the top and bottom as well as the sides,
/// and a blur that repeated edge pixels would show. The specimen's and the previews' backdrop.
struct DirectionBackdropStripes: View {
    var origin: CGPoint = .zero
    /// The stripe's width along a horizontal line.
    static let stripeWidth: CGFloat = 12
    private static let tokens: [DirectionColorToken] = [.carbon, .volt, .recovery, .sleep, .strain]

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(DirectionColor.cloud))
            // Band `index` holds the content points with index × width ≤ x + y < (index + 1) × width.
            let width = Self.stripeWidth
            let shift = origin.x + origin.y
            let first = Int((shift / width).rounded(.down)) - 1
            let last = Int(((shift + size.width + size.height) / width).rounded(.up)) + 1
            for index in first ... last where index.isMultiple(of: 2) {
                let token = Self.tokens[((index / 2) % Self.tokens.count + Self.tokens.count) % Self.tokens.count]
                let start = CGFloat(index) * width - shift
                var band = Path()
                band.move(to: CGPoint(x: start, y: 0))
                band.addLine(to: CGPoint(x: start + width, y: 0))
                band.addLine(to: CGPoint(x: start + width - size.height, y: size.height))
                band.addLine(to: CGPoint(x: start - size.height, y: size.height))
                band.closeSubpath()
                context.fill(band, with: .color(token.color))
            }
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Direction effects") {
    GeometryReader { proxy in
        let width = proxy.size.width
        let glass = CGRect(x: (width - 296) / 2, y: 40, width: 296, height: DirectionHeight.tabBar)
        let sheet = CGRect(x: 0, y: 150, width: width, height: 160)
        let float = CGRect(x: DirectionSpacing.cardPadding * 2, y: 360, width: width - DirectionSpacing.cardPadding * 4, height: 64)
        ZStack(alignment: .topLeading) {
            DirectionBackdropStripes()
            Text(verbatim: "Direction/Glass")
                .directionText(.labelMedium)
                .frame(width: glass.width, height: glass.height)
                .directionGlass(backdrop: DirectionBackdropStripes(origin: DirectionEffect.glass.backdropFrame(around: glass).origin),
                                in: Capsule())
                .offset(x: glass.minX, y: glass.minY)
            Text(verbatim: "Direction/Sheet")
                .directionText(.titleSheet)
                .frame(width: sheet.width, height: sheet.height)
                .directionEffect(.sheet, backdrop: DirectionBackdropStripes(origin: DirectionEffect.sheet.backdropFrame(around: sheet).origin),
                                 in: RoundedRectangle(cornerRadius: DirectionRadius.card, style: .continuous))
                .offset(x: sheet.minX, y: sheet.minY)
            Text(verbatim: "Notification float")
                .directionText(.cardTitle)
                .frame(width: float.width, height: float.height)
                .directionEffect(.notificationFloat, in: RoundedRectangle(cornerRadius: DirectionRadius.banner, style: .continuous))
                .offset(x: float.minX, y: float.minY)
        }
    }
    .foregroundStyle(DirectionColor.carbon)
    .directionPresented()
}
#endif
