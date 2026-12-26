import SwiftUI

struct DawnLesson<Content: View>: View {
    let step: Int
    let title: String
    let detail: String
    let back: () -> Void
    let primary: String
    let primaryID: String
    let action: () -> Void
    let secondary: LocalizedStringKey
    let secondaryID: String
    let alternate: () -> Void
    @ViewBuilder let content: (Bool) -> Content

    @AccessibilityFocusState private var titleFocused: Bool
    @Environment(\.directionPageVisible) private var visible

    var body: some View {
        GeometryReader { area in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    DawnHeader(step: step, total: 5, back: back)
                    Text(String(title)).dawnHeading()
                        .accessibilityFocused($titleFocused)
                        .padding(.top, 14)
                    Text(String(detail)).directionText(.bodyLParagraph)
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundStyle(DirectionColor.muted)
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                    content(area.size.height < 740)
                    Spacer(minLength: 14)
                    DawnCTA(title: primary, action: action)
                        .accessibilityIdentifier(primaryID)
                    Button(action: alternate) {
                        Text(secondary, tableName: "Direction").directionText(.bodyMMedium)
                            .foregroundStyle(DirectionColor.muted)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(DawnPress())
                    .accessibilityIdentifier(secondaryID)
                }
                .padding(.horizontal, 19)
                .padding(.vertical, 4)
                .frame(minHeight: area.size.height, alignment: .top)
            }
            .scrollIndicators(.hidden)
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .directionEscape(back)
        .onAppear { if visible { titleFocused = true } }
    }
}

struct DawnLessonScene: View {
    let kind: CompanionKind?
    let level: Int
    let label: String?
    let height: CGFloat
    var exercise: DawnXPExercise?
    var preview: CrewAscent?
    @State private var playback = AscentClock()

    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var scene
    @State private var started = Date()
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var onScreen = true
    private var motion = DirectionInteractionMotion()

    @Environment(\.locale) private var locale

    private func pose(_ kind: CompanionKind) -> CompanionPose {
        if (exercise == nil && label != nil) || level == 10 { return .celebrate }
        switch kind {
        case .zip: return .movement
        case .pli: return .water
        case .loop, .bloc: return .training
        case .moa: return .morning
        case .pip: return .review
        }
    }

    var body: some View {
        let reduceMotion = motion.shouldReduce(lowPower: lowPower) || !visible || scene != .active || !onScreen
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tick in
            let time = reduceMotion ? 1.3 : max(0, tick.date.timeIntervalSince(started))
            ZStack(alignment: .bottom) {
                DawnPanorama(seconds: time, quiet: reduceMotion)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let kind {
                    let size = height * (exercise == nil ? (level == 1 ? 0.72 : 0.88) : 0.98)
                    if let exercise, exercise != .ready, let change = CrewAscent(kind, from: 9, to: 10) {
                        CrewEvolution(change: change, phase: exercise.phase).frame(height: size)
                    } else if let preview {
                        AscentPlayback(change: preview, clock: $playback, quiet: reduceMotion) { phase in
                            CrewEvolution(change: preview, phase: phase).frame(height: size)
                        }
                    } else {
                        let scene = CrewScene(kind: kind, level: level, pose: pose(kind))
                        CompanionPanoramaFigure(kind: kind, level: level, pose: scene.pose,
                                                seconds: reduceMotion ? 1.3 : time * scene.speed)
                            .frame(width: size, height: size * 112 / 122)
                    }
                }
            }
        }
        .frame(height: height)
        .overlay(alignment: .topLeading) {
            if let label {
                let caption = preview.map {
                    DirectionDetailFormat.text("dawn_xp_level", locale: locale, $0.kind.name, $0.level(at: reduceMotion ? 1 : playback.phase))
                } ?? label
                Text(String(caption)).directionText(.captionStrong)
                    .foregroundStyle(DirectionColor.scoreSurface)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(DirectionColor.pure.opacity(0.78), in: Capsule())
                    .padding(16)
            }
        }
        .accessibilityHidden(exercise != nil || label == nil)
        .onScrollVisibilityChange(threshold: 0.01) { onScreen = $0 }
        .onChange(of: reduceMotion) { _, quiet in if !quiet { started = Date() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
}

#if DEBUG
#Preview("Learning example") {
    DawnXPPage(kind: .loop, goal: .fit, stages: {}, signup: {}, back: {}).directionPresented()
}
#endif
