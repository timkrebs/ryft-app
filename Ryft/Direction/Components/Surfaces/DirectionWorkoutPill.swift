import SwiftUI

struct DirectionWorkoutPill: View {
    struct Input {
        let title: String
        let startedAt: Date
        let now: () -> Date
        let resume: () -> Void
    }

    let input: Input
    @Environment(\.locale) private var locale

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let time = DirectionWorkoutFormat.clock(input.now().timeIntervalSince(input.startedAt), padded: true)
            let shadow = DirectionShadow.searchPill
            Button(action: input.resume) {
                HStack(spacing: 0) {
                    Circle().fill(DirectionColor.strain).frame(width: 8, height: 8)
                        .padding(.trailing, 10)
                    Text(String(input.title)).lineLimit(1).truncationMode(.tail)
                    Spacer(minLength: 6)
                    Text(String(time)).monospacedDigit().fixedSize()
                    DirectionIconView(.up, size: 20).padding(.leading, 6)
                }
                .directionText(.bodyMStrong)
                .foregroundStyle(DirectionColor.carbon)
                .padding(.leading, 17)
                .padding(.trailing, 19)
                .padding(.vertical, 8)
                .frame(minHeight: 52)
                // Volt fill: the owner's explicit wish, 2026-12-18; the frame 176:2404 draws glass.
                .background(DirectionColor.volt, in: Capsule())
                .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(String(DirectionWorkoutFormat.text("workout_running_label", locale: locale, input.title, time))))
            .accessibilityHint(Text("workout_running_hint", tableName: "Direction"))
            .accessibilityIdentifier("direction.workout.runningPill")
        }
    }
}

#if DEBUG
#Preview {
    DirectionWorkoutPill(input: .init(title: "Strength · Upper Body", startedAt: .now.addingTimeInterval(-1458), now: { .now }, resume: {}))
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .preferredColorScheme(.light)
}
#endif
