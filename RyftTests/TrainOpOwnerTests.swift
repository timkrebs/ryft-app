import Foundation
import SwiftData
import Testing
@testable import Ryft

@Suite("Train: session owners")
@MainActor
struct TrainOpOwnerTests {
    // Each test drives replay with flush, Finish or the Demo data switch.
    private static let debounce = Duration.seconds(3_600)

    private func start(in outbox: TrainSyncService) -> LocalSession {
        let id = UUID()
        let owner = outbox.sessionStarting(id)
        return SessionFactory.empty(id: id, owner: owner, in: outbox.store)
    }

    private func log(_ set: LocalSet, reps: Int, in session: LocalSession, outbox: TrainSyncService) {
        set.reps = reps
        set.weightKg = 60
        set.completedAt = .now
        set.updatedAt = .now
        outbox.sessionChanged(session)
    }

    @Test func anAccountWorkoutFinishesAfterDemoDataIsTurnedOff() async throws {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], debounce: Self.debounce)
        let outbox = rig.outbox
        let session = start(in: outbox)
        let sets = SessionFactory.add(MockTrain.bench, to: session, sets: 3, in: rig.store).orderedSets
        log(sets[0], reps: 5, in: session, outbox: outbox)
        await outbox.flush()
        #expect(alex.count(.put) == 1)

        rig.switchTo(SideSwitch.demo)
        outbox.demoModeChanged(true)
        log(sets[1], reps: 6, in: session, outbox: outbox)
        log(sets[2], reps: 7, in: session, outbox: outbox)
        #expect(await outbox.finish(session) == nil)
        await outbox.flush()

        #expect(demo.count(.put) == 0 && demo.count(.complete) == 0)
        let queued = rig.store.pendingOps()
        #expect(queued.map(\.kind) == [.put, .complete])
        #expect(queued.map(\.account) == [SideSwitch.alex, SideSwitch.alex])
        #expect(outbox.pendingCount == 0 && session.pendingCompletion)

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(outbox.pendingCount == 2)
        #expect(outbox.isFlushing)
        await outbox.flush()

        #expect(alex.count(.put) == 2 && alex.count(.complete) == 1)
        let uploaded = try #require(alex.putDocuments.last)
        #expect(uploaded.id == session.id)
        let loggedSets = uploaded.exercises.flatMap(\.sets).filter { $0.completedAt != nil }
        #expect(loggedSets.map(\.reps) == [5, 6, 7])
        #expect(rig.store.pendingOps().isEmpty && !session.pendingCompletion)
    }

    @Test func aDemoWorkoutNeverQueuesForTheAccount() async {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], start: SideSwitch.demo, debounce: Self.debounce)
        let outbox = rig.outbox
        let session = start(in: outbox)
        let sets = SessionFactory.add(MockTrain.bench, to: session, sets: 2, in: rig.store).orderedSets
        log(sets[0], reps: 5, in: session, outbox: outbox)
        #expect(rig.store.pendingOps().map(\.account) == [SideSwitch.demo])

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        #expect(rig.store.pendingOps().isEmpty)
        log(sets[1], reps: 6, in: session, outbox: outbox)
        #expect(await outbox.finish(session) == nil)
        await outbox.flush()

        #expect(alex.count(.put) == 0 && alex.count(.complete) == 0)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(rig.store.pendingOps().map(\.account) == [SideSwitch.demo, SideSwitch.demo])
        #expect(outbox.pendingCount == 0)
    }

    @Test(arguments: [SideSwitch.alex, SideSwitch.demo])
    func aFinishedWorkoutReplaysOnlyThroughItsOwnerAfterRelaunch(_ binding: String) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-train-owner-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let sources = [SideSwitch.alex: alex, SideSwitch.demo: demo]
        let defaults = UserDefaults.isolated()
        let id: UUID
        do {
            let store = TrainStore(url: url)
            try #require(!store.lostItsFile)
            let side = SideSwitch(sources)
            let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, debounce: Self.debounce,
                                          monitorsNetwork: false, defaults: defaults)
            outbox.gate = { _ in nil }
            let session = start(in: outbox)
            id = session.id
            side.owner = SideSwitch.demo
            outbox.demoModeChanged(true)
            let exercise = SessionFactory.add(MockTrain.bench, to: session, sets: 1, in: store)
            log(exercise.orderedSets[0], reps: 5, in: session, outbox: outbox)
            #expect(await outbox.finish(session) == nil)
            await outbox.flush()
            #expect(store.pendingOps().map(\.kind) == [.put, .complete])
        }

        let store = TrainStore(url: url)
        try #require(!store.lostItsFile)
        let side = SideSwitch(sources, start: binding)
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, monitorsNetwork: false,
                                      defaults: defaults)
        outbox.gate = { _ in nil }
        let session = try #require(store.session(id: id))
        #expect(session.owner == SideSwitch.alex && session.pendingCompletion)
        #expect(store.pendingOps().map(\.account) == [SideSwitch.alex, SideSwitch.alex])
        await outbox.flush()

        #expect(demo.count(.put) == 0 && demo.count(.complete) == 0)
        if binding == SideSwitch.alex {
            #expect(alex.count(.put) == 1 && alex.count(.complete) == 1)
            #expect(store.pendingOps().isEmpty && !session.pendingCompletion)
        } else {
            #expect(alex.count(.put) == 0 && alex.count(.complete) == 0)
            #expect(store.pendingOps().map(\.kind) == [.put, .complete])
            #expect(session.pendingCompletion && outbox.pendingCount == 0)
        }
    }

    /// An older build's workout, finished with neither an owner nor a list entry, goes through no binding: not demo's, not
    /// the account's once Demo data is off. Retry, with the account bound, claims it: then it goes, PUT before COMPLETE.
    @Test func legacyOpsGoNowhereUntilClaimed() async throws {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], start: SideSwitch.demo, debounce: Self.debounce)
        let outbox = rig.outbox
        let session = SessionFactory.empty(in: rig.store)
        #expect(session.owner == nil && outbox.owner(of: session) == nil)
        #expect(!outbox.demoSessionIDs.contains(session.id))
        #expect(await outbox.finish(session) == nil)
        await outbox.flush()
        #expect(demo.calls == 0)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(rig.store.pendingOps().map(\.account) == [nil, nil])
        #expect(outbox.quarantinedCount == 1 && outbox.pendingCount == 0)

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        await outbox.flush()
        #expect(alex.calls == 0 && demo.calls == 0)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(session.owner == nil && outbox.owner(of: session) == nil)
        guard case .failed(let attempt) = outbox.state(of: session.id) else {
            Issue.record("a quarantined workout reads as failed")
            return
        }
        #expect(attempt.isOwnerUnknown && attempt.isRefusal && attempt.requestID == nil)

        // Retry doesn't say where it would go, so it claims nothing; only Sync details' confirmed claim does.
        await outbox.retry(sessionID: session.id)
        #expect(alex.calls == 0 && session.owner == nil && outbox.quarantinedCount == 1)

        await outbox.claimUnownedSessions()
        #expect(alex.order == [.put, .complete] && demo.calls == 0)
        #expect(session.owner == SideSwitch.alex && outbox.quarantinedCount == 0)
        #expect(rig.store.pendingOps().isEmpty && !session.pendingCompletion)
        #expect(outbox.state(of: session.id) == .confirmed)
    }

    /// Codex round 1, finding 1: a store an older build left on disk (a finished workout with no owner, not on the demo
    /// list, its PUT and COMPLETE unbound) is reopened by this build with an account bound. Nothing goes anywhere, the ops
    /// stay in the file, Sync details counts it; claimed, it goes to the account, PUT before COMPLETE.
    @Test func anOlderBuildsOwnerlessWorkoutWaitsOnDiskUntilClaimed() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ryft-train-unowned-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("Train.store")
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let defaults = UserDefaults.isolated()
        let id = UUID()
        do {
            // The older build: no `owner` on the session, no `account` on its ops, no demo list.
            let store = TrainStore(url: url)
            try #require(!store.lostItsFile)
            let s = SessionFactory.empty(id: id, in: store)
            let set = SessionFactory.add(MockTrain.bench, to: s, sets: 1, in: store).orderedSets[0]
            set.reps = 5
            set.weightKg = 60
            set.completedAt = .now
            s.status = .completed
            s.endedAt = .now
            s.pendingCompletion = true
            store.enqueue(.put, sessionID: id)
            store.enqueue(.complete, sessionID: id, bodyweightKg: 80)
            try #require(store.save())
        }

        let store = TrainStore(url: url)
        try #require(!store.lostItsFile)
        let side = SideSwitch([SideSwitch.alex: alex, SideSwitch.demo: demo])
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, debounce: Self.debounce,
                                      monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in nil }
        await outbox.flush()

        #expect(alex.calls == 0 && demo.calls == 0)
        let onDisk = try ModelContext(store.container).fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(onDisk.map(\.kind) == [.put, .complete] && onDisk.map(\.account) == [nil, nil])
        #expect(outbox.quarantinedCount == 1 && outbox.pendingCount == 0 && outbox.canClaimUnownedSessions)
        guard case .failed(let attempt) = outbox.state(of: id) else {
            Issue.record("a quarantined workout reads as failed")
            return
        }
        #expect(attempt.isOwnerUnknown)

        await outbox.claimUnownedSessions()
        #expect(alex.order == [.put, .complete] && demo.calls == 0)
        #expect(alex.putDocuments.first?.exercises.flatMap(\.sets).map(\.reps) == [5])
        let session = try #require(store.session(id: id))
        #expect(session.owner == SideSwitch.alex && !session.pendingCompletion)
        #expect(store.pendingOps().isEmpty && outbox.quarantinedCount == 0)
    }

    /// A claim needs an account: with demo's binding, or nobody signed in, nothing changes and nothing is sent.
    @Test(arguments: [SideSwitch.demo, nil])
    func aClaimWithoutAnAccountChangesNothing(_ binding: String?) async {
        let demo = SideTrainSource(.empty)
        let store = TrainStore(inMemory: true)
        let outbox = TrainSyncService(store: store, remote: { demo }, owner: { binding }, debounce: Self.debounce,
                                      monitorsNetwork: false, defaults: UserDefaults.isolated())
        outbox.gate = { _ in nil }
        let session = SessionFactory.empty(in: store)
        #expect(await outbox.finish(session) == nil)
        #expect(!outbox.canClaimUnownedSessions)

        await outbox.claimUnownedSessions()
        await outbox.retry(sessionID: session.id)
        #expect(demo.calls == 0)
        #expect(session.owner == nil && outbox.quarantinedCount == 1)
        #expect(store.pendingOps().map(\.kind) == [.put, .complete] && store.pendingOps().map(\.account) == [nil, nil])
    }

    /// Codex round 2, finding 1: a build before P1b uploaded a demo workout's partial copy to the account (so the account's
    /// history lists it, read fresh), then queued its newer writes for demo. A match in the account's history is no
    /// evidence: the workout is never adopted from it, Demo data off keeps its ops, nothing goes, and Sync details counts
    /// it. Only the user's claim sends it: one PUT with every local set, then COMPLETE. Unlisted, the same.
    @Test(arguments: [true, false])
    func anAccountHistoryMatchNeverAdoptsAnUnownedWorkout(_ listed: Bool) async throws {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], start: SideSwitch.demo, debounce: Self.debounce)
        let outbox = rig.outbox
        let session = SessionFactory.empty(in: rig.store)
        let sets = SessionFactory.add(MockTrain.bench, to: session, sets: 3, in: rig.store).orderedSets
        for (set, reps) in zip(sets, [5, 6, 7]) {
            set.reps = reps
            set.weightKg = 60
            set.completedAt = .now
        }
        // The partial copy on the account: uploaded there before ops carried an owner.
        session.uploaded = true
        session.uploadedTo = SideSwitch.alex
        session.status = .completed
        session.endedAt = .now
        session.pendingCompletion = true
        // The newer writes, tagged demo's.
        rig.store.enqueue(.put, sessionID: session.id, account: SideSwitch.demo)
        rig.store.enqueue(.complete, sessionID: session.id, bodyweightKg: 81, account: SideSwitch.demo)
        #expect(outbox.owner(of: session) == nil)

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        // The account's history, read since this launch, lists it.
        if listed { rig.store.saveDocument([session.summary(exercise: rig.store.exercise(id:))], key: TrainLibrary.sessionsKey) }
        await outbox.flush()
        await outbox.flush()

        #expect(alex.calls == 0 && demo.calls == 0)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(rig.store.pendingOps().map(\.account) == [SideSwitch.demo, SideSwitch.demo])
        #expect(session.owner == nil && outbox.quarantinedCount == 1 && outbox.pendingCount == 0)

        await outbox.claimUnownedSessions()
        #expect(alex.order == [.put, .complete] && demo.calls == 0)
        let sent = try #require(alex.putDocuments.first)
        #expect(sent.id == session.id && sent.exercises.flatMap(\.sets).map(\.reps) == [5, 6, 7])
        #expect(session.owner == SideSwitch.alex && session.bodyweightKg == 81 && !session.pendingCompletion)
        #expect(rig.store.pendingOps().isEmpty && outbox.quarantinedCount == 0)
    }

    /// Codex round 2, finding 2: Alex's session expires while an older build's unowned workout is quarantined, the only
    /// copy. The expiry wipe keeps it (sets, its custom exercise, the owed completion's body weight) and takes everything
    /// else, Alex's own workout included. Sam signs in: nothing shows, nothing is queued or sent, nothing can be claimed.
    /// Alex back: quarantined again, and nothing goes until Alex confirms; then the exercise, the PUT, the COMPLETE.
    @Test func anExpiryParksAnUnownedWorkoutForTheSameAccountOnly() async throws {
        let alex = SideTrainSource(.empty), sam = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.sam: sam], debounce: Self.debounce)
        let outbox = rig.outbox
        let custom = Exercise(slug: "landmine-press", name: "Landmine press", kind: .barbell, primaryMuscles: [.frontDelts],
                              equipment: ["barbell", "landmine"], loadType: .weight, isUnilateral: true, isCustom: true)
        rig.store.cache(exercises: [custom])
        // The older build's workout: no owner, not on the demo list, its PUT and COMPLETE unbound.
        let unowned = SessionFactory.empty(in: rig.store)
        let sets = SessionFactory.add(MockTrain.bench, to: unowned, sets: 2, in: rig.store).orderedSets
            + SessionFactory.add(custom, to: unowned, sets: 1, in: rig.store).orderedSets
        for (set, reps) in zip(sets, [5, 6, 10]) {
            set.reps = reps
            set.weightKg = 60
            set.completedAt = .now
        }
        unowned.status = .completed
        unowned.endedAt = .now
        unowned.pendingCompletion = true
        rig.store.enqueue(.put, sessionID: unowned.id)
        rig.store.enqueue(.complete, sessionID: unowned.id, bodyweightKg: 82)
        // Alex's own workout, owner on record: the platform has it, so the wipe takes it as before.
        let owned = start(in: outbox)
        log(SessionFactory.add(MockTrain.bench, to: owned, sets: 1, in: rig.store).orderedSets[0], reps: 3, in: owned,
            outbox: outbox)
        let ownedID = owned.id, unownedID = unowned.id
        await outbox.flush()
        #expect(outbox.quarantinedCount == 1 && alex.order == [.put])

        // The session expires: the wipe AuthService owes.
        outbox.accountChanged()
        #expect(rig.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))
        let fresh = ModelContext(rig.store.container)
        let parked = try #require(try fresh.fetch(FetchDescriptor<LocalSession>()).first)
        #expect(try fresh.fetch(FetchDescriptor<LocalSession>()).count == 1)
        #expect(parked.id == unownedID && parked.parkedFor == SideSwitch.alex && parked.owner == nil)
        #expect(parked.pendingCompletion && parked.bodyweightKg == 82)
        #expect(parked.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == [5, 6, 10])
        #expect(try fresh.fetch(FetchDescriptor<CachedExercise>()).map(\.id) == [custom.id])
        #expect(rig.store.session(id: ownedID) == nil && rig.store.pendingOps().isEmpty)

        // Sam signs in on this phone.
        rig.switchTo(SideSwitch.sam)
        #expect(rig.store.unpark(account: SideSwitch.sam) == 0)
        outbox.accountChanged()
        await outbox.flush()
        await outbox.claimUnownedSessions()
        #expect(sam.calls == 0 && sam.order.isEmpty && alex.order == [.put])
        #expect(outbox.quarantinedCount == 0 && outbox.pendingCount == 0)
        #expect(rig.store.completedSessions().isEmpty && rig.store.activeSession() == nil)
        #expect(!rig.store.exercises().contains { $0.id == custom.id })
        #expect(rig.store.pendingOps().isEmpty && rig.store.session(id: unownedID) == nil)
        let hidden = try #require(try ModelContext(rig.store.container).fetch(FetchDescriptor<LocalSession>()).first)
        #expect(hidden.id == unownedID && hidden.parkedFor == SideSwitch.alex && hidden.owner == nil)

        // Sam's session expires too: Alex's parked workout stays Alex's, still hidden.
        #expect(rig.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.sam)))
        #expect(try ModelContext(rig.store.container).fetch(FetchDescriptor<LocalSession>()).map(\.parkedFor)
            == [SideSwitch.alex])

        // Alex signs in again: quarantined, counted, sent nowhere until Alex confirms.
        rig.switchTo(SideSwitch.alex)
        #expect(rig.store.unpark(account: SideSwitch.alex) == 1)
        outbox.accountChanged()
        await outbox.flush()
        #expect(alex.order == [.put])
        #expect(outbox.quarantinedCount == 1 && outbox.pendingCount == 0)
        #expect(rig.store.completedSessions().map(\.id) == [unownedID])
        #expect(rig.store.exercises().contains { $0.id == custom.id })

        await outbox.claimUnownedSessions()
        #expect(alex.order == [.put, .create, .put, .complete] && sam.calls == 0)
        let sent = try #require(alex.putDocuments.last)
        #expect(sent.id == unownedID && sent.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == [5, 6, 10])
        let back = try #require(rig.store.session(id: unownedID))
        #expect(back.owner == SideSwitch.alex && back.bodyweightKg == 82 && !back.pendingCompletion)
        #expect(rig.store.pendingOps().isEmpty && outbox.quarantinedCount == 0)
    }

    /// Codex round 3, finding 1: Alex claims the quarantined workout and the first upload after that meets a revoked
    /// refresh token. The expiry parks it for Alex (claimed, not yet confirmed): hidden from Sam, and back for Alex, whose
    /// PUT and COMPLETE then go with no second claim.
    @Test func aClaimedWorkoutAnExpiryInterruptsIsParkedNotWiped() async throws {
        let alex = SideTrainSource(.empty), sam = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.sam: sam], debounce: Self.debounce)
        let outbox = rig.outbox
        let unowned = SessionFactory.empty(in: rig.store)
        let set = SessionFactory.add(MockTrain.bench, to: unowned, sets: 1, in: rig.store).orderedSets[0]
        set.reps = 5
        set.weightKg = 60
        set.completedAt = .now
        unowned.status = .completed
        unowned.endedAt = .now
        unowned.pendingCompletion = true
        rig.store.enqueue(.put, sessionID: unowned.id)
        rig.store.enqueue(.complete, sessionID: unowned.id, bodyweightKg: 80)
        let id = unowned.id

        alex.fail(.put, with: APIError.signedOut)
        await outbox.claimUnownedSessions()
        #expect(alex.order == [.put] && unowned.owner == SideSwitch.alex)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete], "held, not confirmed")

        outbox.accountChanged()
        #expect(rig.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))
        let parked = try #require(try ModelContext(rig.store.container).fetch(FetchDescriptor<LocalSession>()).first)
        #expect(parked.id == id && parked.parkedFor == SideSwitch.alex && parked.owner == SideSwitch.alex)
        #expect(parked.pendingCompletion && parked.bodyweightKg == 80)

        rig.switchTo(SideSwitch.sam)
        #expect(rig.store.unpark(account: SideSwitch.sam) == 0)
        outbox.accountChanged()
        await outbox.flush()
        #expect(sam.calls == 0 && rig.store.session(id: id) == nil && rig.store.completedSessions().isEmpty)

        rig.switchTo(SideSwitch.alex)
        alex.fail(.put, with: nil)
        #expect(rig.store.unpark(account: SideSwitch.alex) == 1)
        outbox.accountChanged()
        await outbox.flush()
        #expect(alex.order == [.put, .put, .complete] && sam.calls == 0)
        #expect(alex.putDocuments.last?.exercises.flatMap(\.sets).map(\.reps) == [5])
        let back = try #require(rig.store.session(id: id))
        #expect(back.owner == SideSwitch.alex && !back.pendingCompletion && rig.store.pendingOps().isEmpty)
    }

    /// Codex round 3, finding 2: a link to Alex's parked workout, opened while Sam is signed in, finds nothing here and
    /// asks Sam's platform, which doesn't have it either.
    @Test func aLinkToAnotherAccountsParkedWorkoutFindsNothing() async throws {
        let alex = SideTrainSource(.empty), sam = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.sam: sam], debounce: Self.debounce)
        let session = start(in: rig.outbox)
        SessionFactory.add(MockTrain.bench, to: session, sets: 1, in: rig.store)
        rig.store.enqueue(.put, sessionID: session.id, account: SideSwitch.alex)
        let id = session.id
        rig.outbox.accountChanged()
        #expect(rig.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))

        rig.switchTo(SideSwitch.sam)
        #expect(rig.store.unpark(account: SideSwitch.sam) == 0)
        #expect(rig.store.session(id: id) == nil && rig.store.activeSession() == nil)
        #expect(await rig.library.session(id: id) == nil)
        #expect(sam.count(.session) == 1 && alex.calls == 0, "asked Sam's platform, never Alex's")
        #expect(try ModelContext(rig.store.container).fetch(FetchDescriptor<LocalSession>()).map(\.parkedFor)
            == [SideSwitch.alex], "still parked for Alex")
    }

    /// A finished workout with two logged sets, its PUT and COMPLETE queued for `account` (nil: an older build's), saved.
    private func unsentWorkout(on disk: StoreOnDisk, account: String?) -> UUID {
        let s = SessionFactory.empty(in: disk.store)
        s.owner = account
        for (set, reps) in zip(SessionFactory.add(MockTrain.bench, to: s, sets: 2, in: disk.store).orderedSets, [5, 6]) {
            set.reps = reps
            set.weightKg = 60
            set.completedAt = .now
        }
        s.status = .completed
        s.endedAt = .now
        s.pendingCompletion = true
        disk.store.enqueue(.put, sessionID: s.id, account: account)
        disk.store.enqueue(.complete, sessionID: s.id, bodyweightKg: 80, account: account)
        disk.store.save()
        return s.id
    }

    /// The workout, its sets and both ops, as a reopened store reads them.
    private func onDisk(_ id: UUID, _ disk: StoreOnDisk) throws -> (session: LocalSession, ops: [PendingTrainOp]) {
        let context = ModelContext(disk.store.container)
        let session = try #require(try context.fetch(FetchDescriptor<LocalSession>()).first { $0.id == id })
        let ops = try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        return (session, ops)
    }

    /// Codex round 4, finding 3: the parking mark can't be saved (a full disk). The wipe deletes nothing, the outbox
    /// included, so a kill now leaves the workout, its sets and its upload intent in the file, and the retry parks it.
    @Test func aParkingMarkThatWontSaveStopsTheWipeBeforeTheOutbox() throws {
        let disk = try StoreOnDisk()
        let id = unsentWorkout(on: disk, account: SideSwitch.alex)
        try disk.refuse("UPDATE", on: .localSession)

        #expect(!disk.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))
        disk.relaunch()

        let (session, ops) = try onDisk(id, disk)
        #expect(session.owner == SideSwitch.alex && session.pendingCompletion)
        #expect(session.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == [5, 6])
        #expect(ops.map(\.kind) == [.put, .complete] && ops.map(\.account) == [SideSwitch.alex, SideSwitch.alex])
    }

    /// Codex round 4, finding 4: the claim's save fails (a full disk), then a kill. The file still holds the quarantined
    /// workout, its sets and its old ops: nothing was saved halfway, so the next claim can still send it.
    @Test func aClaimThatWontSaveLeavesTheQuarantineOnDisk() async throws {
        let disk = try StoreOnDisk()
        let id = unsentWorkout(on: disk, account: nil)
        let alex = SideTrainSource(.empty)
        let outbox = TrainSyncService(store: disk.store, remote: { alex }, owner: { SideSwitch.alex },
                                      debounce: Self.debounce, monitorsNetwork: false, defaults: UserDefaults.isolated())
        try disk.refuse("INSERT", on: .pendingTrainOp)

        await outbox.claimUnownedSessions()
        #expect(alex.calls == 0, "the gate is closed: nothing goes")
        disk.relaunch()

        let (session, ops) = try onDisk(id, disk)
        #expect(session.owner == nil && session.pendingCompletion)
        #expect(session.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == [5, 6])
        #expect(ops.map(\.kind) == [.put, .complete] && ops.map(\.account) == [nil, nil])
    }

    /// A sign-out or an account deletion keeps today's behaviour: the user chose to leave (or to delete everything),
    /// nothing parks, and the unowned workout goes with the rest of Train.
    @Test(arguments: [AuthService.SignOutReason.user, .accountDeleted(background: false)])
    func aSignOutOrDeletionStillWipesAnUnownedWorkout(_ reason: AuthService.SignOutReason) async throws {
        let store = TrainStore(inMemory: true)
        let session = SessionFactory.empty(in: store)
        session.status = .completed
        session.pendingCompletion = true
        store.enqueue(.put, sessionID: session.id)
        store.enqueue(.complete, sessionID: session.id)
        let id = session.id
        #expect(store.wipe(AuthService.Wipe(reason: reason, account: SideSwitch.alex)))
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<LocalSession>()).isEmpty)
        #expect(store.session(id: id) == nil && store.pendingOps().isEmpty)
        #expect(store.unpark(account: SideSwitch.alex) == 0)
    }

    /// Codex round 1, finding 3: an older build's queue holds only the COMPLETE (its PUT went elsewhere or was dropped).
    /// Claimed for the account, a PUT of the final local sets goes ahead of it.
    @Test func anAdoptedCompletionGoesBehindAPutOfTheFinalSets() async throws {
        let alex = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex], debounce: Self.debounce)
        let outbox = rig.outbox
        let session = SessionFactory.empty(in: rig.store)
        let sets = SessionFactory.add(MockTrain.bench, to: session, sets: 2, in: rig.store).orderedSets
        for (set, reps) in zip(sets, [8, 9]) {
            set.reps = reps
            set.weightKg = 70
            set.completedAt = .now
        }
        session.status = .completed
        session.endedAt = .now
        session.pendingCompletion = true
        rig.store.enqueue(.complete, sessionID: session.id, bodyweightKg: 79)
        await outbox.flush()
        #expect(alex.calls == 0 && outbox.quarantinedCount == 1)
        await outbox.claimUnownedSessions()

        #expect(alex.order == [.put, .complete])
        #expect(alex.putDocuments.first?.exercises.flatMap(\.sets).map(\.reps) == [8, 9])
        #expect(session.owner == SideSwitch.alex && session.bodyweightKg == 79)
        #expect(rig.store.pendingOps().isEmpty && !session.pendingCompletion)
    }

    /// Codex round 1, finding 3: a completion answers the platform's copy as the last PUT it took left it. A set changed
    /// here since (the PUT of that change was lost) keeps its newer value, and goes up in a PUT after the completion.
    @Test func aCompletionAnswerKeepsANewerLocalSetAndSendsIt() async throws {
        let alex = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex], debounce: Self.debounce)
        let outbox = rig.outbox
        let session = start(in: outbox)
        let set = SessionFactory.add(MockTrain.bench, to: session, sets: 1, in: rig.store).orderedSets[0]
        log(set, reps: 5, in: session, outbox: outbox)
        await outbox.flush()
        #expect(alex.order == [.put])

        // The change after it, with no PUT queued for it; then only the completion.
        set.reps = 8
        set.updatedAt = Date.now.addingTimeInterval(1)
        session.status = .completed
        session.endedAt = .now
        session.pendingCompletion = true
        rig.store.enqueue(.complete, sessionID: session.id, account: SideSwitch.alex)
        await outbox.flush()

        #expect(set.reps == 8)
        #expect(alex.order == [.put, .complete, .put])
        #expect(alex.putDocuments.last?.exercises.flatMap(\.sets).map(\.reps) == [8])
        #expect(session.strain != nil && session.status == .completed && !session.pendingCompletion)
        #expect(rig.store.pendingOps().isEmpty)
    }

    /// The answer's sets against the local ones: newer here, or missing there, needs a PUT; older or equal doesn't.
    @Test func newerSetsAreThoseTheAnswerLacksOrHasOlder() {
        let at = Date(timeIntervalSince1970: 1_800_000_000)
        let set = SessionSet(setIndex: 0, reps: 5, weightKg: 60, completedAt: at, updatedAt: at)
        let exerciseRow = UUID()
        func doc(_ sets: [SessionSet]) -> TrainSession {
            TrainSession(id: UUID(), title: "Push", startedAt: at, endedAt: nil, status: .inProgress, planDayId: nil,
                         workoutId: nil, notes: "", bodyweightKg: nil, muscularTrimp: nil, strain: nil, volumeKg: nil,
                         deviceId: nil, exercises: [SessionExercise(id: exerciseRow, exerciseId: MockTrain.bench.id,
                                                                    planExerciseId: nil, position: 0, notes: "", sets: sets)],
                         prs: [])
        }
        var later = set
        later.updatedAt = at.addingTimeInterval(1)
        #expect(!TrainSyncService.hasNewerSets(doc([set]), than: doc([set])))
        #expect(!TrainSyncService.hasNewerSets(doc([set]), than: doc([later])))
        #expect(TrainSyncService.hasNewerSets(doc([later]), than: doc([set])))
        #expect(TrainSyncService.hasNewerSets(doc([set]), than: doc([])))
    }

    /// Codex round 1, finding 4: Alex's workout, Demo data switched on mid-workout, a custom exercise made for it. Its
    /// POST is Alex's, ahead of the workout's PUT; demo's platform gets nothing; Demo data off, both go to Alex in order.
    @Test func aCustomExerciseMadeMidWorkoutFollowsTheWorkoutsOwner() async throws {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], debounce: Self.debounce)
        let outbox = rig.outbox
        let session = start(in: outbox)
        log(SessionFactory.add(MockTrain.bench, to: session, sets: 1, in: rig.store).orderedSets[0], reps: 5, in: session,
            outbox: outbox)
        await outbox.flush()
        #expect(alex.order == [.put])

        rig.switchTo(SideSwitch.demo)
        outbox.demoModeChanged(true)
        let custom = Exercise(slug: "landmine-press", name: "Landmine press", kind: .barbell, primaryMuscles: [.frontDelts],
                              equipment: ["barbell", "landmine"], loadType: .weight, isUnilateral: true, isCustom: true)
        let made = try #require(await rig.library.createExercise(custom, forSession: session.id))
        log(SessionFactory.add(made, to: session, sets: 1, in: rig.store).orderedSets[0], reps: 10, in: session, outbox: outbox)
        await outbox.flush()

        let queued = rig.store.pendingOps()
        #expect(queued.map(\.kind) == [.exercise, .put])
        #expect(queued.map(\.account) == [SideSwitch.alex, SideSwitch.alex])
        #expect(demo.order.isEmpty)

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        await outbox.flush()
        #expect(alex.order == [.put, .create, .put] && demo.order.isEmpty)
        #expect(alex.putDocuments.last?.exercises.map(\.exerciseId).contains(custom.id) == true)
        #expect(rig.store.pendingOps().isEmpty)
    }

    // MARK: Codex round 5

    private static let landmine = Exercise(slug: "landmine-press", name: "Landmine press", kind: .barbell,
                                           primaryMuscles: [.frontDelts], equipment: ["barbell", "landmine"],
                                           loadType: .weight, isUnilateral: true, isCustom: true)

    /// Codex round 5, finding 1: Alex opens the custom exercise form in a workout; Alex's session expires and the wipe
    /// parks the workout; the form's save lands while signed out; Sam signs in. Nothing of Alex's draft is in the library
    /// or the outbox, and no platform is asked.
    @Test func aCustomExerciseSavedAfterTheExpiryReachesNobody() async throws {
        let alex = SideTrainSource(.empty), sam = SideTrainSource(.empty)
        let binding = MaybeSignedIn([SideSwitch.alex: alex, SideSwitch.sam: sam], start: SideSwitch.alex)
        let store = TrainStore(inMemory: true), defaults = UserDefaults.isolated()
        let outbox = TrainSyncService(store: store, remote: { binding.source }, owner: { binding.owner },
                                      debounce: Self.debounce, monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in nil }
        let library = TrainLibrary(store: store, remote: { binding.source }, outbox: { outbox }, restore: false,
                                   defaults: defaults)
        // The form is open for this workout.
        let session = start(in: outbox)
        SessionFactory.add(MockTrain.bench, to: session, sets: 1, in: store)
        store.enqueue(.put, sessionID: session.id, account: SideSwitch.alex)
        let id = session.id

        // Alex's session expires: signed out, the wipe parks the workout.
        binding.owner = nil
        outbox.accountChanged()
        #expect(store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))

        // The form's save lands now.
        #expect(await library.createExercise(Self.landmine, forSession: id) == nil)

        // Sam signs in.
        binding.owner = SideSwitch.sam
        #expect(store.unpark(account: SideSwitch.sam) == 0)
        outbox.accountChanged()
        await outbox.flush()

        let custom = Self.landmine.id
        #expect(!library.exercises.contains { $0.id == custom } && !store.exercises().contains { $0.id == custom })
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<CachedExercise>()).allSatisfy { $0.id != custom })
        #expect(!store.pendingOps().contains { $0.sessionId == custom })
        #expect(sam.calls == 0 && alex.calls == 0)
    }

    /// Alex's finished workout with a custom exercise whose POST hadn't gone, parked by Alex's expiry. On disk.
    private func parkedWorkoutWithACustomExercise(on disk: StoreOnDisk) throws -> UUID {
        disk.store.cache(exercises: [Self.landmine])
        let s = SessionFactory.empty(in: disk.store)
        s.owner = SideSwitch.alex
        let sets = SessionFactory.add(MockTrain.bench, to: s, sets: 1, in: disk.store).orderedSets
            + SessionFactory.add(Self.landmine, to: s, sets: 1, in: disk.store).orderedSets
        for (set, reps) in zip(sets, [5, 10]) {
            set.reps = reps
            set.weightKg = 60
            set.completedAt = .now
        }
        s.status = .completed
        s.endedAt = .now
        s.pendingCompletion = true
        disk.store.enqueueAhead(.exercise, subject: Self.landmine.id, account: SideSwitch.alex)
        disk.store.enqueue(.put, sessionID: s.id, account: SideSwitch.alex)
        disk.store.enqueue(.complete, sessionID: s.id, bodyweightKg: 80, account: SideSwitch.alex)
        disk.store.save()
        try #require(disk.store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))
        return s.id
    }

    /// Codex round 5, finding 2: a read the wipe needs fails (here Sam's sign-out). It changes nothing and reports
    /// false, so the wipe stays owed: Alex's parked workout, its sets and its custom exercise are intact, and the next
    /// attempt keeps them too.
    @Test(arguments: [WipedTable.localSession, .pendingTrainOp, .cachedExercise])
    func aFailedReadLeavesTheParkedWorkoutIntact(_ table: WipedTable) throws {
        let disk = try StoreOnDisk()
        let id = try parkedWorkoutWithACustomExercise(on: disk)
        try disk.hide(table)

        #expect(!disk.store.wipe(AuthService.Wipe(reason: .user, account: SideSwitch.sam)), "owed")
        try disk.bringBack(table)
        disk.relaunch()
        try expectParked(id, on: disk)

        #expect(disk.store.wipe(AuthService.Wipe(reason: .user, account: SideSwitch.sam)))
        disk.relaunch()
        try expectParked(id, on: disk)
    }

    private func expectParked(_ id: UUID, on disk: StoreOnDisk, sourceLocation: SourceLocation = #_sourceLocation) throws {
        let context = ModelContext(disk.store.container)
        let session = try #require(try context.fetch(FetchDescriptor<LocalSession>()).first { $0.id == id },
                                   sourceLocation: sourceLocation)
        #expect(session.parkedFor == SideSwitch.alex && session.pendingCompletion, sourceLocation: sourceLocation)
        #expect(session.exercises.flatMap(\.sets).compactMap(\.reps).sorted() == [5, 10], sourceLocation: sourceLocation)
        let exercises = try context.fetch(FetchDescriptor<CachedExercise>()).filter { $0.id == Self.landmine.id }
        #expect(exercises.map(\.parkedFor) == [SideSwitch.alex], sourceLocation: sourceLocation)
        #expect(disk.store.session(id: id) == nil, "still hidden", sourceLocation: sourceLocation)
    }

    /// Codex round 5, finding 3: Alex signs in again. The unpark's one save fails (a full disk): the workout stays parked,
    /// in the file and in the app, with the marker that keeps a reset off it. Once it saves, the workout is back with its
    /// custom exercise's POST ahead of its PUT and COMPLETE, all Alex's.
    @Test func anUnparkRestoresTheExercisePostPutAndCompleteInOneSave() throws {
        let disk = try StoreOnDisk()
        let id = try parkedWorkoutWithACustomExercise(on: disk)
        #expect(disk.store.pendingOps().isEmpty)
        try disk.refuse("INSERT", on: .pendingTrainOp)

        #expect(disk.store.unpark(account: SideSwitch.alex) == 0)
        #expect(disk.store.session(id: id) == nil && disk.store.pendingOps().isEmpty)
        #expect(StoreReset.holdsParkedWork(store: disk.url))
        disk.relaunch()
        try expectParked(id, on: disk)

        try disk.allow("INSERT")
        disk.relaunch()
        #expect(disk.store.unpark(account: SideSwitch.alex) == 1)
        #expect(!StoreReset.holdsParkedWork(store: disk.url))
        disk.relaunch()
        let ops = try ModelContext(disk.store.container).fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
        #expect(ops.map(\.kind) == [.exercise, .put, .complete])
        #expect(ops.map(\.sessionId) == [Self.landmine.id, id, id])
        #expect(ops.map(\.account) == Array(repeating: SideSwitch.alex, count: 3))
        #expect(ops.last?.bodyweightKg == 80)
        let back = try #require(disk.store.session(id: id))
        #expect(back.parkedFor == nil && back.pendingCompletion)
        #expect(disk.store.exercises().contains { $0.id == Self.landmine.id })
    }

    // MARK: Codex round 6

    /// Codex round 6, finding 1: Alex opens the plan builder's custom exercise form (no workout), Alex's session expires,
    /// the save lands (while signed out, or once Sam is in), Sam signs in. Nothing of Alex's draft is in Sam's library or
    /// outbox, and no platform is asked.
    @Test(arguments: [false, true])
    func aPlanBuilderExerciseSavedAfterTheExpiryReachesNobody(_ landsAfterSamSignedIn: Bool) async throws {
        let alex = SideTrainSource(.empty), sam = SideTrainSource(.empty)
        let binding = MaybeSignedIn([SideSwitch.alex: alex, SideSwitch.sam: sam], start: SideSwitch.alex)
        let store = TrainStore(inMemory: true), defaults = UserDefaults.isolated()
        let outbox = TrainSyncService(store: store, remote: { binding.source }, owner: { binding.owner },
                                      debounce: Self.debounce, monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in nil }
        let library = TrainLibrary(store: store, remote: { binding.source }, outbox: { outbox }, restore: false,
                                   defaults: defaults)
        // The plan builder's form opens as Alex.
        let opened = library.exerciseBinding
        #expect(opened.owner == SideSwitch.alex)

        // Alex's session expires.
        binding.owner = nil
        outbox.accountChanged()
        #expect(store.wipe(AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)))

        func samSignsIn() {
            binding.owner = SideSwitch.sam
            _ = store.unpark(account: SideSwitch.sam)
            outbox.accountChanged()
        }
        if landsAfterSamSignedIn { samSignsIn() }
        // The form's save lands now.
        #expect(await library.createExercise(Self.landmine, openedAs: opened) == nil)
        if !landsAfterSamSignedIn { samSignsIn() }
        await outbox.flush()

        let custom = Self.landmine.id
        #expect(!library.exercises.contains { $0.id == custom } && !store.exercises().contains { $0.id == custom })
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<CachedExercise>()).allSatisfy { $0.id != custom })
        #expect(!store.pendingOps().contains { $0.sessionId == custom })
        #expect(sam.calls == 0 && alex.calls == 0)
    }

    /// Codex round 6, finding 2: Alex's expiry wipe fails on its outbox read, so it stays owed with Alex's workouts
    /// readable in the file. Demo data on: Train shows none of them (active workout, history, lookups), only Demo's own.
    @Test func demoShowsNoneOfAnAccountsWorkoutsWhileItsWipeIsOwed() throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let live = SessionFactory.empty(owner: SideSwitch.alex, in: store)
        let done = SessionFactory.empty(owner: SideSwitch.alex, in: store)
        done.status = .completed
        done.endedAt = .now
        let demo = SessionFactory.empty(owner: SideSwitch.demo, in: store)
        demo.status = .completed
        demo.endedAt = .now
        try #require(store.save())
        let ids = (live: live.id, done: done.id, demo: demo.id)

        // Alex's session expires; the wipe can't read the outbox, changes nothing, and stays owed.
        let wipe = AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)
        let ledger = WipeLedger(file: nil)
        ledger.begin(wipe, at: .now)
        try disk.hide(.pendingTrainOp)
        #expect(!store.wipe(wipe), "owed")
        try disk.bringBack(.pendingTrainOp)
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<LocalSession>()).count == 3, "still readable")

        // Demo data on (signed out after the expiry).
        store.readScope = {
            TrainStore.ReadScope.resolve(owed: ledger.entry, demo: true, account: nil, demoSessions: [])
        }
        #expect(store.activeSession() == nil)
        #expect(store.completedSessions().map(\.id) == [ids.demo])
        #expect(store.session(id: ids.live) == nil && store.session(id: ids.done) == nil)
        #expect(store.session(id: ids.demo) != nil)
    }

    // MARK: Codex round 7

    /// Codex round 7, finding 1: an older build uploaded the workout (`uploaded`) without recording where (`uploadedTo`
    /// nil). Discarded after `ownerRequired`, its DELETE carries the owner the quarantine settled (Alex's, on record) and
    /// goes to Alex. One nothing vouches for isn't discarded: it stays, quarantined for a claim, and nothing is sent.
    @Test func aMigratedUploadedWorkoutsDiscardQueuesAnOwnedDeleteThatReplays() async throws {
        try #require(Date.now >= TrainSyncService.ownerRequired, "after the cutoff")
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], debounce: Self.debounce)
        let outbox = rig.outbox
        let owned = SessionFactory.empty(owner: SideSwitch.alex, in: rig.store)
        let unowned = SessionFactory.empty(in: rig.store)
        for s in [owned, unowned] {
            s.uploaded = true
            s.uploadedTo = nil
        }
        try #require(rig.store.save())

        #expect(outbox.discard(owned) == .discarded)
        #expect(rig.store.storedSession(id: owned.id) == nil)
        let queued = rig.store.pendingOps()
        #expect(queued.map(\.kind) == [.delete] && queued.map(\.account) == [SideSwitch.alex])
        await outbox.flush()
        #expect(alex.order == [.discard] && demo.order.isEmpty)
        #expect(rig.store.pendingOps().isEmpty)

        #expect(outbox.discard(unowned) == .blocked)
        #expect(rig.store.storedSession(id: unowned.id) != nil)
        #expect(outbox.quarantinedCount == 1)
        await outbox.flush()
        #expect(alex.order == [.discard] && demo.order.isEmpty)
    }

    /// Codex round 7, finding 2: Alex's expiry wipe fails on its outbox read, so Alex's cached library, plans, session list
    /// and exercise histories stay in the file. Demo data on: the library shows none of them, at first display and after a
    /// refresh whose session list and history reads fail; only what Demo's platform answered.
    @Test func demoShowsNoneOfAnAccountsCachedLibraryWhileItsWipeIsOwed() async throws {
        let disk = try StoreOnDisk()
        let store: TrainStore = disk.store
        let alex = SideTrainSource(.demo), demo = SideTrainSource(.empty)
        let side = SideSwitch([SideSwitch.alex: alex, SideSwitch.demo: demo])
        let defaults = UserDefaults.isolated()
        let outbox = TrainSyncService(store: store, remote: { side.source }, owner: { side.owner }, debounce: Self.debounce,
                                      monitorsNetwork: false, defaults: defaults)
        outbox.gate = { _ in nil }

        // Alex's reads fill the cache: the library (and a custom exercise), the plans, the session list, a history.
        let asAlex = TrainLibrary(store: store, remote: { side.source }, outbox: { outbox }, restore: false, defaults: defaults)
        await asAlex.refresh()
        store.cache(exercises: [Self.landmine])
        _ = await asAlex.sessionsRead()
        let bench = MockTrain.bench.id
        _ = await asAlex.historyRead(for: bench)
        let alexSessions = try #require(store.document([SessionSummary].self, key: TrainLibrary.sessionsKey))
        let alexIDs = Set(alexSessions.map(\.id))
        try #require(!alexIDs.isEmpty && asAlex.cachedHistory(for: bench) != nil && asAlex.catalog != nil)

        // Alex's session expires; the wipe can't read the outbox, changes nothing, and stays owed.
        let wipe = AuthService.Wipe(reason: .sessionExpired, account: SideSwitch.alex)
        let ledger = WipeLedger(file: nil)
        ledger.begin(wipe, at: .now)
        try disk.hide(.pendingTrainOp)
        #expect(!store.wipe(wipe), "owed")
        try disk.bringBack(.pendingTrainOp)
        try #require(store.exercise(id: Self.landmine.id) != nil, "still readable")
        try #require(store.document([SessionSummary].self, key: TrainLibrary.sessionsKey) != nil, "still readable")

        // Demo data on (signed out after the expiry); Demo's session list and histories can't be read.
        side.owner = SideSwitch.demo
        outbox.demoModeChanged(true)
        store.readScope = {
            TrainStore.ReadScope.resolve(owed: ledger.entry, demo: true, account: nil, demoSessions: [])
        }
        demo.fail(.sessions, with: URLError(.timedOut))
        demo.fail(.history, with: URLError(.timedOut))
        let library = TrainLibrary(store: store, remote: { side.source }, outbox: { outbox }, restore: true, defaults: defaults)

        func showsNothingOfAlexs(_ moment: String) {
            #expect(!library.exercises.contains { $0.id == Self.landmine.id }, "picker, \(moment)")
            #expect(library.exercise(id: Self.landmine.id) == nil, "lookup, \(moment)")
            #expect(!library.cachedSessions().contains { alexIDs.contains($0.id) }, "history, \(moment)")
            #expect(library.cachedHistory(for: bench) == nil, "exercise history, \(moment)")
        }
        showsNothingOfAlexs("first display")
        #expect(library.catalog == nil && library.today == nil && library.exercises.isEmpty)

        await library.refresh()
        let read = await library.sessionsRead()
        let history = await library.historyRead(for: bench)
        showsNothingOfAlexs("after a refresh")
        #expect(read?.fresh == false && read?.value.contains { alexIDs.contains($0.id) } == false)
        #expect(history?.fresh == false && history?.value == nil)
        let demoIDs = Set(try await MockTrainSource(start: .empty).exercises().map(\.id))
        #expect(Set(library.exercises.map(\.id)).isSubset(of: demoIDs))
    }

    /// Sync details: the quarantined workouts and "Send to my account", offered for an account only.
    @Test(arguments: [false, true])
    func syncDetailsNamesTheUnownedWorkouts(_ demo: Bool) async {
        let g = MockDevicesStates.graph(demo: demo, clock: TestClock())
        #expect(g.details.unownedWorkoutsText == nil && !g.details.canClaimUnownedWorkouts)
        _ = await g.train.finish(SessionFactory.empty(in: g.store))
        #expect(g.details.unownedWorkouts == 1 && g.details.unownedWorkoutsText != nil)
        #expect(g.details.canClaimUnownedWorkouts == !demo)
        await g.details.claimUnownedWorkouts()
        #expect(g.details.unownedWorkouts == (demo ? 1 : 0))
    }

    @Test(arguments: [SideSwitch.alex, SideSwitch.demo])
    func theCoordinatorSavesTheOwnerWhenStarting(_ owner: String) throws {
        let rig = TrainSides([owner: SideTrainSource(.empty)], start: owner)
        let coordinator = TrainCoordinator(sync: rig.outbox, library: rig.library, liveActivities: false)
        coordinator.sessionLayout = { .list }
        coordinator.jumpToNext = { false }
        coordinator.startEmpty()

        let context = ModelContext(rig.store.container)
        let session = try #require(try context.fetch(FetchDescriptor<LocalSession>()).first)
        #expect(session.owner == owner)
        #expect(rig.outbox.demoSessionIDs.contains(session.id) == (owner == SideSwitch.demo))
    }
}

/// `SideSwitch` with a signed-out state: no binding, and no platform to answer.
private final class MaybeSignedIn: @unchecked Sendable {
    private let lock = NSLock()
    private var current: String?
    private let sources: [String: SideTrainSource]

    init(_ sources: [String: SideTrainSource], start: String?) {
        self.sources = sources
        current = start
    }

    var owner: String? {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }

    var source: TrainDataSource { lock.withLock { current.flatMap { sources[$0] } } ?? MockTrainSource(start: .empty) }
}
