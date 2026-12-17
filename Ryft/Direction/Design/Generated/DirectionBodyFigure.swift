// Regenerate with make direction-icons.
import SwiftUI

struct DirectionBodyFigure: View {
    enum Side { case front, back }
    let side: Side
    private let colors: [String: Color]?

    init(_ side: Side, colors: [String: Color]? = nil) {
        self.side = side
        self.colors = colors
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 150, y: size.height / 360)
            switch side {
            case .front: front(context)
            case .back: back(context)
            }
        }
        .aspectRatio(150.0 / 360, contentMode: .fit)
    }

    private func front(_ context: GraphicsContext) {
        let outline = Self.path0()
        context.fill(outline, with: .color(Color(.sRGB, red: 231.0 / 255, green: 231.0 / 255, blue: 236.0 / 255)))
        var inside = context
        inside.clip(to: outline)
        inside.stroke(outline, with: .color(DirectionColor.inactive), lineWidth: 2)
        // Neck
        do {
            let layer = context
            Self.paint(Self.path1(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                  stroke: DirectionColor.pure, width: 0.675)
            Self.paint(Self.path2(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                  stroke: DirectionColor.pure, width: 0.675)
        }
        // Traps
        do {
            var group = context
            group.opacity = 0.588571
            group.drawLayer { layer in
                Self.paint(Self.path3(), in: layer, fill: fill("front/Traps", fixture: DirectionColor.recovery.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path4(), in: layer, fill: fill("front/Traps", fixture: DirectionColor.recovery.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Chest
        do {
            let layer = context
            Self.paint(Self.path5(), in: layer, fill: fill("front/Chest", fixture: DirectionColor.recovery.opacity(0.75)),
                  stroke: DirectionColor.pure, width: 0.675)
            Self.paint(Self.path6(), in: layer, fill: fill("front/Chest", fixture: DirectionColor.recovery.opacity(0.75)),
                  stroke: DirectionColor.pure, width: 0.675)
        }
        // Abs
        do {
            var group = context
            group.opacity = 0.588571
            group.drawLayer { layer in
                Self.paint(Self.path7(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path8(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path9(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path10(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path11(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path12(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path13(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path14(), in: layer, fill: fill("front/Abs", fixture: DirectionColor.sleep.opacity(0.6)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Obliques
        do {
            var group = context
            group.opacity = 0.434286
            group.drawLayer { layer in
                Self.paint(Self.path15(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path16(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path17(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path18(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path19(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path20(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path21(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path22(), in: layer, fill: fill("front/Obliques", fixture: DirectionColor.sleep.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Shoulders
        do {
            var group = context
            group.opacity = 0.845714
            group.drawLayer { layer in
                Self.paint(Self.path23(), in: layer, fill: fill("front/Shoulders", fixture: DirectionColor.recovery.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path24(), in: layer, fill: fill("front/Shoulders", fixture: DirectionColor.recovery.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Biceps
        do {
            var group = context
            group.opacity = 0.691429
            group.drawLayer { layer in
                Self.paint(Self.path25(), in: layer, fill: fill("front/Biceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path26(), in: layer, fill: fill("front/Biceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Triceps
        do {
            var group = context
            group.opacity = 0.897143
            group.drawLayer { layer in
                Self.paint(Self.path27(), in: layer, fill: fill("front/Triceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path28(), in: layer, fill: fill("front/Triceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Forearms
        do {
            var group = context
            group.opacity = 0.537143
            group.drawLayer { layer in
                Self.paint(Self.path29(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path30(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path31(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path32(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Adductors
        do {
            var group = context
            group.opacity = 0.434286
            group.drawLayer { layer in
                Self.paint(Self.path33(), in: layer, fill: fill("front/Adductors", fixture: DirectionColor.strain.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path34(), in: layer, fill: fill("front/Adductors", fixture: DirectionColor.strain.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Quads
        do {
            var group = context
            group.opacity = 0.794286
            group.drawLayer { layer in
                Self.paint(Self.path35(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path36(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path37(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path38(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path39(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path40(), in: layer, fill: fill("front/Quads", fixture: DirectionColor.strain.opacity(0.85)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Shins
        do {
            let layer = context
            Self.paint(Self.path41(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                  stroke: DirectionColor.pure, width: 0.675)
            Self.paint(Self.path42(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                  stroke: DirectionColor.pure, width: 0.675)
        }
        // Calves
        do {
            var group = context
            group.opacity = 0.485714
            group.drawLayer { layer in
                Self.paint(Self.path43(), in: layer, fill: fill("front/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path44(), in: layer, fill: fill("front/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
    }

    private func back(_ context: GraphicsContext) {
        let outline = Self.path0()
        context.fill(outline, with: .color(Color(.sRGB, red: 231.0 / 255, green: 231.0 / 255, blue: 236.0 / 255)))
        var inside = context
        inside.clip(to: outline)
        inside.stroke(outline, with: .color(DirectionColor.inactive), lineWidth: 2)
        // Traps
        do {
            var group = context
            group.opacity = 0.588571
            group.drawLayer { layer in
                Self.paint(Self.path45(), in: layer, fill: fill("back/Traps", fixture: DirectionColor.recovery.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path46(), in: layer, fill: fill("back/Traps", fixture: DirectionColor.recovery.opacity(0.45)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Upper back
        do {
            var group = context
            group.opacity = 0.742857
            group.drawLayer { layer in
                Self.paint(Self.path47(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path48(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Lats
        do {
            var group = context
            group.opacity = 0.742857
            group.drawLayer { layer in
                Self.paint(Self.path49(), in: layer, fill: fill("back/Lats", fixture: DirectionColor.recovery.opacity(0.7)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path50(), in: layer, fill: fill("back/Lats", fixture: DirectionColor.recovery.opacity(0.7)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Lower back
        do {
            var group = context
            group.opacity = 0.485714
            group.drawLayer { layer in
                Self.paint(Self.path51(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path52(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Glutes
        do {
            var group = context
            group.opacity = 0.691429
            group.drawLayer { layer in
                Self.paint(Self.path53(), in: layer, fill: fill("back/Glutes", fixture: DirectionColor.strain.opacity(0.7)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path54(), in: layer, fill: fill("back/Glutes", fixture: DirectionColor.strain.opacity(0.7)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Shoulders
        do {
            var group = context
            group.opacity = 0.845714
            group.drawLayer { layer in
                Self.paint(Self.path23(), in: layer, fill: fill("back/Shoulders", fixture: DirectionColor.recovery.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path24(), in: layer, fill: fill("back/Shoulders", fixture: DirectionColor.recovery.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Triceps
        do {
            var group = context
            group.opacity = 0.897143
            group.drawLayer { layer in
                Self.paint(Self.path55(), in: layer, fill: fill("back/Triceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path56(), in: layer, fill: fill("back/Triceps", fixture: DirectionColor.recovery.opacity(0.35)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Forearms
        do {
            var group = context
            group.opacity = 0.537143
            group.drawLayer { layer in
                Self.paint(Self.path29(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path30(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path31(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path32(), in: layer, fill: Color(.sRGB, red: 214.0 / 255, green: 214.0 / 255, blue: 220.0 / 255),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Hamstrings
        do {
            var group = context
            group.opacity = 0.691429
            group.drawLayer { layer in
                Self.paint(Self.path57(), in: layer, fill: fill("back/Hamstrings", fixture: DirectionColor.strain.opacity(0.55)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path58(), in: layer, fill: fill("back/Hamstrings", fixture: DirectionColor.strain.opacity(0.55)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path59(), in: layer, fill: fill("back/Hamstrings", fixture: DirectionColor.strain.opacity(0.55)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path60(), in: layer, fill: fill("back/Hamstrings", fixture: DirectionColor.strain.opacity(0.55)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
        // Calves
        do {
            var group = context
            group.opacity = 0.485714
            group.drawLayer { layer in
                Self.paint(Self.path61(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path62(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path63(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path64(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path65(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
                Self.paint(Self.path66(), in: layer, fill: fill("back/Calves", fixture: DirectionColor.sleep.opacity(0.5)),
                      stroke: DirectionColor.pure, width: 0.675)
            }
        }
    }

    private func fill(_ region: String, fixture: Color) -> Color {
        guard let colors else { return fixture }
        return colors[region] ?? DirectionColor.hairline
    }

    private static func paint(_ path: Path, in layer: GraphicsContext, fill: Color, stroke: Color, width: CGFloat) {
        layer.fill(path, with: .color(fill))
        layer.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: width, lineJoin: .round))
    }

    private static func path0() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 75, y: 6.00002))
        path.addCurve(to: CGPoint(x: 80.25, y: 6.60002), control1: CGPoint(x: 76.725, y: 6.00002), control2: CGPoint(x: 78.675, y: 6.00002))
        path.addCurve(to: CGPoint(x: 84.3, y: 9.60002), control1: CGPoint(x: 81.825, y: 7.20002), control2: CGPoint(x: 83.25, y: 8.25002))
        path.addCurve(to: CGPoint(x: 86.55, y: 14.625), control1: CGPoint(x: 85.35, y: 10.95), control2: CGPoint(x: 86.025, y: 12.825))
        path.addCurve(to: CGPoint(x: 87.3, y: 20.25), control1: CGPoint(x: 87.075, y: 16.425), control2: CGPoint(x: 87, y: 18.975))
        path.addCurve(to: CGPoint(x: 88.35, y: 22.125), control1: CGPoint(x: 87.6, y: 21.525), control2: CGPoint(x: 88.125, y: 21.075))
        path.addCurve(to: CGPoint(x: 88.5, y: 26.625), control1: CGPoint(x: 88.575, y: 23.175), control2: CGPoint(x: 88.65, y: 25.5))
        path.addCurve(to: CGPoint(x: 87.3, y: 28.875), control1: CGPoint(x: 88.35, y: 27.75), control2: CGPoint(x: 87.6, y: 27.825))
        path.addCurve(to: CGPoint(x: 86.85, y: 33), control1: CGPoint(x: 87, y: 29.925), control2: CGPoint(x: 87.15, y: 31.5))
        path.addCurve(to: CGPoint(x: 85.35, y: 37.875), control1: CGPoint(x: 86.55, y: 34.5), control2: CGPoint(x: 85.65, y: 36.375))
        path.addCurve(to: CGPoint(x: 85.2, y: 42), control1: CGPoint(x: 85.05, y: 39.375), control2: CGPoint(x: 85.2, y: 40.725))
        path.addCurve(to: CGPoint(x: 85.2, y: 45.75), control1: CGPoint(x: 85.2, y: 43.35), control2: CGPoint(x: 85.05, y: 44.55))
        path.addCurve(to: CGPoint(x: 86.025, y: 49.125), control1: CGPoint(x: 85.35, y: 46.95), control2: CGPoint(x: 85.35, y: 48.525))
        path.addCurve(to: CGPoint(x: 89.325, y: 49.35), control1: CGPoint(x: 86.7, y: 49.725), control2: CGPoint(x: 87.675, y: 48.75))
        path.addCurve(to: CGPoint(x: 95.625, y: 52.65), control1: CGPoint(x: 90.9, y: 49.95), control2: CGPoint(x: 93.525, y: 51.6))
        path.addCurve(to: CGPoint(x: 102.075, y: 55.5), control1: CGPoint(x: 97.8, y: 53.7), control2: CGPoint(x: 100.125, y: 54.675))
        path.addCurve(to: CGPoint(x: 107.4, y: 57.45), control1: CGPoint(x: 104.025, y: 56.325), control2: CGPoint(x: 105.15, y: 56.85))
        path.addCurve(to: CGPoint(x: 115.425, y: 58.95), control1: CGPoint(x: 109.575, y: 58.05), control2: CGPoint(x: 113.4, y: 58.35))
        path.addCurve(to: CGPoint(x: 119.55, y: 61.125), control1: CGPoint(x: 117.525, y: 59.55), control2: CGPoint(x: 118.35, y: 60.075))
        path.addCurve(to: CGPoint(x: 122.85, y: 65.25), control1: CGPoint(x: 120.825, y: 62.175), control2: CGPoint(x: 122.025, y: 63.6))
        path.addCurve(to: CGPoint(x: 124.8, y: 71.25), control1: CGPoint(x: 123.75, y: 66.975), control2: CGPoint(x: 124.35, y: 69.15))
        path.addCurve(to: CGPoint(x: 125.55, y: 78), control1: CGPoint(x: 125.25, y: 73.35), control2: CGPoint(x: 125.475, y: 75.75))
        path.addCurve(to: CGPoint(x: 125.25, y: 84.75), control1: CGPoint(x: 125.625, y: 80.25), control2: CGPoint(x: 125.475, y: 82.65))
        path.addCurve(to: CGPoint(x: 124.35, y: 90.75), control1: CGPoint(x: 125.1, y: 86.85), control2: CGPoint(x: 124.425, y: 88.725))
        path.addCurve(to: CGPoint(x: 124.95, y: 96.75), control1: CGPoint(x: 124.35, y: 92.775), control2: CGPoint(x: 124.575, y: 94.65))
        path.addCurve(to: CGPoint(x: 126.45, y: 103.5), control1: CGPoint(x: 125.325, y: 98.85), control2: CGPoint(x: 126.075, y: 101.25))
        path.addCurve(to: CGPoint(x: 127.05, y: 110.25), control1: CGPoint(x: 126.825, y: 105.75), control2: CGPoint(x: 126.975, y: 108))
        path.addCurve(to: CGPoint(x: 126.75, y: 117), control1: CGPoint(x: 127.125, y: 112.5), control2: CGPoint(x: 126.825, y: 114.9))
        path.addCurve(to: CGPoint(x: 126.75, y: 123), control1: CGPoint(x: 126.675, y: 119.1), control2: CGPoint(x: 126.6, y: 121.125))
        path.addCurve(to: CGPoint(x: 127.575, y: 128.25), control1: CGPoint(x: 126.9, y: 124.875), control2: CGPoint(x: 127.05, y: 126.225))
        path.addCurve(to: CGPoint(x: 129.825, y: 135), control1: CGPoint(x: 128.1, y: 130.275), control2: CGPoint(x: 129.3, y: 132.6))
        path.addCurve(to: CGPoint(x: 130.725, y: 142.5), control1: CGPoint(x: 130.35, y: 137.4), control2: CGPoint(x: 130.65, y: 140.025))
        path.addCurve(to: CGPoint(x: 130.575, y: 150), control1: CGPoint(x: 130.875, y: 144.975), control2: CGPoint(x: 130.65, y: 147.225))
        path.addCurve(to: CGPoint(x: 130.575, y: 159), control1: CGPoint(x: 130.575, y: 152.775), control2: CGPoint(x: 130.5, y: 156))
        path.addCurve(to: CGPoint(x: 131.025, y: 168), control1: CGPoint(x: 130.65, y: 162), control2: CGPoint(x: 130.875, y: 165.225))
        path.addCurve(to: CGPoint(x: 131.625, y: 175.5), control1: CGPoint(x: 131.25, y: 170.775), control2: CGPoint(x: 131.475, y: 173.4))
        path.addCurve(to: CGPoint(x: 132.075, y: 180.75), control1: CGPoint(x: 131.85, y: 177.6), control2: CGPoint(x: 132.075, y: 179.025))
        path.addCurve(to: CGPoint(x: 131.625, y: 186), control1: CGPoint(x: 132.075, y: 182.475), control2: CGPoint(x: 131.55, y: 184.125))
        path.addCurve(to: CGPoint(x: 132.675, y: 192), control1: CGPoint(x: 131.775, y: 187.875), control2: CGPoint(x: 132.45, y: 189.975))
        path.addCurve(to: CGPoint(x: 132.975, y: 198), control1: CGPoint(x: 132.9, y: 194.025), control2: CGPoint(x: 133.05, y: 195.975))
        path.addCurve(to: CGPoint(x: 132.375, y: 204), control1: CGPoint(x: 132.975, y: 200.025), control2: CGPoint(x: 132.675, y: 202.35))
        path.addCurve(to: CGPoint(x: 131.325, y: 208.05), control1: CGPoint(x: 132.15, y: 205.65), control2: CGPoint(x: 131.85, y: 207.15))
        path.addCurve(to: CGPoint(x: 129.375, y: 209.55), control1: CGPoint(x: 130.875, y: 208.95), control2: CGPoint(x: 130.05, y: 209.55))
        path.addCurve(to: CGPoint(x: 127.425, y: 208.2), control1: CGPoint(x: 128.775, y: 209.55), control2: CGPoint(x: 127.95, y: 209.25))
        path.addCurve(to: CGPoint(x: 126.225, y: 203.25), control1: CGPoint(x: 126.9, y: 207.15), control2: CGPoint(x: 126.6, y: 205.2))
        path.addCurve(to: CGPoint(x: 125.175, y: 196.5), control1: CGPoint(x: 125.85, y: 201.3), control2: CGPoint(x: 125.55, y: 198.9))
        path.addCurve(to: CGPoint(x: 124.275, y: 189), control1: CGPoint(x: 124.875, y: 194.1), control2: CGPoint(x: 124.5, y: 191.25))
        path.addCurve(to: CGPoint(x: 124.125, y: 183), control1: CGPoint(x: 124.125, y: 186.75), control2: CGPoint(x: 124.425, y: 185.475))
        path.addCurve(to: CGPoint(x: 122.475, y: 174), control1: CGPoint(x: 123.825, y: 180.525), control2: CGPoint(x: 123.075, y: 177))
        path.addCurve(to: CGPoint(x: 120.825, y: 165), control1: CGPoint(x: 121.95, y: 171), control2: CGPoint(x: 121.5, y: 168.225))
        path.addCurve(to: CGPoint(x: 118.575, y: 154.5), control1: CGPoint(x: 120.225, y: 161.775), control2: CGPoint(x: 119.325, y: 157.725))
        path.addCurve(to: CGPoint(x: 116.475, y: 145.5), control1: CGPoint(x: 117.9, y: 151.275), control2: CGPoint(x: 117.075, y: 148.275))
        path.addCurve(to: CGPoint(x: 114.975, y: 138), control1: CGPoint(x: 115.875, y: 142.725), control2: CGPoint(x: 115.35, y: 140.25))
        path.addCurve(to: CGPoint(x: 114.375, y: 132), control1: CGPoint(x: 114.675, y: 135.75), control2: CGPoint(x: 114.6, y: 134.025))
        path.addCurve(to: CGPoint(x: 113.55, y: 126), control1: CGPoint(x: 114.15, y: 129.975), control2: CGPoint(x: 113.85, y: 128.025))
        path.addCurve(to: CGPoint(x: 112.65, y: 120), control1: CGPoint(x: 113.25, y: 123.975), control2: CGPoint(x: 113.1, y: 122.25))
        path.addCurve(to: CGPoint(x: 111, y: 112.5), control1: CGPoint(x: 112.275, y: 117.75), control2: CGPoint(x: 111.525, y: 114.975))
        path.addCurve(to: CGPoint(x: 109.8, y: 105), control1: CGPoint(x: 110.55, y: 110.025), control2: CGPoint(x: 110.1, y: 107.4))
        path.addCurve(to: CGPoint(x: 109.35, y: 98.25), control1: CGPoint(x: 109.575, y: 102.6), control2: CGPoint(x: 109.5, y: 100.125))
        path.addCurve(to: CGPoint(x: 109.05, y: 93.75), control1: CGPoint(x: 109.275, y: 96.375), control2: CGPoint(x: 109.2, y: 93.75))
        path.addCurve(to: CGPoint(x: 108.75, y: 98.25), control1: CGPoint(x: 108.975, y: 93.75), control2: CGPoint(x: 108.75, y: 96.375))
        path.addCurve(to: CGPoint(x: 109.125, y: 105), control1: CGPoint(x: 108.75, y: 100.125), control2: CGPoint(x: 109.425, y: 102.375))
        path.addCurve(to: CGPoint(x: 107.025, y: 114), control1: CGPoint(x: 108.825, y: 107.625), control2: CGPoint(x: 107.775, y: 110.85))
        path.addCurve(to: CGPoint(x: 104.7, y: 123.75), control1: CGPoint(x: 106.35, y: 117.15), control2: CGPoint(x: 105.45, y: 120.525))
        path.addCurve(to: CGPoint(x: 102.3, y: 133.5), control1: CGPoint(x: 103.875, y: 126.975), control2: CGPoint(x: 102.9, y: 130.65))
        path.addCurve(to: CGPoint(x: 101.1, y: 141), control1: CGPoint(x: 101.7, y: 136.35), control2: CGPoint(x: 101.4, y: 138.75))
        path.addCurve(to: CGPoint(x: 100.5, y: 147), control1: CGPoint(x: 100.8, y: 143.25), control2: CGPoint(x: 100.35, y: 144.975))
        path.addCurve(to: CGPoint(x: 101.925, y: 153), control1: CGPoint(x: 100.65, y: 149.025), control2: CGPoint(x: 101.325, y: 150.975))
        path.addCurve(to: CGPoint(x: 104.1, y: 159), control1: CGPoint(x: 102.525, y: 155.025), control2: CGPoint(x: 103.275, y: 156.75))
        path.addCurve(to: CGPoint(x: 106.95, y: 166.5), control1: CGPoint(x: 104.925, y: 161.25), control2: CGPoint(x: 106.275, y: 163.725))
        path.addCurve(to: CGPoint(x: 108.3, y: 175.5), control1: CGPoint(x: 107.625, y: 169.275), control2: CGPoint(x: 107.925, y: 172.275))
        path.addCurve(to: CGPoint(x: 109.2, y: 186), control1: CGPoint(x: 108.675, y: 178.725), control2: CGPoint(x: 108.975, y: 182.475))
        path.addCurve(to: CGPoint(x: 109.5, y: 196.5), control1: CGPoint(x: 109.425, y: 189.525), control2: CGPoint(x: 109.5, y: 192.75))
        path.addCurve(to: CGPoint(x: 109.05, y: 208.5), control1: CGPoint(x: 109.5, y: 200.25), control2: CGPoint(x: 109.275, y: 204.525))
        path.addCurve(to: CGPoint(x: 108, y: 220.5), control1: CGPoint(x: 108.825, y: 212.475), control2: CGPoint(x: 108.525, y: 216.525))
        path.addCurve(to: CGPoint(x: 105.825, y: 232.5), control1: CGPoint(x: 107.475, y: 224.475), control2: CGPoint(x: 106.425, y: 228.75))
        path.addCurve(to: CGPoint(x: 104.625, y: 243), control1: CGPoint(x: 105.3, y: 236.25), control2: CGPoint(x: 105, y: 239.775))
        path.addCurve(to: CGPoint(x: 103.875, y: 252), control1: CGPoint(x: 104.325, y: 246.225), control2: CGPoint(x: 104.1, y: 249.225))
        path.addCurve(to: CGPoint(x: 103.425, y: 259.5), control1: CGPoint(x: 103.725, y: 254.775), control2: CGPoint(x: 103.5, y: 257.025))
        path.addCurve(to: CGPoint(x: 103.575, y: 267), control1: CGPoint(x: 103.425, y: 261.975), control2: CGPoint(x: 103.425, y: 264.525))
        path.addCurve(to: CGPoint(x: 104.625, y: 274.5), control1: CGPoint(x: 103.8, y: 269.475), control2: CGPoint(x: 104.25, y: 272.025))
        path.addCurve(to: CGPoint(x: 105.825, y: 282), control1: CGPoint(x: 105, y: 276.975), control2: CGPoint(x: 105.675, y: 279.225))
        path.addCurve(to: CGPoint(x: 105.825, y: 291), control1: CGPoint(x: 106.05, y: 284.775), control2: CGPoint(x: 106.05, y: 287.775))
        path.addCurve(to: CGPoint(x: 104.625, y: 301.5), control1: CGPoint(x: 105.675, y: 294.225), control2: CGPoint(x: 105.075, y: 297.975))
        path.addCurve(to: CGPoint(x: 103.125, y: 312), control1: CGPoint(x: 104.175, y: 305.025), control2: CGPoint(x: 103.575, y: 308.475))
        path.addCurve(to: CGPoint(x: 101.925, y: 322.5), control1: CGPoint(x: 102.675, y: 315.525), control2: CGPoint(x: 102.3, y: 319.275))
        path.addCurve(to: CGPoint(x: 101.175, y: 331.5), control1: CGPoint(x: 101.625, y: 325.725), control2: CGPoint(x: 101.325, y: 328.725))
        path.addCurve(to: CGPoint(x: 101.025, y: 339), control1: CGPoint(x: 101.025, y: 334.275), control2: CGPoint(x: 101.475, y: 336.75))
        path.addCurve(to: CGPoint(x: 98.7, y: 345), control1: CGPoint(x: 100.65, y: 341.25), control2: CGPoint(x: 98.7, y: 342.975))
        path.addCurve(to: CGPoint(x: 101.25, y: 351), control1: CGPoint(x: 98.7, y: 347.025), control2: CGPoint(x: 100.725, y: 349.275))
        path.addCurve(to: CGPoint(x: 101.7, y: 355.5), control1: CGPoint(x: 101.775, y: 352.725), control2: CGPoint(x: 102, y: 354.3))
        path.addCurve(to: CGPoint(x: 99.3, y: 358.125), control1: CGPoint(x: 101.4, y: 356.7), control2: CGPoint(x: 100.725, y: 357.6))
        path.addCurve(to: CGPoint(x: 93, y: 358.5), control1: CGPoint(x: 97.875, y: 358.65), control2: CGPoint(x: 94.575, y: 358.65))
        path.addCurve(to: CGPoint(x: 89.7, y: 357.375), control1: CGPoint(x: 91.425, y: 358.35), control2: CGPoint(x: 90.375, y: 358.275))
        path.addCurve(to: CGPoint(x: 88.95, y: 353.25), control1: CGPoint(x: 89.025, y: 356.475), control2: CGPoint(x: 88.95, y: 355.05))
        path.addCurve(to: CGPoint(x: 89.7, y: 346.5), control1: CGPoint(x: 88.95, y: 351.45), control2: CGPoint(x: 89.775, y: 348.9))
        path.addCurve(to: CGPoint(x: 88.575, y: 339), control1: CGPoint(x: 89.625, y: 344.1), control2: CGPoint(x: 88.875, y: 341.775))
        path.addCurve(to: CGPoint(x: 88.125, y: 330), control1: CGPoint(x: 88.35, y: 336.225), control2: CGPoint(x: 88.425, y: 333.225))
        path.addCurve(to: CGPoint(x: 86.925, y: 319.5), control1: CGPoint(x: 87.825, y: 326.775), control2: CGPoint(x: 87.45, y: 323.25))
        path.addCurve(to: CGPoint(x: 84.975, y: 307.5), control1: CGPoint(x: 86.4, y: 315.75), control2: CGPoint(x: 85.575, y: 311.25))
        path.addCurve(to: CGPoint(x: 83.175, y: 297), control1: CGPoint(x: 84.375, y: 303.75), control2: CGPoint(x: 83.55, y: 300))
        path.addCurve(to: CGPoint(x: 82.575, y: 289.5), control1: CGPoint(x: 82.8, y: 294), control2: CGPoint(x: 82.65, y: 292.275))
        path.addCurve(to: CGPoint(x: 82.875, y: 280.5), control1: CGPoint(x: 82.5, y: 286.725), control2: CGPoint(x: 82.65, y: 283.5))
        path.addCurve(to: CGPoint(x: 84.075, y: 271.5), control1: CGPoint(x: 83.1, y: 277.5), control2: CGPoint(x: 83.775, y: 274.275))
        path.addCurve(to: CGPoint(x: 84.675, y: 264), control1: CGPoint(x: 84.375, y: 268.725), control2: CGPoint(x: 84.675, y: 266.4))
        path.addCurve(to: CGPoint(x: 83.925, y: 257.25), control1: CGPoint(x: 84.675, y: 261.6), control2: CGPoint(x: 84.3, y: 259.5))
        path.addCurve(to: CGPoint(x: 82.425, y: 250.5), control1: CGPoint(x: 83.55, y: 255), control2: CGPoint(x: 82.875, y: 253.125))
        path.addCurve(to: CGPoint(x: 81.225, y: 241.5), control1: CGPoint(x: 81.975, y: 247.875), control2: CGPoint(x: 81.675, y: 245.025))
        path.addCurve(to: CGPoint(x: 79.875, y: 229.5), control1: CGPoint(x: 80.775, y: 237.975), control2: CGPoint(x: 80.325, y: 233.775))
        path.addCurve(to: CGPoint(x: 78.375, y: 216), control1: CGPoint(x: 79.425, y: 225.225), control2: CGPoint(x: 78.825, y: 220.5))
        path.addCurve(to: CGPoint(x: 77.025, y: 202.5), control1: CGPoint(x: 77.925, y: 211.5), control2: CGPoint(x: 77.25, y: 206.475))
        path.addCurve(to: CGPoint(x: 77.1, y: 192), control1: CGPoint(x: 76.8, y: 198.525), control2: CGPoint(x: 77.25, y: 194.775))
        path.addCurve(to: CGPoint(x: 76.35, y: 186), control1: CGPoint(x: 77.025, y: 189.225), control2: CGPoint(x: 76.725, y: 187.275))
        path.addCurve(to: CGPoint(x: 75, y: 184.5), control1: CGPoint(x: 75.975, y: 184.725), control2: CGPoint(x: 75.45, y: 184.5))
        path.addCurve(to: CGPoint(x: 73.65, y: 186), control1: CGPoint(x: 74.55, y: 184.5), control2: CGPoint(x: 74.025, y: 184.725))
        path.addCurve(to: CGPoint(x: 72.9, y: 192), control1: CGPoint(x: 73.275, y: 187.275), control2: CGPoint(x: 72.975, y: 189.225))
        path.addCurve(to: CGPoint(x: 72.975, y: 202.5), control1: CGPoint(x: 72.75, y: 194.775), control2: CGPoint(x: 73.2, y: 198.525))
        path.addCurve(to: CGPoint(x: 71.625, y: 216), control1: CGPoint(x: 72.75, y: 206.475), control2: CGPoint(x: 72.075, y: 211.5))
        path.addCurve(to: CGPoint(x: 70.125, y: 229.5), control1: CGPoint(x: 71.175, y: 220.5), control2: CGPoint(x: 70.575, y: 225.225))
        path.addCurve(to: CGPoint(x: 68.775, y: 241.5), control1: CGPoint(x: 69.675, y: 233.775), control2: CGPoint(x: 69.225, y: 237.975))
        path.addCurve(to: CGPoint(x: 67.575, y: 250.5), control1: CGPoint(x: 68.325, y: 245.025), control2: CGPoint(x: 68.025, y: 247.875))
        path.addCurve(to: CGPoint(x: 66.075, y: 257.25), control1: CGPoint(x: 67.125, y: 253.125), control2: CGPoint(x: 66.45, y: 255))
        path.addCurve(to: CGPoint(x: 65.325, y: 264), control1: CGPoint(x: 65.7, y: 259.5), control2: CGPoint(x: 65.325, y: 261.6))
        path.addCurve(to: CGPoint(x: 65.925, y: 271.5), control1: CGPoint(x: 65.325, y: 266.4), control2: CGPoint(x: 65.625, y: 268.725))
        path.addCurve(to: CGPoint(x: 67.125, y: 280.5), control1: CGPoint(x: 66.225, y: 274.275), control2: CGPoint(x: 66.9, y: 277.5))
        path.addCurve(to: CGPoint(x: 67.425, y: 289.5), control1: CGPoint(x: 67.35, y: 283.5), control2: CGPoint(x: 67.5, y: 286.725))
        path.addCurve(to: CGPoint(x: 66.825, y: 297), control1: CGPoint(x: 67.35, y: 292.275), control2: CGPoint(x: 67.2, y: 294))
        path.addCurve(to: CGPoint(x: 65.025, y: 307.5), control1: CGPoint(x: 66.45, y: 300), control2: CGPoint(x: 65.625, y: 303.75))
        path.addCurve(to: CGPoint(x: 63.075, y: 319.5), control1: CGPoint(x: 64.425, y: 311.25), control2: CGPoint(x: 63.6, y: 315.75))
        path.addCurve(to: CGPoint(x: 61.875, y: 330), control1: CGPoint(x: 62.55, y: 323.25), control2: CGPoint(x: 62.175, y: 326.775))
        path.addCurve(to: CGPoint(x: 61.425, y: 339), control1: CGPoint(x: 61.575, y: 333.225), control2: CGPoint(x: 61.65, y: 336.225))
        path.addCurve(to: CGPoint(x: 60.3, y: 346.5), control1: CGPoint(x: 61.125, y: 341.775), control2: CGPoint(x: 60.375, y: 344.1))
        path.addCurve(to: CGPoint(x: 61.05, y: 353.25), control1: CGPoint(x: 60.225, y: 348.9), control2: CGPoint(x: 61.05, y: 351.45))
        path.addCurve(to: CGPoint(x: 60.3, y: 357.375), control1: CGPoint(x: 61.05, y: 355.05), control2: CGPoint(x: 60.975, y: 356.475))
        path.addCurve(to: CGPoint(x: 57, y: 358.5), control1: CGPoint(x: 59.625, y: 358.275), control2: CGPoint(x: 58.575, y: 358.35))
        path.addCurve(to: CGPoint(x: 50.7, y: 358.125), control1: CGPoint(x: 55.425, y: 358.65), control2: CGPoint(x: 52.125, y: 358.65))
        path.addCurve(to: CGPoint(x: 48.3, y: 355.5), control1: CGPoint(x: 49.275, y: 357.6), control2: CGPoint(x: 48.6, y: 356.7))
        path.addCurve(to: CGPoint(x: 48.75, y: 351), control1: CGPoint(x: 48, y: 354.3), control2: CGPoint(x: 48.225, y: 352.725))
        path.addCurve(to: CGPoint(x: 51.3, y: 345), control1: CGPoint(x: 49.275, y: 349.275), control2: CGPoint(x: 51.3, y: 347.025))
        path.addCurve(to: CGPoint(x: 48.975, y: 339), control1: CGPoint(x: 51.3, y: 342.975), control2: CGPoint(x: 49.35, y: 341.25))
        path.addCurve(to: CGPoint(x: 48.825, y: 331.5), control1: CGPoint(x: 48.525, y: 336.75), control2: CGPoint(x: 48.975, y: 334.275))
        path.addCurve(to: CGPoint(x: 48.075, y: 322.5), control1: CGPoint(x: 48.675, y: 328.725), control2: CGPoint(x: 48.375, y: 325.725))
        path.addCurve(to: CGPoint(x: 46.875, y: 312), control1: CGPoint(x: 47.7, y: 319.275), control2: CGPoint(x: 47.325, y: 315.525))
        path.addCurve(to: CGPoint(x: 45.375, y: 301.5), control1: CGPoint(x: 46.425, y: 308.475), control2: CGPoint(x: 45.825, y: 305.025))
        path.addCurve(to: CGPoint(x: 44.175, y: 291), control1: CGPoint(x: 44.925, y: 297.975), control2: CGPoint(x: 44.325, y: 294.225))
        path.addCurve(to: CGPoint(x: 44.175, y: 282), control1: CGPoint(x: 43.95, y: 287.775), control2: CGPoint(x: 43.95, y: 284.775))
        path.addCurve(to: CGPoint(x: 45.375, y: 274.5), control1: CGPoint(x: 44.325, y: 279.225), control2: CGPoint(x: 45, y: 276.975))
        path.addCurve(to: CGPoint(x: 46.425, y: 267), control1: CGPoint(x: 45.75, y: 272.025), control2: CGPoint(x: 46.2, y: 269.475))
        path.addCurve(to: CGPoint(x: 46.575, y: 259.5), control1: CGPoint(x: 46.575, y: 264.525), control2: CGPoint(x: 46.575, y: 261.975))
        path.addCurve(to: CGPoint(x: 46.125, y: 252), control1: CGPoint(x: 46.5, y: 257.025), control2: CGPoint(x: 46.275, y: 254.775))
        path.addCurve(to: CGPoint(x: 45.375, y: 243), control1: CGPoint(x: 45.9, y: 249.225), control2: CGPoint(x: 45.675, y: 246.225))
        path.addCurve(to: CGPoint(x: 44.175, y: 232.5), control1: CGPoint(x: 45, y: 239.775), control2: CGPoint(x: 44.7, y: 236.25))
        path.addCurve(to: CGPoint(x: 42, y: 220.5), control1: CGPoint(x: 43.575, y: 228.75), control2: CGPoint(x: 42.525, y: 224.475))
        path.addCurve(to: CGPoint(x: 40.95, y: 208.5), control1: CGPoint(x: 41.475, y: 216.525), control2: CGPoint(x: 41.175, y: 212.475))
        path.addCurve(to: CGPoint(x: 40.5, y: 196.5), control1: CGPoint(x: 40.725, y: 204.525), control2: CGPoint(x: 40.5, y: 200.25))
        path.addCurve(to: CGPoint(x: 40.8, y: 186), control1: CGPoint(x: 40.5, y: 192.75), control2: CGPoint(x: 40.575, y: 189.525))
        path.addCurve(to: CGPoint(x: 41.7, y: 175.5), control1: CGPoint(x: 41.025, y: 182.475), control2: CGPoint(x: 41.325, y: 178.725))
        path.addCurve(to: CGPoint(x: 43.05, y: 166.5), control1: CGPoint(x: 42.075, y: 172.275), control2: CGPoint(x: 42.375, y: 169.275))
        path.addCurve(to: CGPoint(x: 45.9, y: 159), control1: CGPoint(x: 43.725, y: 163.725), control2: CGPoint(x: 45.075, y: 161.25))
        path.addCurve(to: CGPoint(x: 48.075, y: 153), control1: CGPoint(x: 46.725, y: 156.75), control2: CGPoint(x: 47.475, y: 155.025))
        path.addCurve(to: CGPoint(x: 49.5, y: 147), control1: CGPoint(x: 48.675, y: 150.975), control2: CGPoint(x: 49.35, y: 149.025))
        path.addCurve(to: CGPoint(x: 48.9, y: 141), control1: CGPoint(x: 49.65, y: 144.975), control2: CGPoint(x: 49.2, y: 143.25))
        path.addCurve(to: CGPoint(x: 47.7, y: 133.5), control1: CGPoint(x: 48.6, y: 138.75), control2: CGPoint(x: 48.3, y: 136.35))
        path.addCurve(to: CGPoint(x: 45.3, y: 123.75), control1: CGPoint(x: 47.1, y: 130.65), control2: CGPoint(x: 46.125, y: 126.975))
        path.addCurve(to: CGPoint(x: 42.975, y: 114), control1: CGPoint(x: 44.55, y: 120.525), control2: CGPoint(x: 43.65, y: 117.15))
        path.addCurve(to: CGPoint(x: 40.875, y: 105), control1: CGPoint(x: 42.225, y: 110.85), control2: CGPoint(x: 41.175, y: 107.625))
        path.addCurve(to: CGPoint(x: 41.25, y: 98.25), control1: CGPoint(x: 40.575, y: 102.375), control2: CGPoint(x: 41.25, y: 100.125))
        path.addCurve(to: CGPoint(x: 40.95, y: 93.75), control1: CGPoint(x: 41.25, y: 96.375), control2: CGPoint(x: 41.025, y: 93.75))
        path.addCurve(to: CGPoint(x: 40.65, y: 98.25), control1: CGPoint(x: 40.8, y: 93.75), control2: CGPoint(x: 40.725, y: 96.375))
        path.addCurve(to: CGPoint(x: 40.2, y: 105), control1: CGPoint(x: 40.5, y: 100.125), control2: CGPoint(x: 40.425, y: 102.6))
        path.addCurve(to: CGPoint(x: 39, y: 112.5), control1: CGPoint(x: 39.9, y: 107.4), control2: CGPoint(x: 39.45, y: 110.025))
        path.addCurve(to: CGPoint(x: 37.35, y: 120), control1: CGPoint(x: 38.475, y: 114.975), control2: CGPoint(x: 37.725, y: 117.75))
        path.addCurve(to: CGPoint(x: 36.45, y: 126), control1: CGPoint(x: 36.9, y: 122.25), control2: CGPoint(x: 36.75, y: 123.975))
        path.addCurve(to: CGPoint(x: 35.625, y: 132), control1: CGPoint(x: 36.15, y: 128.025), control2: CGPoint(x: 35.85, y: 129.975))
        path.addCurve(to: CGPoint(x: 35.025, y: 138), control1: CGPoint(x: 35.4, y: 134.025), control2: CGPoint(x: 35.325, y: 135.75))
        path.addCurve(to: CGPoint(x: 33.525, y: 145.5), control1: CGPoint(x: 34.65, y: 140.25), control2: CGPoint(x: 34.125, y: 142.725))
        path.addCurve(to: CGPoint(x: 31.425, y: 154.5), control1: CGPoint(x: 32.925, y: 148.275), control2: CGPoint(x: 32.1, y: 151.275))
        path.addCurve(to: CGPoint(x: 29.175, y: 165), control1: CGPoint(x: 30.675, y: 157.725), control2: CGPoint(x: 29.775, y: 161.775))
        path.addCurve(to: CGPoint(x: 27.525, y: 174), control1: CGPoint(x: 28.5, y: 168.225), control2: CGPoint(x: 28.05, y: 171))
        path.addCurve(to: CGPoint(x: 25.875, y: 183), control1: CGPoint(x: 26.925, y: 177), control2: CGPoint(x: 26.175, y: 180.525))
        path.addCurve(to: CGPoint(x: 25.725, y: 189), control1: CGPoint(x: 25.575, y: 185.475), control2: CGPoint(x: 25.875, y: 186.75))
        path.addCurve(to: CGPoint(x: 24.825, y: 196.5), control1: CGPoint(x: 25.5, y: 191.25), control2: CGPoint(x: 25.125, y: 194.1))
        path.addCurve(to: CGPoint(x: 23.775, y: 203.25), control1: CGPoint(x: 24.45, y: 198.9), control2: CGPoint(x: 24.15, y: 201.3))
        path.addCurve(to: CGPoint(x: 22.575, y: 208.2), control1: CGPoint(x: 23.4, y: 205.2), control2: CGPoint(x: 23.1, y: 207.15))
        path.addCurve(to: CGPoint(x: 20.625, y: 209.55), control1: CGPoint(x: 22.05, y: 209.25), control2: CGPoint(x: 21.225, y: 209.55))
        path.addCurve(to: CGPoint(x: 18.675, y: 208.05), control1: CGPoint(x: 19.95, y: 209.55), control2: CGPoint(x: 19.125, y: 208.95))
        path.addCurve(to: CGPoint(x: 17.625, y: 204), control1: CGPoint(x: 18.15, y: 207.15), control2: CGPoint(x: 17.85, y: 205.65))
        path.addCurve(to: CGPoint(x: 17.025, y: 198), control1: CGPoint(x: 17.325, y: 202.35), control2: CGPoint(x: 17.025, y: 200.025))
        path.addCurve(to: CGPoint(x: 17.325, y: 192), control1: CGPoint(x: 16.95, y: 195.975), control2: CGPoint(x: 17.1, y: 194.025))
        path.addCurve(to: CGPoint(x: 18.375, y: 186), control1: CGPoint(x: 17.55, y: 189.975), control2: CGPoint(x: 18.225, y: 187.875))
        path.addCurve(to: CGPoint(x: 17.925, y: 180.75), control1: CGPoint(x: 18.45, y: 184.125), control2: CGPoint(x: 17.925, y: 182.475))
        path.addCurve(to: CGPoint(x: 18.375, y: 175.5), control1: CGPoint(x: 17.925, y: 179.025), control2: CGPoint(x: 18.15, y: 177.6))
        path.addCurve(to: CGPoint(x: 18.975, y: 168), control1: CGPoint(x: 18.525, y: 173.4), control2: CGPoint(x: 18.75, y: 170.775))
        path.addCurve(to: CGPoint(x: 19.425, y: 159), control1: CGPoint(x: 19.125, y: 165.225), control2: CGPoint(x: 19.35, y: 162))
        path.addCurve(to: CGPoint(x: 19.425, y: 150), control1: CGPoint(x: 19.5, y: 156), control2: CGPoint(x: 19.425, y: 152.775))
        path.addCurve(to: CGPoint(x: 19.275, y: 142.5), control1: CGPoint(x: 19.35, y: 147.225), control2: CGPoint(x: 19.125, y: 144.975))
        path.addCurve(to: CGPoint(x: 20.175, y: 135), control1: CGPoint(x: 19.35, y: 140.025), control2: CGPoint(x: 19.65, y: 137.4))
        path.addCurve(to: CGPoint(x: 22.425, y: 128.25), control1: CGPoint(x: 20.7, y: 132.6), control2: CGPoint(x: 21.9, y: 130.275))
        path.addCurve(to: CGPoint(x: 23.25, y: 123), control1: CGPoint(x: 22.95, y: 126.225), control2: CGPoint(x: 23.1, y: 124.875))
        path.addCurve(to: CGPoint(x: 23.25, y: 117), control1: CGPoint(x: 23.4, y: 121.125), control2: CGPoint(x: 23.325, y: 119.1))
        path.addCurve(to: CGPoint(x: 22.95, y: 110.25), control1: CGPoint(x: 23.175, y: 114.9), control2: CGPoint(x: 22.875, y: 112.5))
        path.addCurve(to: CGPoint(x: 23.55, y: 103.5), control1: CGPoint(x: 23.025, y: 108), control2: CGPoint(x: 23.175, y: 105.75))
        path.addCurve(to: CGPoint(x: 25.05, y: 96.75), control1: CGPoint(x: 23.925, y: 101.25), control2: CGPoint(x: 24.675, y: 98.85))
        path.addCurve(to: CGPoint(x: 25.65, y: 90.75), control1: CGPoint(x: 25.425, y: 94.65), control2: CGPoint(x: 25.65, y: 92.775))
        path.addCurve(to: CGPoint(x: 24.75, y: 84.75), control1: CGPoint(x: 25.575, y: 88.725), control2: CGPoint(x: 24.9, y: 86.85))
        path.addCurve(to: CGPoint(x: 24.45, y: 78), control1: CGPoint(x: 24.525, y: 82.65), control2: CGPoint(x: 24.375, y: 80.25))
        path.addCurve(to: CGPoint(x: 25.2, y: 71.25), control1: CGPoint(x: 24.525, y: 75.75), control2: CGPoint(x: 24.75, y: 73.35))
        path.addCurve(to: CGPoint(x: 27.15, y: 65.25), control1: CGPoint(x: 25.65, y: 69.15), control2: CGPoint(x: 26.25, y: 66.975))
        path.addCurve(to: CGPoint(x: 30.45, y: 61.125), control1: CGPoint(x: 27.975, y: 63.6), control2: CGPoint(x: 29.175, y: 62.175))
        path.addCurve(to: CGPoint(x: 34.575, y: 58.95), control1: CGPoint(x: 31.65, y: 60.075), control2: CGPoint(x: 32.475, y: 59.55))
        path.addCurve(to: CGPoint(x: 42.6, y: 57.45), control1: CGPoint(x: 36.6, y: 58.35), control2: CGPoint(x: 40.425, y: 58.05))
        path.addCurve(to: CGPoint(x: 47.925, y: 55.5), control1: CGPoint(x: 44.85, y: 56.85), control2: CGPoint(x: 45.975, y: 56.325))
        path.addCurve(to: CGPoint(x: 54.375, y: 52.65), control1: CGPoint(x: 49.875, y: 54.675), control2: CGPoint(x: 52.275, y: 53.7))
        path.addCurve(to: CGPoint(x: 60.675, y: 49.35), control1: CGPoint(x: 56.475, y: 51.6), control2: CGPoint(x: 59.1, y: 49.95))
        path.addCurve(to: CGPoint(x: 63.975, y: 49.125), control1: CGPoint(x: 62.325, y: 48.75), control2: CGPoint(x: 63.3, y: 49.725))
        path.addCurve(to: CGPoint(x: 64.8, y: 45.75), control1: CGPoint(x: 64.65, y: 48.525), control2: CGPoint(x: 64.65, y: 46.95))
        path.addCurve(to: CGPoint(x: 64.8, y: 42), control1: CGPoint(x: 64.95, y: 44.55), control2: CGPoint(x: 64.8, y: 43.35))
        path.addCurve(to: CGPoint(x: 64.65, y: 37.875), control1: CGPoint(x: 64.8, y: 40.725), control2: CGPoint(x: 64.95, y: 39.375))
        path.addCurve(to: CGPoint(x: 63.15, y: 33), control1: CGPoint(x: 64.35, y: 36.375), control2: CGPoint(x: 63.45, y: 34.5))
        path.addCurve(to: CGPoint(x: 62.7, y: 28.875), control1: CGPoint(x: 62.85, y: 31.5), control2: CGPoint(x: 63, y: 29.925))
        path.addCurve(to: CGPoint(x: 61.5, y: 26.625), control1: CGPoint(x: 62.4, y: 27.825), control2: CGPoint(x: 61.65, y: 27.75))
        path.addCurve(to: CGPoint(x: 61.65, y: 22.125), control1: CGPoint(x: 61.35, y: 25.5), control2: CGPoint(x: 61.425, y: 23.175))
        path.addCurve(to: CGPoint(x: 62.7, y: 20.25), control1: CGPoint(x: 61.875, y: 21.075), control2: CGPoint(x: 62.4, y: 21.525))
        path.addCurve(to: CGPoint(x: 63.45, y: 14.625), control1: CGPoint(x: 63, y: 18.975), control2: CGPoint(x: 62.925, y: 16.425))
        path.addCurve(to: CGPoint(x: 65.7, y: 9.60002), control1: CGPoint(x: 63.975, y: 12.825), control2: CGPoint(x: 64.65, y: 10.95))
        path.addCurve(to: CGPoint(x: 69.75, y: 6.60002), control1: CGPoint(x: 66.75, y: 8.25002), control2: CGPoint(x: 68.175, y: 7.20002))
        path.addCurve(to: CGPoint(x: 75, y: 6.00002), control1: CGPoint(x: 71.325, y: 6.00002), control2: CGPoint(x: 73.275, y: 6.00002))
        path.closeSubpath()
        return path
    }

    private static func path1() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 77.175, y: 46.5))
        path.addCurve(to: CGPoint(x: 83.025, y: 43.125), control1: CGPoint(x: 78.15, y: 44.1), control2: CGPoint(x: 81.9, y: 42.6))
        path.addCurve(to: CGPoint(x: 84, y: 49.5), control1: CGPoint(x: 84.15, y: 43.65), control2: CGPoint(x: 84.3, y: 47.475))
        path.addCurve(to: CGPoint(x: 81.075, y: 55.5), control1: CGPoint(x: 83.625, y: 51.6), control2: CGPoint(x: 82.125, y: 54.15))
        path.addCurve(to: CGPoint(x: 77.475, y: 57.75), control1: CGPoint(x: 79.95, y: 56.85), control2: CGPoint(x: 78.15, y: 59.25))
        path.addCurve(to: CGPoint(x: 77.175, y: 46.5), control1: CGPoint(x: 76.875, y: 56.25), control2: CGPoint(x: 76.275, y: 48.975))
        path.closeSubpath()
        return path
    }

    private static func path2() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 72.825, y: 46.5001))
        path.addCurve(to: CGPoint(x: 66.975, y: 43.1251), control1: CGPoint(x: 71.85, y: 44.1001), control2: CGPoint(x: 68.1, y: 42.6001))
        path.addCurve(to: CGPoint(x: 66, y: 49.5001), control1: CGPoint(x: 65.85, y: 43.6501), control2: CGPoint(x: 65.7, y: 47.4751))
        path.addCurve(to: CGPoint(x: 69, y: 55.5001), control1: CGPoint(x: 66.375, y: 51.6001), control2: CGPoint(x: 67.875, y: 54.1501))
        path.addCurve(to: CGPoint(x: 72.525, y: 57.7501), control1: CGPoint(x: 70.05, y: 56.8501), control2: CGPoint(x: 71.85, y: 59.25))
        path.addCurve(to: CGPoint(x: 72.825, y: 46.5001), control1: CGPoint(x: 73.125, y: 56.2501), control2: CGPoint(x: 73.725, y: 48.9751))
        path.closeSubpath()
        return path
    }

    private static func path3() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 85.425, y: 48))
        path.addCurve(to: CGPoint(x: 86.475, y: 52.5), control1: CGPoint(x: 85.875, y: 47.325), control2: CGPoint(x: 84.75, y: 51.225))
        path.addCurve(to: CGPoint(x: 95.475, y: 55.875), control1: CGPoint(x: 88.125, y: 53.85), control2: CGPoint(x: 92.325, y: 54.675))
        path.addCurve(to: CGPoint(x: 105.375, y: 59.625), control1: CGPoint(x: 98.625, y: 57.075), control2: CGPoint(x: 105.15, y: 58.8))
        path.addCurve(to: CGPoint(x: 97.05, y: 60.75), control1: CGPoint(x: 105.675, y: 60.45), control2: CGPoint(x: 99.975, y: 60.75))
        path.addCurve(to: CGPoint(x: 88.125, y: 59.55), control1: CGPoint(x: 94.2, y: 60.75), control2: CGPoint(x: 90.375, y: 60.225))
        path.addCurve(to: CGPoint(x: 83.925, y: 56.625), control1: CGPoint(x: 85.95, y: 58.875), control2: CGPoint(x: 84.375, y: 58.575))
        path.addCurve(to: CGPoint(x: 85.425, y: 48), control1: CGPoint(x: 83.475, y: 54.675), control2: CGPoint(x: 84.975, y: 48.675))
        path.closeSubpath()
        return path
    }

    private static func path4() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 64.575, y: 48))
        path.addCurve(to: CGPoint(x: 63.525, y: 52.5), control1: CGPoint(x: 64.125, y: 47.325), control2: CGPoint(x: 65.25, y: 51.225))
        path.addCurve(to: CGPoint(x: 54.525, y: 55.875), control1: CGPoint(x: 61.875, y: 53.85), control2: CGPoint(x: 57.675, y: 54.675))
        path.addCurve(to: CGPoint(x: 44.625, y: 59.625), control1: CGPoint(x: 51.375, y: 57.075), control2: CGPoint(x: 44.85, y: 58.8))
        path.addCurve(to: CGPoint(x: 52.95, y: 60.75), control1: CGPoint(x: 44.325, y: 60.45), control2: CGPoint(x: 50.025, y: 60.75))
        path.addCurve(to: CGPoint(x: 61.875, y: 59.55), control1: CGPoint(x: 55.8, y: 60.75), control2: CGPoint(x: 59.625, y: 60.225))
        path.addCurve(to: CGPoint(x: 66.075, y: 56.625), control1: CGPoint(x: 64.05, y: 58.875), control2: CGPoint(x: 65.625, y: 58.575))
        path.addCurve(to: CGPoint(x: 64.575, y: 48), control1: CGPoint(x: 66.525, y: 54.675), control2: CGPoint(x: 65.025, y: 48.675))
        path.closeSubpath()
        return path
    }

    private static func path5() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.65, y: 67.5))
        path.addCurve(to: CGPoint(x: 81.525, y: 63.375), control1: CGPoint(x: 77.475, y: 65.1), control2: CGPoint(x: 78.825, y: 64.275))
        path.addCurve(to: CGPoint(x: 93, y: 62.25), control1: CGPoint(x: 84.225, y: 62.475), control2: CGPoint(x: 89.55, y: 62.1))
        path.addCurve(to: CGPoint(x: 102, y: 64.125), control1: CGPoint(x: 96.375, y: 62.4), control2: CGPoint(x: 99.675, y: 62.85))
        path.addCurve(to: CGPoint(x: 107.025, y: 69.75), control1: CGPoint(x: 104.325, y: 65.4), control2: CGPoint(x: 106.05, y: 67.425))
        path.addCurve(to: CGPoint(x: 108, y: 78), control1: CGPoint(x: 108.075, y: 72.075), control2: CGPoint(x: 108.225, y: 75.375))
        path.addCurve(to: CGPoint(x: 105.6, y: 85.5), control1: CGPoint(x: 107.775, y: 80.625), control2: CGPoint(x: 107.475, y: 83.55))
        path.addCurve(to: CGPoint(x: 96.975, y: 89.625), control1: CGPoint(x: 103.8, y: 87.45), control2: CGPoint(x: 100.35, y: 88.875))
        path.addCurve(to: CGPoint(x: 85.575, y: 90), control1: CGPoint(x: 93.6, y: 90.375), control2: CGPoint(x: 88.725, y: 90.225))
        path.addCurve(to: CGPoint(x: 78.075, y: 88.125), control1: CGPoint(x: 82.425, y: 89.775), control2: CGPoint(x: 79.5, y: 90.15))
        path.addCurve(to: CGPoint(x: 76.65, y: 78), control1: CGPoint(x: 76.575, y: 86.1), control2: CGPoint(x: 76.875, y: 81.45))
        path.addCurve(to: CGPoint(x: 76.65, y: 67.5), control1: CGPoint(x: 76.425, y: 74.55), control2: CGPoint(x: 75.825, y: 69.975))
        path.closeSubpath()
        return path
    }

    private static func path6() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.35, y: 67.5))
        path.addCurve(to: CGPoint(x: 68.475, y: 63.375), control1: CGPoint(x: 72.525, y: 65.1), control2: CGPoint(x: 71.175, y: 64.275))
        path.addCurve(to: CGPoint(x: 57, y: 62.25), control1: CGPoint(x: 65.775, y: 62.475), control2: CGPoint(x: 60.45, y: 62.1))
        path.addCurve(to: CGPoint(x: 48, y: 64.125), control1: CGPoint(x: 53.625, y: 62.4), control2: CGPoint(x: 50.325, y: 62.85))
        path.addCurve(to: CGPoint(x: 42.975, y: 69.75), control1: CGPoint(x: 45.675, y: 65.4), control2: CGPoint(x: 43.95, y: 67.425))
        path.addCurve(to: CGPoint(x: 42, y: 78), control1: CGPoint(x: 41.925, y: 72.075), control2: CGPoint(x: 41.775, y: 75.375))
        path.addCurve(to: CGPoint(x: 44.4, y: 85.5), control1: CGPoint(x: 42.225, y: 80.625), control2: CGPoint(x: 42.525, y: 83.55))
        path.addCurve(to: CGPoint(x: 53.025, y: 89.625), control1: CGPoint(x: 46.2, y: 87.45), control2: CGPoint(x: 49.65, y: 88.875))
        path.addCurve(to: CGPoint(x: 64.425, y: 90), control1: CGPoint(x: 56.4, y: 90.375), control2: CGPoint(x: 61.275, y: 90.225))
        path.addCurve(to: CGPoint(x: 71.925, y: 88.125), control1: CGPoint(x: 67.575, y: 89.775), control2: CGPoint(x: 70.5, y: 90.15))
        path.addCurve(to: CGPoint(x: 73.35, y: 78), control1: CGPoint(x: 73.425, y: 86.1), control2: CGPoint(x: 73.125, y: 81.45))
        path.addCurve(to: CGPoint(x: 73.35, y: 67.5), control1: CGPoint(x: 73.575, y: 74.55), control2: CGPoint(x: 74.175, y: 69.975))
        path.closeSubpath()
        return path
    }

    private static func path7() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.275, y: 93.375))
        path.addCurve(to: CGPoint(x: 83.925, y: 92.25), control1: CGPoint(x: 77.475, y: 91.05), control2: CGPoint(x: 81.15, y: 92.1))
        path.addCurve(to: CGPoint(x: 92.55, y: 94.125), control1: CGPoint(x: 86.625, y: 92.4), control2: CGPoint(x: 90.9, y: 92.85))
        path.addCurve(to: CGPoint(x: 94.05, y: 99.75), control1: CGPoint(x: 94.275, y: 95.4), control2: CGPoint(x: 93.75, y: 97.8))
        path.addCurve(to: CGPoint(x: 93.975, y: 105.75), control1: CGPoint(x: 94.275, y: 101.7), control2: CGPoint(x: 96.975, y: 104.7))
        path.addCurve(to: CGPoint(x: 76.35, y: 106.05), control1: CGPoint(x: 91.05, y: 106.8), control2: CGPoint(x: 79.275, y: 108.15))
        path.addCurve(to: CGPoint(x: 76.275, y: 93.375), control1: CGPoint(x: 73.35, y: 104.025), control2: CGPoint(x: 75, y: 95.7))
        path.closeSubpath()
        return path
    }

    private static func path8() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.725, y: 93.375))
        path.addCurve(to: CGPoint(x: 66.075, y: 92.25), control1: CGPoint(x: 72.525, y: 91.05), control2: CGPoint(x: 68.85, y: 92.1))
        path.addCurve(to: CGPoint(x: 57.45, y: 94.125), control1: CGPoint(x: 63.375, y: 92.4), control2: CGPoint(x: 59.1, y: 92.85))
        path.addCurve(to: CGPoint(x: 55.95, y: 99.75), control1: CGPoint(x: 55.725, y: 95.4), control2: CGPoint(x: 56.25, y: 97.8))
        path.addCurve(to: CGPoint(x: 56.025, y: 105.75), control1: CGPoint(x: 55.725, y: 101.7), control2: CGPoint(x: 53.025, y: 104.7))
        path.addCurve(to: CGPoint(x: 73.65, y: 106.05), control1: CGPoint(x: 58.95, y: 106.8), control2: CGPoint(x: 70.725, y: 108.15))
        path.addCurve(to: CGPoint(x: 73.725, y: 93.375), control1: CGPoint(x: 76.65, y: 104.025), control2: CGPoint(x: 75, y: 95.7))
        path.closeSubpath()
        return path
    }

    private static func path9() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.35, y: 108.3))
        path.addCurve(to: CGPoint(x: 93.975, y: 108), control1: CGPoint(x: 79.275, y: 106.125), control2: CGPoint(x: 90.9, y: 107.025))
        path.addCurve(to: CGPoint(x: 94.725, y: 114.375), control1: CGPoint(x: 97.05, y: 109.05), control2: CGPoint(x: 94.8, y: 112.275))
        path.addCurve(to: CGPoint(x: 93.6, y: 120.75), control1: CGPoint(x: 94.65, y: 116.475), control2: CGPoint(x: 96.675, y: 119.625))
        path.addCurve(to: CGPoint(x: 76.275, y: 121.05), control1: CGPoint(x: 90.6, y: 121.875), control2: CGPoint(x: 79.2, y: 123.15))
        path.addCurve(to: CGPoint(x: 76.35, y: 108.3), control1: CGPoint(x: 73.425, y: 118.95), control2: CGPoint(x: 73.425, y: 110.475))
        path.closeSubpath()
        return path
    }

    private static func path10() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.65, y: 108.3))
        path.addCurve(to: CGPoint(x: 56.025, y: 108), control1: CGPoint(x: 70.725, y: 106.125), control2: CGPoint(x: 59.1, y: 107.025))
        path.addCurve(to: CGPoint(x: 55.275, y: 114.375), control1: CGPoint(x: 52.95, y: 109.05), control2: CGPoint(x: 55.2, y: 112.275))
        path.addCurve(to: CGPoint(x: 56.4, y: 120.75), control1: CGPoint(x: 55.35, y: 116.475), control2: CGPoint(x: 53.325, y: 119.625))
        path.addCurve(to: CGPoint(x: 73.725, y: 121.05), control1: CGPoint(x: 59.4, y: 121.875), control2: CGPoint(x: 70.8, y: 123.15))
        path.addCurve(to: CGPoint(x: 73.65, y: 108.3), control1: CGPoint(x: 76.575, y: 118.95), control2: CGPoint(x: 76.575, y: 110.475))
        path.closeSubpath()
        return path
    }

    private static func path11() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.275, y: 123.3))
        path.addCurve(to: CGPoint(x: 93.525, y: 123), control1: CGPoint(x: 79.2, y: 121.125), control2: CGPoint(x: 90.675, y: 122.025))
        path.addCurve(to: CGPoint(x: 93.525, y: 129.375), control1: CGPoint(x: 96.375, y: 124.05), control2: CGPoint(x: 93.675, y: 127.275))
        path.addCurve(to: CGPoint(x: 92.325, y: 135.75), control1: CGPoint(x: 93.3, y: 131.475), control2: CGPoint(x: 95.175, y: 134.625))
        path.addCurve(to: CGPoint(x: 76.275, y: 136.05), control1: CGPoint(x: 89.475, y: 136.875), control2: CGPoint(x: 78.9, y: 138.15))
        path.addCurve(to: CGPoint(x: 76.275, y: 123.3), control1: CGPoint(x: 73.575, y: 133.95), control2: CGPoint(x: 73.425, y: 125.475))
        path.closeSubpath()
        return path
    }

    private static func path12() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.725, y: 123.3))
        path.addCurve(to: CGPoint(x: 56.475, y: 123), control1: CGPoint(x: 70.8, y: 121.125), control2: CGPoint(x: 59.325, y: 122.025))
        path.addCurve(to: CGPoint(x: 56.475, y: 129.375), control1: CGPoint(x: 53.625, y: 124.05), control2: CGPoint(x: 56.325, y: 127.275))
        path.addCurve(to: CGPoint(x: 57.675, y: 135.75), control1: CGPoint(x: 56.7, y: 131.475), control2: CGPoint(x: 54.825, y: 134.625))
        path.addCurve(to: CGPoint(x: 73.725, y: 136.05), control1: CGPoint(x: 60.525, y: 136.875), control2: CGPoint(x: 71.1, y: 138.15))
        path.addCurve(to: CGPoint(x: 73.725, y: 123.3), control1: CGPoint(x: 76.425, y: 133.95), control2: CGPoint(x: 76.575, y: 125.475))
        path.closeSubpath()
        return path
    }

    private static func path13() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.275, y: 138.3))
        path.addCurve(to: CGPoint(x: 92.1, y: 138), control1: CGPoint(x: 78.9, y: 133.05), control2: CGPoint(x: 89.85, y: 136.425))
        path.addCurve(to: CGPoint(x: 90.15, y: 147.75), control1: CGPoint(x: 94.425, y: 139.575), control2: CGPoint(x: 90.9, y: 144.525))
        path.addCurve(to: CGPoint(x: 87.525, y: 157.5), control1: CGPoint(x: 89.325, y: 150.975), control2: CGPoint(x: 88.725, y: 154.5))
        path.addCurve(to: CGPoint(x: 82.575, y: 165.75), control1: CGPoint(x: 86.25, y: 160.5), control2: CGPoint(x: 84.45, y: 163.725))
        path.addCurve(to: CGPoint(x: 76.275, y: 169.5), control1: CGPoint(x: 80.7, y: 167.775), control2: CGPoint(x: 77.325, y: 174.075))
        path.addCurve(to: CGPoint(x: 76.275, y: 138.3), control1: CGPoint(x: 75.225, y: 164.925), control2: CGPoint(x: 73.575, y: 143.55))
        path.closeSubpath()
        return path
    }

    private static func path14() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.725, y: 138.3))
        path.addCurve(to: CGPoint(x: 57.9, y: 138), control1: CGPoint(x: 71.1, y: 133.05), control2: CGPoint(x: 60.15, y: 136.425))
        path.addCurve(to: CGPoint(x: 59.85, y: 147.75), control1: CGPoint(x: 55.575, y: 139.575), control2: CGPoint(x: 59.1, y: 144.525))
        path.addCurve(to: CGPoint(x: 62.475, y: 157.5), control1: CGPoint(x: 60.675, y: 150.975), control2: CGPoint(x: 61.275, y: 154.5))
        path.addCurve(to: CGPoint(x: 67.425, y: 165.75), control1: CGPoint(x: 63.75, y: 160.5), control2: CGPoint(x: 65.55, y: 163.725))
        path.addCurve(to: CGPoint(x: 73.725, y: 169.5), control1: CGPoint(x: 69.3, y: 167.775), control2: CGPoint(x: 72.675, y: 174.075))
        path.addCurve(to: CGPoint(x: 73.725, y: 138.3), control1: CGPoint(x: 74.775, y: 164.925), control2: CGPoint(x: 76.425, y: 143.55))
        path.closeSubpath()
        return path
    }

    private static func path15() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 96.3, y: 92.2501))
        path.addCurve(to: CGPoint(x: 104.025, y: 89.6251), control1: CGPoint(x: 97.125, y: 91.1251), control2: CGPoint(x: 102.15, y: 89.7751))
        path.addCurve(to: CGPoint(x: 107.325, y: 91.5001), control1: CGPoint(x: 105.825, y: 89.4751), control2: CGPoint(x: 108.075, y: 90.3751))
        path.addCurve(to: CGPoint(x: 99.45, y: 96.3751), control1: CGPoint(x: 106.575, y: 92.6251), control2: CGPoint(x: 101.25, y: 96.2251))
        path.addCurve(to: CGPoint(x: 96.3, y: 92.2501), control1: CGPoint(x: 97.65, y: 96.5251), control2: CGPoint(x: 95.55, y: 93.3751))
        path.closeSubpath()
        return path
    }

    private static func path16() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 53.7, y: 92.2501))
        path.addCurve(to: CGPoint(x: 45.975, y: 89.6251), control1: CGPoint(x: 52.875, y: 91.1251), control2: CGPoint(x: 47.85, y: 89.7751))
        path.addCurve(to: CGPoint(x: 42.675, y: 91.5001), control1: CGPoint(x: 44.175, y: 89.4751), control2: CGPoint(x: 41.925, y: 90.3751))
        path.addCurve(to: CGPoint(x: 50.55, y: 96.3751), control1: CGPoint(x: 43.425, y: 92.6251), control2: CGPoint(x: 48.75, y: 96.2251))
        path.addCurve(to: CGPoint(x: 53.7, y: 92.2501), control1: CGPoint(x: 52.35, y: 96.5251), control2: CGPoint(x: 54.45, y: 93.3751))
        path.closeSubpath()
        return path
    }

    private static func path17() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 97.425, y: 98.625))
        path.addCurve(to: CGPoint(x: 105.6, y: 95.25), control1: CGPoint(x: 98.475, y: 97.35), control2: CGPoint(x: 103.95, y: 95.325))
        path.addCurve(to: CGPoint(x: 107.4, y: 98.25), control1: CGPoint(x: 107.325, y: 95.175), control2: CGPoint(x: 108.45, y: 96.975))
        path.addCurve(to: CGPoint(x: 99.6, y: 103.125), control1: CGPoint(x: 106.425, y: 99.6), control2: CGPoint(x: 101.25, y: 103.05))
        path.addCurve(to: CGPoint(x: 97.425, y: 98.625), control1: CGPoint(x: 97.95, y: 103.2), control2: CGPoint(x: 96.45, y: 99.975))
        path.closeSubpath()
        return path
    }

    private static func path18() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 52.575, y: 98.625))
        path.addCurve(to: CGPoint(x: 44.4, y: 95.25), control1: CGPoint(x: 51.525, y: 97.35), control2: CGPoint(x: 46.05, y: 95.325))
        path.addCurve(to: CGPoint(x: 42.6, y: 98.25), control1: CGPoint(x: 42.675, y: 95.175), control2: CGPoint(x: 41.55, y: 96.975))
        path.addCurve(to: CGPoint(x: 50.4, y: 103.125), control1: CGPoint(x: 43.575, y: 99.6), control2: CGPoint(x: 48.75, y: 103.05))
        path.addCurve(to: CGPoint(x: 52.575, y: 98.625), control1: CGPoint(x: 52.05, y: 103.2), control2: CGPoint(x: 53.55, y: 99.975))
        path.closeSubpath()
        return path
    }

    private static func path19() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 98.625, y: 105.375))
        path.addCurve(to: CGPoint(x: 106.425, y: 102), control1: CGPoint(x: 99.825, y: 104.1), control2: CGPoint(x: 104.925, y: 102))
        path.addCurve(to: CGPoint(x: 107.925, y: 105.375), control1: CGPoint(x: 108, y: 102), control2: CGPoint(x: 109.125, y: 104.1))
        path.addCurve(to: CGPoint(x: 99.3, y: 109.875), control1: CGPoint(x: 106.725, y: 106.725), control2: CGPoint(x: 100.8, y: 109.875))
        path.addCurve(to: CGPoint(x: 98.625, y: 105.375), control1: CGPoint(x: 97.725, y: 109.875), control2: CGPoint(x: 97.425, y: 106.725))
        path.closeSubpath()
        return path
    }

    private static func path20() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 51.375, y: 105.375))
        path.addCurve(to: CGPoint(x: 43.575, y: 102), control1: CGPoint(x: 50.175, y: 104.1), control2: CGPoint(x: 45.075, y: 102))
        path.addCurve(to: CGPoint(x: 42.075, y: 105.375), control1: CGPoint(x: 42, y: 102), control2: CGPoint(x: 40.875, y: 104.1))
        path.addCurve(to: CGPoint(x: 50.7, y: 109.875), control1: CGPoint(x: 43.275, y: 106.725), control2: CGPoint(x: 49.2, y: 109.875))
        path.addCurve(to: CGPoint(x: 51.375, y: 105.375), control1: CGPoint(x: 52.275, y: 109.875), control2: CGPoint(x: 52.575, y: 106.725))
        path.closeSubpath()
        return path
    }

    private static func path21() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 97.875, y: 112.5))
        path.addCurve(to: CGPoint(x: 107.175, y: 108.75), control1: CGPoint(x: 99.825, y: 109.125), control2: CGPoint(x: 106.05, y: 106.875))
        path.addCurve(to: CGPoint(x: 104.55, y: 123.75), control1: CGPoint(x: 108.225, y: 110.625), control2: CGPoint(x: 105.525, y: 118.65))
        path.addCurve(to: CGPoint(x: 101.4, y: 139.5), control1: CGPoint(x: 103.575, y: 128.85), control2: CGPoint(x: 101.925, y: 134.85))
        path.addCurve(to: CGPoint(x: 101.55, y: 151.5), control1: CGPoint(x: 100.875, y: 144.15), control2: CGPoint(x: 101.175, y: 148.275))
        path.addCurve(to: CGPoint(x: 103.5, y: 159), control1: CGPoint(x: 101.85, y: 154.725), control2: CGPoint(x: 104.1, y: 158.25))
        path.addCurve(to: CGPoint(x: 97.875, y: 156), control1: CGPoint(x: 102.9, y: 159.75), control2: CGPoint(x: 99.6, y: 158.025))
        path.addCurve(to: CGPoint(x: 93.525, y: 147), control1: CGPoint(x: 96.225, y: 153.975), control2: CGPoint(x: 93.975, y: 151.5))
        path.addCurve(to: CGPoint(x: 95.325, y: 129), control1: CGPoint(x: 93.075, y: 142.5), control2: CGPoint(x: 94.65, y: 134.775))
        path.addCurve(to: CGPoint(x: 97.875, y: 112.5), control1: CGPoint(x: 96.075, y: 123.225), control2: CGPoint(x: 95.925, y: 115.875))
        path.closeSubpath()
        return path
    }

    private static func path22() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 52.125, y: 112.5))
        path.addCurve(to: CGPoint(x: 42.825, y: 108.75), control1: CGPoint(x: 50.175, y: 109.125), control2: CGPoint(x: 43.95, y: 106.875))
        path.addCurve(to: CGPoint(x: 45.45, y: 123.75), control1: CGPoint(x: 41.775, y: 110.625), control2: CGPoint(x: 44.475, y: 118.65))
        path.addCurve(to: CGPoint(x: 48.6, y: 139.5), control1: CGPoint(x: 46.425, y: 128.85), control2: CGPoint(x: 48.075, y: 134.85))
        path.addCurve(to: CGPoint(x: 48.45, y: 151.5), control1: CGPoint(x: 49.125, y: 144.15), control2: CGPoint(x: 48.825, y: 148.275))
        path.addCurve(to: CGPoint(x: 46.5, y: 159), control1: CGPoint(x: 48.15, y: 154.725), control2: CGPoint(x: 45.9, y: 158.25))
        path.addCurve(to: CGPoint(x: 52.125, y: 156), control1: CGPoint(x: 47.1, y: 159.75), control2: CGPoint(x: 50.4, y: 158.025))
        path.addCurve(to: CGPoint(x: 56.475, y: 147), control1: CGPoint(x: 53.775, y: 153.975), control2: CGPoint(x: 56.025, y: 151.5))
        path.addCurve(to: CGPoint(x: 54.675, y: 129), control1: CGPoint(x: 56.925, y: 142.5), control2: CGPoint(x: 55.35, y: 134.775))
        path.addCurve(to: CGPoint(x: 52.125, y: 112.5), control1: CGPoint(x: 53.925, y: 123.225), control2: CGPoint(x: 54.075, y: 115.875))
        path.closeSubpath()
        return path
    }

    private static func path23() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 106.65, y: 63.45))
        path.addCurve(to: CGPoint(x: 112.2, y: 59.55), control1: CGPoint(x: 107.775, y: 62.1), control2: CGPoint(x: 109.725, y: 59.625))
        path.addCurve(to: CGPoint(x: 121.65, y: 63.075), control1: CGPoint(x: 114.675, y: 59.475), control2: CGPoint(x: 119.625, y: 60.975))
        path.addCurve(to: CGPoint(x: 124.275, y: 71.7), control1: CGPoint(x: 123.675, y: 65.1), control2: CGPoint(x: 124.05, y: 68.25))
        path.addCurve(to: CGPoint(x: 123.225, y: 84), control1: CGPoint(x: 124.575, y: 75.225), control2: CGPoint(x: 124.125, y: 80.325))
        path.addCurve(to: CGPoint(x: 119.25, y: 94.05), control1: CGPoint(x: 122.4, y: 87.75), control2: CGPoint(x: 120.675, y: 93.9))
        path.addCurve(to: CGPoint(x: 114.675, y: 85.05), control1: CGPoint(x: 117.825, y: 94.2), control2: CGPoint(x: 116.4, y: 88.425))
        path.addCurve(to: CGPoint(x: 108.825, y: 73.425), control1: CGPoint(x: 112.95, y: 81.6), control2: CGPoint(x: 110.4, y: 76.35))
        path.addCurve(to: CGPoint(x: 105.45, y: 67.725), control1: CGPoint(x: 107.325, y: 70.575), control2: CGPoint(x: 105.825, y: 69.375))
        path.addCurve(to: CGPoint(x: 106.65, y: 63.45), control1: CGPoint(x: 105.075, y: 66.075), control2: CGPoint(x: 105.525, y: 64.8))
        path.closeSubpath()
        return path
    }

    private static func path24() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 43.35, y: 63.45))
        path.addCurve(to: CGPoint(x: 37.8, y: 59.55), control1: CGPoint(x: 42.225, y: 62.1), control2: CGPoint(x: 40.275, y: 59.625))
        path.addCurve(to: CGPoint(x: 28.35, y: 63.075), control1: CGPoint(x: 35.325, y: 59.475), control2: CGPoint(x: 30.375, y: 60.975))
        path.addCurve(to: CGPoint(x: 25.725, y: 71.7), control1: CGPoint(x: 26.325, y: 65.1), control2: CGPoint(x: 25.95, y: 68.25))
        path.addCurve(to: CGPoint(x: 26.775, y: 84), control1: CGPoint(x: 25.425, y: 75.225), control2: CGPoint(x: 25.875, y: 80.325))
        path.addCurve(to: CGPoint(x: 30.75, y: 94.05), control1: CGPoint(x: 27.6, y: 87.75), control2: CGPoint(x: 29.325, y: 93.9))
        path.addCurve(to: CGPoint(x: 35.325, y: 85.05), control1: CGPoint(x: 32.175, y: 94.2), control2: CGPoint(x: 33.6, y: 88.425))
        path.addCurve(to: CGPoint(x: 41.175, y: 73.425), control1: CGPoint(x: 37.05, y: 81.6), control2: CGPoint(x: 39.6, y: 76.35))
        path.addCurve(to: CGPoint(x: 44.55, y: 67.725), control1: CGPoint(x: 42.675, y: 70.575), control2: CGPoint(x: 44.175, y: 69.375))
        path.addCurve(to: CGPoint(x: 43.35, y: 63.45), control1: CGPoint(x: 44.925, y: 66.075), control2: CGPoint(x: 44.475, y: 64.8))
        path.closeSubpath()
        return path
    }

    private static func path25() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 106.575, y: 81.6))
        path.addCurve(to: CGPoint(x: 112.425, y: 82.875), control1: CGPoint(x: 106.875, y: 78.675), control2: CGPoint(x: 110.625, y: 81.15))
        path.addCurve(to: CGPoint(x: 117.3, y: 91.95), control1: CGPoint(x: 114.225, y: 84.6), control2: CGPoint(x: 115.95, y: 88.8))
        path.addCurve(to: CGPoint(x: 120.675, y: 101.775), control1: CGPoint(x: 118.725, y: 95.1), control2: CGPoint(x: 120, y: 97.5))
        path.addCurve(to: CGPoint(x: 121.8, y: 117.3), control1: CGPoint(x: 121.425, y: 105.975), control2: CGPoint(x: 121.875, y: 113.7))
        path.addCurve(to: CGPoint(x: 120.3, y: 123.375), control1: CGPoint(x: 121.725, y: 120.9), control2: CGPoint(x: 121.125, y: 122.025))
        path.addCurve(to: CGPoint(x: 116.625, y: 125.175), control1: CGPoint(x: 119.475, y: 124.65), control2: CGPoint(x: 117.75, y: 125.625))
        path.addCurve(to: CGPoint(x: 113.625, y: 120.6), control1: CGPoint(x: 115.575, y: 124.725), control2: CGPoint(x: 114.675, y: 124.725))
        path.addCurve(to: CGPoint(x: 110.325, y: 100.65), control1: CGPoint(x: 112.575, y: 116.55), control2: CGPoint(x: 111.525, y: 107.1))
        path.addCurve(to: CGPoint(x: 106.575, y: 81.6), control1: CGPoint(x: 109.2, y: 94.125), control2: CGPoint(x: 106.2, y: 84.6))
        path.closeSubpath()
        return path
    }

    private static func path26() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 43.425, y: 81.6))
        path.addCurve(to: CGPoint(x: 37.575, y: 82.875), control1: CGPoint(x: 43.125, y: 78.675), control2: CGPoint(x: 39.375, y: 81.15))
        path.addCurve(to: CGPoint(x: 32.7, y: 91.95), control1: CGPoint(x: 35.775, y: 84.6), control2: CGPoint(x: 34.05, y: 88.8))
        path.addCurve(to: CGPoint(x: 29.325, y: 101.775), control1: CGPoint(x: 31.275, y: 95.1), control2: CGPoint(x: 30, y: 97.5))
        path.addCurve(to: CGPoint(x: 28.2, y: 117.3), control1: CGPoint(x: 28.575, y: 105.975), control2: CGPoint(x: 28.125, y: 113.7))
        path.addCurve(to: CGPoint(x: 29.7, y: 123.375), control1: CGPoint(x: 28.275, y: 120.9), control2: CGPoint(x: 28.875, y: 122.025))
        path.addCurve(to: CGPoint(x: 33.375, y: 125.175), control1: CGPoint(x: 30.525, y: 124.65), control2: CGPoint(x: 32.25, y: 125.625))
        path.addCurve(to: CGPoint(x: 36.375, y: 120.6), control1: CGPoint(x: 34.425, y: 124.725), control2: CGPoint(x: 35.325, y: 124.725))
        path.addCurve(to: CGPoint(x: 39.675, y: 100.65), control1: CGPoint(x: 37.425, y: 116.55), control2: CGPoint(x: 38.475, y: 107.1))
        path.addCurve(to: CGPoint(x: 43.425, y: 81.6), control1: CGPoint(x: 40.8, y: 94.125), control2: CGPoint(x: 43.8, y: 84.6))
        path.closeSubpath()
        return path
    }

    private static func path27() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 120.6, y: 95.175))
        path.addCurve(to: CGPoint(x: 125.775, y: 103.8), control1: CGPoint(x: 121.05, y: 92.55), control2: CGPoint(x: 124.875, y: 99.675))
        path.addCurve(to: CGPoint(x: 126, y: 119.55), control1: CGPoint(x: 126.675, y: 107.85), control2: CGPoint(x: 126.225, y: 116.25))
        path.addCurve(to: CGPoint(x: 124.5, y: 123.525), control1: CGPoint(x: 125.85, y: 122.85), control2: CGPoint(x: 125.025, y: 123.45))
        path.addCurve(to: CGPoint(x: 123.075, y: 119.775), control1: CGPoint(x: 124.05, y: 123.525), control2: CGPoint(x: 123.75, y: 124.5))
        path.addCurve(to: CGPoint(x: 120.6, y: 95.175), control1: CGPoint(x: 122.475, y: 115.05), control2: CGPoint(x: 120.225, y: 97.875))
        path.closeSubpath()
        return path
    }

    private static func path28() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 29.4, y: 95.175))
        path.addCurve(to: CGPoint(x: 24.225, y: 103.8), control1: CGPoint(x: 28.95, y: 92.55), control2: CGPoint(x: 25.125, y: 99.675))
        path.addCurve(to: CGPoint(x: 24, y: 119.55), control1: CGPoint(x: 23.325, y: 107.85), control2: CGPoint(x: 23.775, y: 116.25))
        path.addCurve(to: CGPoint(x: 25.5, y: 123.525), control1: CGPoint(x: 24.15, y: 122.85), control2: CGPoint(x: 24.975, y: 123.45))
        path.addCurve(to: CGPoint(x: 26.925, y: 119.775), control1: CGPoint(x: 25.95, y: 123.525), control2: CGPoint(x: 26.25, y: 124.5))
        path.addCurve(to: CGPoint(x: 29.4, y: 95.175), control1: CGPoint(x: 27.525, y: 115.05), control2: CGPoint(x: 29.775, y: 97.875))
        path.closeSubpath()
        return path
    }

    private static func path29() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 114.975, y: 129.525))
        path.addCurve(to: CGPoint(x: 120.3, y: 128.175), control1: CGPoint(x: 115.725, y: 127.725), control2: CGPoint(x: 118.875, y: 125.025))
        path.addCurve(to: CGPoint(x: 123.525, y: 148.425), control1: CGPoint(x: 121.725, y: 131.325), control2: CGPoint(x: 122.475, y: 140.55))
        path.addCurve(to: CGPoint(x: 126.825, y: 175.35), control1: CGPoint(x: 124.575, y: 156.3), control2: CGPoint(x: 126.75, y: 170.775))
        path.addCurve(to: CGPoint(x: 123.9, y: 175.575), control1: CGPoint(x: 126.825, y: 179.85), control2: CGPoint(x: 125.4, y: 180))
        path.addCurve(to: CGPoint(x: 117.975, y: 148.95), control1: CGPoint(x: 122.475, y: 171.225), control2: CGPoint(x: 119.325, y: 155.1))
        path.addCurve(to: CGPoint(x: 115.8, y: 138.9), control1: CGPoint(x: 116.625, y: 142.875), control2: CGPoint(x: 116.25, y: 142.2))
        path.addCurve(to: CGPoint(x: 114.975, y: 129.525), control1: CGPoint(x: 115.275, y: 135.675), control2: CGPoint(x: 114.225, y: 131.325))
        path.closeSubpath()
        return path
    }

    private static func path30() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 35.025, y: 129.525))
        path.addCurve(to: CGPoint(x: 29.7, y: 128.175), control1: CGPoint(x: 34.275, y: 127.725), control2: CGPoint(x: 31.125, y: 125.025))
        path.addCurve(to: CGPoint(x: 26.475, y: 148.425), control1: CGPoint(x: 28.275, y: 131.325), control2: CGPoint(x: 27.525, y: 140.55))
        path.addCurve(to: CGPoint(x: 23.175, y: 175.35), control1: CGPoint(x: 25.425, y: 156.3), control2: CGPoint(x: 23.25, y: 170.775))
        path.addCurve(to: CGPoint(x: 26.1, y: 175.575), control1: CGPoint(x: 23.175, y: 179.85), control2: CGPoint(x: 24.6, y: 180))
        path.addCurve(to: CGPoint(x: 32.025, y: 148.95), control1: CGPoint(x: 27.525, y: 171.225), control2: CGPoint(x: 30.675, y: 155.1))
        path.addCurve(to: CGPoint(x: 34.2, y: 138.9), control1: CGPoint(x: 33.375, y: 142.875), control2: CGPoint(x: 33.75, y: 142.2))
        path.addCurve(to: CGPoint(x: 35.025, y: 129.525), control1: CGPoint(x: 34.725, y: 135.675), control2: CGPoint(x: 35.775, y: 131.325))
        path.closeSubpath()
        return path
    }

    private static func path31() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 121.2, y: 127.95))
        path.addCurve(to: CGPoint(x: 126.525, y: 127.2), control1: CGPoint(x: 121.575, y: 124.425), control2: CGPoint(x: 125.1, y: 125.7))
        path.addCurve(to: CGPoint(x: 129.675, y: 136.95), control1: CGPoint(x: 127.95, y: 128.7), control2: CGPoint(x: 129.15, y: 133.5))
        path.addCurve(to: CGPoint(x: 129.75, y: 147.825), control1: CGPoint(x: 130.2, y: 140.4), control2: CGPoint(x: 129.675, y: 141.525))
        path.addCurve(to: CGPoint(x: 130.2, y: 175.05), control1: CGPoint(x: 129.825, y: 154.2), control2: CGPoint(x: 130.575, y: 170.475))
        path.addCurve(to: CGPoint(x: 127.5, y: 175.275), control1: CGPoint(x: 129.825, y: 179.625), control2: CGPoint(x: 128.475, y: 179.7))
        path.addCurve(to: CGPoint(x: 124.425, y: 148.35), control1: CGPoint(x: 126.525, y: 170.85), control2: CGPoint(x: 125.475, y: 156.225))
        path.addCurve(to: CGPoint(x: 121.2, y: 127.95), control1: CGPoint(x: 123.375, y: 140.475), control2: CGPoint(x: 120.825, y: 131.475))
        path.closeSubpath()
        return path
    }

    private static func path32() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 28.8, y: 127.95))
        path.addCurve(to: CGPoint(x: 23.475, y: 127.2), control1: CGPoint(x: 28.425, y: 124.425), control2: CGPoint(x: 24.9, y: 125.7))
        path.addCurve(to: CGPoint(x: 20.325, y: 136.95), control1: CGPoint(x: 22.05, y: 128.7), control2: CGPoint(x: 20.85, y: 133.5))
        path.addCurve(to: CGPoint(x: 20.25, y: 147.825), control1: CGPoint(x: 19.8, y: 140.4), control2: CGPoint(x: 20.325, y: 141.525))
        path.addCurve(to: CGPoint(x: 19.8, y: 175.05), control1: CGPoint(x: 20.175, y: 154.2), control2: CGPoint(x: 19.425, y: 170.475))
        path.addCurve(to: CGPoint(x: 22.5, y: 175.275), control1: CGPoint(x: 20.175, y: 179.625), control2: CGPoint(x: 21.525, y: 179.7))
        path.addCurve(to: CGPoint(x: 25.575, y: 148.35), control1: CGPoint(x: 23.475, y: 170.85), control2: CGPoint(x: 24.525, y: 156.225))
        path.addCurve(to: CGPoint(x: 28.8, y: 127.95), control1: CGPoint(x: 26.625, y: 140.475), control2: CGPoint(x: 29.175, y: 131.475))
        path.closeSubpath()
        return path
    }

    private static func path33() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 77.85, y: 176.7))
        path.addCurve(to: CGPoint(x: 85.275, y: 174.075), control1: CGPoint(x: 79.05, y: 173.55), control2: CGPoint(x: 84.15, y: 171.975))
        path.addCurve(to: CGPoint(x: 84.825, y: 189.45), control1: CGPoint(x: 86.475, y: 176.175), control2: CGPoint(x: 85.05, y: 184.275))
        path.addCurve(to: CGPoint(x: 84, y: 205.125), control1: CGPoint(x: 84.6, y: 194.625), control2: CGPoint(x: 84.9, y: 201.6))
        path.addCurve(to: CGPoint(x: 79.35, y: 210.75), control1: CGPoint(x: 83.025, y: 208.725), control2: CGPoint(x: 80.325, y: 212.775))
        path.addCurve(to: CGPoint(x: 77.925, y: 193.275), control1: CGPoint(x: 78.3, y: 208.8), control2: CGPoint(x: 78.225, y: 198.9))
        path.addCurve(to: CGPoint(x: 77.85, y: 176.7), control1: CGPoint(x: 77.7, y: 187.575), control2: CGPoint(x: 76.575, y: 179.925))
        path.closeSubpath()
        return path
    }

    private static func path34() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 72.15, y: 176.7))
        path.addCurve(to: CGPoint(x: 64.725, y: 174.075), control1: CGPoint(x: 70.95, y: 173.55), control2: CGPoint(x: 65.85, y: 171.975))
        path.addCurve(to: CGPoint(x: 65.175, y: 189.45), control1: CGPoint(x: 63.525, y: 176.175), control2: CGPoint(x: 64.95, y: 184.275))
        path.addCurve(to: CGPoint(x: 66, y: 205.125), control1: CGPoint(x: 65.4, y: 194.625), control2: CGPoint(x: 65.1, y: 201.6))
        path.addCurve(to: CGPoint(x: 70.65, y: 210.75), control1: CGPoint(x: 66.975, y: 208.725), control2: CGPoint(x: 69.675, y: 212.775))
        path.addCurve(to: CGPoint(x: 72.075, y: 193.275), control1: CGPoint(x: 71.7, y: 208.8), control2: CGPoint(x: 71.775, y: 198.9))
        path.addCurve(to: CGPoint(x: 72.15, y: 176.7), control1: CGPoint(x: 72.3, y: 187.575), control2: CGPoint(x: 73.425, y: 179.925))
        path.closeSubpath()
        return path
    }

    private static func path35() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 87.3, y: 170.175))
        path.addCurve(to: CGPoint(x: 96.525, y: 166.575), control1: CGPoint(x: 88.95, y: 166.35), control2: CGPoint(x: 94.275, y: 163.5))
        path.addCurve(to: CGPoint(x: 100.425, y: 188.55), control1: CGPoint(x: 98.7, y: 169.65), control2: CGPoint(x: 100.05, y: 178.725))
        path.addCurve(to: CGPoint(x: 98.85, y: 225.3), control1: CGPoint(x: 100.8, y: 198.3), control2: CGPoint(x: 99.6, y: 215.625))
        path.addCurve(to: CGPoint(x: 95.85, y: 246.45), control1: CGPoint(x: 98.1, y: 234.975), control2: CGPoint(x: 96.975, y: 242.025))
        path.addCurve(to: CGPoint(x: 92.1, y: 252), control1: CGPoint(x: 94.725, y: 250.95), control2: CGPoint(x: 93.45, y: 255))
        path.addCurve(to: CGPoint(x: 88.05, y: 228.375), control1: CGPoint(x: 90.825, y: 248.925), control2: CGPoint(x: 89.025, y: 238.8))
        path.addCurve(to: CGPoint(x: 86.4, y: 189.3), control1: CGPoint(x: 87.15, y: 217.875), control2: CGPoint(x: 86.55, y: 199.05))
        path.addCurve(to: CGPoint(x: 87.3, y: 170.175), control1: CGPoint(x: 86.25, y: 179.625), control2: CGPoint(x: 85.575, y: 174))
        path.closeSubpath()
        return path
    }

    private static func path36() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 62.7, y: 170.175))
        path.addCurve(to: CGPoint(x: 53.475, y: 166.575), control1: CGPoint(x: 61.05, y: 166.35), control2: CGPoint(x: 55.725, y: 163.5))
        path.addCurve(to: CGPoint(x: 49.575, y: 188.55), control1: CGPoint(x: 51.3, y: 169.65), control2: CGPoint(x: 49.95, y: 178.725))
        path.addCurve(to: CGPoint(x: 51.15, y: 225.3), control1: CGPoint(x: 49.2, y: 198.3), control2: CGPoint(x: 50.4, y: 215.625))
        path.addCurve(to: CGPoint(x: 54.15, y: 246.45), control1: CGPoint(x: 51.9, y: 234.975), control2: CGPoint(x: 53.025, y: 242.025))
        path.addCurve(to: CGPoint(x: 57.9, y: 252), control1: CGPoint(x: 55.275, y: 250.95), control2: CGPoint(x: 56.55, y: 255))
        path.addCurve(to: CGPoint(x: 61.95, y: 228.375), control1: CGPoint(x: 59.175, y: 248.925), control2: CGPoint(x: 60.975, y: 238.8))
        path.addCurve(to: CGPoint(x: 63.6, y: 189.3), control1: CGPoint(x: 62.85, y: 217.875), control2: CGPoint(x: 63.45, y: 199.05))
        path.addCurve(to: CGPoint(x: 62.7, y: 170.175), control1: CGPoint(x: 63.75, y: 179.625), control2: CGPoint(x: 64.425, y: 174))
        path.closeSubpath()
        return path
    }

    private static func path37() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 98.625, y: 166.95))
        path.addCurve(to: CGPoint(x: 105.975, y: 171.3), control1: CGPoint(x: 99.15, y: 164.1), control2: CGPoint(x: 104.4, y: 167.775))
        path.addCurve(to: CGPoint(x: 108.225, y: 188.1), control1: CGPoint(x: 107.625, y: 174.825), control2: CGPoint(x: 108.15, y: 179.025))
        path.addCurve(to: CGPoint(x: 106.125, y: 225.6), control1: CGPoint(x: 108.225, y: 197.1), control2: CGPoint(x: 107.1, y: 215.85))
        path.addCurve(to: CGPoint(x: 102.45, y: 246.3), control1: CGPoint(x: 105.15, y: 235.275), control2: CGPoint(x: 103.875, y: 241.95))
        path.addCurve(to: CGPoint(x: 97.575, y: 251.7), control1: CGPoint(x: 101.025, y: 250.65), control2: CGPoint(x: 97.8, y: 255.225))
        path.addCurve(to: CGPoint(x: 100.725, y: 225.375), control1: CGPoint(x: 97.275, y: 248.25), control2: CGPoint(x: 99.9, y: 235.95))
        path.addCurve(to: CGPoint(x: 102.6, y: 188.4), control1: CGPoint(x: 101.55, y: 214.8), control2: CGPoint(x: 102.975, y: 198.15))
        path.addCurve(to: CGPoint(x: 98.625, y: 166.95), control1: CGPoint(x: 102.225, y: 178.65), control2: CGPoint(x: 98.025, y: 169.8))
        path.closeSubpath()
        return path
    }

    private static func path38() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 51.375, y: 166.95))
        path.addCurve(to: CGPoint(x: 44.025, y: 171.3), control1: CGPoint(x: 50.85, y: 164.1), control2: CGPoint(x: 45.6, y: 167.775))
        path.addCurve(to: CGPoint(x: 41.775, y: 188.1), control1: CGPoint(x: 42.375, y: 174.825), control2: CGPoint(x: 41.85, y: 179.025))
        path.addCurve(to: CGPoint(x: 43.875, y: 225.6), control1: CGPoint(x: 41.775, y: 197.1), control2: CGPoint(x: 42.9, y: 215.85))
        path.addCurve(to: CGPoint(x: 47.55, y: 246.3), control1: CGPoint(x: 44.85, y: 235.275), control2: CGPoint(x: 46.125, y: 241.95))
        path.addCurve(to: CGPoint(x: 52.425, y: 251.7), control1: CGPoint(x: 48.975, y: 250.65), control2: CGPoint(x: 52.2, y: 255.225))
        path.addCurve(to: CGPoint(x: 49.275, y: 225.375), control1: CGPoint(x: 52.725, y: 248.25), control2: CGPoint(x: 50.1, y: 235.95))
        path.addCurve(to: CGPoint(x: 47.4, y: 188.4), control1: CGPoint(x: 48.45, y: 214.8), control2: CGPoint(x: 47.025, y: 198.15))
        path.addCurve(to: CGPoint(x: 51.375, y: 166.95), control1: CGPoint(x: 47.775, y: 178.65), control2: CGPoint(x: 51.975, y: 169.8))
        path.closeSubpath()
        return path
    }

    private static func path39() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 85.425, y: 216.075))
        path.addCurve(to: CGPoint(x: 86.325, y: 228.3), control1: CGPoint(x: 86.4, y: 217.275), control2: CGPoint(x: 85.5, y: 222.375))
        path.addCurve(to: CGPoint(x: 90.3, y: 251.4), control1: CGPoint(x: 87.075, y: 234.15), control2: CGPoint(x: 90.3, y: 246.6))
        path.addCurve(to: CGPoint(x: 85.95, y: 257.325), control1: CGPoint(x: 90.225, y: 256.275), control2: CGPoint(x: 87.375, y: 259.425))
        path.addCurve(to: CGPoint(x: 81.75, y: 239.025), control1: CGPoint(x: 84.525, y: 255.3), control2: CGPoint(x: 82.65, y: 245.1))
        path.addCurve(to: CGPoint(x: 80.55, y: 221.1), control1: CGPoint(x: 80.85, y: 233.025), control2: CGPoint(x: 79.95, y: 224.925))
        path.addCurve(to: CGPoint(x: 85.425, y: 216.075), control1: CGPoint(x: 81.15, y: 217.275), control2: CGPoint(x: 84.45, y: 214.875))
        path.closeSubpath()
        return path
    }

    private static func path40() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 64.575, y: 216.075))
        path.addCurve(to: CGPoint(x: 63.675, y: 228.3), control1: CGPoint(x: 63.6, y: 217.275), control2: CGPoint(x: 64.5, y: 222.375))
        path.addCurve(to: CGPoint(x: 59.7, y: 251.4), control1: CGPoint(x: 62.925, y: 234.15), control2: CGPoint(x: 59.7, y: 246.6))
        path.addCurve(to: CGPoint(x: 64.05, y: 257.325), control1: CGPoint(x: 59.775, y: 256.275), control2: CGPoint(x: 62.625, y: 259.425))
        path.addCurve(to: CGPoint(x: 68.25, y: 239.025), control1: CGPoint(x: 65.475, y: 255.3), control2: CGPoint(x: 67.35, y: 245.1))
        path.addCurve(to: CGPoint(x: 69.45, y: 221.1), control1: CGPoint(x: 69.15, y: 233.025), control2: CGPoint(x: 70.05, y: 224.925))
        path.addCurve(to: CGPoint(x: 64.575, y: 216.075), control1: CGPoint(x: 68.85, y: 217.275), control2: CGPoint(x: 65.55, y: 214.875))
        path.closeSubpath()
        return path
    }

    private static func path41() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 94.35, y: 267.15))
        path.addCurve(to: CGPoint(x: 101.85, y: 267), control1: CGPoint(x: 95.475, y: 264.15), control2: CGPoint(x: 100.05, y: 264))
        path.addCurve(to: CGPoint(x: 104.925, y: 284.925), control1: CGPoint(x: 103.575, y: 269.925), control2: CGPoint(x: 105.075, y: 276.975))
        path.addCurve(to: CGPoint(x: 101.1, y: 314.925), control1: CGPoint(x: 104.85, y: 292.95), control2: CGPoint(x: 102.225, y: 306.9))
        path.addCurve(to: CGPoint(x: 98.1, y: 333.15), control1: CGPoint(x: 99.975, y: 322.95), control2: CGPoint(x: 99.15, y: 330.15))
        path.addCurve(to: CGPoint(x: 95.1, y: 333.225), control1: CGPoint(x: 97.125, y: 336.225), control2: CGPoint(x: 95.625, y: 336.225))
        path.addCurve(to: CGPoint(x: 95.1, y: 315), control1: CGPoint(x: 94.575, y: 330.225), control2: CGPoint(x: 95.025, y: 323.1))
        path.addCurve(to: CGPoint(x: 95.4, y: 284.85), control1: CGPoint(x: 95.175, y: 306.975), control2: CGPoint(x: 95.55, y: 292.8))
        path.addCurve(to: CGPoint(x: 94.35, y: 267.15), control1: CGPoint(x: 95.325, y: 276.825), control2: CGPoint(x: 93.3, y: 270.15))
        path.closeSubpath()
        return path
    }

    private static func path42() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 55.65, y: 267.15))
        path.addCurve(to: CGPoint(x: 48.15, y: 267), control1: CGPoint(x: 54.525, y: 264.15), control2: CGPoint(x: 49.95, y: 264))
        path.addCurve(to: CGPoint(x: 45.075, y: 284.925), control1: CGPoint(x: 46.425, y: 269.925), control2: CGPoint(x: 44.925, y: 276.975))
        path.addCurve(to: CGPoint(x: 48.9, y: 314.925), control1: CGPoint(x: 45.15, y: 292.95), control2: CGPoint(x: 47.775, y: 306.9))
        path.addCurve(to: CGPoint(x: 51.9, y: 333.15), control1: CGPoint(x: 50.025, y: 322.95), control2: CGPoint(x: 50.85, y: 330.15))
        path.addCurve(to: CGPoint(x: 54.9, y: 333.225), control1: CGPoint(x: 52.875, y: 336.225), control2: CGPoint(x: 54.375, y: 336.225))
        path.addCurve(to: CGPoint(x: 54.9, y: 315), control1: CGPoint(x: 55.425, y: 330.225), control2: CGPoint(x: 54.975, y: 323.1))
        path.addCurve(to: CGPoint(x: 54.6, y: 284.85), control1: CGPoint(x: 54.825, y: 306.975), control2: CGPoint(x: 54.45, y: 292.8))
        path.addCurve(to: CGPoint(x: 55.65, y: 267.15), control1: CGPoint(x: 54.675, y: 276.825), control2: CGPoint(x: 56.7, y: 270.15))
        path.closeSubpath()
        return path
    }

    private static func path43() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 86.1749, y: 268.35))
        path.addCurve(to: CGPoint(x: 92.9249, y: 268.725), control1: CGPoint(x: 87.6749, y: 266.475), control2: CGPoint(x: 91.7249, y: 265.95))
        path.addCurve(to: CGPoint(x: 93.4499, y: 284.85), control1: CGPoint(x: 94.1249, y: 271.425), control2: CGPoint(x: 93.3749, y: 277.575))
        path.addCurve(to: CGPoint(x: 93.4499, y: 312), control1: CGPoint(x: 93.5249, y: 292.05), control2: CGPoint(x: 94.1249, y: 306.15))
        path.addCurve(to: CGPoint(x: 89.3249, y: 320.025), control1: CGPoint(x: 92.7749, y: 317.85), control2: CGPoint(x: 90.8999, y: 322.5))
        path.addCurve(to: CGPoint(x: 84.2999, y: 296.925), control1: CGPoint(x: 87.8249, y: 317.475), control2: CGPoint(x: 85.1999, y: 303.6))
        path.addCurve(to: CGPoint(x: 83.7749, y: 280.05), control1: CGPoint(x: 83.3249, y: 290.25), control2: CGPoint(x: 83.4749, y: 284.775))
        path.addCurve(to: CGPoint(x: 86.1749, y: 268.35), control1: CGPoint(x: 84.1499, y: 275.25), control2: CGPoint(x: 84.5999, y: 270.225))
        path.closeSubpath()
        return path
    }

    private static func path44() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 63.825, y: 268.35))
        path.addCurve(to: CGPoint(x: 57.075, y: 268.725), control1: CGPoint(x: 62.325, y: 266.475), control2: CGPoint(x: 58.275, y: 265.95))
        path.addCurve(to: CGPoint(x: 56.55, y: 284.85), control1: CGPoint(x: 55.875, y: 271.425), control2: CGPoint(x: 56.625, y: 277.575))
        path.addCurve(to: CGPoint(x: 56.55, y: 312), control1: CGPoint(x: 56.475, y: 292.05), control2: CGPoint(x: 55.875, y: 306.15))
        path.addCurve(to: CGPoint(x: 60.675, y: 320.025), control1: CGPoint(x: 57.225, y: 317.85), control2: CGPoint(x: 59.1, y: 322.5))
        path.addCurve(to: CGPoint(x: 65.7, y: 296.925), control1: CGPoint(x: 62.175, y: 317.475), control2: CGPoint(x: 64.8, y: 303.6))
        path.addCurve(to: CGPoint(x: 66.225, y: 280.05), control1: CGPoint(x: 66.675, y: 290.25), control2: CGPoint(x: 66.525, y: 284.775))
        path.addCurve(to: CGPoint(x: 63.825, y: 268.35), control1: CGPoint(x: 65.85, y: 275.25), control2: CGPoint(x: 65.4, y: 270.225))
        path.closeSubpath()
        return path
    }

    private static func path45() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 75.9, y: 43.5))
        path.addCurve(to: CGPoint(x: 83.025, y: 42.375), control1: CGPoint(x: 77.1, y: 33.075), control2: CGPoint(x: 81.525, y: 41.25))
        path.addCurve(to: CGPoint(x: 84.825, y: 50.25), control1: CGPoint(x: 84.45, y: 43.5), control2: CGPoint(x: 82.875, y: 48.075))
        path.addCurve(to: CGPoint(x: 94.875, y: 55.5), control1: CGPoint(x: 86.775, y: 52.425), control2: CGPoint(x: 91.275, y: 53.925))
        path.addCurve(to: CGPoint(x: 106.2, y: 59.625), control1: CGPoint(x: 98.4, y: 57.075), control2: CGPoint(x: 104.85, y: 58.125))
        path.addCurve(to: CGPoint(x: 102.825, y: 64.5), control1: CGPoint(x: 107.55, y: 61.125), control2: CGPoint(x: 105.15, y: 62.85))
        path.addCurve(to: CGPoint(x: 92.25, y: 69.75), control1: CGPoint(x: 100.5, y: 66.225), control2: CGPoint(x: 95.475, y: 66.225))
        path.addCurve(to: CGPoint(x: 83.625, y: 85.5), control1: CGPoint(x: 89.025, y: 73.275), control2: CGPoint(x: 86.325, y: 79.65))
        path.addCurve(to: CGPoint(x: 75.975, y: 105), control1: CGPoint(x: 80.925, y: 91.35), control2: CGPoint(x: 77.25, y: 111.975))
        path.addCurve(to: CGPoint(x: 75.9, y: 43.5), control1: CGPoint(x: 74.7, y: 98.025), control2: CGPoint(x: 74.775, y: 53.925))
        path.closeSubpath()
        return path
    }

    private static func path46() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 74.1, y: 43.5001))
        path.addCurve(to: CGPoint(x: 66.975, y: 42.3751), control1: CGPoint(x: 72.9, y: 33.0751), control2: CGPoint(x: 68.475, y: 41.2501))
        path.addCurve(to: CGPoint(x: 65.175, y: 50.2501), control1: CGPoint(x: 65.55, y: 43.5001), control2: CGPoint(x: 67.125, y: 48.0751))
        path.addCurve(to: CGPoint(x: 55.2, y: 55.5001), control1: CGPoint(x: 63.225, y: 52.4251), control2: CGPoint(x: 58.725, y: 53.9251))
        path.addCurve(to: CGPoint(x: 43.8, y: 59.6251), control1: CGPoint(x: 51.6, y: 57.0751), control2: CGPoint(x: 45.15, y: 58.1251))
        path.addCurve(to: CGPoint(x: 47.175, y: 64.5001), control1: CGPoint(x: 42.45, y: 61.1251), control2: CGPoint(x: 44.85, y: 62.8501))
        path.addCurve(to: CGPoint(x: 57.75, y: 69.7501), control1: CGPoint(x: 49.5, y: 66.2251), control2: CGPoint(x: 54.525, y: 66.2251))
        path.addCurve(to: CGPoint(x: 66.375, y: 85.5001), control1: CGPoint(x: 60.975, y: 73.2751), control2: CGPoint(x: 63.675, y: 79.6501))
        path.addCurve(to: CGPoint(x: 74.025, y: 105), control1: CGPoint(x: 69.075, y: 91.3501), control2: CGPoint(x: 72.75, y: 111.975))
        path.addCurve(to: CGPoint(x: 74.1, y: 43.5001), control1: CGPoint(x: 75.3, y: 98.0251), control2: CGPoint(x: 75.225, y: 53.9251))
        path.closeSubpath()
        return path
    }

    private static func path47() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 93.525, y: 72))
        path.addCurve(to: CGPoint(x: 103.725, y: 67.125), control1: CGPoint(x: 96.225, y: 69.15), control2: CGPoint(x: 101.4, y: 67.05))
        path.addCurve(to: CGPoint(x: 107.55, y: 72.375), control1: CGPoint(x: 106.05, y: 67.2), control2: CGPoint(x: 106.95, y: 69.975))
        path.addCurve(to: CGPoint(x: 107.175, y: 81.375), control1: CGPoint(x: 108.075, y: 74.775), control2: CGPoint(x: 108.525, y: 78.975))
        path.addCurve(to: CGPoint(x: 99.75, y: 86.625), control1: CGPoint(x: 105.9, y: 83.775), control2: CGPoint(x: 102.975, y: 86.1))
        path.addCurve(to: CGPoint(x: 87.45, y: 84.375), control1: CGPoint(x: 96.45, y: 87.15), control2: CGPoint(x: 88.5, y: 86.85))
        path.addCurve(to: CGPoint(x: 93.525, y: 72), control1: CGPoint(x: 86.4, y: 81.975), control2: CGPoint(x: 90.825, y: 74.85))
        path.closeSubpath()
        return path
    }

    private static func path48() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 56.475, y: 72))
        path.addCurve(to: CGPoint(x: 46.275, y: 67.125), control1: CGPoint(x: 53.775, y: 69.15), control2: CGPoint(x: 48.6, y: 67.05))
        path.addCurve(to: CGPoint(x: 42.45, y: 72.375), control1: CGPoint(x: 43.95, y: 67.2), control2: CGPoint(x: 43.05, y: 69.975))
        path.addCurve(to: CGPoint(x: 42.825, y: 81.375), control1: CGPoint(x: 41.925, y: 74.775), control2: CGPoint(x: 41.475, y: 78.975))
        path.addCurve(to: CGPoint(x: 50.25, y: 86.625), control1: CGPoint(x: 44.1, y: 83.775), control2: CGPoint(x: 47.025, y: 86.1))
        path.addCurve(to: CGPoint(x: 62.55, y: 84.375), control1: CGPoint(x: 53.55, y: 87.15), control2: CGPoint(x: 61.5, y: 86.85))
        path.addCurve(to: CGPoint(x: 56.475, y: 72), control1: CGPoint(x: 63.6, y: 81.975), control2: CGPoint(x: 59.175, y: 74.85))
        path.closeSubpath()
        return path
    }

    private static func path49() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 84.825, y: 88.5))
        path.addCurve(to: CGPoint(x: 99.15, y: 89.625), control1: CGPoint(x: 88.05, y: 86.475), control2: CGPoint(x: 95.25, y: 90.3))
        path.addCurve(to: CGPoint(x: 108.15, y: 84.375), control1: CGPoint(x: 103.05, y: 88.95), control2: CGPoint(x: 106.35, y: 83.55))
        path.addCurve(to: CGPoint(x: 109.875, y: 94.5), control1: CGPoint(x: 109.95, y: 85.2), control2: CGPoint(x: 109.65, y: 90.3))
        path.addCurve(to: CGPoint(x: 109.425, y: 109.5), control1: CGPoint(x: 110.025, y: 98.7), control2: CGPoint(x: 110.4, y: 104.625))
        path.addCurve(to: CGPoint(x: 104.1, y: 123.75), control1: CGPoint(x: 108.45, y: 114.375), control2: CGPoint(x: 106.275, y: 119.85))
        path.addCurve(to: CGPoint(x: 96.075, y: 132.75), control1: CGPoint(x: 101.85, y: 127.65), control2: CGPoint(x: 99.3, y: 132))
        path.addCurve(to: CGPoint(x: 84.525, y: 128.25), control1: CGPoint(x: 92.85, y: 133.5), control2: CGPoint(x: 87.6, y: 131.4))
        path.addCurve(to: CGPoint(x: 78.075, y: 114), control1: CGPoint(x: 81.525, y: 125.1), control2: CGPoint(x: 78.825, y: 118.35))
        path.addCurve(to: CGPoint(x: 79.725, y: 102), control1: CGPoint(x: 77.25, y: 109.65), control2: CGPoint(x: 78.6, y: 106.275))
        path.addCurve(to: CGPoint(x: 84.825, y: 88.5), control1: CGPoint(x: 80.85, y: 97.725), control2: CGPoint(x: 81.525, y: 90.6))
        path.closeSubpath()
        return path
    }

    private static func path50() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 65.175, y: 88.5))
        path.addCurve(to: CGPoint(x: 50.85, y: 89.625), control1: CGPoint(x: 61.95, y: 86.475), control2: CGPoint(x: 54.75, y: 90.3))
        path.addCurve(to: CGPoint(x: 41.85, y: 84.375), control1: CGPoint(x: 46.95, y: 88.95), control2: CGPoint(x: 43.65, y: 83.55))
        path.addCurve(to: CGPoint(x: 40.125, y: 94.5), control1: CGPoint(x: 40.05, y: 85.2), control2: CGPoint(x: 40.35, y: 90.3))
        path.addCurve(to: CGPoint(x: 40.575, y: 109.5), control1: CGPoint(x: 39.975, y: 98.7), control2: CGPoint(x: 39.6, y: 104.625))
        path.addCurve(to: CGPoint(x: 45.9, y: 123.75), control1: CGPoint(x: 41.55, y: 114.375), control2: CGPoint(x: 43.725, y: 119.85))
        path.addCurve(to: CGPoint(x: 53.925, y: 132.75), control1: CGPoint(x: 48.15, y: 127.65), control2: CGPoint(x: 50.7, y: 132))
        path.addCurve(to: CGPoint(x: 65.475, y: 128.25), control1: CGPoint(x: 57.15, y: 133.5), control2: CGPoint(x: 62.4, y: 131.4))
        path.addCurve(to: CGPoint(x: 71.925, y: 114), control1: CGPoint(x: 68.475, y: 125.1), control2: CGPoint(x: 71.175, y: 118.35))
        path.addCurve(to: CGPoint(x: 70.275, y: 102), control1: CGPoint(x: 72.75, y: 109.65), control2: CGPoint(x: 71.4, y: 106.275))
        path.addCurve(to: CGPoint(x: 65.175, y: 88.5), control1: CGPoint(x: 69.15, y: 97.725), control2: CGPoint(x: 68.475, y: 90.6))
        path.closeSubpath()
        return path
    }

    private static func path51() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.125, y: 114.75))
        path.addCurve(to: CGPoint(x: 82.2, y: 130.5), control1: CGPoint(x: 77.175, y: 110.625), control2: CGPoint(x: 79.275, y: 126.975))
        path.addCurve(to: CGPoint(x: 93.75, y: 136.125), control1: CGPoint(x: 85.2, y: 134.1), control2: CGPoint(x: 90.675, y: 135.525))
        path.addCurve(to: CGPoint(x: 100.95, y: 134.25), control1: CGPoint(x: 96.9, y: 136.725), control2: CGPoint(x: 99.75, y: 132.975))
        path.addCurve(to: CGPoint(x: 100.8, y: 144), control1: CGPoint(x: 102.075, y: 135.6), control2: CGPoint(x: 100.875, y: 140.775))
        path.addCurve(to: CGPoint(x: 100.5, y: 153.75), control1: CGPoint(x: 100.725, y: 147.225), control2: CGPoint(x: 102.675, y: 151.875))
        path.addCurve(to: CGPoint(x: 87.675, y: 155.25), control1: CGPoint(x: 98.325, y: 155.625), control2: CGPoint(x: 91.725, y: 155.025))
        path.addCurve(to: CGPoint(x: 76.05, y: 155.25), control1: CGPoint(x: 83.55, y: 155.475), control2: CGPoint(x: 77.925, y: 162))
        path.addCurve(to: CGPoint(x: 76.125, y: 114.75), control1: CGPoint(x: 74.1, y: 148.5), control2: CGPoint(x: 75.075, y: 118.875))
        path.closeSubpath()
        return path
    }

    private static func path52() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.875, y: 114.75))
        path.addCurve(to: CGPoint(x: 67.8, y: 130.5), control1: CGPoint(x: 72.825, y: 110.625), control2: CGPoint(x: 70.725, y: 126.975))
        path.addCurve(to: CGPoint(x: 56.25, y: 136.125), control1: CGPoint(x: 64.8, y: 134.1), control2: CGPoint(x: 59.325, y: 135.525))
        path.addCurve(to: CGPoint(x: 49.05, y: 134.25), control1: CGPoint(x: 53.1, y: 136.725), control2: CGPoint(x: 50.25, y: 132.975))
        path.addCurve(to: CGPoint(x: 49.2, y: 144), control1: CGPoint(x: 47.925, y: 135.6), control2: CGPoint(x: 49.125, y: 140.775))
        path.addCurve(to: CGPoint(x: 49.5, y: 153.75), control1: CGPoint(x: 49.275, y: 147.225), control2: CGPoint(x: 47.325, y: 151.875))
        path.addCurve(to: CGPoint(x: 62.325, y: 155.25), control1: CGPoint(x: 51.675, y: 155.625), control2: CGPoint(x: 58.275, y: 155.025))
        path.addCurve(to: CGPoint(x: 73.95, y: 155.25), control1: CGPoint(x: 66.45, y: 155.475), control2: CGPoint(x: 72.075, y: 162))
        path.addCurve(to: CGPoint(x: 73.875, y: 114.75), control1: CGPoint(x: 75.9, y: 148.5), control2: CGPoint(x: 74.925, y: 118.875))
        path.closeSubpath()
        return path
    }

    private static func path53() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 76.2, y: 158.625))
        path.addCurve(to: CGPoint(x: 86.925, y: 157.125), control1: CGPoint(x: 78, y: 155.175), control2: CGPoint(x: 83.1, y: 157.575))
        path.addCurve(to: CGPoint(x: 99.6, y: 156), control1: CGPoint(x: 90.825, y: 156.675), control2: CGPoint(x: 96.45, y: 155.175))
        path.addCurve(to: CGPoint(x: 105.975, y: 162), control1: CGPoint(x: 102.75, y: 156.825), control2: CGPoint(x: 104.55, y: 159))
        path.addCurve(to: CGPoint(x: 107.85, y: 174), control1: CGPoint(x: 107.325, y: 165), control2: CGPoint(x: 108.15, y: 170.25))
        path.addCurve(to: CGPoint(x: 104.325, y: 184.5), control1: CGPoint(x: 107.625, y: 177.75), control2: CGPoint(x: 106.875, y: 182.1))
        path.addCurve(to: CGPoint(x: 92.4, y: 188.625), control1: CGPoint(x: 101.7, y: 186.975), control2: CGPoint(x: 96.3, y: 188.4))
        path.addCurve(to: CGPoint(x: 80.625, y: 186), control1: CGPoint(x: 88.425, y: 188.85), control2: CGPoint(x: 83.25, y: 187.8))
        path.addCurve(to: CGPoint(x: 76.275, y: 177.75), control1: CGPoint(x: 77.925, y: 184.2), control2: CGPoint(x: 77.025, y: 182.325))
        path.addCurve(to: CGPoint(x: 76.2, y: 158.625), control1: CGPoint(x: 75.525, y: 173.175), control2: CGPoint(x: 74.4, y: 162.075))
        path.closeSubpath()
        return path
    }

    private static func path54() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 73.8, y: 158.625))
        path.addCurve(to: CGPoint(x: 63.075, y: 157.125), control1: CGPoint(x: 72, y: 155.175), control2: CGPoint(x: 66.9, y: 157.575))
        path.addCurve(to: CGPoint(x: 50.4, y: 156), control1: CGPoint(x: 59.175, y: 156.675), control2: CGPoint(x: 53.55, y: 155.175))
        path.addCurve(to: CGPoint(x: 44.025, y: 162), control1: CGPoint(x: 47.25, y: 156.825), control2: CGPoint(x: 45.45, y: 159))
        path.addCurve(to: CGPoint(x: 42.15, y: 174), control1: CGPoint(x: 42.675, y: 165), control2: CGPoint(x: 41.85, y: 170.25))
        path.addCurve(to: CGPoint(x: 45.675, y: 184.5), control1: CGPoint(x: 42.375, y: 177.75), control2: CGPoint(x: 43.125, y: 182.1))
        path.addCurve(to: CGPoint(x: 57.6, y: 188.625), control1: CGPoint(x: 48.3, y: 186.975), control2: CGPoint(x: 53.7, y: 188.4))
        path.addCurve(to: CGPoint(x: 69.375, y: 186), control1: CGPoint(x: 61.575, y: 188.85), control2: CGPoint(x: 66.75, y: 187.8))
        path.addCurve(to: CGPoint(x: 73.725, y: 177.75), control1: CGPoint(x: 72.075, y: 184.2), control2: CGPoint(x: 72.975, y: 182.325))
        path.addCurve(to: CGPoint(x: 73.8, y: 158.625), control1: CGPoint(x: 74.475, y: 173.175), control2: CGPoint(x: 75.6, y: 162.075))
        path.closeSubpath()
        return path
    }

    private static func path55() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 107.025, y: 83.55))
        path.addCurve(to: CGPoint(x: 113.85, y: 85.575), control1: CGPoint(x: 107.625, y: 81), control2: CGPoint(x: 111.9, y: 83.85))
        path.addCurve(to: CGPoint(x: 118.8, y: 94.125), control1: CGPoint(x: 115.8, y: 87.375), control2: CGPoint(x: 116.925, y: 91.125))
        path.addCurve(to: CGPoint(x: 125.325, y: 103.8), control1: CGPoint(x: 120.75, y: 97.2), control2: CGPoint(x: 124.2, y: 99.6))
        path.addCurve(to: CGPoint(x: 125.625, y: 119.55), control1: CGPoint(x: 126.45, y: 108.075), control2: CGPoint(x: 125.925, y: 116.025))
        path.addCurve(to: CGPoint(x: 123.45, y: 124.875), control1: CGPoint(x: 125.325, y: 123.075), control2: CGPoint(x: 124.875, y: 123.825))
        path.addCurve(to: CGPoint(x: 117.075, y: 125.85), control1: CGPoint(x: 122.025, y: 125.925), control2: CGPoint(x: 118.725, y: 126.525))
        path.addCurve(to: CGPoint(x: 113.625, y: 120.6), control1: CGPoint(x: 115.425, y: 125.1), control2: CGPoint(x: 114.75, y: 124.8))
        path.addCurve(to: CGPoint(x: 110.325, y: 100.65), control1: CGPoint(x: 112.5, y: 116.4), control2: CGPoint(x: 111.45, y: 106.8))
        path.addCurve(to: CGPoint(x: 107.025, y: 83.55), control1: CGPoint(x: 109.275, y: 94.425), control2: CGPoint(x: 106.5, y: 86.025))
        path.closeSubpath()
        return path
    }

    private static func path56() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 42.975, y: 83.55))
        path.addCurve(to: CGPoint(x: 36.15, y: 85.575), control1: CGPoint(x: 42.375, y: 81), control2: CGPoint(x: 38.1, y: 83.85))
        path.addCurve(to: CGPoint(x: 31.2, y: 94.125), control1: CGPoint(x: 34.2, y: 87.375), control2: CGPoint(x: 33.075, y: 91.125))
        path.addCurve(to: CGPoint(x: 24.675, y: 103.8), control1: CGPoint(x: 29.25, y: 97.2), control2: CGPoint(x: 25.8, y: 99.6))
        path.addCurve(to: CGPoint(x: 24.375, y: 119.55), control1: CGPoint(x: 23.55, y: 108.075), control2: CGPoint(x: 24.075, y: 116.025))
        path.addCurve(to: CGPoint(x: 26.55, y: 124.875), control1: CGPoint(x: 24.675, y: 123.075), control2: CGPoint(x: 25.125, y: 123.825))
        path.addCurve(to: CGPoint(x: 32.925, y: 125.85), control1: CGPoint(x: 27.975, y: 125.925), control2: CGPoint(x: 31.275, y: 126.525))
        path.addCurve(to: CGPoint(x: 36.375, y: 120.6), control1: CGPoint(x: 34.575, y: 125.1), control2: CGPoint(x: 35.25, y: 124.8))
        path.addCurve(to: CGPoint(x: 39.675, y: 100.65), control1: CGPoint(x: 37.5, y: 116.4), control2: CGPoint(x: 38.55, y: 106.8))
        path.addCurve(to: CGPoint(x: 42.975, y: 83.55), control1: CGPoint(x: 40.725, y: 94.425), control2: CGPoint(x: 43.5, y: 86.025))
        path.closeSubpath()
        return path
    }

    private static func path57() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 93.975, y: 193.875))
        path.addCurve(to: CGPoint(x: 107.4, y: 191.775), control1: CGPoint(x: 96.225, y: 187.2), control2: CGPoint(x: 105.375, y: 186.525))
        path.addCurve(to: CGPoint(x: 105.825, y: 225.6), control1: CGPoint(x: 109.35, y: 197.025), control2: CGPoint(x: 106.8, y: 215.475))
        path.addCurve(to: CGPoint(x: 101.7, y: 252.225), control1: CGPoint(x: 104.925, y: 235.65), control2: CGPoint(x: 103.05, y: 246.825))
        path.addCurve(to: CGPoint(x: 97.8, y: 257.85), control1: CGPoint(x: 100.35, y: 257.55), control2: CGPoint(x: 99.075, y: 261.225))
        path.addCurve(to: CGPoint(x: 94.05, y: 231.975), control1: CGPoint(x: 96.525, y: 254.475), control2: CGPoint(x: 94.65, y: 242.625))
        path.addCurve(to: CGPoint(x: 93.975, y: 193.875), control1: CGPoint(x: 93.375, y: 221.325), control2: CGPoint(x: 91.725, y: 200.625))
        path.closeSubpath()
        return path
    }

    private static func path58() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 56.025, y: 193.875))
        path.addCurve(to: CGPoint(x: 42.6, y: 191.775), control1: CGPoint(x: 53.775, y: 187.2), control2: CGPoint(x: 44.625, y: 186.525))
        path.addCurve(to: CGPoint(x: 44.175, y: 225.6), control1: CGPoint(x: 40.65, y: 197.025), control2: CGPoint(x: 43.2, y: 215.475))
        path.addCurve(to: CGPoint(x: 48.3, y: 252.225), control1: CGPoint(x: 45.075, y: 235.65), control2: CGPoint(x: 46.95, y: 246.825))
        path.addCurve(to: CGPoint(x: 52.2, y: 257.85), control1: CGPoint(x: 49.65, y: 257.55), control2: CGPoint(x: 50.925, y: 261.225))
        path.addCurve(to: CGPoint(x: 55.95, y: 231.975), control1: CGPoint(x: 53.475, y: 254.475), control2: CGPoint(x: 55.35, y: 242.625))
        path.addCurve(to: CGPoint(x: 56.025, y: 193.875), control1: CGPoint(x: 56.625, y: 221.325), control2: CGPoint(x: 58.275, y: 200.625))
        path.closeSubpath()
        return path
    }

    private static func path59() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 92.4, y: 193.95))
        path.addCurve(to: CGPoint(x: 92.775, y: 231.9), control1: CGPoint(x: 94.8, y: 199.875), control2: CGPoint(x: 93.225, y: 221.175))
        path.addCurve(to: CGPoint(x: 90.075, y: 258.375), control1: CGPoint(x: 92.4, y: 242.625), control2: CGPoint(x: 91.35, y: 254.7))
        path.addCurve(to: CGPoint(x: 84.75, y: 253.875), control1: CGPoint(x: 88.725, y: 262.05), control2: CGPoint(x: 86.325, y: 259.575))
        path.addCurve(to: CGPoint(x: 80.625, y: 224.55), control1: CGPoint(x: 83.175, y: 248.25), control2: CGPoint(x: 81.6, y: 234.075))
        path.addCurve(to: CGPoint(x: 78.675, y: 196.575), control1: CGPoint(x: 79.575, y: 215.025), control2: CGPoint(x: 76.65, y: 201.675))
        path.addCurve(to: CGPoint(x: 92.4, y: 193.95), control1: CGPoint(x: 80.625, y: 191.475), control2: CGPoint(x: 90.075, y: 188.1))
        path.closeSubpath()
        return path
    }

    private static func path60() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 57.6, y: 193.95))
        path.addCurve(to: CGPoint(x: 57.225, y: 231.9), control1: CGPoint(x: 55.2, y: 199.875), control2: CGPoint(x: 56.775, y: 221.175))
        path.addCurve(to: CGPoint(x: 59.925, y: 258.375), control1: CGPoint(x: 57.6, y: 242.625), control2: CGPoint(x: 58.65, y: 254.7))
        path.addCurve(to: CGPoint(x: 65.25, y: 253.875), control1: CGPoint(x: 61.275, y: 262.05), control2: CGPoint(x: 63.675, y: 259.575))
        path.addCurve(to: CGPoint(x: 69.375, y: 224.55), control1: CGPoint(x: 66.825, y: 248.25), control2: CGPoint(x: 68.4, y: 234.075))
        path.addCurve(to: CGPoint(x: 71.325, y: 196.575), control1: CGPoint(x: 70.425, y: 215.025), control2: CGPoint(x: 73.35, y: 201.675))
        path.addCurve(to: CGPoint(x: 57.6, y: 193.95), control1: CGPoint(x: 69.375, y: 191.475), control2: CGPoint(x: 59.925, y: 188.1))
        path.closeSubpath()
        return path
    }

    private static func path61() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 94.425, y: 264.6))
        path.addCurve(to: CGPoint(x: 101.55, y: 265.425), control1: CGPoint(x: 95.55, y: 257.1), control2: CGPoint(x: 99.825, y: 262.5))
        path.addCurve(to: CGPoint(x: 105, y: 282.375), control1: CGPoint(x: 103.35, y: 268.425), control2: CGPoint(x: 104.7, y: 276.6))
        path.addCurve(to: CGPoint(x: 103.125, y: 299.925), control1: CGPoint(x: 105.225, y: 288.15), control2: CGPoint(x: 104.325, y: 294.75))
        path.addCurve(to: CGPoint(x: 97.65, y: 313.425), control1: CGPoint(x: 101.925, y: 305.1), control2: CGPoint(x: 99.075, y: 311.7))
        path.addCurve(to: CGPoint(x: 94.8, y: 310.5), control1: CGPoint(x: 96.3, y: 315.225), control2: CGPoint(x: 95.4, y: 318.675))
        path.addCurve(to: CGPoint(x: 94.425, y: 264.6), control1: CGPoint(x: 94.275, y: 302.325), control2: CGPoint(x: 93.3, y: 272.1))
        path.closeSubpath()
        return path
    }

    private static func path62() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 55.575, y: 264.6))
        path.addCurve(to: CGPoint(x: 48.45, y: 265.425), control1: CGPoint(x: 54.45, y: 257.1), control2: CGPoint(x: 50.175, y: 262.5))
        path.addCurve(to: CGPoint(x: 45, y: 282.375), control1: CGPoint(x: 46.65, y: 268.425), control2: CGPoint(x: 45.3, y: 276.6))
        path.addCurve(to: CGPoint(x: 46.875, y: 299.925), control1: CGPoint(x: 44.775, y: 288.15), control2: CGPoint(x: 45.675, y: 294.75))
        path.addCurve(to: CGPoint(x: 52.35, y: 313.425), control1: CGPoint(x: 48.075, y: 305.1), control2: CGPoint(x: 50.925, y: 311.7))
        path.addCurve(to: CGPoint(x: 55.2, y: 310.5), control1: CGPoint(x: 53.7, y: 315.225), control2: CGPoint(x: 54.6, y: 318.675))
        path.addCurve(to: CGPoint(x: 55.575, y: 264.6), control1: CGPoint(x: 55.725, y: 302.325), control2: CGPoint(x: 56.7, y: 272.1))
        path.closeSubpath()
        return path
    }

    private static func path63() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 93.525, y: 264.6))
        path.addCurve(to: CGPoint(x: 94.05, y: 312), control1: CGPoint(x: 94.8, y: 272.325), control2: CGPoint(x: 94.5, y: 303.375))
        path.addCurve(to: CGPoint(x: 90.675, y: 316.35), control1: CGPoint(x: 93.525, y: 320.625), control2: CGPoint(x: 92.1, y: 318.375))
        path.addCurve(to: CGPoint(x: 85.05, y: 300.075), control1: CGPoint(x: 89.175, y: 314.325), control2: CGPoint(x: 86.25, y: 305.7))
        path.addCurve(to: CGPoint(x: 83.625, y: 282.45), control1: CGPoint(x: 83.925, y: 294.375), control2: CGPoint(x: 83.4, y: 288.15))
        path.addCurve(to: CGPoint(x: 86.4, y: 265.8), control1: CGPoint(x: 83.85, y: 276.75), control2: CGPoint(x: 84.75, y: 268.725))
        path.addCurve(to: CGPoint(x: 93.525, y: 264.6), control1: CGPoint(x: 88.05, y: 262.8), control2: CGPoint(x: 92.25, y: 256.875))
        path.closeSubpath()
        return path
    }

    private static func path64() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 56.475, y: 264.6))
        path.addCurve(to: CGPoint(x: 55.95, y: 312), control1: CGPoint(x: 55.2, y: 272.325), control2: CGPoint(x: 55.5, y: 303.375))
        path.addCurve(to: CGPoint(x: 59.325, y: 316.35), control1: CGPoint(x: 56.475, y: 320.625), control2: CGPoint(x: 57.9, y: 318.375))
        path.addCurve(to: CGPoint(x: 64.95, y: 300.075), control1: CGPoint(x: 60.825, y: 314.325), control2: CGPoint(x: 63.75, y: 305.7))
        path.addCurve(to: CGPoint(x: 66.375, y: 282.45), control1: CGPoint(x: 66.075, y: 294.375), control2: CGPoint(x: 66.6, y: 288.15))
        path.addCurve(to: CGPoint(x: 63.6, y: 265.8), control1: CGPoint(x: 66.15, y: 276.75), control2: CGPoint(x: 65.25, y: 268.725))
        path.addCurve(to: CGPoint(x: 56.475, y: 264.6), control1: CGPoint(x: 61.95, y: 262.8), control2: CGPoint(x: 57.75, y: 256.875))
        path.closeSubpath()
        return path
    }

    private static func path65() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 89.85, y: 317.55))
        path.addCurve(to: CGPoint(x: 99.225, y: 317.4), control1: CGPoint(x: 91.05, y: 315.525), control2: CGPoint(x: 97.95, y: 315.45))
        path.addCurve(to: CGPoint(x: 97.575, y: 329.475), control1: CGPoint(x: 100.5, y: 319.425), control2: CGPoint(x: 98.1, y: 326.175))
        path.addCurve(to: CGPoint(x: 96.075, y: 337.2), control1: CGPoint(x: 97.05, y: 332.775), control2: CGPoint(x: 96.75, y: 335.925))
        path.addCurve(to: CGPoint(x: 93.45, y: 337.2), control1: CGPoint(x: 95.4, y: 338.475), control2: CGPoint(x: 94.2, y: 338.475))
        path.addCurve(to: CGPoint(x: 91.8, y: 329.55), control1: CGPoint(x: 92.775, y: 335.925), control2: CGPoint(x: 92.4, y: 332.85))
        path.addCurve(to: CGPoint(x: 89.85, y: 317.55), control1: CGPoint(x: 91.2, y: 326.25), control2: CGPoint(x: 88.575, y: 319.575))
        path.closeSubpath()
        return path
    }

    private static func path66() -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 60.15, y: 317.55))
        path.addCurve(to: CGPoint(x: 50.775, y: 317.4), control1: CGPoint(x: 58.95, y: 315.525), control2: CGPoint(x: 52.05, y: 315.45))
        path.addCurve(to: CGPoint(x: 52.425, y: 329.475), control1: CGPoint(x: 49.5, y: 319.425), control2: CGPoint(x: 51.9, y: 326.175))
        path.addCurve(to: CGPoint(x: 53.925, y: 337.2), control1: CGPoint(x: 52.95, y: 332.775), control2: CGPoint(x: 53.25, y: 335.925))
        path.addCurve(to: CGPoint(x: 56.55, y: 337.2), control1: CGPoint(x: 54.6, y: 338.475), control2: CGPoint(x: 55.8, y: 338.475))
        path.addCurve(to: CGPoint(x: 58.2, y: 329.55), control1: CGPoint(x: 57.225, y: 335.925), control2: CGPoint(x: 57.6, y: 332.85))
        path.addCurve(to: CGPoint(x: 60.15, y: 317.55), control1: CGPoint(x: 58.8, y: 326.25), control2: CGPoint(x: 61.425, y: 319.575))
        path.closeSubpath()
        return path
    }
}
