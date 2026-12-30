import SwiftUI

/// The lake from the portrait prototype. Horizon and ground pin are fractions of the viewport.
enum CrewLakeArt {
    private static let ridges: [[(Double, Double)]] = [
        [(0, 41), (14, 20), (19, 34), (26, 27), (43, 72), (54, 60), (62, 69), (69, 43), (71, 45),
         (83, 14), (87, 24), (91, 19), (100, 41)],
        [(0, 29), (6, 40), (11, 37), (17, 56), (33, 69), (50, 91), (63, 74), (77, 66), (94, 36), (100, 54)],
        [(0, 59), (5, 61), (7, 42), (9, 67), (12, 66), (13, 56), (14, 70), (16, 66), (18, 74),
         (39, 98), (68, 96), (87, 77), (89, 57), (91, 73), (93, 48), (95, 69), (98, 56), (100, 53)],
    ]

    static func draw(_ c: GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        func gradient(_ colors: [Color], _ start: CGFloat, _ end: CGFloat) -> GraphicsContext.Shading {
            .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: w * 0.4, y: h * start), endPoint: CGPoint(x: w * 0.6, y: h * end))
        }
        c.fill(Path(CGRect(origin: .zero, size: size)), with: gradient(DirectionColor.lakeSky, 0, 0.7))
        let sun = CGPoint(x: w * 0.795, y: h * 0.23)
        let glow = Gradient(colors: [DirectionColor.lakeSun, DirectionColor.lakeSun.opacity(0)])
        c.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(glow, center: sun, startRadius: w * 0.05, endRadius: w * 0.29))
        let radius = min(w, h) * 0.075
        c.fill(Path(ellipseIn: CGRect(x: sun.x - radius, y: sun.y - radius, width: radius * 2, height: radius * 2)), with: .color(DirectionColor.lakeSun))
        for (index, line) in ridges.enumerated() {
            var path = Path()
            path.move(to: CGPoint(x: -1, y: 0.7 * h))
            for point in line {
                path.addLine(to: CGPoint(x: w * (0.0106 * point.0 - 0.03), y: h * (0.23 + 0.0047 * point.1)))
            }
            path.addLine(to: CGPoint(x: w + 1, y: 0.7 * h))
            path.closeSubpath()
            c.fill(path, with: gradient(DirectionColor.lakeRidges[index], 0.3, 0.7))
        }
        c.fill(Path(CGRect(x: 0, y: h * 0.69, width: w, height: h * 0.31)), with: gradient(DirectionColor.lakeWater, 0.69, 0.93))
        for d in [0.0, 0.73] {
            for i in [0.0, 1, 2] {
                let x = w * (d + 0.04 + (i == 1 ? 0.084 : 0))
                let rect = CGRect(x: x, y: h * (0.723 + 0.021 * i), width: w * (0.14 - 0.02 * i), height: 1.8)
                c.fill(Path(ellipseIn: rect), with: .color(DirectionColor.pure.opacity(0.56)))
            }
        }
        let shore = CGRect(x: -0.09 * w, y: 0.79 * h, width: 1.18 * w, height: 0.49 * h)
        c.fill(Path(ellipseIn: shore), with: gradient(DirectionColor.lakeShore, 0.79, 1.12))
    }

    static func portrait(_ context: GraphicsContext, _ size: CGSize, frame: CrewFrame) {
        var c = context
        let scale = min(size.width, size.height) / 140
        c.translateBy(x: size.width / 2, y: size.height * 0.885)
        c.scaleBy(x: scale, y: scale)
        var shade = c
        shade.scaleBy(x: 1 - frame.attention.jump * 0.35, y: 0.105)
        shade.opacity = 1 - frame.attention.jump * 0.72
        for x in [-18.0, 0, 18] {
            let r = x == 0 ? 50.0 : 19.0
            let color = DirectionColor.crewShadow.opacity(x == 0 ? 0.26 : 0.37)
            let gradient = Gradient(colors: [color, color.opacity(0)])
            shade.fill(Path(ellipseIn: CGRect(x: x - r, y: -r, width: 2 * r, height: 2 * r)),
                       with: .radialGradient(gradient, center: CGPoint(x: x, y: 0), startRadius: 0, endRadius: r))
        }
        frame.drawGrounded(c)
    }
}
