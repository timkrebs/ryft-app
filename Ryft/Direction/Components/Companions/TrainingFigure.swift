import SwiftUI

/// The shell exports only a display choice. Release has no profile contract yet.
struct TrainingCompanion: Equatable {
    let name: String
    let level: Int
    let motion: Bool
    #if DEBUG
    let kind: CompanionKind

    init?(_ sample: CompanionSample?, level override: Int? = nil) {
        guard let sample, sample.mode == .illustrated, let kind = sample.kind else { return nil }
        self.kind = kind
        name = kind.name
        level = override ?? sample.level
        motion = sample.motion
    }
    #endif
}

extension EnvironmentValues {
    @Entry var trainingCompanion: TrainingCompanion?
}

extension View {
    @ViewBuilder func trainingCompanionSelection() -> some View {
        #if DEBUG
        modifier(TrainingSelection())
        #else
        self
        #endif
    }
}

#if DEBUG
private struct TrainingSelection: ViewModifier {
    @Environment(\.companionSample) private var sample
    @Environment(\.companionDay) private var day

    func body(content: Content) -> some View {
        content.environment(\.trainingCompanion, TrainingCompanion(sample?.wrappedValue, level: day.previewLevel))
    }
}
#endif

struct TrainingFigure: View {
    enum Pose: String, CaseIterable {
        case training, review, running, walking, mobility
    }

    let pose: Pose
    var paused = false
    @Environment(\.trainingCompanion) private var companion

    var body: some View {
        #if DEBUG
        if let companion {
            TrainingActor(companion: companion, pose: pose, paused: paused)
                .id(pose)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        #else
        EmptyView()
        #endif
    }
}

#if DEBUG
private struct TrainingActor: View {
    let companion: TrainingCompanion
    let pose: TrainingFigure.Pose
    let paused: Bool
    @State private var timing = TrainingPlayback()

    var body: some View {
        TrainingSceneClock(stopped: !companion.motion, duration: pose == .review ? 6 : nil) { seconds, still in
            let frozen = still || !companion.motion
            let active = frozen ? (paused ? 0.0 : 1.0) : timing.energy(at: seconds)
            let time = frozen ? (pose == .review ? 6.0 : 0.5) : timing.elapsed(at: seconds)
            TrainingFigureFrame(kind: companion.kind, level: companion.level, pose: pose, seconds: time,
                                activity: active, breath: frozen ? 0 : seconds)
                .onChange(of: paused, initial: true) { _, pause in timing.setPaused(pause, at: seconds) }
        }
    }
}

struct TrainingPlayback {
    private var stoppedAt: Double?
    private var inactive = 0.0
    private var transition: Double?
    private var previous = 1.0

    mutating func setPaused(_ paused: Bool, at seconds: Double) {
        guard paused != (stoppedAt != nil) else { return }
        previous = energy(at: seconds)
        transition = seconds
        if let stop = stoppedAt {
            inactive += max(0, seconds - stop)
            stoppedAt = nil
        } else {
            stoppedAt = seconds
        }
    }

    func elapsed(at seconds: Double) -> Double { max(0, (stoppedAt ?? seconds) - inactive) }

    func energy(at seconds: Double) -> Double {
        guard let transition else { return 1 }
        let blend = DirectionMotion.Reveal.step(transition, transition + 0.3, seconds)
        return previous + ((stoppedAt == nil ? 1 : 0) - previous) * blend
    }
}

struct TrainingFigureFrame: View {
    let kind: CompanionKind
    let level: Int
    let pose: TrainingFigure.Pose
    let seconds: Double
    var activity = 1.0
    var breath = 0.0

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 160, size.height / 146)
            context.translateBy(x: size.width / 2, y: size.height - 16 * scale)
            context.scaleBy(x: scale, y: scale)
            let reviewTime = kind == .pli ? 6.0 : 4.85
            let phase = pose == .review ? min(seconds, reviewTime) : seconds + 0.5
            let classic = pose == .training && activity > 0 || pose == .review
            let scene: CompanionPose = classic ? (pose == .review ? .review : .training) : .idle
            let drawing = CompanionDrawing(kind: kind, level: level, pose: scene, seconds: phase, panorama: true)
            if classic {
                let flight = drawing.run ? pow(cos(2 * drawing.step), 2) * 0.2 : drawing.jump
                context.fill(drawing.oval(0, 0, 38 - 9 * flight, 3.2), with: .color(DirectionColor.carbon.opacity(0.25 - 0.1 * flight)))
                drawing.paint(context)
            } else {
                drawing.paintActivity(context, pose: pose, seconds: seconds, activity: activity, breath: breath)
            }
        }
    }
}

#Preview("Training · poses") {
    ScrollView {
        ForEach(TrainingFigure.Pose.allCases, id: \.self) { pose in
            TrainingFigure(pose: pose)
                .frame(width: 147, height: 134)
                .background { TrainingLandscape() }
        }
    }
    .environment(\.trainingCompanion, TrainingCompanion(CompanionSample(kind: .pli, mode: .illustrated)))
    .directionPresented()
}
#endif
