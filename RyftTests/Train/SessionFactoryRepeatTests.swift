#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct SessionFactoryRepeatTests {
    @Test func repeatKeepsBothOccurrencesInPositionOrderWithTheirOwnSets() {
        let now = MockData.today
        let bench = MockTrain.bench
        let warmup = SessionSet(setIndex: 0, reps: 10, weightKg: 20, isWarmup: true, completedAt: now, updatedAt: now)
        let heavy = SessionSet(setIndex: 0, reps: 5, weightKg: 80, completedAt: now, updatedAt: now)
        let backoff = SessionSet(setIndex: 1, reps: 8, weightKg: 60, completedAt: now, updatedAt: now)
        let previous = TrainSession(title: "Bench day", startedAt: now.addingTimeInterval(-3600), endedAt: now,
                                    status: .completed, exercises: [
                                        SessionExercise(exerciseId: bench.id, position: 1, sets: [heavy, backoff]),
                                        SessionExercise(exerciseId: bench.id, position: 0, sets: [warmup]),
                                    ])
        let store = TrainStore(inMemory: true)
        let result = SessionFactory.repeating(previous, resolve: { $0 == bench.id ? bench : nil }, in: store)
        guard case .session(let repeated) = result else {
            Issue.record("Both occurrences should resolve")
            return
        }
        let rows = repeated.orderedExercises
        #expect(rows.map(\.exerciseId) == [bench.id, bench.id])
        #expect(rows.map(\.position) == [0, 1])
        #expect(Set(rows.map(\.id)).count == 2)
        #expect(rows.map(\.sets.count) == [1, 2])
        #expect(rows.map(\.lastTime) == [[], [heavy, backoff]])
    }
}
#endif
