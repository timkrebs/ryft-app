import SwiftUI

private typealias Ink = DirectionColor

/// Small vector art in the reference coordinate spaces (350 × 160 and 64 × 64).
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

    func landscape(cloud: Double, shadow: Bool) {
        shape(Ink.fuelCloud) {
            $0.start(140+cloud, 37); $0.bend(144+cloud, 28, 152+cloud, 31)
            $0.bend(162+cloud, 12, 173+cloud, 31); $0.bend(181+cloud, 29, 185+cloud, 37)
            $0.start(265+cloud, 22); $0.bend(269+cloud, 14, 274+cloud, 17)
            $0.bend(282+cloud, 2, 291+cloud, 17); $0.bend(299+cloud, 14, 303+cloud, 22)
        }
        shape(Ink.fuelHills) {
            $0.start(0, 130); $0.bend(80, 127, 160, 83); $0.bend(240, 39, 350, 78); $0.line(350, 160); $0.line(0, 160)
        }
        shape(Ink.fuelField) {
            $0.start(0, 97); $0.bend(110, 70, 206, 112); $0.bend(302, 154, 350, 125); $0.line(350, 160); $0.line(0, 160)
        }
        shape(Ink.fuelGrass) { $0.start(90, 160); $0.bend(215, 76, 350, 97); $0.line(350, 160) }
        shape(nil, stroke: Ink.fuelBranch, width: 6) {
            $0.start(313, 117); $0.line(319, 37); $0.start(317, 81); $0.line(298, 58); $0.start(317, 69); $0.line(339, 45)
        }
        shape(Ink.fuelCrown) {
            $0.start(288, 66)
            $0.addCurve(to: CGPoint(x: 292, y: 30), control1: CGPoint(x: 262, y: 59), control2: CGPoint(x: 274, y: 30))
            $0.addCurve(to: CGPoint(x: 339, y: 14), control1: CGPoint(x: 290, y: 8), control2: CGPoint(x: 319, y: -6))
            $0.bend(348, 9, 360, 15); $0.line(360, 70); $0.bend(334, 86, 320, 67)
        }
        oval(291, 44, 6, 6, Ink.fuelFruit, line: Ink.fuelBranch)
        oval(322, 21, 6, 6, Ink.fuelFruit, line: Ink.fuelBranch)
        oval(341, 56, 6, 6, Ink.fuelFruit, line: Ink.fuelBranch)
        shape(Ink.fuelMeadow) {
            $0.start(0, 126); $0.bend(81, 100, 185, 128); $0.bend(289, 156, 350, 111); $0.line(350, 160); $0.line(0, 160)
        }
        shape(Ink.fuelBlanket) { $0.start(117, 160); $0.line(206, 137); $0.line(329, 141); $0.line(356, 160) }
        shape(nil, stroke: Ink.fuelStripe, width: 4) {
            $0.start(159, 154); $0.line(326, 156); $0.start(182, 146); $0.line(333, 149)
            $0.start(213, 139); $0.line(166, 160); $0.start(246, 139); $0.line(227, 160); $0.start(280, 140); $0.line(293, 160)
        }
        if shadow { oval(274, 145, 35, 4, Ink.carbon.opacity(0.22)) }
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

struct FuelOrchard: View {
    let paused: Bool
    let sunUp: Bool
    var motion = DirectionLoadingMotion()
    @State private var visible = false
    @State private var elapsed = 0.0
    @State private var start: Date?
    #if DEBUG
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day
    private var illustrated: Bool { sample?.wrappedValue.mode == .illustrated && sample?.wrappedValue.kind != nil }
    private var still: Bool { illustrated && sample?.wrappedValue.motion == false }
    #else
    private let illustrated = false
    private let still = false
    #endif

    private var reduceMotion: Bool { motion.paused || still }
    private var offscreen: Bool { paused || !visible }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || offscreen)) { tick in
            let seconds = elapsed + (start.map { max(0, tick.date.timeIntervalSince($0)) } ?? 0)
            GeometryReader { proxy in
                let scale = min(proxy.size.width / 350, proxy.size.height / 150)
                ZStack(alignment: .bottomTrailing) {
                    Circle().fill(Ink.fuelSun)
                        .frame(width: 48 * scale, height: 48 * scale)
                        .position(x: proxy.size.width * 246 / 350, y: proxy.size.height * (sunUp || reduceMotion ? 41 : 69) / 160)
                        .animation(reduceMotion ? nil : DirectionMotion.Nutrition.sun, value: sunUp)
                    Canvas { context, size in
                        context.scaleBy(x: size.width / 350, y: size.height / 160)
                        FuelDrawing(context: context).landscape(cloud: DirectionMotion.Nutrition.cloud(seconds), shadow: illustrated)
                    }
                    #if DEBUG
                    if illustrated, let kind = sample?.wrappedValue.kind {
                        CrewMotionView(kind: kind, level: day.previewLevel ?? sample?.wrappedValue.level ?? 1,
                                       pose: .water, visible: !offscreen, quiet: reduceMotion, panorama: true)
                            .frame(width: 122 * scale, height: 112 * scale)
                            .position(x: proxy.size.width * 274 / 350, y: proxy.size.height * 145 / 160 - 42 * scale)
                    }
                    #endif
                }
            }
        }
        .background(LinearGradient(colors: Ink.fuelSky, startPoint: .topLeading, endPoint: .bottomTrailing))
        .onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        .onChange(of: reduceMotion || offscreen, initial: true) { _, stop in
            if stop, let start {
                elapsed += max(0, Date.now.timeIntervalSince(start))
                self.start = nil
            } else if !stop { start = .now }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

#if DEBUG
#Preview {
    VStack {
        FuelOrchard(paused: false, sunUp: true).frame(width: 350, height: 150).clipped()
        HStack { ForEach(FuelSlot.allCases, id: \.self) { FuelMealArt(slot: $0) } }
    }.directionPresented()
}
#endif
