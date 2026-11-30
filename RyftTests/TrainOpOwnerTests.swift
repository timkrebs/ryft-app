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

    @Test func legacyOpsWaitForTheAccount() async {
        let alex = SideTrainSource(.empty), demo = SideTrainSource(.empty)
        let rig = TrainSides([SideSwitch.alex: alex, SideSwitch.demo: demo], start: SideSwitch.demo, debounce: Self.debounce)
        let outbox = rig.outbox
        let session = SessionFactory.empty(in: rig.store)
        #expect(session.owner == nil && outbox.owner(of: session) == nil)
        #expect(!outbox.demoSessionIDs.contains(session.id))
        #expect(await outbox.finish(session) == nil)
        await outbox.flush()
        #expect(demo.count(.put) == 0 && demo.count(.complete) == 0)
        #expect(rig.store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(rig.store.pendingOps().map(\.account) == [nil, nil])

        rig.switchTo(SideSwitch.alex)
        outbox.demoModeChanged(false)
        await outbox.flush()
        #expect(alex.count(.put) == 1 && alex.count(.complete) == 1)
        #expect(session.owner == nil && outbox.owner(of: session) == SideSwitch.alex)
        #expect(rig.store.pendingOps().isEmpty && !session.pendingCompletion)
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
