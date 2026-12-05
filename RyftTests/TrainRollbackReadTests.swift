import Foundation
import SwiftData
import Testing
@testable import Ryft

// After a refused save, the first read sees what the rollback restored (`TrainStore.rollBack`). Below iOS 27 SwiftData's
// next fetch after a rollback of deletes missed those rows, whatever it fetched: the outbox then read a refused discard's
// workout as discarded. Both tests fail on iOS 26 with a bare `context.rollback()` and pass either way on iOS 27, so
// only a run on an iOS 26 simulator (the free runner's 26.5) guards this. Synthetic values only.
@Suite("Train: the first read after a rollback")
@MainActor
struct TrainRollbackReadTests {
    private let a = WipeValues.accountA.uuidString

    /// A deleted workout whose save the store refuses: rolled back, the very first fetch (its exercises, a model the
    /// delete only cascaded to) has its rows, and the outbox's lookup finds the workout.
    @Test func theFirstFetchAfterARefusedDeleteHasTheRestoredRows() throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let session = disk.session(checked: true)
        let id = session.id
        try disk.refuseDeletes(of: .localSession)

        store.context.delete(session)
        try #require(!store.save(), "the store refuses it")
        store.rollBack()

        let exercises = try store.context.fetch(FetchDescriptor<LocalSessionExercise>())
        #expect(exercises.count == 2, "the first fetch after the rollback")
        #expect(store.storedSession(id: id) != nil, "the outbox's lookup")
        #expect(!store.context.hasChanges)
    }

    /// A refused expiry of a parked workout: A, signing in again before the next launch, gets it back. `unpark` is the
    /// first read after the rollback.
    @Test func aParkedWorkoutWhoseExpiryIsRefusedCanStillBeUnparked() throws {
        let disk = try StoreOnDisk()
        let now = WipeValues.now
        let session = disk.session(checked: true)
        session.owner = a
        disk.store.enqueue(.put, sessionID: session.id, account: a)
        let id = session.id
        try #require(disk.store.wipe(parkingActivitiesOf: nil, workoutsOf: a, at: now - 31 * 86_400, demoSessions: []))

        disk.relaunch()
        try disk.refuseDeletes(of: .localSession)
        try #require(!disk.store.deleteExpiredParked(now: now), "the store refuses it")
        try disk.allowDeletes()

        #expect(disk.store.unpark(account: a) == 1)
        #expect(disk.store.session(id: id) != nil)
        #expect(disk.store.pendingOps().map(\.kind) == [.put])
    }
}
