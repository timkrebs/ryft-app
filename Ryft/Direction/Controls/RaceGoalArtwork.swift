#if DEBUG
import SwiftUI

/// The reference profile is an illustration in a 350 × 160 drawing space, without real positions.
struct RaceGoalRoute: View, Animatable {
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    static let route = Path { p in
        p.move(to: CGPoint(x: 151, y: 146))
        p.addCurve(to: CGPoint(x: 246, y: 105), control1: CGPoint(x: 144, y: 111), control2: CGPoint(x: 262, y: 142))
        p.addCurve(to: CGPoint(x: 214, y: 48), control1: CGPoint(x: 230, y: 68), control2: CGPoint(x: 174, y: 63))
        p.addCurve(to: CGPoint(x: 306, y: 38), control1: CGPoint(x: 254, y: 33), control2: CGPoint(x: 290, y: 95))
    }

    private static let contours = Path { path in
        for line in 0 ..< 22 {
            let x = 55 + line * 12
            path.move(to: CGPoint(x: x, y: -12))
            path.addQuadCurve(to: CGPoint(x: x + 48, y: 63), control: CGPoint(x: x + 98, y: 18))
            path.addQuadCurve(to: CGPoint(x: x + 78, y: 183), control: CGPoint(x: x - 2, y: 108))
        }
    }

    private static let flag = Path { path in
        path.addLines([CGPoint(x: 306, y: 10), CGPoint(x: 329, y: 10), CGPoint(x: 324, y: 18),
                       CGPoint(x: 329, y: 25), CGPoint(x: 306, y: 25)])
        path.closeSubpath()
    }

    var body: some View {
        Canvas { canvas, size in
            canvas.scaleBy(x: size.width / 350, y: size.height / 160)
            let ink = GraphicsContext.Shading.color(DirectionColor.scoreSurface)
            canvas.stroke(Self.contours, with: .color(DirectionColor.strain.opacity(0.25)), lineWidth: 1)
            canvas.stroke(Self.route.trimmedPath(from: 0, to: progress), with: ink,
                          style: StrokeStyle(lineWidth: 5, lineCap: .round))
            let start = Path(ellipseIn: CGRect(x: 145, y: 140, width: 12, height: 12))
            canvas.fill(start, with: .color(DirectionColor.pure))
            canvas.stroke(start, with: ink, lineWidth: 3)
            canvas.fill(Path(CGRect(x: 304.5, y: 10, width: 3, height: 29)), with: ink)
            canvas.fill(Self.flag, with: .color(DirectionColor.volt))
            canvas.stroke(Self.flag, with: ink, lineWidth: 3)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Shared start instant for both characters. The only ticking regions are drawing layers.
struct RaceGoalDrawing<Content: View>: View {
    let model: SummitModel
    let start: ContinuousClock.Instant
    let step: Int
    @ViewBuilder let content: (Double, Bool) -> Content
    @Environment(\.scenePhase) private var phase
    @Environment(\.directionPageVisible) private var pageVisible
    @State private var onScreen = true
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    var motion = DirectionInteractionMotion()

    var body: some View {
        let flow = model.race
        let reduceMotion = motion.shouldReduce(lowPower: lowPower) || model.reduced
        let paused = !pageVisible || !onScreen || phase != .active || !flow.visible || flow.step != step || flow.chatting || flow.detail != nil
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || paused)) { _ in
            let time = max(0, start.duration(to: .now) / .seconds(1))
            content(reduceMotion ? 1.1 : time, reduceMotion)
        }
        .onScrollVisibilityChange(threshold: 0.01) { onScreen = $0 }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .accessibilityHidden(true)
    }
}

struct RaceGoalMap: View {
    let model: SummitModel
    let start: ContinuousClock.Instant
    @Environment(\.dynamicTypeSize) private var size
    @State private var entered = false
    var motion = DirectionInteractionMotion()

    var body: some View {
        let draft = model.race.draft
        let reduceMotion = motion.reduceMotion || model.reduced
        let vertical = size >= .xLarge
        VStack(alignment: .leading, spacing: 5) {
            Text(verbatim: summit("race_goal_date", draft.date(draft.weeks, 6)).uppercased())
                .font(.caption2.weight(.heavy)).tracking(0.6)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(DirectionColor.pure.opacity(0.84), in: Capsule())
            VStack(alignment: .leading, spacing: 5) {
                Text(verbatim: draft.distanceTitle).font(.largeTitle.weight(.black)).tracking(-1.1)
                Text(verbatim: draft.targetTitle).font(.footnote.weight(.semibold))
                Text(verbatim: summit("race_goal_weeks", draft.weeks)).font(.footnote.weight(.semibold))
            }
            .padding(.trailing, vertical ? 0 : 132)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(17).padding(.bottom, vertical ? 144 : 0)
        .frame(maxWidth: .infinity, minHeight: 155, alignment: .topLeading)
        .foregroundStyle(DirectionColor.scoreSurface)
        .background(alignment: .bottomTrailing) {
            RaceGoalRoute(progress: entered || reduceMotion ? 1 : 0)
                .animation(reduceMotion ? nil : .easeOut(duration: 1.4), value: entered)
                .frame(height: vertical ? 150 : nil)
                .overlay(alignment: .bottomTrailing) {
                    if let kind = model.kind {
                        RaceGoalDrawing(model: model, start: start, step: 0) { seconds, _ in
                            CompanionPanoramaFigure(kind: kind, level: 9, pose: .training, seconds: seconds)
                        }
                        .frame(width: 108, height: 98).padding(.trailing, 13).padding(.bottom, 4)
                    }
                }
        }
        .background(LinearGradient(colors: [DirectionColor.strain.opacity(0.11), DirectionColor.strain.opacity(0.53)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .background(DirectionColor.scoreYellow.opacity(0.29)).background(DirectionColor.pure)
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("race.goal.map")
        .onAppear { entered = true }
    }
}

#Preview {
    RaceGoalMap(model: SummitModel(), start: .now).padding(14).directionPresented()
}
#endif
