#if DEBUG
import SwiftUI

// Native vector paths from the approved B study, in its 340 × 330 coordinate system.
struct DirectionCurlArtwork: View {
    let angle: Double
    @Environment(\.directionAthlete) private var athlete

    var body: some View {
        let female = athlete == .female
        Canvas { context, size in
            let scale = min(size.width / 340, size.height / 330)
            context.translateBy(x: (size.width - 340 * scale) / 2, y: size.height - 330 * scale)
            context.scaleBy(x: scale, y: scale)
            let ink = GraphicsContext.Shading.color(DirectionColor.carbon)
            // Match the Studio athlete's skin planes, training top and shorts.
            let planes = Gradient(colors: [DirectionStudioPalette.skinShadow, DirectionStudioPalette.skin, DirectionStudioPalette.skinLight])
            let skin = GraphicsContext.Shading.linearGradient(
                planes,
                startPoint: CGPoint(x: 95, y: 0), endPoint: CGPoint(x: 155, y: 0))
            if female {
                context.fill(Path(ellipseIn: CGRect(x: 80, y: 7, width: 31, height: 32)), with: .color(DirectionStudioPalette.hair))
                context.fill(Path(ellipseIn: CGRect(x: 85, y: 11, width: 16, height: 8)), with: .color(DirectionStudioPalette.hairHighlight))
            }
            var path = Path()
            path.move(to: CGPoint(x: 92, y: 96))
            path.addQuadCurve(to: CGPoint(x: 106, y: 54), control: CGPoint(x: 109, y: 75))
            path.addQuadCurve(to: CGPoint(x: 97, y: 25), control: CGPoint(x: 94, y: 45))
            path.addCurve(to: CGPoint(x: 152, y: 22), control1: CGPoint(x: 100, y: 3), control2: CGPoint(x: 143, y: 1))
            path.addLine(to: CGPoint(x: 151, y: 38))
            path.addLine(to: CGPoint(x: 158, y: 50))
            path.addLine(to: CGPoint(x: 151, y: 53))
            path.addLine(to: CGPoint(x: 149, y: 68))
            path.addQuadCurve(to: CGPoint(x: 131, y: 72), control: CGPoint(x: 145, y: 74))
            path.addLine(to: CGPoint(x: 134, y: 91))
            path.closeSubpath()
            context.fill(path, with: skin)
            path = Path()
            path.move(to: CGPoint(x: 96, y: 45))
            path.addQuadCurve(to: CGPoint(x: 111, y: 6), control: CGPoint(x: 83, y: 14))
            path.addQuadCurve(to: CGPoint(x: 154, y: 22), control: CGPoint(x: 146, y: -2))
            path.addLine(to: CGPoint(x: 134, y: 23))
            path.addLine(to: CGPoint(x: 124, y: 37))
            path.addQuadCurve(to: CGPoint(x: 115, y: 42), control: CGPoint(x: 116, y: 30))
            path.addLine(to: CGPoint(x: 111, y: 54))
            path.addLine(to: CGPoint(x: 106, y: 54))
            path.closeSubpath()
            context.fill(path, with: .color(DirectionStudioPalette.hair))
            path = Path()
            path.move(to: CGPoint(x: 104, y: 72))
            path.addQuadCurve(to: CGPoint(x: 146, y: 99), control: CGPoint(x: 132, y: 88))
            path.addQuadCurve(to: CGPoint(x: 162, y: 166), control: CGPoint(x: 175, y: 129))
            path.addLine(to: CGPoint(x: female ? 140 : 151, y: 196))
            path.addLine(to: CGPoint(x: 153, y: 237))
            path.addLine(to: CGPoint(x: 77, y: 245))
            path.addLine(to: CGPoint(x: female ? 98 : 91, y: 197))
            path.addQuadCurve(to: CGPoint(x: 80, y: 98), control: CGPoint(x: female ? 72 : 62, y: 135))
            path.closeSubpath()
            context.fill(path, with: .color(DirectionStudioPalette.shirt))
            path = Path()
            if female {
                path.move(to: CGPoint(x: 90, y: 220))
                path.addLine(to: CGPoint(x: 148, y: 215))
                context.stroke(path, with: ink, lineWidth: 6)
                path = Path()
            }
            path.move(to: CGPoint(x: 77, y: 236))
            path.addLine(to: CGPoint(x: 153, y: 230))
            path.addLine(to: CGPoint(x: female ? 168 : 161, y: 330))
            path.addLine(to: CGPoint(x: 63, y: 330))
            path.closeSubpath()
            context.fill(path, with: .color(DirectionStudioPalette.shorts))
            path = Path()
            path.move(to: CGPoint(x: 75, y: 248))
            path.addLine(to: CGPoint(x: 101, y: 243))
            path.addLine(to: CGPoint(x: 92, y: 285))
            path.addLine(to: CGPoint(x: 70, y: 294))
            path.closeSubpath()
            context.fill(path, with: .color(DirectionStudioPalette.shortsHighlight))
            path = Path()
            path.move(to: CGPoint(x: 122, y: 114))
            path.addLine(to: CGPoint(x: 134, y: 191))
            context.stroke(path, with: .color(DirectionStudioPalette.skinShadow), style: StrokeStyle(lineWidth: 31, lineCap: .round))
            path = Path()
            path.move(to: CGPoint(x: 108, y: 119))
            path.addQuadCurve(to: CGPoint(x: 128, y: 97), control: CGPoint(x: 108, y: 94))
            path.addCurve(to: CGPoint(x: 150, y: 134), control1: CGPoint(x: 150, y: 101), control2: CGPoint(x: 145, y: 121))
            path.addQuadCurve(to: CGPoint(x: 146, y: 180), control: CGPoint(x: 157, y: 154))
            path.addLine(to: CGPoint(x: 123, y: 185))
            path.closeSubpath()
            context.fill(path, with: skin)
            path = Path()
            path.move(to: CGPoint(x: 137, y: 128))
            path.addQuadCurve(to: CGPoint(x: 139, y: 179), control: CGPoint(x: 158, y: 151))
            path.addQuadCurve(to: CGPoint(x: 137, y: 128), control: CGPoint(x: 122, y: 154))
            context.fill(path, with: .color(DirectionColor.volt.opacity(0.55)))
            context.stroke(path, with: .color(DirectionColor.muted), lineWidth: 1)
            path = Path()
            path.move(to: CGPoint(x: 100, y: 121))
            path.addQuadCurve(to: CGPoint(x: 112, y: 89), control: CGPoint(x: 93, y: 100))
            path.addQuadCurve(to: CGPoint(x: 150, y: 123), control: CGPoint(x: 146, y: 76))
            path.addLine(to: CGPoint(x: 102, y: 134))
            path.closeSubpath()
            context.fill(path, with: .color(DirectionStudioPalette.forearm))
            path = Path()
            path.move(to: CGPoint(x: 102, y: 134))
            path.addLine(to: CGPoint(x: 150, y: 123))
            context.stroke(path, with: .color(DirectionStudioPalette.trim), lineWidth: 4)
            path = Path()
            path.addArc(center: CGPoint(x: 134, y: 191), radius: 87, startAngle: .degrees(78), endAngle: .degrees(-55), clockwise: true)
            context.stroke(path, with: .color(DirectionColor.inactive), style: StrokeStyle(lineWidth: 1.5, dash: [2, 5]))
            var arm = context
            arm.translateBy(x: 134, y: 191)
            arm.rotate(by: .degrees(angle))
            path = Path()
            path.move(to: CGPoint(x: -5, y: -14))
            path.addQuadCurve(to: CGPoint(x: 38, y: -14), control: CGPoint(x: 17, y: -21))
            path.addLine(to: CGPoint(x: 79, y: -9))
            path.addLine(to: CGPoint(x: 80, y: 9))
            path.addLine(to: CGPoint(x: 35, y: 13))
            path.addQuadCurve(to: CGPoint(x: -5, y: 14), control: CGPoint(x: 12, y: 19))
            path.addQuadCurve(to: CGPoint(x: -5, y: -14), control: CGPoint(x: -19, y: 0))
            arm.fill(path, with: .linearGradient(planes,
                                                startPoint: .zero, endPoint: CGPoint(x: 80, y: 0)))
            arm.fill(Path(ellipseIn: CGRect(x: 65, y: -22, width: 44, height: 44)), with: ink)
            arm.stroke(Path(ellipseIn: CGRect(x: 71, y: -16, width: 32, height: 32)), with: .color(DirectionColor.muted), lineWidth: 1.5)
            arm.fill(Path(ellipseIn: CGRect(x: 82, y: -5, width: 10, height: 10)), with: .color(DirectionColor.volt))
            let elbow = Path(ellipseIn: CGRect(x: 130, y: 187, width: 8, height: 8))
            context.fill(elbow, with: ink)
            context.stroke(elbow, with: .color(DirectionColor.pure), lineWidth: 1.6)
        }
    }
}

#Preview("Curl") {
    DirectionCurlArtwork(angle: -32).frame(height: 330).environment(\.colorScheme, .light)
}
#endif
