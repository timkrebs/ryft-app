import SwiftUI

struct TrainingTimerScene: View {
    let input: DirectionRecordingInput
    let seconds: Double
    let paused: Bool
    var review = false
    @Environment(\.trainingCompanion) private var companion
    @Environment(\.dynamicTypeSize) private var size

    private var pose: TrainingFigure.Pose {
        if review { return .review }
        if input.walking { return .walking }
        return input.mobility || !input.hasGPS ? .mobility : .running
    }

    var body: some View {
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            VStack(alignment: .leading, spacing: 5) {
                DirectionRecordingClock(seconds: seconds, paused: paused && !review)
                if let companion {
                    HStack(spacing: 4) {
                        Text(String(companion.name + " ·"))
                        Text("companion_level", tableName: "Direction")
                        Text(String(companion.level))
                    }.directionText(.labelStrong)
                }
            }
            .padding(16).padding(.bottom, 40)
            .background(size >= .xxLarge ? DirectionColor.nightDuration.opacity(0.94) : .clear)
            if companion != nil {
                TrainingFigure(pose: pose, paused: paused && !review)
                    .frame(width: 136, height: 148).padding(.trailing, 6)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 196)
        .background {
            if review { DirectionColor.nightDuration } else { TrainingLandscape().accessibilityHidden(true) }
        }
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }
}
