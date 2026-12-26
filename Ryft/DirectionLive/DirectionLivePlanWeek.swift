import SwiftUI

@MainActor
final class DirectionLivePlanWeek {
    private let adapter: DirectionLiveTrain
    private let binding: TrainSyncService.Binding
    private let mappings: ImportMappingStore
    private let account: String?
    private let session = UUID()
    private var library: TrainLibrary { adapter.library }
    // Local matching namespace only. Never sent to /train/import.
    private static let source = ImportFormatID(rawValue: "local_plan_csv")
    private var current: Bool {
        adapter.isCurrent && adapter.env.flags.isOn(.trainEnabled) && binding == library.exerciseBinding
            && account != nil && account == mappings.account
    }

    init(_ adapter: DirectionLiveTrain) {
        self.adapter = adapter
        binding = adapter.library.exerciseBinding
        mappings = ImportMappingStore(env: adapter.env)
        account = mappings.account
    }

    nonisolated static func parse(_ data: Data, delimiter: Character?) throws -> PlanCSV {
        let limits = ImportLimits.standard
        guard data.count <= limits.maxFileBytes else { throw PlanCSV.Failure.size }
        guard AlphaProgressionFormat().detect(data.prefix(65536)) == .none else { throw PlanCSV.Failure.alpha }
        return try PlanCSV.read(data, delimiter: delimiter, bytes: limits.maxFileBytes,
                                line: limits.maxLineBytes, rows: 7 * limits.maxExercisesPerBlock)
    }

    @concurrent
    nonisolated static func read(_ data: Data, _ delimiter: Character?) async throws -> PlanCSV {
        try parse(data, delimiter: delimiter)
    }

    nonisolated static func load(_ url: URL) async throws -> Data {
        guard let file = await ImportFileAccess.load([url]).first else { throw PlanCSV.Failure.file }
        switch file.result {
        case .success(let data): return data
        case .failure(.tooLarge): throw PlanCSV.Failure.size
        case .failure: throw PlanCSV.Failure.file
        }
    }

    func inputs() async -> WeekInputs? {
        guard current else { return nil }
        if library.exercises.isEmpty { _ = await library.refreshExercises(userInitiated: true) }
        guard current else { return nil }
        let aliases = await ExerciseAliases.loadBundled()
        guard current else { return nil }
        let exercises = library.exercises.filter { !$0.archived && ($0.loadType == .weight || $0.loadType == .bodyweight) }
        let matcher = ExerciseMatcher(library: exercises, aliases: aliases,
                                      remembered: mappings.remembered(source: Self.source).mapValues(\.exerciseID))
        let german = adapter.locale.language.languageCode?.identifier == "de"
        let moves = exercises.map { item in
            let name = german ? item.nameDe : item.nameEn
            return WeekMove(id: item.id, name: item.isCustom || name.isEmpty ? item.name : name, kind: item.kind.rawValue,
                            muscle: item.primaryMuscles.first?.rawValue ?? "", load: item.loadType.rawValue,
                            equipment: item.equipment.joined(separator: ", "), unilateral: item.isUnilateral,
                            aliases: [item.name, item.nameEn, item.nameDe])
        }
        let index = Dictionary(moves.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result = WeekInputs(session: session, moves: moves, names: library.catalog?.mine.map(\.name) ?? [], match: { name, gear in
            guard !name.isEmpty else { return (nil, nil) }
            let hit = matcher.match(name: name, equipment: gear.isEmpty ? nil : gear)
            let ambiguous = ["rudern", "row", "rowing"].contains(PlanCSV.key(name)) && hit.tier != .remembered
            let move = hit.exerciseID.flatMap { index[$0] }
            return (hit.needsReview || ambiguous ? nil : move, hit.exerciseID)
        }, read: { try await Self.read($0, $1) }, load: { try await Self.load($0) }, save: { await self.save($0, matcher: matcher) }, activate: { id in
            guard self.current, let saved = self.library.plan(id: id), await self.library.enroll(in: saved) else { return false }
            return self.current
        }, current: { self.current })
        if let account {
            result.stored = library.store.weekDraft(WeekCheckpoint.self, account: account)
            result.checkpoint = { value in
                self.current && self.library.store.isDurable && self.library.store.saveWeekDraft(value, account: account, at: self.adapter.env.clock.now())
            }
            result.discard = { if self.current { self.library.store.discardWeekDraft() } }
        }
        return result
    }

    static func plan(_ week: PlanWeek, lookup: (UUID) -> Exercise?) -> Plan? {
        guard week.ready, let goal = PlanGoal(rawValue: week.goal) else { return nil }
        var days: [PlanDay] = []
        for (index, day) in week.days.enumerated() {
            guard let dayID = week.dayIDs[day] else { return nil }
            var entries: [PlanExercise] = []
            for row in week.rows where row.day == day {
                guard let move = row.move, let reps = row.range, let sets = Int(row.sets), let rest = Int(row.rest),
                      let kind = TargetKind(rawValue: row.target) else { return nil }
                let exercise: Exercise
                if let existing = lookup(move.id) {
                    guard !existing.archived, existing.loadType.rawValue == move.load else { return nil }
                    exercise = existing
                } else {
                    guard move.custom, TrainLibrary.isValidName(move.name), let muscle = Muscle(rawValue: move.muscle),
                          let type = ExerciseKind(rawValue: move.kind), let load = LoadType(rawValue: move.load) else { return nil }
                    exercise = Exercise(id: move.id, slug: "", name: move.name, kind: type, primaryMuscles: [muscle],
                                        equipment: move.equipment.isEmpty ? [] : [move.equipment], loadType: load,
                                        bodyweightFactor: load == .bodyweight ? 1 : 0, isUnilateral: move.unilateral, isCustom: true)
                }
                entries.append(PlanExercise(id: row.id, exercise: exercise, position: entries.count, sets: sets,
                                            repsMin: reps.lowerBound, repsMax: reps.upperBound, targetKind: kind,
                                            targetValue: row.amount, restSec: rest))
            }
            days.append(PlanDay(id: dayID, dayIndex: index, name: day, exercises: entries))
        }
        let plan = Plan(id: week.id, name: week.name.trimmingCharacters(in: .whitespacesAndNewlines),
                        goal: goal, weeks: nil, daysPerWeek: days.count, description: "", progression: nil, isBuiltin: false, days: days)
        guard PlanValidation.issues(in: plan).isEmpty,
              PlanValidation.fitsRequest(plan) else { return nil }
        return plan
    }

    private func save(_ week: PlanWeek, matcher: ExerciseMatcher) async -> String? {
        guard current, let account, let plan = Self.plan(week, lookup: { library.exercise(id: $0) }) else { return "invalid" }
        for item in plan.days.flatMap(\.exercises) where item.exercise.isCustom {
            guard current, !Task.isCancelled else { return "expired" }
            if library.exercise(id: item.exerciseId) == nil {
                guard await library.createExercise(item.exercise, openedAs: binding) != nil else { return "retry" }
            }
        }
        guard current, !Task.isCancelled, await library.savePlan(plan), current else { return "retry" }
        var choices: [SourceExerciseKey: RememberedMatch] = [:]
        for row in week.rows where row.remember && !row.original.isEmpty {
            guard let move = row.move else { continue }
            let key = matcher.key(name: row.original, equipment: row.equipment.isEmpty ? nil : row.equipment)
            choices[key] = RememberedMatch(exerciseID: move.id)
        }
        mappings.remember(choices, source: Self.source, account: account, at: adapter.env.clock.now())
        return nil
    }
}
