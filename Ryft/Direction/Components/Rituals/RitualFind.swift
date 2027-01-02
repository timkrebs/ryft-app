#if DEBUG
import SwiftUI

struct RitualFind {
    let kind: CompanionKind
    let time: Double
    let lit: Bool
    let named: Bool
    let sailing: Bool

    func draw(_ graphics: GraphicsContext, card: Bool) {
        var c = graphics
        let travel = sailing ? min(1, time / 3.2) : 1
        let x = 4 * sin(time * 1.4) - 48 * pow(1 - travel, 2)
        c.translateBy(x: x, y: 1.7 * sin(time * 2.3))
        if !card { c.scaleBy(x: 1.65, y: 1.65) }
        let ink = DirectionColor.crewInk
        let paper = DirectionColor.pure
        let light = lit && named ? RitualPalette.glow : DirectionColor.volt
        if lit && named {
            RitualSky.halo(&c, at: CGPoint(x: 0, y: -4), radius: 31 + 3 * sin(time * 3))
        }
        let wave = time.truncatingRemainder(dividingBy: 2) / 2
        let ripple = Path(ellipseIn: CGRect(x: -13 - wave * 14, y: 6 - wave * 3, width: 26 + wave * 28, height: 6 + wave * 6))
        c.stroke(ripple, with: .color(paper.opacity(1 - wave)), lineWidth: 1.3)
        switch kind {
        case .pli:
            c.rotate(by: .radians(sin(time * 2.3) * 0.1))
            polygon(&c, [(-10, 0), (1, -11), (11, 0)], light)
            polygon(&c, [(-17, -4), (0, 0), (17, -4), (10, 7), (-10, 7)], paper)
            polygon(&c, [(0, 0), (17, -4), (10, 7)], DirectionColor.lakeSky[0])
        case .zip:
            c.translateBy(x: 5 * sin(time * 2), y: -7 - 7 * cos(time * 1.9))
            c.rotate(by: .radians(0.23 * sin(1.9 * time)))
            polygon(&c, [(-15, -9), (19, -6), (-9, 3)], paper)
            polygon(&c, [(-9, 3), (19, -6), (-8, 11)], light)
            polygon(&c, [(-5, 1), (19, -6), (0, 8)], paper)
        case .loop:
            c.translateBy(x: 6 * sin(time * .pi), y: -14 * abs(sin(time * .pi)))
            c.rotate(by: .radians(time * .pi))
            c.stroke(Path(ellipseIn: CGRect(x: -10, y: -5, width: 20, height: 10)), with: .color(ink), lineWidth: 7)
            c.stroke(Path(ellipseIn: CGRect(x: -10, y: -5, width: 20, height: 10)), with: .color(light), lineWidth: 4)
        case .bloc:
            for i in 0..<3 {
                let w = 14 - 3 * Double(i)
                let y = 1 - 8 * Double(i) - Double(i) * (1 + sin(2 * time))
                let stone = Path(ellipseIn: CGRect(x: -w, y: y, width: 2 * w, height: 9))
                c.fill(stone, with: .color(i == 2 ? light : paper))
                c.stroke(stone, with: .color(ink), lineWidth: 1.4)
            }
        case .moa:
            for i in -2...2 {
                var petal = c
                petal.translateBy(x: 0, y: 6)
                petal.rotate(by: .radians(Double(i) * (0.55 + 0.12 * sin(time))))
                let bud = Path(ellipseIn: CGRect(x: -4, y: -20, width: 8, height: 20))
                petal.fill(bud, with: .color(i == 0 ? light : paper))
                petal.stroke(bud, with: .color(ink), lineWidth: 1.2)
            }
        case .pip:
            for i in 0..<(named ? 4 : 1) {
                let angle = time * 1.9 + Double(i) * 1.57
                let point = CGPoint(x: 14 * cos(angle), y: 9 * sin(angle * 2) - 8)
                RitualSky.halo(&c, at: point, radius: 14)
                let dot = Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6))
                c.fill(dot, with: .color(light))
                c.stroke(dot, with: .color(ink), lineWidth: 1)
            }
        }
        if !named {
            c.translateBy(x: 13, y: -16)
            let pulse = 0.8 + 0.24 * sin(time * 4)
            c.scaleBy(x: pulse, y: pulse)
            polygon(&c, [(0, -8), (2, -2), (7, 0), (2, 2), (0, 8), (-2, 2), (-7, 0), (-2, -2)], light)
        }
    }

    private func polygon(_ context: inout GraphicsContext, _ points: [(Double, Double)], _ fill: Color) {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        path.closeSubpath()
        context.fill(path, with: .color(fill))
        context.stroke(path, with: .color(DirectionColor.crewInk), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
    }
}

#Preview {
    ScrollView {
        ForEach(CompanionKind.allCases) { kind in
            RitualArtwork(kind: kind, level: 1, part: .discovery, period: .water, scene: .today, framing: .story)
                .frame(height: 320)
        }
    }.directionPresented()
}
#endif
