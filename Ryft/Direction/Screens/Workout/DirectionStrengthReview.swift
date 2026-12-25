import SwiftUI

struct DirectionStrengthReview: View {
    let workout: DirectionWorkoutData
    let date: Date
    let summary: DirectionWorkoutSummaryData?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.trainingCompanion) private var companion

    var body: some View {
        header
        if summary == nil {
            Text("strength_pending", tableName: "Direction").directionText(.labelStrong)
            if workout.openCount > 0 {
                Text(String(DirectionWorkoutFormat.text("strength_open", locale: locale, workout.openCount)))
                    .directionText(.bodyMStrong)
                    .accessibilityIdentifier("direction.workout.openSets")
            }
        }
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        layout {
            tile("workout_total_sets", value: DirectionWorkoutFormat.count(summary?.sets ?? workout.checked, locale: locale), green: true)
            let volume = summary == nil ? workout.volume : summary?.volume
            tile("workout_volume", value: volume.map { DirectionWorkoutFormat.number($0, locale: locale) } ?? "—", kg: volume != nil)
        }
        if !workout.exercises.isEmpty {
            DirectionCard {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(workout.exercises) { exercise in
                        row(exercise)
                    }
                }
                .padding(16)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 6) {
            VStack(alignment: .leading, spacing: 5) {
                Text(String(summary?.title ?? workout.title)).directionText(.labelMedium)
                Text("strength_review", tableName: "Direction").directionText(.titleSheet).accessibilityAddTraits(.isHeader)
                if let summary { Text(String(summary.date)).directionText(.caption) }
                Text(String(DirectionWorkoutFormat.clock(workout.elapsed(date), padded: true)))
                    .directionText(.scoreM).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                    .padding(.top, 8)
                Text("strength_time", tableName: "Direction").directionText(.labelMedium)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if companion != nil, !typeSize.isAccessibilitySize {
                TrainingFigure(pose: .review).frame(width: 96, height: 110)
            }
        }
        .padding(16)
        .background(DirectionColor.trainingLavender, in: RoundedRectangle(cornerRadius: 24))
    }

    private func tile(_ title: LocalizedStringKey, value: String, green: Bool = false, kg: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title, tableName: "Direction").directionText(.captionStrong)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(String(value)).directionText(.scoreM).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                    .foregroundStyle(green ? DirectionColor.trainingGreen : DirectionColor.pure)
                if kg { Text("workout_kg", tableName: "Direction").directionText(.labelStrong) }
            }
        }
        .foregroundStyle(DirectionColor.pure)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }

    private func row(_ exercise: DirectionWorkoutExercise) -> some View {
        let done = exercise.sets.filter(\.checked)
        let remaining = exercise.sets.count - done.count
        return HStack(alignment: .top, spacing: 10) {
            if !typeSize.isAccessibilitySize { DirectionExerciseThumbnail(target: exercise.target) }
            VStack(alignment: .leading, spacing: 4) {
                Text(String(exercise.title)).directionText(.bodyMStrong)
                if done.isEmpty {
                    Text("workout_earlier_none", tableName: "Direction").directionText(.caption)
                } else {
                    Text(String(done.map { Self.description($0, locale: locale) }.joined(separator: " · ")))
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                if remaining > 0 {
                    Text(String(DirectionWorkoutFormat.text("strength_open", locale: locale, remaining)))
                        .directionText(.captionStrong)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    static func description(_ set: DirectionWorkoutSet, locale: Locale) -> String {
        if let stored = set.storedValue { return stored }
        let reps = set.loggedReps.map { DirectionWorkoutFormat.count($0, locale: locale) }
        let kg = set.loggedWeight.map { DirectionWorkoutFormat.number($0, locale: locale) }
        if let reps, let kg { return DirectionWorkoutFormat.text("strength_set_detail", locale: locale, reps, kg) }
        if let reps { return DirectionWorkoutFormat.text("strength_reps", locale: locale, reps) }
        if let kg { return DirectionWorkoutFormat.text("strength_kg", locale: locale, kg) }
        return DirectionWorkoutFormat.text("strength_confirmed", locale: locale)
    }
}

#if DEBUG
#Preview("Strength · Review") { DirectionWorkoutFixtures.screen(sheet: .finish) }
#Preview("Strength · Saved") { DirectionWorkoutFixtures.screen(summary: true) }
#endif
