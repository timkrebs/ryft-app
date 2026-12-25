import Foundation

@MainActor
enum DirectionExerciseMapping {
    static func catalog(library: TrainLibrary, locale: Locale, online: Bool, current: @escaping @MainActor () -> Bool) -> DirectionWorkoutCatalog {
        let rows = library.exercises.filter { !$0.archived }.map {
            choice($0, locale: locale, library: library, current: current)
        }.sorted { $0.title.compare($1.title, options: [.caseInsensitive, .numeric], locale: locale) == .orderedAscending }
        let muscles = Muscle.allCases.map { DirectionWorkoutMuscle(id: $0.id, title: muscle($0, locale)) }
        return .init(rows: rows, muscles: muscles, offline: !online)
    }

    private static func muscle(_ muscle: Muscle, _ locale: Locale) -> String {
        Bundle.main.localizedString(forKey: muscle.title, value: nil, table: "Direction", localizations: [locale.language])
    }

    static func choice(_ exercise: Exercise, locale: Locale, library: TrainLibrary, current: @escaping @MainActor () -> Bool,
                       recent: Bool = false, similarRank: Int? = nil) -> DirectionWorkoutChoice {
        let translated = locale.language.languageCode?.identifier == "de" ? exercise.nameDe : exercise.nameEn
        let title = exercise.isCustom || translated.isEmpty ? exercise.name : translated
        let target = exercise.primaryMuscles.first.map {
            DirectionExerciseTarget(name: muscle($0, locale), region: $0.rawValue, slug: exercise.slug, custom: exercise.isCustom)
        }
        let kind = exercise.kind.rawValue.capitalized
        let equipment = Bundle.main.localizedString(forKey: kind, value: exercise.kind.title, table: nil, localizations: [locale.language])
        let description = [target?.name, equipment].compactMap { $0 }.joined(separator: " · ")
        let muscles = exercise.primaryMuscles + exercise.secondaryMuscles
        let terms = exercise.equipment + [exercise.slug, exercise.nameEn, exercise.nameDe] + muscles.map { muscle($0, locale) }
        let id = exercise.id
        return DirectionWorkoutChoice(id: id, title: title, detail: description, recent: recent, similarRank: similarRank,
                                      target: target, muscleIDs: muscles.map(\.id), searchTerms: terms) { retry in
            guard current(), !Task.isCancelled,
                  let response = await library.historyRead(for: id, userInitiated: retry),
                  current(), !Task.isCancelled, let history = response.value, history.exerciseId == id else { return .unavailable }
            return summary(history, fresh: response.fresh, locale: locale)
        }
    }

    static func summary(_ history: ExerciseHistory, fresh: Bool, locale: Locale) -> DirectionExerciseHistory {
        guard let last = history.sessions.first else { return fresh ? .empty : .unavailable }
        let lines = last.sets.filter { $0.completedAt != nil }.sorted { $0.setIndex < $1.setIndex }.map { set in
            var value = SessionDetailContent.text(set, locale: locale)
            if let assist = set.assistKg {
                value += " · " + DirectionWorkoutFormat.text("training_assistance", locale: locale, Fmt.kg(assist, locale: locale))
            }
            if set.isWarmup { value = DirectionWorkoutFormat.text("training_warmup", locale: locale, value) }
            return value
        }
        return lines.isEmpty ? .unavailable : .sets(lines, stale: !fresh)
    }
}
