import Foundation

enum WeekExamples {
    static let csv = """
    Tag;Übung;Sätze;Wdh.;Pause (s)
    Montag;Bankdrücken;3;8;90
    Montag;Kniebeuge;3;10;90
    Montag;Rudern;3;10;60
    Mittwoch;Latzug;3;12;75
    Mittwoch;Schulterdrüken;3;8;60
    Mittwoch;Ausfallschritte;3;10;60
    Freitag;Beinpresse;3;10;90
    Freitag;Kabelzug Spezial;3;12;60
    Freitag;Liegestütze;3;10;60
    """
    static let goals = ["hypertrophy", "strength", "general"]
    static let gear = ["gym", "dumbbell", "bodyweight"]
    static let routines = [
        [[4, 0, 9, 16], [5, 12, 15, 22], [20, 2, 11, 17], [6, 1, 13, 24]],
        [[7, 1, 10, 22], [19, 15, 10, 24], [7, 1, 16, 23], [19, 15, 10, 22]],
        [[8, 2, 14, 22], [6, 18, 21, 23], [8, 2, 21, 23], [6, 18, 14, 22]]
    ]

    static func sample(goal: Int, gear: Int, days: [Int], locale: Locale, names: [String]) -> PlanWeek {
        var week = PlanWeek(goal: goals[goal])
        for (index, day) in days.prefix(4).enumerated() {
            for (position, move) in routines[gear][index].enumerated() {
                let heavy = position < 2
                week.put(WeekRow(original: names[move], day: PlanWeek.weekday(day, locale: locale),
                                 sets: ["3", heavy ? "4" : "3", "2"][goal],
                                 reps: ["8–12", heavy ? "5–8" : "8–10", "10–12"][goal], rest: ["90", "120", "60"][goal]))
            }
        }
        return week
    }
}

#if DEBUG
extension WeekInputs {
    @MainActor static func fixture(plus: Bool, locale: Locale = .current) -> Self {
        let kinds = ["barbell", "dumbbell", "bodyweight", "machine", "barbell", "machine", "bodyweight", "dumbbell",
                     "bodyweight", "cable", "dumbbell", "barbell", "cable", "bodyweight", "bodyweight", "dumbbell",
                     "dumbbell", "cable", "bodyweight", "dumbbell", "barbell", "bodyweight", "bodyweight", "bodyweight", "dumbbell", "cable"]
        let moves = kinds.enumerated().map { index, kind in
            let muscle = index < 4 ? "chest" : index < 9 ? "quads" : index < 15 ? "lats" : "front_delts"
            let key = "week_move_\(index)"
            let names = ["de", "en"].map { DirectionUnwiredNotice.localized(key, locale: Locale(identifier: $0)) }
            return WeekMove(name: DirectionUnwiredNotice.localized(key, locale: locale), kind: kind, muscle: muscle,
                            load: kind == "bodyweight" ? "bodyweight" : "weight", aliases: names)
        }
        return Self(moves: moves, match: { raw, _ in
            let exact = moves.first { $0.aliases.map(PlanCSV.key).contains(PlanCSV.key(raw)) }
            return (exact, exact?.id ?? (PlanCSV.key(raw) == "schulterdruken" ? moves[15].id : nil))
        }, read: { data, delimiter in
            try PlanCSV.read(data, delimiter: delimiter, bytes: 8 << 20, line: 4096, rows: 350)
        }, load: { _ in throw PlanCSV.Failure.file }, save: { _ in nil }, activate: { _ in false },
                    current: { true }, checkout: .example(active: plus), preview: true, plus: plus)
    }
}
#endif

#if DEBUG
extension WeekStudio {
    func preparePreview() {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-PlanScene"), arguments.indices.contains(index + 1) else { return }
        let scenario = arguments[index + 1]
        if scenario == "generate" {
            chosen.insert(3)
            gear = 1
            path = [.coach]
            return
        }
        guard let table = try? PlanCSV.read(Data(WeekExamples.csv.utf8), bytes: 8 << 20, line: 4096, rows: 350),
              var draft = try? PlanWeek.mapped(table, locale: locale, fallback: "A", match: inputs.match) else { return }
        draft.name = t("title")
        if scenario == "review" {
            draft.rows[4].select(inputs.moves[15])
            filename = "Kraftplan.csv"
            week = draft
            path = [.review]
            return
        }
        draft.rows[6].reps = "11"
        week = draft
        selected = draft.days[2]
        missed = selected
        path = [.week]
    }
}
#endif
