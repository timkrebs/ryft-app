import SwiftUI

private typealias Ink = DirectionColor

/// Meal icons in a 64 × 64 coordinate space.
private struct FuelDrawing {
    var context: GraphicsContext

    func shape(_ color: Color?, stroke: Color? = nil, width: CGFloat = 2.1, _ draw: (inout Path) -> Void) {
        let path = Path(draw)
        if let color { context.fill(path, with: .color(color)) }
        if let stroke {
            context.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Color, line: Color? = nil) {
        shape(color, stroke: line) { $0.addEllipse(in: CGRect(x: x-rx, y: y-ry, width: rx*2, height: ry*2)) }
    }

    func meal(_ slot: FuelSlot) {
        let ink = Ink.carbon
        switch slot {
        case .breakfast:
            shape(Ink.pure, stroke: ink) { $0.start(8, 28); $0.bend(30, 10, 56, 28); $0.bend(52, 53, 32, 53); $0.bend(12, 53, 8, 28) }
            oval(32, 28, 24, 9, Ink.fuelOats, line: ink)
            shape(nil, stroke: ink, width: 4) { $0.start(43, 25); $0.line(54, 9) }
            oval(23, 26, 6, 6, Ink.fuelBerry, line: ink)
            oval(33, 23, 5, 5, Ink.fuelWater, line: ink)
            oval(38, 30, 4, 4, Ink.sleep, line: ink)
            shape(Ink.fuelGreen, stroke: ink) { $0.start(21, 20); $0.bend(8, 10, 20, 13); $0.line(25, 20) }
        case .lunch, .other:
            shape(Ink.fuelLeaf, stroke: ink) {
                $0.start(11, 33); $0.bend(4, 19, 18, 21); $0.bend(19, 9, 29, 18); $0.bend(44, 8, 42, 21); $0.bend(58, 14, 54, 33)
            }
            shape(Ink.fuelFat, stroke: ink) {
                $0.start(15, 32); $0.line(29, 20); $0.line(39, 31); $0.start(28, 34); $0.line(42, 18); $0.line(53, 29)
            }
            oval(23, 27, 5, 5, Ink.fuelBerry, line: ink)
            shape(Ink.pure, stroke: ink) { $0.start(7, 30); $0.bend(11, 55, 32, 54); $0.bend(53, 55, 57, 30); $0.closeSubpath() }
            shape(nil, stroke: ink) { $0.start(13, 40); $0.line(51, 40); $0.start(18, 46); $0.line(46, 46) }
        case .dinner:
            oval(32, 37, 26, 16, Ink.pure, line: ink)
            oval(32, 36, 20, 11, Ink.fuelDinner, line: ink)
            shape(Ink.fuelFruit, stroke: ink) {
                $0.start(14, 31); $0.bend(25, 16, 42, 24); $0.line(51, 32); $0.bend(39, 29, 25, 41); $0.closeSubpath()
            }
            shape(nil, stroke: Ink.pure) {
                $0.start(23, 27); $0.line(31, 35); $0.start(30, 24); $0.line(38, 32); $0.start(38, 23); $0.line(45, 30)
            }
            shape(Ink.fuelLeaf, stroke: ink) { $0.start(36, 40); $0.bend(45, 30, 50, 36); $0.bend(49, 43, 36, 40) }
        case .snack:
            shape(Ink.fuelFruit, stroke: ink) {
                $0.start(31, 22); $0.bend(12, 12, 13, 32); $0.bend(14, 52, 27, 53); $0.line(32, 51)
                $0.bend(45, 57, 51, 37); $0.bend(57, 17, 32, 22)
            }
            shape(Ink.fuelLeaf, stroke: ink) {
                $0.start(32, 25); $0.bend(32, 12, 26, 10); $0.start(32, 18); $0.bend(34, 7, 46, 10); $0.bend(43, 19, 32, 18)
            }
            shape(nil, stroke: Ink.pure, width: 3) { $0.start(20, 32); $0.bend(20, 27, 24, 27) }
        }
    }
}

private extension Path {
    mutating func start(_ x: CGFloat, _ y: CGFloat) { move(to: CGPoint(x: x, y: y)) }
    mutating func line(_ x: CGFloat, _ y: CGFloat) { addLine(to: CGPoint(x: x, y: y)) }
    mutating func bend(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: a, y: b))
    }
}

struct FuelMealArt: View {
    let slot: FuelSlot

    private var background: Color {
        switch slot {
        case .breakfast: Ink.fuelBreakfast
        case .lunch: Ink.fuelLunch
        case .dinner: Ink.fuelDinner
        case .snack: Ink.fuelSnack
        case .other: Ink.cloud
        }
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 64, y: size.height / 64)
            FuelDrawing(context: context).meal(slot)
        }
        .frame(width: 38, height: 38)
        .background(background, in: RoundedRectangle(cornerRadius: 13))
        .accessibilityHidden(true)
    }
}

extension View {
    #if DEBUG
    /// The pilot has an interactive orchard just above the card. Only animate one landscape.
    @ViewBuilder func orchardHeader(stacked: Bool, paused: Bool = false, hasRitual: Bool) -> some View {
        if hasRitual {
            frame(maxWidth: .infinity, alignment: .leading)
                .background(Ink.fuelSky[0])
        } else {
            orchardHeader(stacked: stacked, paused: paused)
        }
    }
    #endif

    /// Keep a full-width drawing below the copy when scaled text would cover the orchard.
    func orchardHeader(stacked: Bool, paused: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            frame(maxWidth: .infinity, minHeight: stacked ? nil : 132, alignment: .topLeading)
                .background { if !stacked { FuelOrchard(paused: paused) } }
            if stacked { FuelOrchard(paused: paused).frame(height: 132) }
        }
        .background(Ink.fuelSky[0])
    }
}

struct FuelOrchard: View {
    let paused: Bool
    #if DEBUG
    var motion = DirectionLoadingMotion()
    @State private var visible = false
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    private var illustrated: Bool { sample?.wrappedValue.mode == .illustrated && sample?.wrappedValue.kind != nil }
    private var still: Bool { illustrated && sample?.wrappedValue.motion == false }

    private var reduceMotion: Bool { motion.paused || still }
    private var offscreen: Bool { paused || !visible }
    #else
    private let still = false
    #endif

    var body: some View {
        FiligreeLandscape(scene: .nutrition, paused: paused || still)
            #if DEBUG
            .overlay {
                if illustrated, let kind = sample?.wrappedValue.kind {
                    GeometryReader { proxy in
                        let scale = min(proxy.size.width / 350, proxy.size.height / 150)
                        CrewMotionView(kind: kind, level: day.previewLevel ?? sample?.wrappedValue.level ?? 1,
                                       pose: .water, visible: !offscreen, quiet: reduceMotion, panorama: true)
                            .frame(width: 122 * scale, height: 112 * scale)
                            .position(x: proxy.size.width * 274 / 350, y: proxy.size.height * 145 / 160 - 42 * scale)
                    }
                }
            }
            .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
            #endif
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

#if DEBUG
#Preview {
    VStack {
        FuelOrchard(paused: false).frame(width: 350, height: 150).clipped()
        HStack { ForEach(FuelSlot.allCases, id: \.self) { FuelMealArt(slot: $0) } }
    }.directionPresented()
}
#endif
