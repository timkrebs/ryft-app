import Auth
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

    /// A failed local commit is different from a queued completion waiting for connectivity.
    @Test(arguments: [true, false], [true, false])
    func refusedFinishKeepsTheWorkoutOpenUntilRetry(refuseQueue: Bool, lastEdit: Bool) async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let defaults = UserDefaults.isolated()
        let outbox = TrainSyncService(store: store, remote: { MockPlatformAPI() }, owner: { "acct-a" },
                                      debounce: Self.debounce, monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in .gate(.consentRequired) }
        let coordinator = TrainCoordinator(sync: outbox, library: TrainLibrary.preview(store: store, outbox: outbox),
                                           liveActivities: false)
        coordinator.sessionLayout = { .list }
        coordinator.jumpToNext = { false }
        coordinator.startEmpty()
        let controller = try #require(coordinator.live)
        defer { controller.stop() }
        let session = controller.session
        session.startedAt = Date.now.addingTimeInterval(-1_800)
        let exercise = SessionFactory.add(MockTrain.bench, to: session, sets: 2, in: store)
        let set = try #require(exercise.orderedSets.first)
        set.reps = 5
        set.completedAt = .now
        outbox.sessionChanged(session)
        if refuseQueue { controller.startRest(for: exercise, seconds: 120) } else { controller.pause() }
        let restingUntil = session.restEndsAt
        let phase = controller.phase
        try #require(store.save())
        let before = try inFile(store).ops.map(\.kind)
        if lastEdit { set.reps = 7 }
        let health = MockHealthStore()
        let export = WorkoutHealthExport(health: health, defaults: defaults, account: { "acct-a" }, isDemo: { false })
        await export.turnOn()

        if refuseQueue { try disk.refuse("INSERT", on: .pendingTrainOp) } else { try disk.refuseDeletes() }
        await coordinator.finish(controller, bodyweightKg: 80, export: export)
        #expect(coordinator.summary == nil)
        #expect(coordinator.live === controller && controller.isUnderway)
        #expect(controller.phase == phase && controller.finishFailures == 1)
        #expect(session.restEndsAt == restingUntil)
        #expect(session.endedAt == nil && !session.pendingCompletion && session.bodyweightKg == nil)
        #expect(session.deletedSetIDs.isEmpty && exercise.sets.count == 2)
        #expect(health.savedWorkouts.isEmpty)
        #expect(store.pendingOps().map(\.kind) == before)
        #expect(store.context.hasChanges == lastEdit)
        #expect(set.reps == (lastEdit ? 7 : 5))
        if refuseQueue { try disk.allow("INSERT") } else { try disk.allowDeletes() }
        // An unrelated save must not silently complete the session.
        try #require(store.save())
        let original = try inFile(store)
        #expect(original.sessions.first?.endedAt == nil)
        #expect(original.sessions.first?.exercises.first?.sets.count == 2)
        #expect(original.sessions.first?.exercises.first?.orderedSets.first?.reps == (lastEdit ? 7 : 5))
        #expect(original.ops.map(\.kind) == before)

        controller.resume()
        await coordinator.finish(controller, bodyweightKg: 80, export: export)
        await coordinator.finish(controller, bodyweightKg: 80, export: export)
        #expect(coordinator.summary?.sessionID == session.id)
        #expect(health.savedWorkouts.map(\.sessionID) == [session.id])
        let saved = try inFile(store)
        #expect(saved.sessions.first?.status == .completed)
        #expect(saved.sessions.first?.restEndsAt == nil)
        #expect(saved.sessions.first?.exercises.first?.sets.count == 1)
        #expect(saved.ops.map(\.kind) == [.put, .complete])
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

    @Test func discardBlocksAnUnboundLegacyWriteEvenWithAKnownAccount() throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let accountB = WipeValues.accountB.uuidString
        let session = disk.session()
        let id = session.id
        let unbound = PendingTrainOp(seq: 1, kind: .put, sessionId: id)
        let bound = PendingTrainOp(seq: 2, kind: .put, sessionId: id, account: accountB)
        unbound.createdAt = TrainSyncService.ownerRequired - 1
        bound.createdAt = unbound.createdAt
        store.context.insert(unbound)
        store.context.insert(bound)
        try #require(store.save())

        let platform = SideTrainSource(.empty)
        let outbox = TrainSyncService(store: store, remote: { platform }, owner: { accountB },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        #expect(outbox.discard(session) == .blocked)
        let file = try inFile(store)
        #expect(file.sessions.map(\.id) == [id])
        #expect(file.ops.map(\.kind) == [.put, .put])
        #expect(file.ops.map(\.account) == [nil, accountB])
    }

    @Test func discardAfterUpgradeDropsAnUnboundPutTheOldReplayCouldNeverSend() async throws {
        let disk = try StoreOnDisk()
        let id = disk.session().id
        let legacy = PendingTrainOp(seq: 1, kind: .put, sessionId: id)
        legacy.createdAt = TrainSyncService.ownerRequired
        disk.store.context.insert(legacy)
        try #require(disk.store.save())
        disk.relaunch()

        let store: TrainStore = disk.store
        let session = try #require(store.storedSession(id: id))
        let platform = SideTrainSource(.empty)
        let outbox = TrainSyncService(store: store, remote: { platform }, owner: { [a] in a },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        #expect(outbox.discard(session) == .discarded)
        let file = try inFile(store)
        #expect(file.sessions.isEmpty && file.ops.isEmpty)
        await outbox.flush()
        #expect(platform.order.isEmpty)
    }

    /// An older build's upload to demo, claimed by A and not yet sent to A: only demo can hold a copy, so A gets no DELETE.
    @Test func discardOfAClaimedDemoUploadNotYetSentErasesOnlyTheDemoCopy() throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let demo = TrainSyncService.demoOwner
        let session = disk.session()
        session.owner = a
        session.uploaded = true
        session.uploadedTo = demo
        try #require(store.save())

        let platform = SideTrainSource(.empty)
        let outbox = TrainSyncService(store: store, remote: { platform }, owner: { [a] in a },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        #expect(outbox.discard(session) == .discarded)
        let file = try inFile(store)
        #expect(file.sessions.isEmpty)
        #expect(file.ops.map(\.kind) == [.delete])
        #expect(file.ops.map(\.account) == [demo])
    }

    @Test(arguments: [false, true])
    func discardErasesBothCopiesAfterAClaimWithAnUnansweredPut(_ relaunch: Bool) async throws {
        let disk = try StoreOnDisk()
        let demo = TrainSyncService.demoOwner
        let platform = SideTrainSource(.empty, holding: [.put], onArrival: [.put])
        let demoPlatform = SideTrainSource(.empty)
        let side = SideSwitch([a: platform, demo: demoPlatform], start: a)
        let defaults = UserDefaults.isolated()
        func makeOutbox() -> TrainSyncService {
            let outbox = TrainSyncService(store: disk.store, remote: { side.source }, owner: { side.owner },
                                          monitorsNetwork: false, defaults: defaults, clock: TestClock())
            outbox.gate = { _ in nil }
            return outbox
        }

        let session = disk.session()
        let id = session.id
        session.uploaded = true
        session.uploadedTo = demo
        disk.store.context.insert(PendingTrainOp(seq: 1, kind: .put, sessionId: id, account: demo))
        try #require(disk.store.save())
        _ = try await demoPlatform.putSession(session.wire)

        let outbox = makeOutbox()
        let claim = Task { await outbox.claimUnownedSessions() }
        defer { platform.release() }
        try #require(await eventually { platform.order == [.put] })
        let committed = try await platform.session(id: id)
        #expect(committed.id == id)
        if relaunch {
            platform.fail(.put, with: CancellationError())
            platform.release()
            await claim.value
            disk.relaunch()
        }

        let active = relaunch ? makeOutbox() : outbox
        let claimed = try #require(disk.store.storedSession(id: id))
        #expect(claimed.owner == a && claimed.uploadedTo == demo && claimed.putTarget == a)
        try #require(active.discard(claimed) == .discarded)
        let file = try inFile(disk.store)
        #expect(file.sessions.isEmpty)
        #expect(file.ops.map(\.kind) == [.delete, .delete])
        #expect(file.ops.map(\.sessionId) == [id, id])
        #expect(Set(file.ops.compactMap(\.account)) == [a, demo])
        #expect(StoreReset.holdsParkedWork(store: disk.url))
        #expect(!platform.order.contains(.discard) && !demoPlatform.order.contains(.discard))

        platform.release()
        await claim.value
        await active.flush()
        #expect(platform.order == [.put, .session, .discard])
        #expect(try await platform.sessions(from: .distantPast, to: .distantFuture).isEmpty)
        #expect(try inFile(disk.store).ops.map(\.account) == [demo])
        #expect(!StoreReset.holdsParkedWork(store: disk.url))

        side.owner = demo
        active.accountChanged()
        await active.flush()
        #expect(demoPlatform.order == [.put, .discard])
        #expect(try await demoPlatform.sessions(from: .distantPast, to: .distantFuture).isEmpty)
        #expect(try inFile(disk.store).ops.isEmpty)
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

    @Test func deletionTokenFailureKeepsTrainErasuresUntilTheAccountReturns() async throws {
        let rig = try WipingAuth(signedInAs: WipeValues.accountA)
        await rig.settle()
        let store: TrainStore = rig.disk.store
        let id = UUID()
        try #require(store.markParkedWork())
        store.enqueue(.delete, sessionID: id, account: a)
        rig.auth.onAccountDeleted = { store.purgeErasures(forDeletedAccount: $0) }
        rig.client.validSessionError = AuthError.sessionMissing
        rig.duringDeletion = { [auth = rig.auth] in
            _ = try await auth.accessToken()
        }

        #expect(await rig.auth.deleteAccount() == false)
        #expect(rig.auth.accountID == nil)
        #expect(rig.wipes.last?.reason?.isDeletion == true && rig.wipes.last?.account == a)
        let kept = try inFile(store).ops
        #expect(kept.map(\.kind) == [.delete])
        #expect(kept.map(\.sessionId) == [id] && kept.map(\.account) == [a])
        #expect(StoreReset.holdsParkedWork(store: rig.disk.url))

        let platform = SideTrainSource(.empty)
        let outbox = TrainSyncService(store: store, remote: { platform }, owner: { rig.auth.accountID },
                                      monitorsNetwork: false, defaults: .isolated(), clock: rig.clock)
        outbox.gate = { _ in nil }
        await outbox.flush()
        #expect(platform.order.isEmpty)
        rig.client.validSessionError = nil
        await rig.signIn(WipeValues.accountA)
        try #require(rig.auth.accountID == a)
        outbox.accountChanged()
        await outbox.flush()
        #expect(platform.order == [.discard])
        #expect(try inFile(store).ops.isEmpty)
        #expect(!StoreReset.holdsParkedWork(store: rig.disk.url))
    }

    @Test(arguments: [WipeValues.accountA, nil, WipeValues.accountB])
    func confirmedAccountDeletionPurgesOnlyItsTrainErasures(_ sessionBeforeReply: UUID?) async throws {
        let rig = try WipingAuth(signedInAs: WipeValues.accountA)
        await rig.settle()
        let store: TrainStore = rig.disk.store
        let other = WipeValues.accountB.uuidString
        let keepOther = sessionBeforeReply == WipeValues.accountB
        let deletedWorkout = UUID(), otherWorkout = UUID()
        try #require(store.markParkedWork())
        store.enqueue(.delete, sessionID: deletedWorkout, account: a)
        if keepOther { store.enqueue(.delete, sessionID: otherWorkout, account: other) }
        rig.auth.onAccountDeleted = { store.purgeErasures(forDeletedAccount: $0) }
        rig.duringDeletion = { [weak rig] in
            guard let rig else { return }
            if sessionBeforeReply != WipeValues.accountA {
                await rig.auth.rejectedAfterRefresh()
                if let sessionBeforeReply { await rig.signIn(sessionBeforeReply) }
            }
            #expect(rig.auth.accountID == sessionBeforeReply?.uuidString)
            let ops = try inFile(store).ops
            #expect(ops.contains { $0.sessionId == deletedWorkout })
        }

        try #require(await rig.auth.deleteAccount())
        #expect(rig.auth.accountID == (keepOther ? other : nil))
        let ops = try inFile(store).ops
        #expect(ops.map(\.kind) == (keepOther ? [.delete] : []))
        #expect(ops.map(\.account) == (keepOther ? [other] : []))
        #expect(ops.map(\.sessionId) == (keepOther ? [otherWorkout] : []))
        #expect(StoreReset.holdsParkedWork(store: rig.disk.url) == keepOther)
    }

    enum LegacyErasureLaunch: CaseIterable {
        case upgrade, signOut, unknownAccountWipe, accountDeletion
    }

    @Test(arguments: LegacyErasureLaunch.allCases)
    func orphanedLegacyErasureUsesTheAccountFromLaunch(_ launch: LegacyErasureLaunch) async throws {
        let rig = try WipingAuth(signedInAs: WipeValues.accountA)
        await rig.settle()
        let orphan = UUID()
        // The legacy discard removed the workout in the same save that queued its DELETE.
        try { () throws in
            let op = PendingTrainOp(seq: 1, kind: .delete, sessionId: orphan)
            op.createdAt = TrainSyncService.ownerRequired - 1
            rig.disk.store.context.insert(op)
            try #require(rig.disk.store.save())
        }()
        #expect(!StoreReset.holdsParkedWork(store: rig.disk.url), "the older build left no marker")

        let wipe: AuthService.Wipe? = switch launch {
        case .upgrade: nil
        case .signOut: .init(reason: .user, account: a)
        case .unknownAccountWipe: .init(reason: .user, account: nil)
        case .accountDeletion: .init(reason: .accountDeleted(background: false), account: a)
        }
        if let wipe { WipeLedger(file: rig.ledgerFile).begin(wipe, at: rig.clock.now()) }
        rig.relaunch(signedInAs: wipe == nil ? WipeValues.accountA : nil)
        await rig.firstFrame()
        if let wipe {
            let resumed = try #require(rig.wipes.last)
            #expect(resumed.account == wipe.account && resumed.reason == wipe.reason)
        } else {
            #expect(rig.auth.accountID == a)
        }
        if launch == .unknownAccountWipe { rig.disk.relaunch() }
        let store: TrainStore = rig.disk.store
        let file = try inFile(store)
        #expect(file.sessions.isEmpty)
        if launch == .accountDeletion {
            #expect(file.ops.isEmpty)
            #expect(!StoreReset.holdsParkedWork(store: rig.disk.url))
            return
        }
        #expect(file.ops.map(\.sessionId) == [orphan])
        #expect(file.ops.map(\.account) == [launch == .signOut ? a : nil])
        #expect(StoreReset.holdsParkedWork(store: rig.disk.url))

        let other = WipeValues.accountB.uuidString
        if launch == .unknownAccountWipe {
            // A later wipe with an account still has no provenance for the erasure left by the first one.
            try #require(store.wipe(AuthService.Wipe(reason: .user, account: other)))
        }
        let ownPlatform = SideTrainSource(.empty), otherPlatform = SideTrainSource(.empty)
        let demo = SideTrainSource(.empty)
        _ = try await ownPlatform.putSession(LocalSession(id: orphan, title: "Test workout").wire)
        let side = SideSwitch([a: ownPlatform, other: otherPlatform, SideSwitch.demo: demo], start: SideSwitch.demo)
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        await outbox.flush()
        #expect(demo.order.isEmpty)
        #expect(try inFile(store).ops.map(\.account) == [launch == .signOut ? a : nil])

        if wipe != nil {
            side.owner = other
            outbox.accountChanged()
            await outbox.flush()
            #expect(otherPlatform.order.isEmpty)
        }
        side.owner = a
        outbox.accountChanged()
        await outbox.flush()
        let unresolved = launch == .unknownAccountWipe
        #expect(ownPlatform.order == (unresolved ? [.put] : [.put, .discard]))
        let serverCopies = try await ownPlatform.sessions(from: .distantPast, to: .distantFuture)
        #expect(serverCopies.map(\.id) == (unresolved ? [orphan] : []))
        let remaining = try inFile(store).ops
        #expect(remaining.map(\.sessionId) == (unresolved ? [orphan] : []))
        #expect(remaining.allSatisfy { $0.account == nil })
        #expect(StoreReset.holdsParkedWork(store: rig.disk.url) == unresolved)
    }

    @Test(arguments: [Optional<String>.none, SideSwitch.alex, SideSwitch.sam], [false, true])
    func aRefusedPutOnlyErasesCopiesFromEarlierAttempts(_ earlierAccount: String?, _ discardBeforeReply: Bool) async throws {
        let disk = try StoreOnDisk()
        let account = SideSwitch.alex, other = SideSwitch.sam
        let platform = SideTrainSource(.empty), otherPlatform = SideTrainSource(.empty)
        let side = SideSwitch([account: platform, other: otherPlatform])
        func makeOutbox() -> TrainSyncService {
            let outbox = TrainSyncService(store: disk.store, remote: { side.source }, owner: { side.owner },
                                          monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
            outbox.gate = { _ in nil }
            return outbox
        }
        let id = disk.session().id
        if let earlierAccount {
            side.owner = earlierAccount
            let earlierPlatform = earlierAccount == account ? platform : otherPlatform
            earlierPlatform.fail(.put, with: APIError.transport(URLError(.timedOut)))
            let session = try #require(disk.store.storedSession(id: id))
            session.owner = earlierAccount
            disk.store.enqueue(.put, sessionID: id, account: earlierAccount)
            await makeOutbox().flush()
            #expect(try inFile(disk.store).sessions.first?.putTarget == earlierAccount)
            disk.relaunch()
        }

        side.owner = account
        let store: TrainStore = disk.store
        let session = try #require(store.storedSession(id: id))
        session.owner = account
        try #require(store.save())
        let outbox = makeOutbox()
        let putCount = platform.count(.put)
        platform.fail(.put, with: APIError.http(422, "Too many sets"))
        if discardBeforeReply { platform.hold(.put) }
        defer { platform.release() }
        let replay = Task { await outbox.retry(sessionID: id) }
        if discardBeforeReply {
            try #require(await eventually { platform.count(.put) == putCount + 1 })
            try #require(outbox.discard(session) == .discarded)
            platform.release()
        }
        await replay.value
        if !discardBeforeReply {
            let refused = try #require(try inFile(store).sessions.first)
            #expect(refused.lastAttempt?.status == 422)
            #expect(refused.putTarget == (earlierAccount == account ? account : nil))
            try #require(outbox.discard(session) == .discarded)
        }
        await outbox.flush()
        #expect(platform.order.filter { $0 == .discard }.count == (earlierAccount == account ? 1 : 0))
        #expect(try inFile(store).ops.map(\.account) == (earlierAccount == other ? [other] : []))

        side.owner = other
        outbox.accountChanged()
        await outbox.flush()
        #expect(otherPlatform.order.filter { $0 == .discard }.count == (earlierAccount == other ? 1 : 0))
        let file = try inFile(store)
        #expect(file.sessions.isEmpty && file.ops.isEmpty)
    }
}

// These on-disk regressions share the serialized Train sync suite's scripted transport.
extension TrainSyncTests {
    /// Codex r2 on #197, finding 1. A legacy write can leave a server copy for its owner. An ambiguous legacy workout
    /// stays for a claim. A current PUT that never started and a legacy demo PUT need no erasure.
    @Test func aDiscardBeforeUpgradeReplayErasesTheLegacyPutForItsAccount() async throws {
        let disk = try StoreOnDisk()
        let account = WipeValues.accountA.uuidString
        let workout = UUID(), legacyUnbound = UUID(), ambiguous = UUID(), demo = UUID()
        try { () throws in
            let store: TrainStore = disk.store
            let rows: [(id: UUID, owner: String?, account: String?)] = [
                (workout, account, account), (legacyUnbound, account, nil), (ambiguous, nil, nil),
                (demo, TrainSyncService.demoOwner, TrainSyncService.demoOwner),
            ]
            for (offset, (id, owner, account)) in rows.enumerated() {
                let session = LocalSession(id: id, title: "Test workout")
                session.owner = owner
                store.context.insert(session)
                let op = PendingTrainOp(seq: offset + 1, kind: .put, sessionId: id, account: account)
                if account == nil { op.createdAt = TrainSyncService.ownerRequired - 1 }
                store.context.insert(op)
            }
            try #require(store.save())
        }()

        disk.relaunch()
        let store: TrainStore = disk.store
        // Read from the relaunched container: an identifier from the first one doesn't compare equal across containers.
        let unboundID = try #require(store.pendingOps().first { $0.sessionId == ambiguous }).persistentModelID
        let outbox = TrainSyncService(store: store, remote: { [api] in api }, owner: { account },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        let old = try #require(store.storedSession(id: workout))
        let unboundOwned = try #require(store.storedSession(id: legacyUnbound))
        let unclaimed = try #require(store.storedSession(id: ambiguous))
        let demoSession = try #require(store.storedSession(id: demo))
        #expect(!old.uploaded && old.putTarget == nil)
        #expect(await eventually { outbox.pendingCount == 2 && outbox.quarantinedCount == 1 })

        TrainStubURLProtocol.script([.offline])
        try #require(outbox.discard(old) == .discarded)
        try #require(outbox.discard(unboundOwned) == .discarded)
        #expect(outbox.discard(unclaimed) == .blocked)
        try #require(store.pendingOps().contains { $0.kind == .delete && $0.sessionId == workout })
        try #require(await eventually { !outbox.isOnline && !outbox.isFlushing })
        #expect(Set(TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }) == ["DELETE \(path(workout))"])

        let fresh = ModelContext(store.container)
        let ops = try fresh.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(ops.map(\.kind) == [.put, .put, .delete, .delete])
        #expect(ops.map(\.sessionId) == [ambiguous, demo, workout, legacyUnbound])
        #expect(ops.map(\.account) == [nil, TrainSyncService.demoOwner, account, account])
        #expect(ops.first?.persistentModelID == unboundID)
        #expect(Set(try fresh.fetch(FetchDescriptor<LocalSession>()).map(\.id)) == [ambiguous, demo])
        #expect(outbox.quarantinedCount == 1)

        TrainStubURLProtocol.reset()
        TrainStubURLProtocol.script([.status(204, Data()), .status(204, Data())])
        await outbox.flush()
        #expect(TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }
                == ["DELETE \(path(workout))", "DELETE \(path(legacyUnbound))"])

        let current = SessionFactory.empty(owner: account, in: store)
        store.enqueue(.put, sessionID: current.id, account: account)
        #expect(outbox.discard(current) == .discarded)
        let currentUnowned = SessionFactory.empty(in: store)
        let currentID = currentUnowned.id
        store.enqueue(.put, sessionID: currentID)
        let currentWrite = try #require(store.pendingOps().first { $0.sessionId == currentID })
        currentWrite.createdAt = TrainSyncService.ownerRequired + 1
        #expect(currentWrite.tracksPutTarget == true && !TrainSyncService.belongs(currentWrite, to: account))
        #expect(outbox.discard(currentUnowned) == .discarded)
        #expect(outbox.discard(demoSession) == .discarded)
        let afterDiscard = ModelContext(store.container)
        #expect(try afterDiscard.fetch(FetchDescriptor<PendingTrainOp>()).map(\.persistentModelID) == [unboundID])
        #expect(try afterDiscard.fetch(FetchDescriptor<LocalSession>()).map(\.id) == [ambiguous])
    }

    /// Codex r2 on #197, finding 2. A discarded workout's only remaining row survives expiry, an owed wipe and
    /// sign-out. It sends only when its account returns. Success or refusal releases the reset guard.
    @Test(arguments: [204, 404, 422])
    func aDiscardedWorkoutsErasureSurvivesExpiryAndSignOut(_ status: Int) async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let account = WipeValues.accountA.uuidString, other = WipeValues.accountB.uuidString
        let otherPlatform = SideTrainSource(.empty), demoPlatform = SideTrainSource(.empty)
        let side = SideSwitch([other: otherPlatform, TrainSyncService.demoOwner: demoPlatform], start: account)
        let outbox = TrainSyncService(store: store, remote: { [api] in
            side.owner == account ? api : side.source
        }, owner: { side.owner }, monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        let session = disk.session(checked: true)
        let id = session.id
        session.owner = account
        session.uploaded = true
        session.uploadedTo = account
        try #require(store.save())

        TrainStubURLProtocol.script([.offline])
        try #require(outbox.discard(session) == .discarded)
        await outbox.flush()
        #expect(TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" } == ["DELETE \(path(id))"])
        #expect(!outbox.isOnline)
        outbox.accountChanged()

        func checkErasureOnDisk() throws {
            let fresh = ModelContext(store.container)
            let kept = try fresh.fetch(FetchDescriptor<PendingTrainOp>())
            try #require(kept.count == 1)
            #expect(kept.first?.kind == .delete && kept.first?.account == account && kept.first?.sessionId == id)
            #expect(try fresh.fetchCount(FetchDescriptor<LocalSession>()) == 0)
            #expect(StoreReset.holdsParkedWork(store: disk.url))
        }
        try checkErasureOnDisk()
        store.enqueue(.delete, sessionID: UUID(), account: TrainSyncService.demoOwner)

        let expiry = AuthService.Wipe(reason: .sessionExpired, account: account, since: WipeValues.earlier)
        try #require(store.wipe(expiry))
        try checkErasureOnDisk()
        try #require(store.wipe(expiry.narrowed()))
        try #require(store.wipe())
        try #require(store.deleteExpiredParked(now: WipeValues.earlier + 31 * 86_400))
        try checkErasureOnDisk()

        TrainStubURLProtocol.reset()
        for owner in [other, TrainSyncService.demoOwner] {
            side.owner = owner
            outbox.accountChanged()
            await outbox.flush()
            #expect(outbox.pendingCount == 0)
        }
        #expect(otherPlatform.order.isEmpty && demoPlatform.order.isEmpty && TrainStubURLProtocol.requests.isEmpty)
        try checkErasureOnDisk()

        side.owner = account
        TrainStubURLProtocol.script([.status(status, Data())])
        outbox.accountChanged()
        #expect(await eventually { TrainStubURLProtocol.requests.count == 1 && !outbox.isFlushing })
        #expect(TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" } == ["DELETE \(path(id))"])
        #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<PendingTrainOp>()) == 0)
        #expect(!StoreReset.holdsParkedWork(store: disk.url))
    }

    @Test func discardKeepsTheLegacyAccountAlongsideAnotherPutTargetAfterAQueueRewrite() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let account = WipeValues.accountA.uuidString, legacyAccount = WipeValues.accountB.uuidString
        let session = disk.session()
        let id = session.id
        session.owner = account
        session.putTarget = account
        store.context.insert(PendingTrainOp(seq: 1, kind: .put, sessionId: id, account: legacyAccount))
        try #require(store.save())
        try #require(store.wipe(parkingActivitiesOf: nil, workoutsOf: account, at: WipeValues.earlier, demoSessions: []))
        try #require(store.unpark(account: account) == 1)
        #expect(store.pendingOps().map(\.account) == [account])

        let side = SideSwitch([:], start: account)
        let outbox = TrainSyncService(store: store, remote: { [api] in api }, owner: { side.owner },
                                      monitorsNetwork: false, defaults: .isolated(), clock: TestClock())
        outbox.gate = { _ in nil }
        TrainStubURLProtocol.script([.status(204, Data()), .status(422, Data())])
        try #require(outbox.discard(session) == .discarded)
        let ops = try ModelContext(store.container).fetch(FetchDescriptor<PendingTrainOp>())
        #expect(ops.map(\.kind) == [.delete, .delete] && ops.map(\.sessionId) == [id, id])
        #expect(Set(ops.compactMap(\.account)) == [account, legacyAccount])

        await outbox.flush()
        #expect(store.pendingOps().map(\.account) == [legacyAccount])
        side.owner = legacyAccount
        outbox.accountChanged()
        await outbox.flush()
        await outbox.flush()
        #expect(TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }
                == ["DELETE \(path(id))", "DELETE \(path(id))"])
        #expect(store.pendingOps().isEmpty)
        #expect(!StoreReset.holdsParkedWork(store: disk.url))
    }
}
