import Foundation
import SwiftData
import Testing
@testable import Ryft

// RFT-124, the three residual risks after Codex round 7: one rule each, one test each that fails with the rule off.
// Synthetic values only.
@Suite("Train: residual risks")
@MainActor
struct TrainResidualRiskTests {
    private static let debounce = Duration.seconds(3_600)
    private let a = WipeValues.accountA.uuidString

    /// What the file holds, through a fresh context.
    private func inFile(_ store: TrainStore) throws -> (sessions: [LocalSession], ops: [PendingTrainOp]) {
        let context = ModelContext(store.container)
        return try (context.fetch(FetchDescriptor<LocalSession>()),
                    context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)])))
    }

    /// An unsent workout of `owner`: two exercises of three checked sets, one set of each of `custom`, and its `PUT` queued.
    @discardableResult
    private func unsentWorkout(of owner: String, in disk: StoreOnDisk, custom: [Exercise] = []) -> UUID {
        let session = disk.session(checked: true)
        session.owner = owner
        for exercise in custom { SessionFactory.add(exercise, to: session, sets: 1, in: disk.store) }
        disk.store.enqueue(.put, sessionID: session.id, account: owner)
        return session.id
    }

    // MARK: 1. a kill between the SDK dropping A's session and the expiry being written down

    /// The next launch has no session and no ledger, only A's last-user id and A's unsent workout. B's sign-in clears the
    /// way with no reason: it's A's expiry, so the workout parks for A. B never sees it; A, back later, gets it.
    @Test func aWipeWithNoRecordedReasonParksTheLastAccountsUnsentWorkouts() async throws {
        let rig = try WipingAuth(signedInAs: WipeValues.accountA)
        await rig.settle()
        let workout = unsentWorkout(of: a, in: rig.disk)

        // The SDK dropped A's session; the process died before `apply` wrote the expiry down.
        rig.relaunch(signedInAs: nil)
        await rig.settle()
        try #require(rig.ledgerOnDisk == nil && rig.lastUser == a)
        await rig.firstFrame()

        await rig.signIn(WipeValues.accountB)
        #expect(rig.auth.accountID == WipeValues.accountB.uuidString)
        let parked = try #require(try inFile(rig.disk.store).sessions.first { $0.id == workout }, "still on the phone")
        #expect(parked.parkedFor == a && parked.parkedAt != nil)
        #expect(rig.disk.store.session(id: workout) == nil, "B never sees it")
        #expect(rig.disk.store.completedSessions().isEmpty && rig.disk.store.activeSession() == nil)
        #expect(rig.disk.store.pendingOps().isEmpty, "nothing of it is sent for B")

        // B leaves; A signs in again and gets it back (`AppState.accountWillChange`).
        await rig.end(.user)
        rig.auth.onAccountWillChange = { [disk = rig.disk] _, to, _ in
            if let to { disk.store.unpark(account: to) }
        }
        await rig.signIn(WipeValues.accountA)
        #expect(rig.auth.accountID == a)
        #expect(rig.disk.store.session(id: workout) != nil)
        #expect(rig.disk.store.pendingOps().map(\.kind) == [.put])
        #expect(rig.disk.store.pendingOps().map(\.account) == [a])
    }

    // MARK: 2. a discard whose save fails

    /// The store refuses the save: the workout stays open, its `PUT` queued, no `DELETE`, and the screen can say so. A
    /// retry once the store takes it again deletes the workout and queues the owned `DELETE`, in one save.
    @Test func aDiscardTheStoreRefusesKeepsTheWorkoutAndARetryPersistsBoth() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let side = SideSwitch([SideSwitch.alex: SideTrainSource(.empty)])
        let defaults = UserDefaults.isolated()
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, debounce: Self.debounce,
                                      monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in nil }
        let library = TrainLibrary(store: store, remote: { side.source }, outbox: { outbox }, restore: false,
                                   defaults: defaults)
        let coordinator = TrainCoordinator(sync: outbox, library: library, liveActivities: false)
        coordinator.sessionLayout = { .list }
        coordinator.jumpToNext = { false }
        coordinator.startEmpty()
        let controller = try #require(coordinator.live)
        let session = controller.session
        let id = session.id
        session.uploaded = true
        session.uploadedTo = SideSwitch.alex
        for set in SessionFactory.add(MockTrain.bench, to: session, sets: 3, in: store).orderedSets { set.reps = 5 }
        store.enqueue(.put, sessionID: id, account: SideSwitch.alex)
        try #require(store.save())

        try disk.refuseDeletes(of: .localSession)
        #expect(coordinator.discard(controller) == .notSaved)
        #expect(coordinator.live === controller, "still open")
        #expect(store.storedSession(id: id) != nil)
        #expect(store.pendingOps().map(\.kind) == [.put], "the context is the file's again")
        var file = try inFile(store)
        #expect(file.sessions.map(\.id) == [id])
        #expect(file.ops.map(\.kind) == [.put], "no DELETE queued")
        #expect(!store.context.hasChanges)
        #expect(controller.session.exercises.count == 1)
        #expect(controller.session.exercises.flatMap(\.sets).map(\.reps) == [5, 5, 5], "its sets are back as they were")
        #expect(try StoreOnDisk.rows(in: ModelContext(store.container)) == StoreOnDisk.Rows(sessions: 1, exercises: 1, sets: 3))

        try disk.allowDeletes()
        #expect(coordinator.discard(controller) == .discarded)
        #expect(coordinator.live == nil)
        file = try inFile(store)
        #expect(file.sessions.isEmpty)
        #expect(try StoreOnDisk.rows(in: ModelContext(store.container)) == .none)
        #expect(file.ops.map(\.kind) == [.delete] && file.ops.map(\.account) == [SideSwitch.alex])
    }

    /// The first PUT can land even after a refused discard and a successful retry. The retry saves its binding's DELETE,
    /// and replay waits for the PUT to answer before sending it.
    @Test func aDiscardRetryErasesTheCopyFromAHeldFirstPut() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let platform = SideTrainSource(.empty, holding: [.put])
        let side = SideSwitch([SideSwitch.alex: platform])
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, debounce: Self.debounce,
                                      monitorsNetwork: false, defaults: UserDefaults.isolated())
        outbox.gate = { _ in nil }
        let id = unsentWorkout(of: SideSwitch.alex, in: disk)
        let session = try #require(store.session(id: id))

        let replay = Task { await outbox.flush() }
        defer { platform.release() }
        try #require(await eventually { platform.order == [.put] })

        try disk.refuseDeletes(of: .localSession)
        #expect(outbox.discard(session) == .notSaved)
        let restored = try #require(store.session(id: id))
        #expect(!restored.uploaded)
        #expect(try inFile(store).ops.map(\.kind) == [.put])

        try disk.allowDeletes()
        #expect(outbox.discard(restored) == .discarded)
        let file = try inFile(store)
        #expect(file.sessions.isEmpty)
        #expect(file.ops.map(\.kind) == [.delete])
        #expect(file.ops.map(\.sessionId) == [id] && file.ops.map(\.account) == [SideSwitch.alex])
        #expect(platform.order == [.put])

        platform.release()
        await replay.value
        #expect(platform.order == [.put, .discard])
        #expect(try inFile(store).ops.isEmpty)
        #expect(try await platform.sessions(from: .distantPast, to: .distantFuture).isEmpty)
    }

    // MARK: 3. parked data's 30 days

    /// A workout parked 31 days ago goes at launch, with its exercises and sets; one parked 29 days ago stays, and A gets
    /// it back. A deletion the store refuses stays owed: the row stays parked (unseen) and the next launch deletes it.
    @Test func aWorkoutParkedMoreThan30DaysAgoGoesAtLaunch() throws {
        let disk = try StoreOnDisk()
        let now = WipeValues.now
        let day: TimeInterval = 86_400
        // Custom exercises: one both workouts use (it stays), one only the old one uses (it goes with it).
        let shared = Exercise(slug: "landmine-press", name: "Landmine press", kind: .barbell, primaryMuscles: [.frontDelts],
                              equipment: ["barbell"], loadType: .weight, isUnilateral: true, isCustom: true)
        let oldOnly = Exercise(slug: "sled-push", name: "Sled push", kind: .machine, primaryMuscles: [.quads],
                               equipment: ["sled"], loadType: .weight, isUnilateral: false, isCustom: true)
        disk.store.cache(exercises: [shared, oldOnly])
        let old = unsentWorkout(of: a, in: disk, custom: [shared, oldOnly])
        try #require(disk.store.wipe(parkingActivitiesOf: nil, workoutsOf: a, at: now - 31 * day, demoSessions: []))
        let recent = unsentWorkout(of: a, in: disk, custom: [shared])
        try #require(disk.store.wipe(parkingActivitiesOf: nil, workoutsOf: a, at: now - 29 * day, demoSessions: []))
        let dates = Dictionary(uniqueKeysWithValues: try inFile(disk.store).sessions.map { ($0.id, $0.parkedAt) })
        try #require(dates[old] == now - 31 * day && dates[recent] == now - 29 * day, "the first park's date stays")

        // Refused: nothing goes, nothing shows, and it's still owed.
        disk.relaunch()
        try disk.refuseDeletes(of: .localSession)
        #expect(!disk.store.deleteExpiredParked(now: now))
        #expect(Set(try inFile(disk.store).sessions.map(\.id)) == [old, recent])
        #expect(disk.store.session(id: old) == nil && disk.store.completedSessions().isEmpty)
        #expect(!disk.store.context.hasChanges, "nothing of it rides along with a later save")
        try disk.allowDeletes()

        // The next launch.
        disk.relaunch()
        #expect(disk.store.deleteExpiredParked(now: now))
        let file = try inFile(disk.store)
        #expect(file.sessions.map(\.id) == [recent])
        #expect(try StoreOnDisk.rows(in: ModelContext(disk.store.container))
                == StoreOnDisk.Rows(sessions: 1, exercises: 3, sets: 7), "the old one's exercises and sets went with it")
        let customs = try ModelContext(disk.store.container).fetch(FetchDescriptor<CachedExercise>(
            predicate: #Predicate { $0.isCustom }))
        #expect(customs.map(\.id) == [shared.id], "the one only the old workout used went")

        #expect(disk.store.unpark(account: a) == 1)
        #expect(disk.store.session(id: recent) != nil)
        // Its custom exercise's `POST` ahead, then its `PUT`.
        #expect(disk.store.pendingOps().map(\.kind) == [.exercise, .put])
        #expect(disk.store.pendingOps().map(\.sessionId) == [shared.id, recent])
    }

    // MARK: 4. a second expiry over a refused wipe (Codex round 9)

    /// A's expiry is refused and stays owed; A comes back over it and logs a workout; 20 days later A's session expires
    /// again. That expiry parks the new workout at its own date, not the first expiry's: dated from the first, it would
    /// go 10 days after it was parked. A workout parked before keeps its older date.
    @Test func aSecondExpiryOverARefusedWipeParksAtItsOwnDate() async throws {
        let rig = try WipingAuth(signedInAs: WipeValues.accountA)
        await rig.settle()
        let day: TimeInterval = 86_400
        rig.wipesAnswer = false
        await rig.end(.sessionExpired)
        try #require(rig.ledgerOnDisk?.since == WipeValues.now, "the first expiry is owed")
        rig.clock.advance(by: .seconds(day))
        await rig.signIn(WipeValues.accountA)
        try #require(rig.auth.accountID == a, "A works over its own entry")

        // One workout parked already (by an earlier pass), and the new one.
        let earlier = unsentWorkout(of: a, in: rig.disk)
        try #require(rig.disk.store.wipe(parkingActivitiesOf: nil, workoutsOf: a, at: WipeValues.earlier, demoSessions: []))
        rig.clock.advance(by: .seconds(19 * day))
        let fresh = unsentWorkout(of: a, in: rig.disk)
        try #require(rig.disk.store.save())

        rig.wipesAnswer = nil
        await rig.end(.sessionExpired)

        let dates = Dictionary(uniqueKeysWithValues: try inFile(rig.disk.store).sessions.map { ($0.id, $0.parkedAt) })
        #expect(dates[fresh] == rig.clock.now(), "this expiry's date")
        #expect(dates[earlier] == WipeValues.earlier, "a parked workout keeps its date")
        #expect(rig.ledgerOnDisk?.wipe.workoutsParkedAt == rig.clock.now(), "a retry after a kill dates it the same")
    }
}
