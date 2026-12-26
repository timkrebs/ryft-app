#if DEBUG
import SwiftUI

struct PantryPlate: View {
    let recipe: Int
    let entrance: Double
    @State private var entered = false
    private var motion = DirectionInteractionMotion()

    static func style(_ recipe: Int) -> Int {
        switch recipe {
        case 1, 7, 14: 1
        case 2, 11: 2
        case 3: 3
        case 4, 8, 13: 4
        case 5, 10: 5
        default: 0
        }
    }

    static func tone(_ recipe: Int) -> Color {
        switch style(recipe) {
        case 1: DirectionColor.scoreGreen.mix(with: DirectionColor.pure, by: 0.72)
        case 2: DirectionColor.scoreYellow.mix(with: DirectionColor.pure, by: 0.65)
        case 3: SummitInk.sky[1]
        case 4: DirectionColor.recovery.mix(with: DirectionColor.pure, by: 0.7)
        case 5: DirectionColor.workoutHeartRateTraceFill
        default: SummitInk.lavender.mix(with: DirectionColor.pure, by: 0.22)
        }
    }

    var body: some View {
        let reduceMotion = motion.reduceMotion || entrance <= 0
        let settled = entered || reduceMotion
        Canvas { context, size in
            let scale = min(size.width, size.height) / 200
            context.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 200 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            PantryPainter(context: context).draw(Self.style(recipe))
        }
        .rotationEffect(.degrees(settled ? 0 : 21))
        .offset(x: settled ? 0 : 24, y: settled ? 0 : 8)
        .opacity(settled ? 1 : 0.2)
        .animation(reduceMotion ? nil : .easeOut(duration: entrance), value: entered)
        .onAppear { entered = true }
        .accessibilityHidden(true).allowsHitTesting(false)
    }
}

private struct PantryPainter {
    let context: GraphicsContext
    private typealias Ink = DirectionColor
    private static let bread = SummitInk.sky[2].mix(with: Ink.scoreYellow, by: 0.42)
    private static let crust = bread.mix(with: Ink.scoreSurface, by: 0.37)
    private static let green = DirectionFocusPalette.water
    private static let leaf = Path { p in
        p.move(to: .zero)
        p.addQuadCurve(to: CGPoint(x: -6, y: -38), control: CGPoint(x: -25, y: -10))
        p.addQuadCurve(to: .zero, control: CGPoint(x: 14, y: -29))
    }
    private static let toast = Path { p in
        p.move(to: CGPoint(x: -50, y: 47))
        p.addLine(to: CGPoint(x: -50, y: -5))
        p.addQuadCurve(to: CGPoint(x: -40, y: -48), control: CGPoint(x: -71, y: -31))
        p.addQuadCurve(to: CGPoint(x: 42, y: -49), control: CGPoint(x: 0, y: -65))
        p.addQuadCurve(to: CGPoint(x: 51, y: -6), control: CGPoint(x: 69, y: -37))
        p.addLine(to: CGPoint(x: 51, y: 47))
        p.closeSubpath()
    }
    private static let avocado = Path { p in
        p.move(to: CGPoint(x: -20, y: 30))
        p.addQuadCurve(to: CGPoint(x: -7, y: -33), control: CGPoint(x: -43, y: -13))
        p.addQuadCurve(to: CGPoint(x: -6, y: 28), control: CGPoint(x: -21, y: -9))
        p.closeSubpath()
    }
    private static let noodle = Path { p in
        p.move(to: CGPoint(x: -8, y: -29))
        p.addQuadCurve(to: CGPoint(x: -5, y: 19), control: CGPoint(x: 17, y: -17))
        p.addQuadCurve(to: CGPoint(x: 7, y: 40), control: CGPoint(x: -27, y: 55))
    }

    // Same deterministic seed as the prototype. Construct the grains only once.
    private static let rice = grains(count: 90, width: 10, height: 4)
    private static let oats = grains(count: 115, width: 12, height: 6)

    private static func grains(count: Int, width: Double, height: Double) -> Path {
        var seed = 17
        func random() -> Double {
            seed = (seed * 16807) % 2147483647
            return Double(seed) / 2147483647
        }
        let grain = Path(ellipseIn: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        return Path { p in
            for _ in 0 ..< count {
                let angle = random() * 2 * .pi
                let distance = random() * 69
                let position = CGAffineTransform(translationX: 100 + cos(angle) * distance, y: 100 + sin(angle) * distance)
                p.addPath(grain, transform: position.rotated(by: random() * .pi))
            }
        }
    }

    func draw(_ style: Int) {
        dot(100, 103, 94, Ink.scoreSurface.opacity(0.22))
        dot(100, 98, 94, Ink.pure, Ink.scoreSurface, 2.4)
        dot(100, 98, 82, Ink.hairline)
        dot(100, 100, 79, style == 0 ? Self.bread.mix(with: Ink.pure, by: 0.48) : DirectionDayPalette.moonlight)
        switch style {
        case 0, 2: breakfast(style)
        case 1: sandwich()
        default: bowl(style)
        }
    }

    private func paint(_ path: Path, _ color: Color, _ border: Color? = nil, _ width: Double = 1) {
        context.fill(path, with: .color(color))
        if let border { context.stroke(path, with: .color(border), lineWidth: width) }
    }

    private func dot(_ x: Double, _ y: Double, _ r: Double, _ color: Color, _ border: Color? = nil, _ width: Double = 1) {
        paint(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), color, border, width)
    }

    private func at(_ x: Double, _ y: Double, _ angle: Double) -> Self {
        var copy = context
        copy.translateBy(x: x, y: y)
        copy.rotate(by: .degrees(angle))
        return Self(context: copy)
    }

