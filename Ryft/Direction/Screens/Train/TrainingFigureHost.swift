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
