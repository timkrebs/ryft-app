import SwiftUI

/// The row and pinned action share a gate even if advancing exposes the next row during the tap.
struct DirectionSetTapGuard {
    private var last: ContinuousClock.Instant?

    mutating func accepts(at instant: ContinuousClock.Instant = .now) -> Bool {
        if let last, last.duration(to: instant) < .milliseconds(500) { return false }
        last = instant
        return true
    }
}

struct DirectionStrengthClock: View {
    let data: DirectionWorkoutData
    let date: Date
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.trainingCompanion) private var companion

    var body: some View {
        let vertical = typeSize.isAccessibilitySize || data.elapsed(date) >= 3_600
        let layout = vertical ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
        VStack(alignment: .leading, spacing: 4) {
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text("strength_time", tableName: "Direction").directionText(.captionStrong)
                    Text(String(DirectionWorkoutFormat.clock(data.elapsed(date), padded: true)))
                        .directionText(.scoreL).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                        .foregroundStyle(DirectionColor.trainingGreen)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("direction.workout.elapsed")
                .frame(maxWidth: .infinity, alignment: .leading)
                if companion != nil, !typeSize.isAccessibilitySize {
                    TrainingFigure(pose: .training, paused: data.rest != nil).frame(width: 56, height: 66)
                }
                VStack(alignment: vertical ? .leading : .trailing, spacing: 3) {
                    Text(String(DirectionWorkoutFormat.text("strength_progress", locale: locale, data.checked, data.checked + data.openCount)))
                        .directionText(.captionStrong)
                    let volume = data.volume.map {
                        DirectionWorkoutFormat.text("strength_kg", locale: locale, DirectionWorkoutFormat.number($0, locale: locale))
                    } ?? "—"
                    Text(String(volume)).directionText(.labelStrong)
                        .accessibilityLabel(Text("workout_volume", tableName: "Direction"))
                        .accessibilityValue(Text(String(volume)))
                        .accessibilityIdentifier("direction.workout.volume")
                    if let rate = data.heartRate {
                        Text(String("\(rate) bpm")).directionText(.caption)
                            .accessibilityIdentifier("direction.workout.heartRate")
                    }
                }
            }
            if data.sync == .offline { Text("workout_offline_sets", tableName: "Direction").directionText(.caption) }
        }
        .foregroundStyle(DirectionColor.pure)
        .padding(16)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct DirectionStrengthBar: View {
    let data: DirectionWorkoutData
    let actions: DirectionWorkoutActions
    let list: () -> Void
    let finish: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 4) {
            if let current = data.current, data.exercises.count > 1 {
                HStack(spacing: 6) {
                    navigation(.left, title: "strength_previous") { actions.showNeighbour(-1, in: data) }
                        .disabled(current.position == 1)
                    Spacer(minLength: 0)
                    Button(action: list) {
                        Text("strength_exercises", tableName: "Direction").directionText(.labelStrong).frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("direction.workout.exerciseNavigation")
                    Spacer(minLength: 0)
                    navigation(.right, title: "workout_next") { actions.showNeighbour(1, in: data) }
                        .disabled(data.next == nil)
                        .accessibilityLabel(nextLabel)
                        .accessibilityIdentifier("direction.workout.nextExercise")
                }
                .buttonStyle(.plain)
            }
            if data.allDone {
                DirectionPrimaryButton("strength_to_review", action: finish)
                    .accessibilityIdentifier("direction.workout.review")
            } else if let set = data.activeSet {
                DirectionPrimaryButton("strength_check") { actions.check(set.id) }
                    .accessibilityIdentifier("direction.workout.completeSet")
            } else if let next = data.nextOpen {
                DirectionPrimaryButton("strength_next_open") { actions.show(next.id) }
                    .accessibilityIdentifier("direction.workout.nextOpen")
            }
        }
    }

    private var nextLabel: Text {
        guard let next = data.next else { return Text("workout_next", tableName: "Direction") }
        let detail = DirectionWorkoutFormat.text(next.sets.count == 1 ? "workout_next_set" : "workout_next_sets", locale: locale, next.sets.count)
        return Text(String("\(next.title) · \(detail)"))
    }

    private func navigation(_ icon: DirectionIcon, title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if icon == .left { DirectionIconView(icon, size: 14) }
                if !typeSize.isAccessibilitySize { Text(title, tableName: "Direction").directionText(.labelStrong) }
                if icon == .right { DirectionIconView(icon, size: 14) }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(title, tableName: "Direction"))
    }
}

#if DEBUG
#Preview("Strength · Controls") { DirectionWorkoutFixtures.screen() }
#endif