    private func herb(_ x: Double, _ y: Double, _ angle: Double) {
        let leaf = at(x, y, angle)
        leaf.paint(Self.leaf, Self.green)
        leaf.context.stroke(Path { $0.addLines([.zero, CGPoint(x: -5, y: -30)]) }, with: .color(Ink.scoreGreen), lineWidth: 2)
    }

    private func red(_ x: Double, _ y: Double) {
        dot(x, y, 13, Ink.scoreRed, Ink.scoreRed.mix(with: Ink.carbon, by: 0.34), 1.5)
        dot(x, y, 8, SummitInk.sky[2])
        dot(x, y, 5, Ink.scoreRed)
        dot(x - 5, y - 6, 2, Ink.pure)
    }

    private func breakfast(_ style: Int) {
        if style == 0 {
            paint(Self.oats, DirectionDayPalette.moonlight, Self.crust.opacity(0.45))
            red(61, 104)
            red(72, 128)
            red(49, 122)
        } else {
            let bowl = Path { p in
                p.move(to: CGPoint(x: 35, y: 104))
                p.addQuadCurve(to: CGPoint(x: 166, y: 104), control: CGPoint(x: 96, y: 191))
                p.closeSubpath()
            }
            paint(bowl, Self.bread, Self.crust, 2)
        }
        for index in 0 ..< (style == 0 ? 6 : 5) {
            let i = Double(index)
            let x = style == 0 ? 57 + 16 * i : 55 + i * 22
            let y = style == 0 ? 83 - 29 * sin(i * 0.62) : 88 + sin(i * 0.8) * 25
            dot(x, y, 13, Ink.scoreYellow.mix(with: Ink.pure, by: 0.5), Self.bread, 1.3)
            dot(x, y, 5, Self.bread)
            dot(x - 1, y, 2, Self.crust)
        }
        for i in 0 ..< (style == 0 ? 12 : 8) {
            let x = (style == 0 ? 99.0 : 75.0) + Double(i % 4) * 15 + sin(Double(i)) * 4
            let y = (style == 0 ? 92.0 : 55.0) + Double(i / 4) * 16 + cos(Double(i)) * 4
            dot(x, y, 8, SummitInk.ranges[1])
            dot(x - 2, y - 2, 5, Ink.nightUnlit)
            dot(x - 2, y - 4, 2, SummitInk.lavender)
        }
        herb(style == 0 ? 90 : 115, style == 0 ? 145 : 79, style == 0 ? 35 : 55)
    }

    private func sandwich() {
        for i in 0 ..< 5 { herb(62 + Double(i) * 13, 75, Double(i) * 15 - 30) }
        let slice = at(100, 113, -18)
        slice.paint(Self.toast, Self.crust, Ink.scoreSurface, 2)
        slice.paint(Path(roundedRect: CGRect(x: -43, y: -35, width: 86, height: 73), cornerRadius: 10), Self.bread)
        for i in 0 ..< 6 {
            slice.at(-12 + Double(i) * 7, 4, 30).paint(Self.avocado, DirectionFocusPalette.ring, Self.green, 2)
        }
        red(131, 116)
        red(144, 90)
    }

    private func bowl(_ style: Int) {
        paint(Self.rice, Ink.pure, Self.crust.opacity(0.3))
        for i in 0 ..< 8 { herb(95, 83, Double(i) * 21 - 95) }
        for index in 0 ..< 5 {
            let i = Double(index)
            dot(65 + i * 15, 60 + sin(i) * 10, 11, DirectionFocusPalette.tracer, Self.green, 2)
            dot(48 + i * 7, 82 + i * 13, 14, Ink.scoreGreen.mix(with: Ink.pure, by: 0.44), Self.green, 4)
        }
        red(104, 143)
        red(126, 135)
        red(87, 122)
        if style == 3 {
            let fish = at(123, 94, 29)
            let piece = Path(roundedRect: CGRect(x: -40, y: -23, width: 80, height: 46), cornerRadius: 15)
            fish.paint(piece, SummitInk.sky[2].mix(with: Ink.scoreRed, by: 0.43), Self.crust, 2)
            for i in 0 ..< 5 {
                let x = Double(i) * 14 - 33
                let stripe = Path { p in
                    p.move(to: CGPoint(x: x, y: -20))
                    p.addQuadCurve(to: CGPoint(x: x + 2, y: 20), control: CGPoint(x: x + 15, y: -2))
                }
                fish.context.stroke(stripe, with: .color(SummitInk.sky[1]), lineWidth: 4)
            }
        } else if style == 5 {
            for i in 0 ..< 7 {
                let strand = at(93 + Double(i) * 9, 99, 15)
                strand.context.stroke(Self.noodle, with: .color(Self.bread), lineWidth: 7)
            }
            red(131, 74)
            herb(115, 98, 60)
        } else {
            let cube = Path(roundedRect: CGRect(x: 0, y: 0, width: 22, height: 21), cornerRadius: 4)
            for i in 0 ..< 6 {
                let tofu = at(93 + Double(i % 3) * 22, 80 + Double(i / 3) * 25, Double(i) * 14)
                tofu.paint(cube, Self.bread, Self.crust, 1.6)
                for y in [5, 12] {
                    tofu.paint(Path(CGRect(x: 3, y: y, width: 14, height: 3)), Self.crust.opacity(0.58))
                }
            }
        }
    }
}

#Preview {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2)) {
        ForEach(0 ..< 6, id: \.self) { recipe in
            PantryPlate(recipe: recipe, entrance: 0.6).aspectRatio(1, contentMode: .fit).background(PantryPlate.tone(recipe))
        }
    }.directionPresented()
}
#endif
