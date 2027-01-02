import SwiftUI

extension DirectionTrainData {
    var measuredMinutes: Int { dailyMinutes.compactMap { $0 }.count }
    var remainingMinutes: Int? {
        guard measuredMinutes == 7, let activeMinutes, activeMinutes >= 0, minuteGoal > 0 else { return nil }
        return max(0, minuteGoal - activeMinutes)
    }

    func trainingTitle(_ locale: Locale) -> String {
        guard let remainingMinutes else { return DirectionUnwiredNotice.localized("training_ready", locale: locale) }
        if remainingMinutes == 0 { return DirectionUnwiredNotice.localized("training_reached", locale: locale) }
        return DirectionDetailFormat.text("training_remaining", locale: locale, remainingMinutes)
    }

    func basis(_ locale: Locale) -> String {
        let days = DirectionUnwiredNotice.localized("training_period", locale: locale)
        guard let activeMinutes else { return days }
        let total = DirectionDetailFormat.text("training_minutes", locale: locale, activeMinutes, minuteGoal)
        if measuredMinutes == 7 { return total + " · " + days }
        return total + " · " + DirectionDetailFormat.text("train_measured_days", locale: locale, measuredMinutes, 7)
    }
}

struct TrainingHero: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionOpen) private var open
    @Environment(\.trainingCompanion) private var companion
    @Environment(\.directionComingSoon) private var comingSoon
    let data: DirectionTrainData
    let running: Bool
    #if DEBUG
    @Environment(\.ritualInput) private var rituals
    #endif

    var body: some View {
        #if DEBUG
        if let rituals {
            VStack(alignment: .leading, spacing: 8) {
                RitualHero(input: rituals, scene: .training)
                Text(String(data.basis(locale))).directionText(.captionMedium)
                if running || !comingSoon.contains(.workoutStart) { start }
            }
        } else { standard }
        #else
        standard
        #endif
    }

    private var standard: some View {
        let stacked = size >= .xLarge
        return VStack(alignment: .leading, spacing: stacked ? 0 : 6) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    if let companion {
                        HStack(spacing: 4) {
                            Text(String(companion.name + " ·"))
                            Text("companion_level", tableName: "Direction")
                            Text(String(companion.level))
                            DirectionIconView(.right, size: 15)
                        }
                        .directionText(.labelStrong)
                    }
                    Text(String(data.trainingTitle(locale))).directionText(.titleSection)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(String(data.basis(locale))).directionText(.captionMedium)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !stacked { Color.clear.frame(width: companion == nil ? 66 : 134, height: 1) }
            }
            .padding(14)
            if stacked {
                FiligreeLandscape(scene: .training)
                    .frame(height: 178)
                    .overlay(alignment: .bottomTrailing) { character }
            } else {
                Spacer(minLength: 0)
            }
            if running || !comingSoon.contains(.workoutStart) {
                start.padding(stacked ? .all : [.leading, .bottom], 12)
            }
        }
        .frame(minHeight: 178, alignment: .leading)
        .foregroundStyle(DirectionColor.carbon)
        .background {
            if stacked { DirectionColor.nightDuration } else { FiligreeLandscape(scene: .training) }
        }
        .overlay(alignment: .bottomTrailing) { if !stacked { character } }
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
    }

    private var start: some View {
        Button { open(.selectActivity) } label: {
            HStack {
                Path { path in
                    path.move(to: CGPoint(x: 2, y: 1))
                    path.addLine(to: CGPoint(x: 14, y: 8))
                    path.addLine(to: CGPoint(x: 2, y: 15))
                    path.closeSubpath()
                }
                .fill(.foreground)
                .frame(width: 16, height: 16)
                .accessibilityHidden(true)
                Text(running ? "training_return" : "workout_start", tableName: "Direction")
            }
            .directionText(.bodyMStrong).padding(.horizontal, 14)
            .frame(minHeight: 48).foregroundStyle(DirectionColor.pure)
            .background(DirectionColor.scoreSurface, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("direction.train.start")
    }

    @ViewBuilder private var character: some View {
        #if DEBUG
        if let companion {
            DirectionScoreSource(route: .companionDetail) { show in
                Button(action: show) {
                    TrainingFigure(pose: .training, paused: false)
                        .frame(width: 137, height: 130).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(companion.name)))
                .accessibilityIdentifier("direction.train.companion")
            }
            .padding(.bottom, 6)
        }
        #endif
    }
}

#if DEBUG
#Preview {
    TrainingHero(data: DirectionDeviceFixtures.device.trainData, running: false).padding().directionPresented()
}
#endif
