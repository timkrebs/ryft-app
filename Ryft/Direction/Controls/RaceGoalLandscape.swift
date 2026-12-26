#if DEBUG
import SwiftUI

struct RaceGoalLandscape: View {
    let model: SummitModel
    let start: ContinuousClock.Instant
    let step: Int
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let vertical = size >= .xLarge
        VStack(alignment: .leading, spacing: 9) {
            let role = model.kind == nil ? summit("race_goal_role_plain") : summit("race_goal_role", model.name)
            Text(verbatim: role.uppercased())
                .font(.caption2.weight(.heavy)).tracking(0.6)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(DirectionColor.pure.opacity(0.84), in: Capsule())
            Text(verbatim: step == 4 ? summit("race_goal_success") : summit("race_goal_start"))
                .font(.title.weight(.heavy)).tracking(-0.9)
                .padding(.trailing, vertical ? 0 : 110)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(step == 4 ? "race.goal.success" : "race.goal.start")
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(17).padding(.bottom, vertical ? 125 : 0)
        .frame(maxWidth: .infinity, minHeight: 174, alignment: .topLeading)
        .foregroundStyle(DirectionColor.scoreSurface)
        .background(alignment: .bottom) {
            RaceGoalDrawing(model: model, start: start, step: step) { time, quiet in
                ZStack(alignment: .bottomTrailing) {
                    RaceGoalValley(seconds: time, quiet: quiet)
                    if !vertical {
                        LinearGradient(stops: [.init(color: DirectionColor.pure.opacity(0.56), location: 0.53),
                                               .init(color: DirectionColor.pure.opacity(0), location: 0.76)],
                                       startPoint: .leading, endPoint: .trailing)
                    }
                    if let kind = model.kind {
                        ZStack(alignment: .bottom) {
                            Ellipse().fill(DirectionColor.scoreSurface.opacity(0.26)).frame(width: 83, height: 8).padding(.bottom, 9)
                            CompanionPanoramaFigure(kind: kind, level: 9, pose: step == 4 ? .movement : .training,
                                                    seconds: step == 4 ? min(time, 6) : time)
                        }.frame(width: 126, height: 116).padding(5)
                    }
                }
            }.frame(height: vertical ? 165 : nil)
        }
        .background(LinearGradient(colors: SummitInk.sky, startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }
}

private struct RaceGoalValley: View {
    let seconds: Double
    let quiet: Bool

    static func polygon(_ points: [(Int, Int)]) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    static let peaks = polygon([(0, 225), (66, 172), (95, 190), (153, 148), (207, 195), (232, 179),
                                (283, 212), (348, 145), (380, 167), (380, 360), (0, 360)])
    static let snow = polygon([(119, 173), (153, 148), (187, 178), (156, 165), (149, 170), (142, 165)])
    static let snowRight = polygon([(318, 176), (348, 145), (380, 167), (353, 159), (343, 168), (338, 164)])
    static let slope = polygon([(0, 179), (80, 203), (170, 241), (287, 192), (306, 199), (380, 166), (380, 360), (0, 360)])
    static let ridge = Path { p in
        p.move(to: CGPoint(x: 0, y: 202))
        p.addQuadCurve(to: CGPoint(x: 380, y: 201), control: CGPoint(x: 170, y: 280))
        p.addLines([CGPoint(x: 380, y: 201), CGPoint(x: 380, y: 360), CGPoint(x: 0, y: 360)])
    }
    static let forest = Path { p in
        p.addPath(polygon([(0, 247), (220, 306), (380, 230), (380, 360), (0, 360)]))
        let pine = polygon([(0, -83), (-16, -43), (-8, -45), (-23, -17), (-12, -20), (-28, 0),
                            (28, 0), (12, -20), (23, -17), (8, -45), (16, -43)])
        let scales = [1.2, 0.8, 1, 0.6, 0.35, 0.55, 0.73, 1.3, 1]
        for (index, x) in [2, 25, 48, 72, 93, 305, 327, 351, 377].enumerated() {
            let y = index < 5 ? 258 + index * 7 : 281 - (index - 5) * 10
            let transform = CGAffineTransform(translationX: CGFloat(x), y: CGFloat(y))
            p.addPath(pine, transform: transform.scaledBy(x: scales[index], y: scales[index]))
        }
    }
    static let trail = Path { p in
        p.move(to: CGPoint(x: 180, y: 287))
        p.addQuadCurve(to: CGPoint(x: 237, y: 302), control: CGPoint(x: 230, y: 290))
        p.addQuadCurve(to: CGPoint(x: 140, y: 360), control: CGPoint(x: 244, y: 314))
        p.addLine(to: CGPoint(x: 265, y: 360))
        p.addQuadCurve(to: CGPoint(x: 251, y: 298), control: CGPoint(x: 340, y: 322))
        p.addQuadCurve(to: CGPoint(x: 180, y: 287), control: CGPoint(x: 231, y: 290))
    }

    var body: some View {
        Canvas { canvas, size in
            canvas.scaleBy(x: size.width / 380, y: size.height / 360)
            let y = quiet ? 0 : 45 * pow(max(0, 1 - seconds / 1.6), 3)
            let drift = quiet ? 0 : 14 * (1 - cos(.pi * seconds / 10))
            canvas.fill(Path(ellipseIn: CGRect(x: 238, y: 114 + y, width: 88, height: 88)), with: .color(DirectionDayPalette.sunlight))
            for (x, height) in [(25.0, 158.0), (284.0, 100.0)] {
                canvas.fill(Path(ellipseIn: CGRect(x: x + drift, y: height, width: 57, height: 14)), with: .color(DirectionColor.pure.opacity(0.66)))
            }
            canvas.fill(Self.peaks, with: .color(SummitInk.ranges[0]))
            canvas.fill(Self.snow, with: .color(DirectionColor.pure.opacity(0.68)))
            canvas.fill(Self.snowRight, with: .color(DirectionColor.pure.opacity(0.68)))
            canvas.fill(Self.slope, with: .color(SummitInk.ranges[2]))
            canvas.fill(Self.ridge, with: .color(SummitInk.ranges[0]))
            canvas.fill(Path(CGRect(x: 0, y: 250, width: 380, height: 110)), with: .color(SummitInk.sky[2].opacity(0.65)))
            canvas.fill(Self.forest, with: .color(SummitInk.ranges[1]))
            canvas.fill(Path(ellipseIn: CGRect(x: -110, y: 282, width: 620, height: 190)), with: .color(SummitInk.ranges[0]))
            canvas.fill(Self.trail, with: .color(SummitInk.sky[2]))
        }
    }
}

#Preview {
    RaceGoalLandscape(model: SummitModel(), start: .now, step: 1).padding().directionPresented()
}
#endif
