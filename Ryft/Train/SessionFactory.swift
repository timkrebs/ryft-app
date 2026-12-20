import Foundation

/// Creates local sessions: from a plan day (with today's targets), as a repeat
/// of an earlier session, or empty. `id`: the new session's, given when it must be recorded before the row is saved
/// (`TrainCoordinator`'s starts, ADR 0019).
@MainActor
enum SessionFactory {
    static func fromPlan(day: PlanDay, today: PlanToday?, library: [Exercise], id: UUID = UUID(),
                         owner: String? = nil, in store: TrainStore) -> LocalSession {
        let s = LocalSession(id: id, title: day.name, planDayId: day.id)
        s.owner = owner
        store.context.insert(s)
        for pe in day.exercises.sorted(by: { $0.position < $1.position }) {
            let e = add(pe.exercise, to: s, sets: 0, rest: pe.restSec, in: store)
            e.supersetGroup = pe.supersetGroup
            e.notes = pe.notes
            let target = today?.target(for: pe)
            e.planExerciseId = pe.id
            e.targetSets = target?.sets ?? pe.sets
            e.targetRepsMin = target?.repsMin ?? pe.repsMin
            e.targetRepsMax = target?.repsMax ?? pe.repsMax
            e.targetKindRaw = pe.targetKind.rawValue
            e.targetValue = pe.targetValue
            e.targetKg = target?.targetKg ?? (pe.targetKind == .kg ? pe.targetValue : nil)
            // The platform's list holds every occurrence of the exercise; each row gets its own.
            e.lastTime = LastTimeOccurrence.sets(target?.lastTime ?? [], for: pe, in: day.exercises)
            for i in 0..<(e.targetSets ?? pe.sets) { appendSet(index: i, to: e, in: store) }
        }
        store.save()
        return s
    }

    struct MissingExercise {
        let id: UUID
        let name: String?
        let position: Int
    }

    enum RepeatResult {
        case session(LocalSession)
        case missing([MissingExercise])
    }

    /// A read-only check for the start sheet. Resolve each occurrence separately so it keeps its own working sets.
    struct RepeatResolution {
        fileprivate let title: String
        fileprivate var rows: [(Exercise, [SessionSet])] = []
        fileprivate(set) var missing: [MissingExercise] = []
    }

    static func resolveRepeat(_ last: TrainSession, resolve: (UUID) -> Exercise?, skipping: Set<UUID> = [],
                              in store: TrainStore) -> RepeatResolution {
        var result = RepeatResolution(title: last.title)
        // The wire document carries row IDs but no names. Only the local session can supply the original name.
        lazy var local = store.session(id: last.id)
        for (index, old) in last.exercises.sorted(by: { $0.position < $1.position }).enumerated() {
            if skipping.contains(old.exerciseId) { continue }
            if let exercise = resolve(old.exerciseId) {
                result.rows.append((exercise, old.sets.filter { !$0.isWarmup }))
            } else {
                let name = local?.exercises.first { $0.id == old.id }?.name
                result.missing.append(MissingExercise(id: old.exerciseId, name: name, position: index + 1))
            }
        }
        return result
    }

    /// Even recording a demo session ID waits for a complete result.
    static func repeating(_ last: TrainSession, resolve: (UUID) -> Exercise?, skipping: Set<UUID> = [],
                          identity: () -> (UUID, String?) = { (UUID(), nil) }, in store: TrainStore) -> RepeatResult {
        let result = resolveRepeat(last, resolve: resolve, skipping: skipping, in: store)
        guard result.missing.isEmpty else { return .missing(result.missing) }
        return .session(repeating(resolution: result, identity: identity, in: store))
    }

    /// Insert exactly the resolved rows after a complete check or an explicit decision to omit the missing ones.
    static func repeating(resolution: RepeatResolution, identity: () -> (UUID, String?), in store: TrainStore) -> LocalSession {
        let (id, owner) = identity()
        let s = LocalSession(id: id, title: resolution.title.isEmpty ? String(localized: "Workout") : resolution.title)
        s.owner = owner
        store.context.insert(s)
        for (exercise, working) in resolution.rows {
            let row = add(exercise, to: s, sets: max(1, working.count), in: store)
            row.lastTime = working
        }
        store.save()
        return s
    }

    static func empty(id: UUID = UUID(), owner: String? = nil, in store: TrainStore) -> LocalSession {
        let s = LocalSession(id: id, title: String(localized: "Workout"))
        s.owner = owner
        store.insert(s)
        return s
    }

    /// Appends an exercise with `sets` empty rows.
    @discardableResult
    static func add(_ ex: Exercise, to s: LocalSession, sets: Int = 3, rest: Int? = nil,
                    in store: TrainStore) -> LocalSessionExercise {
        let position = (s.exercises.map(\.position).max() ?? -1) + 1
        let e = LocalSessionExercise(exerciseId: ex.id, name: ex.name, kind: ex.kind, loadType: ex.loadType,
                                     position: position, restSec: rest ?? defaultRest(for: ex))
        store.context.insert(e)
        s.exercises.append(e)
        for i in 0..<sets { appendSet(index: i, to: e, in: store) }
        return e
    }

    @discardableResult
    static func appendSet(index: Int, to e: LocalSessionExercise, in store: TrainStore) -> LocalSet {
        let set = LocalSet(setIndex: index)
        store.context.insert(set)
        e.sets.append(set)
        return set
    }

    /// Heavier lifts rest longer.
    nonisolated static func defaultRest(for ex: Exercise) -> Int {
        switch ex.kind {
        case .barbell: return 180
        case .dumbbell, .kettlebell, .bodyweight: return 90
        case .machine, .cable: return 75
        case .cardio: return 60
        }
    }
}
