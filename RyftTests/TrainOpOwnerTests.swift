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

    /// Codex round 1, finding 2: an older build sent an account's workout through demo's binding (Demo data on
    /// mid-workout), so `uploadedTo` is demo and its ops are tagged demo's. That's no owner. Listed by the account's
    /// platform (`train.sessions`), it's the account's: Demo data off keeps its ops, and the next pass sends one PUT with
    /// every local set, then COMPLETE, to the account. Unlisted, it's quarantined: Demo data off keeps its ops, nothing goes.
    @Test(arguments: [true, false])
    func aWorkoutAnOlderBuildSentToDemoIsTheAccountsOnlyWhenItsListed(_ listed: Bool) async throws {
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
        session.uploaded = true
        session.uploadedTo = SideSwitch.demo
        session.status = .completed
        session.endedAt = .now
        session.pendingCompletion = true
        rig.store.enqueue(.put, sessionID: session.id, account: SideSwitch.demo)
        rig.store.enqueue(.complete, sessionID: session.id, bodyweightKg: 81, account: SideSwitch.demo)
        if listed { rig.store.saveDocument([session.summary], key: TrainLibrary.sessionsKey) }
        #expect(outbox.owner(of: session) == nil)

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        // Inside the switch only the demo list counts: the ops stay as they were.
        #expect(rig.store.pendingOps().map(\.account) == [SideSwitch.demo, SideSwitch.demo])
        await outbox.flush()

        #expect(demo.calls == 0)
        if listed {
            #expect(alex.order == [.put, .complete])
            let sent = try #require(alex.putDocuments.first)
            #expect(sent.id == session.id && sent.exercises.flatMap(\.sets).map(\.reps) == [5, 6, 7])
            #expect(session.owner == SideSwitch.alex && !session.pendingCompletion)
            #expect(rig.store.pendingOps().isEmpty && outbox.quarantinedCount == 0)
        } else {
            #expect(alex.calls == 0)
            #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
            #expect(rig.store.pendingOps().map(\.account) == [SideSwitch.demo, SideSwitch.demo])
            #expect(session.owner == nil && outbox.quarantinedCount == 1 && outbox.pendingCount == 0)
        }
    }

    /// Codex round 1, finding 3: an older build's queue holds only the COMPLETE (its PUT went elsewhere or was dropped).
    /// Adopted for the account, a PUT of the final local sets goes ahead of it.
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
        rig.store.saveDocument([session.summary], key: TrainLibrary.sessionsKey)
        await outbox.flush()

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
