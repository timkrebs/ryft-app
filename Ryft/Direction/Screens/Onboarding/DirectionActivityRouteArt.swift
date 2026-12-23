import SwiftUI

/// A fictional streetscape. The card supplies the height and corner clipping.
struct DirectionActivityRouteArt: View {
    @Environment(\.scenePhase) private var scene
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var revealed = false
    private var motion = DirectionInteractionMotion()

    init() {}

    var body: some View {
        let reduceMotion = motion.shouldReduce(lowPower: lowPower) || scene != .active
        ZStack {
            Canvas { context, size in
                StreetPlan(size).draw(in: &context)
            }
            GeometryReader { geometry in
                Group {
                    if reduceMotion {
                        RouteInk(progress: 1)
                    } else {
                        RouteInk(progress: revealed ? 1 : 0)
                    }
                }
                .onAppear {
                    // In the large-type fallback the map may still be below the fold.
                    if geometry.bounds(of: .scrollView) == nil { reveal(reduceMotion: reduceMotion) }
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onScrollVisibilityChange(threshold: 0.45) { visible in
            if visible { reveal(reduceMotion: reduceMotion) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    private func reveal(reduceMotion: Bool) {
        guard !revealed else { return }
        withAnimation(reduceMotion ? nil : DirectionMotion.presentation.speed(0.42)) { revealed = true }
    }
}

/// Keep road widths, the start disc and the pointer independent of the card's aspect ratio.
private struct StreetPlan {
    private let fit: CGAffineTransform
    private let west: CGAffineTransform
    private let east: CGAffineTransform
    let size: CGSize
    let stroke: CGFloat

    // A single similarity transform fits the endpoints to the card diagonal. A taller
    // card shows more of both neighbourhoods without changing street angles or proportions.
    init(_ size: CGSize) {
        self.size = size
        stroke = min(7.5, max(5.2, min(size.width, size.height) * 0.024))
        let left = CGAffineTransform(a: 1, b: -0.21, c: 0.21, d: 1, tx: 132, ty: 51)
        let right = CGAffineTransform(a: 1, b: 0.16, c: -0.16, d: 1, tx: 223, ty: 51)
        let first = Self.departure.applying(left)
        let last = Self.arrival
        let dx = last.x - first.x
        let dy = last.y - first.y
        let span = size.width * 0.76
        let rise = min(size.height * 0.64, size.width * 0.82)
        let angle = atan2(-rise, span) - atan2(dy, dx)
        let scale = hypot(rise, span) / hypot(dx, dy)
        let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .rotated(by: angle)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -(first.x + last.x) / 2, y: -(first.y + last.y) / 2)
        fit = transform
        west = left.concatenating(transform)
        east = right.concatenating(transform)
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: x, y: y).applying(fit)
    }

    private var river: Path {
        var path = Path()
        path.move(to: point(115, -245))
        path.addCurve(to: point(196, -18), control1: point(256, -155), control2: point(142, -91))
        path.addCurve(to: point(186, 51), control1: point(229, 17), control2: point(213, 41))
        path.addCurve(to: point(158, 123), control1: point(146, 66), control2: point(132, 79))
        path.addCurve(to: point(218, 340), control1: point(222, 231), control2: point(149, 290))
        return path
    }

    func draw(in context: inout GraphicsContext) {
        let water = river
        var leftBank = water
        leftBank.addLine(to: point(-190, 340))
        leftBank.addLine(to: point(-190, -245))
        leftBank.closeSubpath()
        var left = context
        left.clip(to: leftBank)
        var right = context
        right.clip(to: leftBank, options: .inverse)
        district(in: &left, grid: west, columns: [-285, -206, -164, -116, -82, -52, -27, 0, 29, 68, 109, 150, 218],
                 rows: [-275, -183, -134, -94, -57, -31, 0, 24, 51, 79, 112, 149, 194, 275],
                 parks: [33, 40, 51, 67, 78, 88, 104, 110, 125, 139])
        district(in: &right, grid: east, columns: [-225, -153, -111, -75, -33, 0, 21, 44, 68, 103, 136, 172, 224, 280],
                 rows: [-275, -183, -142, -104, -72, -48, -13, 6, 25, 48, 86, 124, 169, 219, 275],
                 parks: [34, 45, 61, 69, 72, 99, 107, 123, 139, 148, 161])

        // Tree-lined quays, a pale towpath and two crossings at different angles.
        let green = DirectionColor.recovery.mix(with: DirectionColor.volt, by: 0.32)
        context.stroke(water, with: .color(green.mix(with: DirectionColor.pure, by: 0.64)), lineWidth: 29)
        context.stroke(water, with: .color(DirectionColor.pure), lineWidth: 22)
        let blue = DirectionColor.sleep.mix(with: DirectionColor.recovery, by: 0.42)
        context.stroke(water, with: .color(blue.mix(with: DirectionColor.pure, by: 0.54)), lineWidth: 18)
        context.stroke(water, with: .color(DirectionColor.pure.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [8, 13, 3, 10]))

        var bridges = Path()
        bridges.move(to: point(161, 13))
        bridges.addLine(to: point(259, 23))
        bridges.move(to: point(132, 51))
        bridges.addLine(to: point(223, 51))
        context.stroke(bridges, with: .color(DirectionColor.shadowInk.opacity(0.1)), lineWidth: 9)
        context.stroke(bridges, with: .color(DirectionColor.pure), lineWidth: 6)

        var avenue = Path()
        avenue.move(to: point(248, 89))
        avenue.addLine(to: turn)
        avenue.addLine(to: point(361, -10))
        context.stroke(avenue, with: .color(DirectionColor.pure), lineWidth: 6)
        context.stroke(route, with: .color(DirectionColor.pure), lineWidth: stroke + 4)
    }

    private func district(in context: inout GraphicsContext, grid: CGAffineTransform, columns: [CGFloat], rows: [CGFloat], parks: Set<Int>) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(DirectionColor.pure))
        let lawn = DirectionColor.recovery.mix(with: DirectionColor.volt, by: 0.35)
        let stone = DirectionColor.hairline.mix(with: DirectionColor.cloud, by: 0.32)
        for (row, y) in rows.dropLast().enumerated() {
            for (column, x) in columns.dropLast().enumerated() {
                let index = row * (columns.count - 1) + column
                let block = CGRect(x: x, y: y, width: columns[column + 1] - x, height: rows[row + 1] - y).insetBy(dx: 2, dy: 2)
                let shape = Path(roundedRect: block, cornerRadius: 2.5).applying(grid)
                guard shape.boundingRect.intersects(CGRect(origin: .zero, size: size)) else { continue }
                if parks.contains(index) {
                    context.fill(shape, with: .color(lawn.mix(with: DirectionColor.pure, by: 0.57)))
                    var walk = Path()
                    walk.move(to: CGPoint(x: block.minX, y: block.maxY - 3))
                    walk.addQuadCurve(to: CGPoint(x: block.maxX, y: block.minY + 4), control: CGPoint(x: block.midX, y: block.midY + 5))
                    context.stroke(walk.applying(grid), with: .color(DirectionColor.pure.opacity(0.8)), lineWidth: 1.5)
                    for tree in [CGPoint(x: block.minX + 6, y: block.minY + 6), CGPoint(x: block.maxX - 6, y: block.maxY - 6)] {
                        let crown = CGRect(origin: tree.applying(grid), size: .zero).insetBy(dx: -2.6, dy: -2.6)
                        context.fill(Path(ellipseIn: crown), with: .color(lawn.opacity(0.46)))
                    }
                } else {
                    context.fill(shape, with: .color(index.isMultiple(of: 3) ? DirectionColor.cloud : stone))
                    let lot = block.insetBy(dx: 3, dy: 3)
                    let axis: CGRectEdge = index.isMultiple(of: 2) ? .minXEdge : .maxXEdge
                    let building = lot.divided(atDistance: lot.width * 0.58, from: axis).slice
                    let footprint = Path(roundedRect: building, cornerRadius: 1.5).applying(grid)
                    context.fill(footprint, with: .color(DirectionColor.inactive.opacity(0.35)))
                }
            }
        }
    }

    private static let departure = CGPoint(x: -101, y: 0)
    private static let arrival = CGPoint(x: 315, y: 30)
    var start: CGPoint { Self.departure.applying(west) }
    var turn: CGPoint { CGPoint(x: 68, y: -13).applying(east) }
    var finish: CGPoint { Self.arrival.applying(fit) }

    /// The bend points are street intersections in the two grids, joined across the lower bridge.
    var route: Path {
        let corners = [
            CGPoint(x: -52, y: 0).applying(west), CGPoint(x: -52, y: -31).applying(west),
            CGPoint(x: 0, y: -31).applying(west), point(132, 51), point(223, 51),
            CGPoint(x: 0, y: 25).applying(east), CGPoint(x: 44, y: 25).applying(east),
            CGPoint(x: 44, y: -13).applying(east), turn,
        ]
        var path = Path()
        path.move(to: start)
        for (corner, next) in zip(corners, Array(corners.dropFirst()) + [finish]) {
            path.addArc(tangent1End: corner, tangent2End: next, radius: 5)
        }
        path.addLine(to: finish)
        return path
    }
}

/// Only the ink changes during the reveal. The gradient and arrow stay anchored to the full route.
private struct RouteInk: Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
}

extension RouteInk: View {
    var body: some View {
        Canvas { context, size in
            let plan = StreetPlan(size)
            let fraction = CGFloat(DirectionMotion.Reveal.unit(progress / 0.84))
            let path = plan.route.trimmedPath(from: 0, to: fraction)
            let violet = DirectionColor.sleep
            let orange = DirectionColor.strain
            let gradient = Gradient(colors: [violet, violet.mix(with: orange, by: 0.35), violet.mix(with: orange, by: 0.78), orange])
            let ink = GraphicsContext.Shading.linearGradient(gradient, startPoint: plan.start, endPoint: plan.finish)
            context.stroke(path, with: ink, style: StrokeStyle(lineWidth: plan.stroke, lineCap: .round, lineJoin: .round))

            let start = Path(ellipseIn: CGRect(origin: plan.start, size: .zero).insetBy(dx: -plan.stroke, dy: -plan.stroke))
            context.fill(start, with: .color(DirectionColor.pure))
            context.stroke(start, with: .color(DirectionColor.pure), lineWidth: 5)
            context.stroke(start, with: .color(violet), lineWidth: 2.8)

            let arrive = DirectionMotion.Reveal.step(0.80, 0.94, progress)
            let settle = DirectionMotion.Reveal.step(0.94, 1, progress)
            guard arrive > 0 else { return }
            let scale = CGFloat(0.72 + 0.34 * arrive - 0.06 * settle) * (plan.stroke / 5.2)
            context.opacity = arrive
            context.translateBy(x: plan.finish.x, y: plan.finish.y)
            context.rotate(by: .radians(atan2(plan.finish.y - plan.turn.y, plan.finish.x - plan.turn.x)))
            context.scaleBy(x: scale, y: scale)
            let pointer = Self.pointer
            var shadow = context
            shadow.translateBy(x: -1, y: 1.6)
            shadow.stroke(pointer, with: .color(DirectionColor.shadowInk.opacity(0.14)), style: StrokeStyle(lineWidth: 6, lineJoin: .round))
            context.stroke(pointer, with: .color(DirectionColor.pure), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            context.fill(pointer, with: .color(orange))
        }
    }

    /// The notch sits behind the last bend's tangent so the route disappears under the pointer.
    private static var pointer: Path {
        var path = Path()
        path.move(to: CGPoint(x: 13, y: -1.5))
        path.addQuadCurve(to: CGPoint(x: 13, y: 1.5), control: CGPoint(x: 16.5, y: 0))
        path.addLine(to: CGPoint(x: -9, y: 10))
        path.addQuadCurve(to: CGPoint(x: -11, y: 8), control: CGPoint(x: -12.5, y: 11.5))
        path.addLine(to: CGPoint(x: -7.5, y: 1.3))
        path.addQuadCurve(to: CGPoint(x: -7.5, y: -1.3), control: CGPoint(x: -6.8, y: 0))
        path.addLine(to: CGPoint(x: -11, y: -8))
        path.addQuadCurve(to: CGPoint(x: -9, y: -10), control: CGPoint(x: -12.5, y: -11.5))
        path.closeSubpath()
        return path
    }
}

#if DEBUG
#Preview {
    VStack(spacing: DirectionSpacing.cardGap) {
        DirectionActivityRouteArt().frame(width: 280, height: 160)
        DirectionActivityRouteArt().frame(width: 350, height: 390)
    }
    .environment(\.directionQuietMotion, true)
    .directionPresented()
}
#endif
