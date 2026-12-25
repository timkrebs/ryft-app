import SwiftUI

enum DawnGoal: String, CaseIterable {
    case fit, sleep, strength, recovery

    var title: LocalizedStringKey { .init("dawn_goal_" + rawValue) }
    var pose: CompanionPose {
        switch self {
        case .fit: .movement
        case .sleep: .night
        case .strength: .training
        case .recovery: .morning
        }
    }

    var tint: Color {
        switch self {
        case .fit: DirectionColor.volt
        case .sleep: DawnPalette.sleep
        case .strength: DawnPalette.strength
        case .recovery: DawnPalette.recovery
        }
    }

    var icon: DirectionIcon {
        switch self {
        case .fit: .pulse
        case .sleep: .moon
        case .strength: .dumbbell
        case .recovery: .sparkle
        }
    }

    var curve: Path {
        var path = Path()
        func smooth(_ start: CGFloat, _ first: CGPoint, _ ends: [(CGFloat, CGFloat)]) {
            path.move(to: CGPoint(x: 0, y: start))
            var control = first
            for (x, y) in ends {
                path.addQuadCurve(to: CGPoint(x: x, y: y), control: control)
                control = CGPoint(x: 2 * x - control.x, y: 2 * y - control.y)
            }
        }
        switch self {
        case .fit:
            smooth(69, CGPoint(x: 35, y: 75), [(58,51), (116,50), (182,29), (251,35), (340,9)])
        case .sleep:
            smooth(73, CGPoint(x: 25, y: 23), [(62,47), (111,31), (174,37), (240,31), (340,15)])
        case .strength:
            let points = [(0,62), (60,62), (83,31), (152,31), (175,53), (235,53), (256,12), (340,12)]
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        case .recovery:
            smooth(78, CGPoint(x: 70, y: 2), [(120,47), (220,34), (340,24)])
        }
        return path
    }
}

struct DawnGoalPage: View {
    let kind: CompanionKind?
    @Binding var goal: DawnGoal
    let next: () -> Void
    let back: () -> Void
    let deferGoal: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.directionPageVisible) private var visible
    @AccessibilityFocusState private var focused: Bool

    private var primary: String {
        if let kind { return DirectionDetailFormat.text("dawn_goal_next", locale: locale, kind.name) }
        return DirectionUnwiredNotice.localized("dawn_goal_continue", locale: locale)
    }

    var body: some View {
        GeometryReader { area in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DawnHeader(step: 2, total: kind == nil ? 3 : 5, back: back)
                    Text("dawn_goal_title", tableName: "Direction").dawnHeading()
                        .accessibilityFocused($focused).padding(.vertical, 16)
                    DawnGoalChart(goal: goal, kind: kind).id(goal)
                    VStack(spacing: 8) {
                        ForEach(DawnGoal.allCases, id: \.self) { item in option(item) }
                    }.padding(.top, area.size.height < 740 ? 16 : 26)
                    Spacer(minLength: 16)
                    DawnCTA(title: primary, action: next)
                        .accessibilityIdentifier("direction.dawn.goal.next")
                    Button(action: deferGoal) {
                        Text("dawn_goal_later", tableName: "Direction").directionText(.bodyMMedium)
                            .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(DawnPress())
                    .accessibilityIdentifier("direction.dawn.goal.later")
                    Text(goal == .sleep || goal == .recovery ? "dawn_goal_combined" : "dawn_goal_hint", tableName: "Direction")
                        .directionText(.label).foregroundStyle(DirectionColor.muted)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 19).padding(.vertical, 8)
                .frame(minHeight: area.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(DirectionColor.cloud.ignoresSafeArea()).foregroundStyle(DirectionColor.scoreSurface)
        .onChange(of: visible, initial: true) { _, flag in focused = flag }
        .accessibilityAction(.escape, back)
    }

    private func option(_ item: DawnGoal) -> some View {
        let selected = item == goal
        return Button { goal = item } label: {
            HStack(spacing: 10) {
                DirectionIconView(item.icon, size: 21).frame(width: 37, height: 37)
                    .background(item.tint.opacity(0.44), in: RoundedRectangle(cornerRadius: 14))
                Text(item.title, tableName: "Direction").directionText(.cardTitle)
                    .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Circle().fill(selected ? DirectionColor.volt : DirectionColor.pure)
                    .overlay { Circle().strokeBorder(selected ? DirectionColor.scoreSurface : DirectionColor.inactive, lineWidth: 1.5) }
                    .overlay { if selected { DirectionIconView(.check, size: 14) } }
                    .frame(width: 21, height: 21)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                if selected { RoundedRectangle(cornerRadius: 18).strokeBorder(DirectionColor.scoreSurface, lineWidth: 2) }
            }
        }
        .buttonStyle(DawnPress()).accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("direction.dawn.goal." + item.rawValue)
    }
}

private struct DawnGoalChart: View {
    let goal: DawnGoal
    let kind: CompanionKind?
    @Environment(\.scenePhase) private var scene
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.dynamicTypeSize) private var type
    @State private var start = ContinuousClock.now
    @State private var drawn = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.shouldReduce(lowPower: lowPower)
        let active = visible && scene == .active
        let path = goal.curve
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("dawn_goal_week", tableName: "Direction").directionText(.smallStrong).tracking(1.2)
                Text(.init("dawn_value_" + goal.rawValue), tableName: "Direction").directionText(.scoreS)
                Text(.init("dawn_unit_" + goal.rawValue), tableName: "Direction")
                    .directionText(.labelMedium).foregroundStyle(DirectionColor.scoreSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 19).padding(.top, 18)
            .padding(.trailing, kind != nil && type <= .large ? 74 : 0)
            Canvas { canvas, size in
                canvas.scaleBy(x: size.width / 340, y: 1)
                for y in [22, 50, 78] {
                    var rule = Path()
                    rule.move(to: CGPoint(x: 0, y: y))
                    rule.addLine(to: CGPoint(x: 340, y: y))
                    canvas.stroke(rule, with: .color(DirectionColor.scoreTrack), lineWidth: 1)
                }
            }
            .frame(height: 83)
            .overlay {
                GeometryReader { proxy in
                    path.applying(CGAffineTransform(scaleX: proxy.size.width / 340, y: 1))
                        .trim(from: 0, to: drawn || reduceMotion || !active ? 1 : 0)
                        .stroke(goal.tint, lineWidth: 4)
                        .animation(reduceMotion ? nil : .easeOut(duration: 1.6), value: drawn)
                }
            }
            .overlay(alignment: .trailing) {
                if let kind {
                    TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !active)) { _ in
                        let time = start.duration(to: .now) / .seconds(1)
                        let speed = CrewScene(kind: kind, level: 1, pose: goal.pose).speed
                        CompanionFigure(kind: kind, pose: goal.pose, seconds: reduceMotion ? 1.1 : time * speed)
                            .frame(width: 100).offset(y: type <= .large ? -26 : 0)
                            .padding(.trailing, 24)
                    }
                }
            }
            .padding(.top, kind != nil && type > .large ? 8 : 0)
        }
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface).clipShape(RoundedRectangle(cornerRadius: 26))
        .accessibilityElement(children: .combine)
        .onAppear { drawn = true }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var goal = DawnGoal.strength
    DawnGoalPage(kind: .pli, goal: $goal, next: {}, back: {}, deferGoal: {}).directionPresented()
}
#endif
