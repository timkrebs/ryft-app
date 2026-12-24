#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionExerciseLibraryTests {
    private let locale = Locale(identifier: "de_DE")

    @Test func equipmentAndMuscleFiltersPreserveExerciseIdentity() {
        let rig = DirectionLiveWorkoutTests.Rig()
        let press = Exercise(slug: "bench-press", name: "Bench press", nameDe: "Bankdrücken", kind: .barbell,
                             primaryMuscles: [.chest], secondaryMuscles: [.triceps], equipment: ["rack"])
        let custom = Exercise(slug: "", name: "Bankdrücken", kind: .dumbbell, primaryMuscles: [.chest], isCustom: true)
        let rows = [press, custom].map { DirectionExerciseMapping.choice($0, locale: locale, library: rig.train.library, current: { true }) }
        let catalog = DirectionWorkoutCatalog(rows: rows)
        #expect(catalog.matching(" rack ", muscle: "triceps").map(\.id) == [press.id])
        #expect(catalog.matching("rack", muscle: "biceps").isEmpty)
        #expect(catalog.matching("bench-press", muscle: "chest").map(\.id) == [press.id])
        #expect(catalog.matching("Bankdrücken", excluding: press.id).map(\.id) == [custom.id])
        #expect(catalog.matching("").map(\.id) == [press.id, custom.id])
        #expect(rows.first?.target?.studioKey == "front/Chest")
    }

    @Test func historyRequiresFreshEvidenceForEmptyAndUsesOnlyConfirmedSets() {
        let now = Date()
        var history = ExerciseHistory(exerciseId: UUID(), prs: [], sessions: [], e1rm: [])
        #expect(DirectionExerciseMapping.summary(history, fresh: true, locale: locale) == .empty)
        #expect(DirectionExerciseMapping.summary(history, fresh: false, locale: locale) == .unavailable)
        let sets = [SessionSet(setIndex: 2, reps: 6, weightKg: 42, completedAt: now),
                    SessionSet(setIndex: 0, reps: 10, weightKg: 40, completedAt: now),
                    SessionSet(setIndex: 1, reps: 12, weightKg: 41)]
        history.sessions = [.init(sessionId: UUID(), date: "2026-12-24", startedAt: now, sets: sets)]
        let expected = [sets[1], sets[0]].map { SessionDetailContent.text($0, locale: locale) }
        #expect(DirectionExerciseMapping.summary(history, fresh: false, locale: locale) == .sets(expected, stale: true))
        #expect(DirectionExerciseMapping.summary(history, fresh: true, locale: locale) == .sets(expected, stale: false))
    }

    @Test func startingTwiceFromLibraryKeepsOneWorkoutAndOneExercise() async throws {
        let rig = DirectionLiveWorkoutTests.Rig()
        defer { rig.train.live?.stop() }
        let input = try #require(rig.startOptions().data.library)
        try #require(await input.refresh(false))
        let exercise = try #require(input.catalog().rows.first)
        #expect(rig.train.active == nil)
        input.start(exercise.id)
        let first = try #require(rig.train.live)
        input.start(exercise.id)
        #expect(rig.train.live?.id == first.id)
        #expect(first.exercises.map(\.exerciseId) == [exercise.id])
    }

    @Test func retainedLibraryCannotStartForNextAccount() async throws {
        let rig = DirectionLiveWorkoutTests.Rig()
        let input = try #require(rig.startOptions().data.library)
        try #require(await input.refresh(false))
        let exercise = try #require(input.catalog().rows.first)
        rig.owner.id = "account-b"
        #expect(input.catalog().rows.isEmpty)
        input.start(exercise.id)
        #expect(rig.train.active == nil && rig.train.live == nil)
        let read = try #require(exercise.history)
        #expect(await read(false) == .unavailable)
    }
}
#endif
