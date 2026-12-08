import Foundation
import SwiftData
import Testing
@testable import Ryft

// After a refused save, the first read sees what the rollback restored (`TrainStore.rollBack`). Below iOS 27 SwiftData's
// next fetch after a rollback of deletes missed those rows, whatever it fetched: the outbox then read a refused discard's
// workout as discarded. The first two tests fail on iOS 26 with a bare `context.rollback()` and pass either way on
// iOS 27, so only a run on iOS 26 guards this. Synthetic values only.
@Suite("Train: the first read after a rollback")
@MainActor
struct TrainRollbackReadTests {
    private let a = WipeValues.accountA.uuidString

    /// A deleted workout whose save the store refuses: rolled back, the very first fetch (its exercises, a model the
    /// delete only cascaded to) has its rows, and the session lookup finds the workout.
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
        #expect(store.storedSession(id: id) != nil, "the session lookup")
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

    /// Codex r2 on #197, finding 3. A failed read keeps the original PUT without marking a refusal. Recovery now
    /// sends it on the local retry timer, so the test advances the clock after restoring the table.
    @Test func aSessionReadFailureKeepsTheOriginalPutQueued() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let session = disk.session(checked: true)
        let id = session.id
        session.owner = a
        store.enqueue(.put, sessionID: id, account: a)
        let original = try #require(store.pendingOps().first).persistentModelID
        let platform = SideTrainSource(.empty)
        let side = SideSwitch([a: platform], start: a)
        let clock = TestClock()
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner },
                                      monitorsNetwork: false, defaults: UserDefaults.isolated(), clock: clock)
        outbox.gate = { _ in nil }
        outbox.random = { $0.lowerBound }

        try disk.hide(.localSession)
        #expect(throws: (any Error).self) { try store.context.fetch(FetchDescriptor<LocalSession>()) }
        await outbox.flush()
        #expect(platform.order.isEmpty)
        let fresh = ModelContext(store.container)
        let queued = try fresh.fetch(FetchDescriptor<PendingTrainOp>())
        #expect(queued.map(\.persistentModelID) == [original] && queued.map(\.kind) == [.put])
        #expect(outbox.pendingCount == 1)

        try disk.bringBack(.localSession)
        let restored = try #require(store.session(id: id))
        #expect(restored.lastAttempt == nil)
        let due = clock.now().addingTimeInterval(30)
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(30))
        #expect(await eventually { platform.order == [.put] && !outbox.isFlushing })
        #expect(platform.order == [.put] && platform.putDocuments.map(\.id) == [id])
        #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<PendingTrainOp>()) == 0)
    }

    /// Codex r2 on #197, finding 3. A bound erasure can run with the session table unreadable. An erasure of the
    /// workout whose PUT is waiting must follow that PUT, and the timer retries the write when reads recover.
    @Test func anUnreadableWorkoutDoesNotHoldAnIndependentErasure() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let session = disk.session(checked: true)
        let write = session.id, erase = UUID()
        session.owner = a
        store.enqueue(.put, sessionID: write, account: a)
        store.enqueue(.delete, sessionID: erase, account: a)
        store.enqueue(.delete, sessionID: write, account: a)

        let platform = SideTrainSource(.empty)
        let copy = TrainSession(id: erase, title: "Test workout", startedAt: WipeValues.now, status: .inProgress,
                                exercises: [])
        _ = try await platform.putSession(copy)
        let clock = TestClock()
        let outbox = TrainSyncService(store: store, remote: { platform }, owner: { a }, monitorsNetwork: false,
                                      defaults: .isolated(), clock: clock)
        outbox.gate = { _ in nil }
        outbox.random = { $0.lowerBound }

        try disk.hide(.localSession)
        #expect(throws: (any Error).self) { try store.context.fetch(FetchDescriptor<LocalSession>()) }
        await outbox.flush()
        #expect(platform.order == [.put, .discard])
        let fresh = ModelContext(store.container)
        let queued = try fresh.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(queued.map(\.kind) == [.put, .delete] && queued.map(\.sessionId) == [write, write])
        await #expect(throws: (any Error).self) { try await platform.session(id: erase) }

        try disk.bringBack(.localSession)
        #expect(try #require(store.storedSession(id: write)).lastAttempt == nil)
        let due = clock.now().addingTimeInterval(30)
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(30))
        #expect(await eventually { platform.order == [.put, .discard, .session, .put, .discard] && !outbox.isFlushing })
        #expect(platform.putDocuments.map(\.id) == [erase, write])
        #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<PendingTrainOp>()) == 0)
    }
}
