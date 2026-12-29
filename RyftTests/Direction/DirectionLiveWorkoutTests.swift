#if DEBUG
import Auth
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionLiveWorkoutTests {
    @Test func switchingAccountsDuringHealthExportPreventsTheWrite() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let health = MockHealthStore()
        let export = WorkoutHealthExport(health: health, defaults: rig.defaults, account: { rig.auth.accountID }, isDemo: { false })
        let owner = AccountBinding(rig.env)
        try #require(await export.turnOn(ifCurrent: { owner.isCurrent(in: rig.env) }))
        health.beforeWorkoutSave = {
            try await rig.switchToB()
            let account = try #require(rig.auth.accountID)
            rig.defaults.set(WorkoutHealthExport.Choice.on.rawValue, forKey: WorkoutHealthExport.keyPrefix + account)
        }
        let end = rig.clock.now()
        await export.save(sessionID: UUID(), start: end.addingTimeInterval(-120), end: end) { owner.isCurrent(in: rig.env) }
        #expect(!owner.isCurrent(in: rig.env) && export.isOn)
        #expect(health.savedWorkouts.isEmpty)
    }

    @Test func signingOutDuringHealthExportPreventsTheWriteBeforeTheAccountChanges() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true])
        let health = MockHealthStore()
        let export = WorkoutHealthExport(health: health, defaults: rig.defaults, account: { rig.auth.accountID }, isDemo: { false })
        let owner = AccountBinding(rig.env)
        try #require(await export.turnOn())
        let hold = Hold()
        defer { hold.open() }
        rig.auth.beforeSignOut = { await hold.wait() }
        var signOut: Task<Void, Never>?
        health.beforeWorkoutSave = {
            signOut = Task { await rig.auth.signOut() }
            try #require(await eventually { rig.auth.isLeaving })
        }
        let end = rig.clock.now()
        await export.save(sessionID: UUID(), start: end.addingTimeInterval(-120), end: end) {
            owner.isCurrent(in: rig.env) && !rig.auth.isLeaving
        }
        #expect(owner.isCurrent(in: rig.env) && rig.auth.isLeaving && export.isOn)
        #expect(health.savedWorkouts.isEmpty)
        hold.open()
        await signOut?.value
    }

    @Test(arguments: [false, true])
    func moreOffersDiscardOnlyWhenFinishIsIdle(finishing: Bool) async throws {
        let locale = Locale(identifier: "en")
        let data = DirectionWorkoutData(title: "Strength", exercises: [], currentID: nil, elapsed: { _ in 120 },
                                        heartRate: nil, volume: 0, checked: 1, allDone: false, finishing: finishing,
                                        rest: nil, sync: .saved)
        let page = DirectionWorkout(data: data, initialSheet: .more).directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let add = String(localized: "workout_add_exercise", table: "Direction", locale: locale)
            let discard = String(localized: "workout_discard", table: "Direction", locale: locale)
            try await window.wait("workout actions") { window.node(add, exactly: true) != nil }
            #expect((window.node(discard, exactly: true)?.isEnabled == true) == !finishing)
        }
    }

    @Test(arguments: ["de_DE", "en_US"])
    func keypadPreviewOffersAFullSizeCloseButton(language: String) async throws {
        let page = DirectionWorkoutFixtures.screen(keypad: true, locale: Locale(identifier: language))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let id = "direction.workout.keypad.close"
            try await window.wait(id) { node(id, in: window)?.isEnabled == true }
            let close = try #require(node(id, in: window))
            #expect(close.traits.contains(.button) && !close.label.isEmpty)
            #expect(close.frame.width >= 44 && close.frame.height >= 44)
        }
    }

    @Test func aPausedTimedWorkoutShowsPausedAndResume() async throws {
        let locale = Locale(identifier: "en_US")
        let page = DirectionWorkoutFixtures.screen(timed: true, paused: true).environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let paused = String(localized: "workout_paused", table: "Direction", locale: locale)
            let resume = String(localized: "workout_resume", table: "Direction", locale: locale)
            try await window.wait("paused workout controls") {
                window.nodes().contains { $0.identifier == "direction.workout.elapsed" && $0.label.contains(paused) }
                    && window.node(resume, exactly: true)?.traits.contains(.button) == true
            }
        }
    }

    @Test(arguments: ["Training", "", "Oberkörper A"])
    func germanEmptyWorkoutDisplaysTheDirectionTitle(storedTitle: String) async throws {
        let rig = Rig()
        rig.train.startEmpty()
        let controller = try #require(rig.train.live)
        defer { controller.stop() }
        controller.session.startedAt = rig.clock.now()
        // Simulate records created in German, older untitled records and named sessions.
        controller.session.title = storedTitle
        rig.store.save()
        let locale = Locale(identifier: "de_DE")
        let adapter = rig.adapter(controller, locale: locale)
        // Pinned, not looked up: the copy revision (2026-12-21) set the German default title to "Training".
        let expected = storedTitle == "Oberkörper A" ? storedTitle : "Training"
        if storedTitle == "Training" {
            // The stored German default and the German display title now coincide. Switching languages distinguishes them.
            #expect(rig.adapter(controller, locale: Locale(identifier: "en_GB")).data.title == "Workout")
        }
        let page = DirectionWorkout(data: adapter.data).environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("the German empty workout shows its title") {
                window.node(expected, exactly: true)?.traits.contains(.header) == true
            }
            #expect(node("direction.workout.addExercise", in: window) != nil)
        }
        #expect(rig.store.storedSession(id: controller.id)?.wire.title == storedTitle)
    }

    @Test func germanPlanNamedTrainingKeepsItsTitle() throws {
        let rig = Rig()
        let day = PlanDay(dayIndex: 0, name: "Training", exercises: [])
        rig.train.start(day: day)
        let controller = try #require(rig.train.live)
        defer { controller.stop() }
        let now = rig.clock.now()
        controller.session.startedAt = now
        let locale = Locale(identifier: "de_DE")
        let adapter = rig.adapter(controller, locale: locale)
        #expect(adapter.data.title == day.name)
        // In English a default-named session would read "Workout"; a plan called "Training" keeps its name.
        #expect(rig.adapter(controller, locale: Locale(identifier: "en_GB")).data.title == day.name)
        let summary = FinishSummary(sessionID: controller.id, completed: controller.session.wire)
        #expect(adapter.summary(summary, effort: nil, health: nil)?.title == day.name)

        let previous = LocalSession(title: day.name, startedAt: now.addingTimeInterval(-3600), planDayId: day.id)
        previous.owner = rig.owner.id
        previous.status = .completed
        previous.endedAt = now
        rig.store.insert(previous)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let options = DirectionLiveWorkoutStart(coordinator: rig.train, locale: locale, now: now, calendar: calendar) { true }
        #expect(options.data.last?.hasPrefix("Training · ") == true)
    }

    @Test func setsGhostVolumeAndNextExerciseUseTheSession() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        let exercise = try #require(controller.exercises.first)
        let set = try #require(exercise.orderedSets.first)
        exercise.lastTime = [.init(setIndex: 0, reps: 8, weightKg: 60, completedAt: rig.clock.now(), updatedAt: rig.clock.now())]
        set.weightKg = 62.5
        set.reps = 6
        set.completedAt = rig.clock.now()
        let warmup = try #require(exercise.orderedSets.last)
        warmup.isWarmup = true
        warmup.weightKg = 10
        warmup.reps = 5
        warmup.completedAt = rig.clock.now()
        let input = rig.adapter(controller).data
        #expect(input.current?.sets.first?.weight == 62.5 && input.current?.sets.first?.reps == 6)
        #expect(input.current?.sets.first?.checked == true && input.current?.lastWeight == 60 && input.current?.lastReps == 8)
        #expect(input.next?.title == MockTrain.ohp.name)
        #expect(input.volume == 375)
        let original = Volume.of(controller.session.wire, exercise: rig.train.library.exercise(id:))
        #expect(input.volume == original)
        #expect(input.heartRate == nil)
        #expect(input.elapsed(controller.session.startedAt.addingTimeInterval(1_458)) == 1_458)
        controller.stop()
    }

    @Test func controlsEditTheStoredSessionAndKeepItsRestAndActivity() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        let input = rig.adapter(controller)
        var selected: UUID?
        let action = input.actions { selected = $0 }
        let exercise = try #require(controller.exercises.first)
        let set = try #require(exercise.orderedSets.first)
        action.edit(set.id, .weight)
        #expect(controller.focus?.field == .kg)
        action.type("6")
        action.type("5")
        action.backspace()
        #expect(set.weightKg == 6)
        action.setWeight(60)
        action.step(1)
        #expect(set.weightKg == 62.5)
        action.nextField()
        #expect(controller.focus?.field == .reps)
        action.type("8")
        action.closeKeypad()
        action.check(set.id)
        #expect(set.reps == 8 && set.isCompleted)
        #expect(rig.liveActivity.next == controller.nextLabel())
        action.addSet(exercise.id)
        let added = try #require(exercise.orderedSets.last)
        #expect(exercise.sets.count == 4)
        action.deleteSet(added.id)
        #expect(exercise.sets.count == 3 && controller.session.deletedSetIDs.contains(added.id))
        action.notes(exercise.id, "Slow on the way down")
        action.setRest(exercise.id, 90)
        action.startRest()
        #expect(controller.rest.total == 90 && exercise.notes == "Slow on the way down")
        let restEnd = try #require(controller.rest.endsAt)
        action.adjustRest(15)
        #expect(controller.rest.endsAt == restEnd.addingTimeInterval(15))
        #expect(controller.session.restEndsAt == controller.rest.endsAt)
        action.skipRest()
        #expect(!controller.rest.isRunning && controller.session.restEndsAt == nil)
        action.pause()
        #expect(controller.phase == .paused)
        action.resume()
        #expect(controller.phase == .active)
        action.move([0], 2)
        #expect(controller.exercises.last?.id == exercise.id)
        action.remove(exercise.id)
        #expect(controller.exercises.count == 1)
        #expect(action.add([MockTrain.bench.id]) == 1)
        #expect(controller.exercises.last?.exerciseId == MockTrain.bench.id && selected == controller.exercises.first?.id)
        #expect(await action.create("Tempo press", .weight, "chest"))
        #expect(controller.exercises.last?.name == "Tempo press")
        #expect(rig.train.discard(controller) == .discarded)
        #expect(rig.train.live == nil && rig.store.storedSession(id: controller.id) == nil)
    }

    @Test func keypadNextMovesToTheNextFieldWithoutCheckingTheSet() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let exercise = try #require(controller.exercises.first)
        let first = try #require(exercise.orderedSets.first)
        let second = try #require(exercise.orderedSets.dropFirst().first)
        let last = try #require(exercise.orderedSets.last)
        let actions = rig.adapter(controller).actions { _ in }
        let checks = controller.setsChecked

        actions.edit(first.id, .weight)
        actions.setWeight(60)
        actions.step(-1)
        #expect(first.weightKg == 57.5)
        actions.step(1)
        actions.nextField()
        #expect(controller.focus?.setID == first.id && controller.focus?.field == .reps && first.weightKg == 60)
        actions.type("8")
        actions.nextField()
        #expect(controller.focus?.setID == second.id && controller.focus?.field == .kg)
        actions.edit(last.id, .reps)
        actions.nextField()
        #expect(controller.focus == nil)
        #expect(first.reps == 8 && controller.session.completedSetCount == 0)
        #expect(controller.setsChecked == checks && !controller.rest.isRunning && !controller.isAllDone)
    }

    @Test func replacingWithThePlanSwitchOffChangesOnlyTheSessionAndCanUndo() async throws {
        let rig = Rig()
        await rig.train.library.refresh()
        let plan = MockTrain.homeDumbbells
        rig.store.cache(plans: [plan])
        let day = try #require(plan.days.first)
        rig.train.start(day: day)
        let controller = try #require(rig.train.live)
        let row = try #require(controller.exercises.first)
        let actions = rig.adapter(controller).actions { _ in }
        let original = row.exerciseId
        try #require(rig.adapter(controller).data.current?.canChangePlan == true)
        actions.replace(row.id, MockTrain.inclineDB.id, false)
        try #require(await eventually { row.exerciseId == MockTrain.inclineDB.id && controller.undo != nil })
        #expect(controller.exercises.first?.id == row.id)
        #expect(controller.undo?.planSave == nil)
        #expect(rig.api.count("savePlan") == 0)
        #expect(rig.store.plan(id: plan.id)?.days.first?.exercises.first?.exerciseId == original)
        actions.undo()
        #expect(controller.exercises.first?.id == row.id && row.exerciseId == original)
        controller.stop()
    }

    enum JumpDuringReplace: CaseIterable { case none, away, awayAndBack }

    /// The revision is read at the tap and compared when Replace comes back, so a jump at any moment in between counts;
    /// the test awaits the adapter's own task, so nothing is left to run after the expectation.
    @Test("Review fix: a jump made while Replace waits stays, even away and back", arguments: JumpDuringReplace.allCases)
    func jumpDuringReplaceStays(jump: JumpDuringReplace) async throws {
        let rig = Rig()
        await rig.train.library.refresh()
        let plan = MockTrain.homeDumbbells
        rig.store.cache(plans: [plan])
        let day = try #require(plan.days.first)
        rig.train.start(day: day)
        let controller = try #require(rig.train.live)
        try #require(controller.exercises.count > 1)
        let row = controller.exercises[0], other = controller.exercises[1]
        var selected: UUID?
        var revision = 0
        let select: (UUID) -> Void = {
            selected = $0
            revision += 1
        }
        let adapter = rig.adapter(controller)
        let actions = adapter.actions(select: select, navigation: { revision })
        actions.show(row.id)
        // A done set: Replace keeps it and inserts a new row (`undo.inserted`), the one the screen used to jump to.
        actions.check(try #require(row.orderedSets.first).id)
        let replace = adapter.replace(row.id, with: MockTrain.inclineDB.id, alsoChangePlan: false, select: select,
                                      navigation: { revision })
        switch jump {
        case .none: break
        case .away: actions.show(other.id)
        case .awayAndBack:
            actions.show(other.id)
            actions.show(row.id)
        }
        await replace.value
        let inserted = try #require(controller.undo?.inserted)
        switch jump {
        case .none: #expect(selected == inserted)
        case .away: #expect(selected == other.id)
        case .awayAndBack: #expect(selected == row.id)
        }
        controller.stop()
    }

    @Test func aFinishedOfflineWorkoutRestoresFromTheStoreAndUploadsLater() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        let exercise = try #require(controller.exercises.first)
        let set = try #require(exercise.orderedSets.first)
        let actions = rig.adapter(controller).actions { _ in }
        actions.edit(set.id, .weight)
        actions.setWeight(60)
        actions.nextField()
        actions.type("8")
        actions.check(set.id)
        rig.api.faults["putSession"] = .init(.offline)
        await rig.train.sync.flush()
        #expect(!rig.train.sync.isOnline && rig.store.pendingOps().contains { $0.sessionId == controller.id })
        controller.stop()
        let restarted = TrainCoordinator(sync: rig.train.sync, library: rig.train.library, liveActivities: false, clock: rig.clock)
        restarted.resume()
        let restored = try #require(restarted.live)
        #expect(restored.id == controller.id && restored.exercises.first?.sets.first { $0.id == set.id }?.isCompleted == true)
        #expect(DirectionLiveWorkout.admits(restored, in: restarted))
        await restarted.finish(restored, export: rig.export)
        let answer = try #require(restarted.summary)
        #expect(answer.completed == nil && restored.session.pendingCompletion)
        let queued = rig.store.pendingOps().count
        await restarted.finish(restored, export: rig.export)
        #expect(rig.store.pendingOps().count == queued && restarted.summary?.id == answer.id)
        let adapter = DirectionWorkoutAdapter(controller: restored, library: restarted.library, locale: Locale(identifier: "en")) { true }
        #expect(adapter.summary(answer, effort: nil, health: nil)?.sets == 1)
        let history = restarted.library.cachedSessions(now: rig.clock.now(), showLocalCompletion: true)
        #expect(history.contains { $0.id == restored.id && $0.status == .completed && $0.setCount == 1 })
        #expect(restarted.library.cachedSessions().first { $0.id == restored.id }?.status == .inProgress)
        #expect(restored.session.wire.status == .inProgress)
        rig.api.faults["putSession"] = nil
        await restarted.sync.flush()
        #expect(rig.store.pendingOps().isEmpty && !restored.session.pendingCompletion)
        let served = try await rig.api.session(id: restored.id)
        #expect(served.status == .completed && served.exercises.flatMap(\.sets).first { $0.id == set.id }?.weightKg == 60)
        #expect(adapter.summary(answer, effort: nil, health: nil)?.sync == .saved)
    }

    @Test func relaunchOpensTheRunningWorkoutFromDisk() async throws {
        let disk = try StoreOnDisk()
        let first = Rig(store: disk.store)
        let controller = try await first.open()
        let set = try #require(controller.exercises.first?.orderedSets.first)
        let actions = first.adapter(controller).actions { _ in }
        actions.edit(set.id, .weight)
        actions.setWeight(60)
        actions.nextField()
        actions.type("8")
        actions.check(set.id)
        controller.stop()
        disk.relaunch()
        let second = Rig(store: disk.store)
        second.train.resume()
        let live = try #require(second.train.live)
        #expect(live !== controller && live.id == controller.id)
        #expect(second.adapter(live).data.current?.sets.first?.checked == true)
        #expect(second.adapter(live).data.volume == 480)
        #expect(disk.store.pendingOps().contains { $0.sessionId == live.id })
        live.stop()
    }

    @Test func accountChangeRejectsOldCallbacksAndNeverReplaysTheOldSet() async throws {
        let rig = Rig()
        let a = try await rig.open()
        let set = try #require(a.exercises.first?.orderedSets.first)
        let action = rig.adapter(a).actions { _ in }
        action.edit(set.id, .weight)
        action.setWeight(60)
        let puts = rig.api.count("putSession")
        rig.owner.id = "account-b"
        // Auth publishes B before the observer closes A's cover.
        #expect(!DirectionLiveWorkout.admits(a, in: rig.train))
        action.setWeight(99)
        #expect(action.add([MockTrain.bench.id]) == 0)
        #expect(rig.adapter(a).catalog(loading: false, offline: true).rows.isEmpty)
        #expect(set.weightKg == 60)
        rig.train.accountChanged()
        #expect(rig.train.live == nil)
        rig.train.resume()
        #expect(rig.train.active == nil && rig.train.live == nil)
        await rig.train.sync.flush()
        #expect(rig.api.count("putSession") == puts)
        #expect(rig.store.pendingOps().contains { $0.sessionId == a.id && $0.account == "account-a" })
        let id = a.id
        let replacement = AuthService.Wipe(reason: nil, account: "account-a", since: rig.clock.now())
        #expect(rig.store.wipe(replacement))
        #expect(rig.store.session(id: id) == nil)
        #expect(rig.store.storedSession(id: id) == nil)
        #expect(!rig.store.pendingOps().contains { $0.sessionId == id })
        await rig.train.sync.flush()
        #expect(rig.api.count("putSession") == puts)
    }

    @Test func consentAndRefusalLeaveTheNewestEditQueued() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        let set = try #require(controller.exercises.first?.orderedSets.first)
        let action = rig.adapter(controller).actions { _ in }
        action.edit(set.id, .weight)
        action.setWeight(60)
        rig.train.sync.gate = { _ in .gate(.consentRequired) }
        await rig.train.sync.flush()
        #expect(rig.api.count("putSession") == 0)
        #expect(rig.store.pendingOps().contains { $0.sessionId == controller.id })
        rig.train.sync.gate = { _ in nil }
        rig.api.faults["putSession"] = .init(.status(422, retryAfter: nil))
        await rig.train.sync.flush()
        #expect(rig.adapter(controller).syncState == .failed)
        action.setWeight(62.5)
        rig.api.faults["putSession"] = nil
        await rig.train.sync.flush()
        let saved = try await rig.api.session(id: controller.id)
        #expect(saved.exercises.flatMap(\.sets).first { $0.id == set.id }?.weightKg == 62.5)
        #expect(rig.adapter(controller).syncState == .saved)
        controller.stop()
    }

    @Test func repeatRefreshesOnlyExercisesAndPreservesThePlansError() async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)))
        _ = rig.previousWorkout([MockTrain.bench])
        rig.train.library.error = "Earlier failure"
        guard case .ready = await rig.startOptions().data.repeatLast() else {
            Issue.record("The exercise should resolve after one refresh")
            return
        }
        #expect(rig.api.count("exercises") == 1)
        #expect(rig.api.count("plans") == 0 && rig.api.count("planToday") == 0)
        #expect(rig.train.library.error == "Earlier failure")
    }

    @Test(arguments: [false, true])
    func openingDefersResumeUntilThePickerLeaves(activeBeforeOpen: Bool) async throws {
        let reads = StartReads()
        let rig = Rig(api: MockPlatformAPI(train: reads))
        defer {
            reads.plan.open()
            reads.history.open()
            rig.train.live?.stop()
        }
        let active = LocalSession(title: "In progress", startedAt: rig.clock.now())
        active.owner = rig.owner.id
        if activeBeforeOpen { rig.store.insert(active) }
        var resume: (() -> Void)?
        let page = DirectionWorkoutStart(data: rig.startOptions().data, leave: { resume = $0 }, close: {}).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            if !activeBeforeOpen {
                try await window.wait("Both opening reads started") { reads.plan.waiting == 1 && reads.history.waiting == 1 }
                rig.store.insert(active)
                reads.plan.open()
                reads.history.open()
            }
            try await window.wait("The sheet asks to leave") { resume != nil || rig.train.live != nil }
            #expect(rig.train.live == nil)
            let start = try #require(resume)
            start()
            #expect(rig.train.live?.id == active.id)
            #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 1)
        }
    }

    @Test func repeatDefersResumeWhenAWorkoutAppearsDuringTheRead() async throws {
        let reads = StartReads()
        reads.plan.open()
        reads.history.open()
        let rig = Rig(api: MockPlatformAPI(train: reads))
        defer {
            reads.detail.open()
            rig.train.live?.stop()
        }
        let now = rig.clock.now()
        let previous = TrainSession(title: "Earlier", startedAt: now.addingTimeInterval(-3600), endedAt: now, status: .completed, exercises: [])
        reads.previous = previous
        reads.sessions = [SessionSummary(previous)]
        let options = rig.startOptions()
        _ = await options.data.onOpen(false)
        var resume: (() -> Void)?
        let task = Task {
            if case .ready(let action) = await options.data.repeatLast() { resume = action }
        }
        try #require(await eventually { reads.detail.waiting == 1 })
        let active = LocalSession(title: "In progress", startedAt: now)
        active.owner = rig.owner.id
        rig.store.insert(active)
        reads.detail.open()
        await task.value
        let start = try #require(resume, "Repeat should hand resume to the picker")
        #expect(rig.train.live == nil)
        start()
        #expect(rig.train.live?.id == active.id)
        #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 1)
    }

    @Test func repeatWithArchivedExerciseShouldNotSilentlyDropIt() async throws {
        var archived = MockTrain.bench
        archived.archived = true
        let store = TrainStore(inMemory: true)
        store.cache(exercises: [archived, MockTrain.squat])
        let rig = Rig(store: store)
        defer { rig.train.live?.stop() }
        let previous = rig.previousWorkout([archived, MockTrain.squat])
        let bench = try #require(previous.orderedExercises.first)
        let squat = try #require(previous.orderedExercises.last)
        bench.orderedSets[0].isWarmup = true
        for (index, set) in (bench.orderedSets + squat.orderedSets).enumerated() {
            set.reps = 10 - index
            set.weightKg = 40 + Double(index) * 5
            set.completedAt = rig.clock.now()
            set.updatedAt = rig.clock.now()
        }
        store.save()
        let original = previous.wire
        try #require(rig.train.library.exercise(id: archived.id)?.archived == true)
        #expect(!rig.train.library.exercises.contains { $0.id == archived.id })
        let options = rig.startOptions()
        try #require(options.data.last != nil)
        guard case .ready(let start) = await options.data.repeatLast() else {
            Issue.record("Expected a complete repeat")
            return
        }
        start()
        try #require(await eventually { rig.train.live != nil })
        let live = try #require(rig.train.live)
        #expect(live.id != previous.id)
        #expect(store.session(id: previous.id)?.wire == original)
        #expect(live.exercises.map(\.exerciseId) == [archived.id, MockTrain.squat.id])
        #expect(live.exercises.map(\.position) == [0, 1])
        #expect(live.exercises.map(\.sets.count) == [2, 3])
        #expect(live.exercises.map(\.lastTime) == [Array(original.exercises[0].sets.dropFirst()), original.exercises[1].sets])
        #expect(rig.api.count("exercises") == 0)
    }

    @Test func automaticOpenHonoursRetryAfterUntilTryAgain() async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)))
        let env = AppEnvironment.test(clock: rig.clock)
        defer {
            withExtendedLifetime(env) {}
            rig.train.live?.stop()
        }
        env.reads.seed([.train: ResourceState(retryNotBefore: rig.clock.now().addingTimeInterval(300))])
        rig.train.library.reads = env.reads
        let options = rig.startOptions()
        guard case .unavailable = await options.data.onOpen(false) else {
            Issue.record("A held history read cannot confirm an empty history")
            return
        }
        #expect(rig.api.count("sessions") == 0)
        let page = LoadingStart(options: options).environment(\.locale, options.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("Automatic opening respects the hold") { window.node("Try again") != nil }
            #expect(rig.api.count("sessions") == 0 && rig.train.live == nil)
            try #require(window.node("Try again")?.activate() == true)
            try await window.wait("Explicit retry confirms empty history") { window.node("Try again") == nil }
            #expect(rig.train.live == nil && rig.store.activeSession() == nil)
            try await tap("direction.workout.startEmpty", in: window)
            try #require(await eventually { rig.train.live != nil })
            #expect(rig.api.count("sessions") == 1)
        }
    }

    @Test(arguments: [false, true])
    func activeWorkoutWaitsForPickerDismissal(repeating: Bool) async throws {
        let rig = Rig()
        defer { rig.train.live?.stop() }
        _ = rig.previousWorkout([MockTrain.bench])
        let data = rig.startOptions().data
        let active = LocalSession(title: "In progress", startedAt: rig.clock.now())
        active.owner = rig.owner.id
        rig.store.insert(active)
        let resume: () -> Void
        if repeating {
            guard case .ready(let action) = await data.repeatLast() else {
                Issue.record("Repeat must defer the resume until dismissal")
                return
            }
            resume = action
        } else {
            guard case .resume(let action) = await data.onOpen(false) else {
                Issue.record("Open must defer the resume until dismissal")
                return
            }
            resume = action
        }
        #expect(rig.train.live == nil)
        resume()
        #expect(rig.train.live?.id == active.id)
        #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 2)
    }

    @Test(arguments: [false, true])
    func repeatUsesResolvedExercisesAfterCacheRemoval(startWithout: Bool) async throws {
        var archived = MockTrain.bench
        archived.archived = true
        let store = TrainStore(inMemory: true)
        store.cache(exercises: [archived, MockTrain.squat])
        let rig = Rig(store: store, connectivity: .preview(online: false))
        defer { rig.train.live?.stop() }
        let previous = rig.previousWorkout([archived, MockTrain.squat] + (startWithout ? [MockTrain.row] : []))
        let start: () -> Void
        switch await rig.startOptions().data.repeatLast() {
        case .ready(let action) where !startWithout: start = action
        case .missing(let names, let action) where startWithout:
            #expect(names == [MockTrain.row.name])
            start = action
        default:
            Issue.record("Expected a deferred repeat decision")
            return
        }
        let cached = try #require(store.context.fetch(FetchDescriptor<CachedExercise>()).first { $0.id == archived.id })
        store.context.delete(cached)
        store.save()
        try #require(rig.train.library.exercise(id: archived.id) == nil)
        #expect(store.activeSession() == nil)
        start()
        let live = try #require(rig.train.live)
        #expect(live.session.title == previous.title)
        #expect(live.exercises.map(\.exerciseId) == [archived.id, MockTrain.squat.id])
        #expect(live.exercises.map(\.sets.count) == [3, 3])
    }

    @Test func repeatExposesLoadingAndOneAccessibleMessageWithMissingNames() async throws {
        let gate = JournalTestGate()
        defer { gate.open() }
        let data = DirectionWorkoutStartData(plan: nil, last: "Upper body", startPlan: {}, repeatLast: {
            await gate.wait()
            return .missing(names: ["Bench press", "Barbell row"], startWithout: {})
        }, startEmpty: {}, onOpen: { _ in .choices })
        let page = DirectionWorkoutStart(data: data, close: {}).directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let id = "direction.workout.repeatLast"
            try await tap(id, in: window)
            try await window.wait("Repeat exposes progress to VoiceOver") { node(id, in: window)?.value == "Loading" }
            gate.open()
            try await window.wait("The focus target includes the message and both names") {
                window.nodes().contains {
                    $0.label.contains("Couldn’t load these exercises.") && $0.label.contains("Bench press") && $0.label.contains("Barbell row")
                }
            }
        }
    }

    @Test func missingExerciseAfterRefreshRequiresAnExplicitDecision() async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)))
        defer { rig.train.live?.stop() }
        let missing = Exercise(slug: "", name: "Tempo press", kind: .barbell, primaryMuscles: [.chest], isCustom: true)
        let previous = rig.previousWorkout([MockTrain.squat, missing, MockTrain.bench])
        let original = previous.wire
        rig.train.library.error = "Existing Plans error"
        let options = rig.startOptions()
        let page = LoadingStart(options: options).environment(\.locale, options.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await tap("direction.workout.repeatLast", in: window)
            try await window.wait("Repeat finishes checking the catalog") {
                rig.train.live != nil || window.node("Start without them") != nil
            }
            #expect(rig.api.count("exercises") == 1)
            #expect(rig.api.count("plans") == 0)
            #expect(rig.train.library.error == "Existing Plans error")
            #expect(rig.train.library.exercise(id: missing.id) == nil)
            #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 1)
            #expect(rig.store.activeSession() == nil)
            #expect(rig.store.pendingOps().isEmpty && rig.api.count("putSession") == 0)
            #expect(window.nodes().contains { $0.label.contains(missing.name) })
            #expect(window.node("Try again")?.isEnabled == true)
            try #require(window.node("Start without them")?.activate() == true)
            try #require(await eventually { rig.train.live != nil })
            #expect(rig.train.live?.exercises.map(\.exerciseId) == [MockTrain.squat.id, MockTrain.bench.id])
            #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 2)
            #expect(rig.store.session(id: previous.id)?.wire == original)
        }
    }

    @Test func consecutiveImmediateRepeatRetriesStartExactlyOnce() async throws {
        var attempts = 0
        var starts = 0
        let data = DirectionWorkoutStartData(plan: nil, last: "Workout A", startPlan: {}, repeatLast: {
            attempts += 1
            if attempts < 4 { return .unavailable }
            return .ready(start: { starts += 1 })
        }, startEmpty: {}, onOpen: { _ in .choices })
        let page = DirectionWorkoutStart(data: data, close: {}).directionPresented().environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await tap("direction.workout.repeatLast", in: window)
            for attempt in 1 ... 3 {
                try await window.wait("Each failed attempt enables its own retry") {
                    attempts == attempt && window.node("Try again")?.isEnabled == true
                }
                #expect(starts == 0)
                try #require(window.node("Try again")?.activate() == true)
            }
            try await window.wait("The last retry starts the workout") { starts == 1 }
            #expect(attempts == 4)
        }
    }

    enum RepeatDecision: CaseIterable {
        case retryMissing, retryUnavailable, startWithout, removedBeforeRetry, removedBeforeStartWithout, historyBeforeDetail
    }

    @Test(arguments: RepeatDecision.allCases)
    func repeatPromptKeepsTheTappedWorkout(_ decision: RepeatDecision) async throws {
        let reads = StartReads()
        reads.plan.open()
        reads.history.open()
        let rig = Rig(api: MockPlatformAPI(train: reads))
        defer {
            reads.detail.open()
            rig.train.live?.stop()
        }
        let now = rig.clock.now()
        let missing = Exercise(slug: "", name: "Tempo press", kind: .barbell, primaryMuscles: [.chest], isCustom: true)
        rig.store.cache(exercises: [MockTrain.bench, MockTrain.squat])
        let tapped = TrainSession(title: "Workout A", startedAt: now.addingTimeInterval(-7200), endedAt: now.addingTimeInterval(-5400),
                                  status: .completed, exercises: [SessionExercise(exerciseId: MockTrain.bench.id, position: 0, sets: []),
                                                                  SessionExercise(exerciseId: missing.id, position: 1, sets: [])])
        reads.previous = tapped
        reads.sessions = [SessionSummary(tapped)]
        _ = await rig.train.library.sessionsRead(now: now)
        if decision == .retryUnavailable { rig.api.faults["session"] = .init(.timeout, times: 1) }
        if decision != .historyBeforeDetail { reads.detail.open() }
        let removed = decision == .removedBeforeRetry || decision == .removedBeforeStartWithout
        let omit = decision == .startWithout || decision == .removedBeforeStartWithout
        let options = rig.startOptions()
        var latest: String?
        let page = LoadingStart(options: options, historyChanged: { latest = $0 }).environment(\.locale, options.locale).presentedRoot()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let repeatID = "direction.workout.repeatLast"
            try await window.wait("A is offered") { node(repeatID, in: window)?.label.contains(tapped.title) == true }
            try await tap(repeatID, in: window)
            if decision == .historyBeforeDetail {
                try await window.wait("A's detail is pending") { reads.detail.waiting == 1 }
            } else {
                try await window.wait("A needs a decision") { window.node("Try again")?.isEnabled == true }
            }

            let newer = rig.previousWorkout([MockTrain.squat])
            newer.title = "Workout B"
            reads.sessions = removed ? [] : [SessionSummary(tapped)]
            _ = await rig.train.library.sessionsRead(now: now)
            try await window.wait("The picker received newer history") { latest?.contains(newer.title) == true }
            reads.detail.open()
            try await window.wait("A's prompt is still visible") { window.node("Try again")?.isEnabled == true }
            if !omit { rig.store.cache(exercises: [missing]) }
            try #require(window.node(omit ? "Start without them" : "Try again")?.activate() == true)
            try await window.wait("The decision starts a workout or returns to choices") {
                rig.train.live != nil || node(repeatID, in: window)?.isEnabled == true
            }
            if removed {
                #expect(rig.train.live == nil)
                #expect(node(repeatID, in: window)?.label.contains(newer.title) == true)
            } else {
                #expect(rig.train.live?.session.title == tapped.title)
                let expected = omit ? [MockTrain.bench.id] : [MockTrain.bench.id, missing.id]
                #expect(rig.train.live?.exercises.map(\.exerciseId) == expected)
            }
        }
    }

    @Test func offlineWithCompleteCacheOffersAndRepeatsThePreviousWorkout() async throws {
        let store = TrainStore(inMemory: true)
        store.cache(exercises: [MockTrain.bench, MockTrain.row])
        let rig = Rig(store: store, connectivity: .preview(online: false))
        defer { rig.train.live?.stop() }
        let previous = rig.previousWorkout([MockTrain.bench, MockTrain.row])
        let options = rig.startOptions()
        try #require(!rig.train.sync.isOnline)
        guard case .choices = await options.data.onOpen(false) else {
            Issue.record("Offline history should be available")
            return
        }
        try #require(options.data.last?.contains(previous.title) == true)
        guard case .ready(let start) = await options.data.repeatLast() else {
            Issue.record("Expected a complete repeat")
            return
        }
        start()
        try #require(await eventually { rig.train.live != nil })
        let live = try #require(rig.train.live)
        #expect(live.exercises.map(\.exerciseId) == [MockTrain.bench.id, MockTrain.row.id])
        #expect(live.exercises.map(\.sets.count) == [3, 3])
        #expect(["planToday", "sessions", "session", "exercises"].allSatisfy { rig.api.count($0) == 0 })
    }

    @Test(arguments: [false, true])
    func unavailableStartReadsNeverAuthorizeAnAutomaticEmptyWorkout(offline: Bool) async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)), connectivity: .preview(online: !offline))
        defer { rig.train.live?.stop() }
        rig.api.faults["planToday"] = .init(.timeout)
        rig.api.faults["sessions"] = .init(.offline)
        let data = rig.startOptions().data
        try #require(!data.hasChoices)
        guard case .unavailable = await data.onOpen(false) else {
            Issue.record("Unavailable reads must keep the sheet open without starting an empty workout")
            return
        }
        #expect(rig.api.count("planToday") == (offline ? 0 : 1))
        #expect(rig.api.count("sessions") == (offline ? 0 : 1))
        #expect(rig.store.activeSession() == nil)
        data.startEmpty()
        #expect(rig.train.live?.exercises.isEmpty == true)
    }

    @Test func retryAfterFailedStartReadsShowsRecoveredHistory() async throws {
        let reads = StartReads()
        reads.plan.open()
        reads.history.open()
        let rig = Rig(api: MockPlatformAPI(train: reads))
        defer { rig.train.live?.stop() }
        rig.api.faults["planToday"] = .init(.offline)
        rig.api.faults["sessions"] = .init(.timeout)
        let options = rig.startOptions()
        let page = LoadingStart(options: options).environment(\.locale, options.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("opening reads have finished") {
                rig.train.live != nil || window.node("Try again") != nil
            }
            #expect(rig.store.activeSession() == nil)
            #expect(node("direction.workout.startEmpty", in: window)?.isEnabled == true)
            rig.api.faults["planToday"] = nil
            rig.api.faults["sessions"] = nil
            let previous = TrainSession(title: "Recovered workout", startedAt: rig.clock.now().addingTimeInterval(-3600),
                                        endedAt: rig.clock.now(), status: .completed, exercises: [])
            reads.sessions = [SessionSummary(previous)]
            try #require(window.node("Try again")?.activate() == true)
            try await window.wait("Repeat Last returns after Retry") {
                node("direction.workout.repeatLast", in: window)?.label.contains(previous.title) == true
            }
            #expect(rig.store.activeSession() == nil)
        }
    }

    @Test func confirmedEmptyPlanAndHistoryWaitForAnExplicitStart() async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)))
        defer { rig.train.live?.stop() }
        let options = rig.startOptions()
        let page = LoadingStart(options: options).environment(\.locale, options.locale)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("The plan and history were requested") {
                rig.api.count("planToday") == 1 && rig.api.count("sessions") == 1
            }
            #expect(rig.train.live == nil && rig.store.activeSession() == nil)
            try await tap("direction.workout.startEmpty", in: window)
            try #require(await eventually { rig.train.live != nil })
            #expect(rig.train.live?.exercises.isEmpty == true)
            #expect(try rig.store.context.fetchCount(FetchDescriptor<LocalSession>()) == 1)
        }
    }

    enum DuringRepeat: CaseIterable { case doubleTap, close, switchAccount, startAnotherWorkout }

    private final class Presentation {
        var open = true
    }

    @Test(arguments: DuringRepeat.allCases)
    func lateRepeatAnswerRespectsPresentationAccountAndActiveWorkout(_ event: DuringRepeat) async throws {
        let reads = StartReads()
        reads.plan.open()
        reads.history.open()
        let bench = MockTrain.bench
        let store = TrainStore(inMemory: true)
        store.cache(exercises: [bench])
        let rig = Rig(store: store, api: MockPlatformAPI(train: reads))
        defer {
            reads.detail.open()
            rig.train.live?.stop()
        }
        let now = rig.clock.now()
        let previous = TrainSession(title: "Earlier workout", startedAt: now.addingTimeInterval(-3600), endedAt: now, status: .completed,
                                    exercises: [SessionExercise(exerciseId: bench.id, position: 0, sets: [])])
        reads.sessions = [SessionSummary(previous)]
        reads.previous = previous
        guard case .choices = await rig.startOptions().data.onOpen(false) else {
            Issue.record("Expected the previous workout")
            return
        }

        // Hold the presentation until each async decision and any resulting start have finished.
        weak var pending: Presentation?
        do {
            let presentation = Presentation()
            pending = presentation
            let data = rig.startOptions { presentation.open }.data
            try #require(data.last != nil)
            for _ in 0..<(event == .doubleTap ? 2 : 1) {
                Task {
                    if case .ready(let start) = await data.repeatLast() { start() }
                }
            }
        }
        try #require(await eventually { reads.detail.waiting > 0 })
        #expect(rig.store.activeSession() == nil)
        switch event {
        case .doubleTap: break
        case .close: pending?.open = false
        case .switchAccount:
            rig.owner.id = "account-b"
            rig.train.accountChanged()
        case .startAnotherWorkout:
            rig.train.startEmpty()
            rig.train.live?.stop()
            rig.train.close()
        }
        let existing = rig.store.activeSession()?.id
        reads.detail.open()
        try #require(await eventually { pending == nil })
        #expect(rig.api.count("session") == 1)
        let stored = try rig.store.context.fetch(FetchDescriptor<LocalSession>())
        switch event {
        case .doubleTap:
            #expect(stored.count == 1)
            #expect(rig.train.live?.exercises.map(\.exerciseId) == [bench.id])
        case .close, .switchAccount:
            #expect(stored.isEmpty && rig.train.live == nil)
            #expect(rig.store.pendingOps().isEmpty)
        case .startAnotherWorkout:
            #expect(stored.count == 1)
            #expect(existing != nil && rig.train.live?.id == existing)
        }
    }

    @Test func planRepeatAndEmptyOptionsUseTheExistingStarts() async throws {
        let rig = Rig()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let options = DirectionLiveWorkoutStart(coordinator: rig.train, locale: Locale(identifier: "en"), now: rig.clock.now(),
                                               calendar: calendar) { true }
        #expect(options.data.plan == nil)
        await rig.train.library.refresh()
        let today = try #require(rig.train.library.today)
        rig.store.saveDocument(today, key: "train.today", at: rig.clock.now())
        let estimate = SessionEstimate.minutes(for: today.day.exercises)
        try #require(options.data.plan?.contains("about \(estimate) min") == true)
        options.data.startPlan()
        let planned = try #require(rig.train.live)
        #expect(planned.session.planDayId == rig.train.library.today?.day.id)
        rig.train.discard(planned)

        let previous = LocalSession(title: "Earlier workout", startedAt: rig.clock.now().addingTimeInterval(-3600))
        previous.owner = rig.owner.id
        previous.status = .completed
        previous.endedAt = rig.clock.now()
        rig.store.insert(previous)
        try #require(options.data.last != nil)
        guard case .ready(let start) = await options.data.repeatLast() else {
            Issue.record("Expected a complete repeat")
            return
        }
        start()
        try #require(await eventually { rig.train.live?.session.title == previous.title })
        let repeated = try #require(rig.train.live)
        #expect(repeated.id != previous.id)
        rig.train.discard(repeated)
        options.data.startEmpty()
        #expect(rig.train.live?.exercises.isEmpty == true)
        rig.train.live?.stop()
    }

    @Test func quickAddAndSelectActivityBothOpenStartOptionsWithHistory() async throws {
        let api = MockPlatformAPI(train: MockTrainSource(start: .empty))
        let rig = DirectionLiveHostedTests.Rig(api: api, extraFlags: [.trainEnabled: true], isolatedTrain: true)
        let previousTitle = "Earlier workout"
        defer { rig.train.live?.stop() }
        try #require(await eventually { rig.auth.isSignedIn })
        try seedPreviousWorkout(in: rig, title: previousTitle)
        await rig.screens.onboarding.check()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            let repeatLast = "direction.workout.repeatLast"
            let startEmpty = "direction.workout.startEmpty"
            try await tap("direction.quick-add", in: window)
            try await tap("direction.quick.start", in: window)
            try await window.wait("Quick Add opens Start workout in the presented cover") {
                guard let nodes = window.presentedNodes() else { return false }
                return nodes.contains { $0.identifier == repeatLast && $0.isEnabled && $0.label.contains(previousTitle) }
                    && nodes.contains { $0.identifier == startEmpty && $0.isEnabled }
            }
            #expect(node("direction.workout.startPlan", in: window) == nil)
            #expect(!rig.train.showsStart && rig.train.live == nil)
            try await tap("direction.workout.sheet.close", in: window)
            let strength = "direction.activity.\(Sport.strength.rawValue)"
            try await window.wait("Close returns to Select activity") {
                node(startEmpty, in: window) == nil && node(strength, in: window)?.isEnabled == true
            }
            try await tap(strength, in: window)
            try await window.wait("Select activity offers the previous workout") {
                node(repeatLast, in: window)?.label.contains(previousTitle) == true && node(startEmpty, in: window)?.isEnabled == true
            }
            try await tap(startEmpty, in: window)
            try await window.wait("New workout starts a live workout") { rig.train.live != nil }
            let controller = try #require(rig.train.live)
            #expect(controller.exercises.isEmpty)
            #expect(DirectionLiveWorkout.admits(controller, in: rig.train))
            try await window.wait("Direction workout cover") {
                guard let cover = window.presentedView else { return false }
                return window.nodes(in: cover).contains { $0.identifier == "direction.workout.minimise" }
            }
        }
    }

    @Test(arguments: [true, false])
    func startOptionsSkipThePreviousAccountsLocalHistory(owned: Bool) async throws {
        let rig = Rig(api: MockPlatformAPI(train: MockTrainSource(start: .empty)))
        let previous = LocalSession(title: "Account A workout", startedAt: rig.clock.now().addingTimeInterval(-3600))
        previous.owner = owned ? rig.owner.id : nil
        previous.status = .completed
        previous.endedAt = rig.clock.now()
        rig.store.insert(previous)
        SessionFactory.add(MockTrain.bench, to: previous, in: rig.store)
        rig.store.save()
        let now = rig.clock.now()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let options = DirectionLiveWorkoutStart(coordinator: rig.train, locale: Locale(identifier: "en"), now: now, calendar: calendar) { true }
        #expect((options.data.last?.contains(previous.title) == true) == owned)

        rig.owner.id = "account-b"
        rig.train.accountChanged()
        try #require(rig.store.session(id: previous.id) != nil)
        let current = options.data
        #expect(current.last == nil)
        if case .choices = await current.onOpen(false) { Issue.record("Previous account's history was offered") }
    }

    @Test(arguments: [true, false])
    func startShowsEmptyAndCloseWhilePlanAndHistoryLoad(hasHistory: Bool) async throws {
        let reads = StartReads()
        let rig = Rig(api: MockPlatformAPI(train: reads))
        defer {
            reads.plan.open()
            reads.history.open()
            rig.train.live?.stop()
        }
        let now = rig.clock.now()
        if hasHistory {
            let remote = TrainSession(title: "Previous workout", startedAt: now.addingTimeInterval(-3600),
                                      endedAt: now, status: .completed, exercises: [])
            reads.sessions = [SessionSummary(remote)]
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let options = DirectionLiveWorkoutStart(coordinator: rig.train, locale: Locale(identifier: "en"),
                                               now: now, calendar: calendar) { true }
        try await HostedWindow.run(width: 393, height: 852, LoadingStart(options: options)) { window in
            try await window.wait("both reads are in flight and the empty start is available") {
                reads.plan.waiting == 1 && reads.history.waiting == 1
                    && node("direction.workout.startEmpty", in: window)?.isEnabled == true
                    && node("direction.workout.dismissStart", in: window)?.isEnabled == true
            }
            #expect(node("direction.workout.repeatLast", in: window) == nil)
            #expect(rig.train.live == nil)
            reads.history.open()
            if hasHistory {
                try await window.wait("the platform workout appears before today's plan answers") {
                    node("direction.workout.repeatLast", in: window)?.label.contains("Previous workout") == true
                }
                #expect(reads.plan.waiting == 1)
                #expect(rig.train.live == nil)
                try await tap("direction.workout.startEmpty", in: window)
            }
            reads.plan.open()
            if !hasHistory {
                #expect(rig.train.live == nil)
                try await tap("direction.workout.startEmpty", in: window)
            }
            try #require(await eventually { rig.train.live != nil })
            #expect(rig.train.live?.exercises.isEmpty == true)
        }
    }

    @Test(arguments: ["picker", "more", "start"])
    func switchingAccountsClosesWorkoutSheets(sheet: String) async throws {
        let api = MockPlatformAPI(train: MockTrainSource(start: .empty))
        let rig = DirectionLiveHostedTests.Rig(api: api, extraFlags: [.trainEnabled: true], isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        let previousTitle = "Account A workout"
        try seedPreviousWorkout(in: rig, title: previousTitle)
        try await rig.withWindow(DirectionLiveRoot()) { window in
            let anchor: String
            if sheet == "start" {
                try await tap("direction.quick-add", in: window)
                try await tap("direction.quick.start", in: window)
                anchor = "direction.workout.repeatLast"
            } else {
                rig.train.startEmpty()
                rig.train.live?.session.title = previousTitle
                try await tap(sheet == "more" ? "direction.workout.more" : "direction.workout.addExercise", in: window)
                anchor = sheet == "more" ? "direction.workout.more.discard" : "direction.workout.searchExercises"
            }
            try await window.wait("the previous account's workout sheet is open") {
                if sheet == "picker" { return field(anchor, in: window) != nil }
                return node(anchor, in: window) != nil
            }
            let calls = api.count("putSession")
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the new account has no workout sheet") {
                rig.auth.accountID == next.user.id.uuidString && rig.train.live == nil
                    && window.presentedView == nil && !window.nodes().contains { $0.label.contains(previousTitle) }
            }
            await rig.train.sync.flush()
            #expect(api.count("putSession") == calls)
        }
    }

    @Test func endingAnEmptyWorkoutOffersDiscardAndKeepGoingWithoutSave() async throws {
        let page = DirectionWorkoutFixtures.screen(empty: true, sheet: .finish)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("empty finish actions") { node("direction.workout.discardEmpty", in: window)?.isEnabled == true }
            #expect(node("direction.workout.confirmFinish", in: window) == nil)
            try await tap("direction.workout.keepGoing", in: window)
            try await window.wait("Keep going returns to the empty workout") { node("direction.workout.addExercise", in: window) != nil }
        }
    }

    @Test func moreContainsOnlyTheDrawnActions() async throws {
        let page = DirectionWorkoutFixtures.screen(sheet: .more)
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let prefix = "direction.workout.more."
            let expected = Set(["picker", "reorder", "discard", "replace", "notes", "exerciseRest", "remove"])
            try await window.wait("the exercise menu is visible") { node(prefix + "discard", in: window) != nil }
            let rows = window.nodes().filter { $0.traits.contains(.button) && $0.identifier?.hasPrefix(prefix) == true }
            #expect(Set(rows.compactMap { $0.identifier.map { String($0.dropFirst(prefix.count)) } }) == expected)
            let count = window.nodes().filter { $0.traits.contains(.button) }.count
            #expect(count == expected.count + 1)
        }
    }

    @Test func anUnmatchedSearchPrefillsTheCustomExercise() async throws {
        let page = DirectionWorkoutFixtures.screen(sheet: .picker, catalog: .init())
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await tap("direction.workout.customExercise", in: window)
            try await window.wait("the custom name is prefilled") { field("direction.workout.customName", in: window)?.text == "Landmine press" }
        }
    }

    @Test func aFailedAddKeepsTheWholeSelection() async throws {
        let source = MockTrainSource(start: .empty)
        let rig = Rig(api: MockPlatformAPI(train: source))
        var archived = try await source.createExercise(.init(slug: "tempo-bench-press", name: "Bench press (tempo)", kind: .dumbbell,
                                                            primaryMuscles: [.chest], loadType: .weight, isCustom: true))
        let controller = try await rig.open()
        defer { controller.stop() }
        let adapter = rig.adapter(controller)
        let catalog = PickerRead(adapter: adapter)
        let bench = MockTrain.bench.id
        let benchRow = "direction.workout.exercise.\(bench.uuidString)"
        let archivedRow = "direction.workout.exercise.\(archived.id.uuidString)"
        var acceptsAdd = false
        var actions = adapter.actions { _ in }
        let add = actions.add
        actions.add = { acceptsAdd ? add($0) : 0 }
        let query = "Bench press"
        let page = RefreshedPicker(read: catalog, initialQuery: query, initialSelection: [bench, archived.id], actions: actions)
            .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await tap("direction.workout.confirmExercises", in: window)
            try await window.wait("the Add sheet keeps its selection and shows the failure") {
                node("direction.workout.addFailed", in: window) != nil
                    && node(benchRow, in: window)?.isSelected == true && node(archivedRow, in: window)?.isSelected == true
                    && field("direction.workout.searchExercises", in: window)?.text == query
            }
            #expect(controller.exercises.count == 2)
            archived.archived = true
            _ = try await source.createExercise(archived)
            await catalog.refresh()
            try await window.wait("the archived exercise leaves the selection and only Bench press is counted") {
                node(archivedRow, in: window) == nil && node(benchRow, in: window)?.isSelected == true
                    && node("direction.workout.confirmExercises", in: window)?.label == "Add exercise"
                    && field("direction.workout.searchExercises", in: window)?.text == query
            }
            acceptsAdd = true
            try await tap("direction.workout.confirmExercises", in: window)
            try await window.wait("the picker closes after adding Bench press") {
                node("direction.workout.confirmExercises", in: window) == nil && controller.exercises.count == 3
            }
            #expect(controller.exercises.last?.exerciseId == bench)
        }
    }

    @Test func addingWithStaleIDsSkipsThemAndAddsTheSurvivingExercisesInOrder() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        var selected: UUID?
        let actions = rig.adapter(controller).actions { selected = $0 }
        let missing = UUID()
        let count = controller.exercises.count
        #expect(actions.add([missing]) == 0)
        #expect(controller.exercises.count == count && selected == nil)
        #expect(actions.add([MockTrain.inclineDB.id, missing, MockTrain.squat.id]) == 2)
        let added = Array(controller.exercises.dropFirst(count))
        #expect(added.map(\.exerciseId) == [MockTrain.inclineDB.id, MockTrain.squat.id])
        #expect(selected == controller.exercises.first?.id)
    }

    @Test func failedLibraryRefreshKeepsTheSearchAndSavedRows() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let adapter = rig.adapter(controller)
        let benchID = "direction.workout.exercise.\(MockTrain.bench.id.uuidString)"
        let searchID = "direction.workout.searchExercises"
        let noticeID = "direction.workout.catalogNotice"
        let catalog = PickerRead(adapter: adapter)
        try await HostedWindow.run(width: 393, height: 852, RefreshedPicker(read: catalog)) { window in
            // UIKit can mount the search field after SwiftUI exposes the saved row.
            try await window.wait("the search field shows Bench and the saved row is visible") {
                node(benchID, in: window) != nil && field(searchID, in: window)?.text == "Bench"
            }
            #expect(node(noticeID, in: window) == nil)
            rig.api.faults["exercises"] = .init(.status(422, retryAfter: nil))
            try await tap(benchID, in: window)
            await catalog.refresh()
            try await window.wait("the failed read keeps the search and selected exercise") {
                node(noticeID, in: window) != nil && field(searchID, in: window)?.text == "Bench"
                    && node(benchID, in: window)?.isSelected == true
            }
        }
    }

    @MainActor @Observable
    fileprivate final class PickerRead {
        let adapter: DirectionWorkoutAdapter
        var failed = false

        init(adapter: DirectionWorkoutAdapter) { self.adapter = adapter }

        func refresh() async { failed = await adapter.refreshCatalog() }
    }

    private struct RefreshedPicker: View {
        let read: PickerRead
        var initialQuery = "Bench"
        var initialSelection: [UUID] = []
        var actions = DirectionWorkoutActions()

        var body: some View {
            DirectionWorkout(data: read.adapter.data, catalog: read.adapter.catalog(loading: false, offline: false, refreshFailed: read.failed),
                             actions: actions, initialSheet: .picker, initialQuery: initialQuery, initialSelection: initialSelection)
                .directionPresented()
        }
    }

    private struct LoadingStart: View {
        let options: DirectionLiveWorkoutStart
        var historyChanged: ((String?) -> Void)?

        var body: some View {
            let data = options.data
            DirectionWorkoutStart(data: data, close: {})
                .onChange(of: data.last) { _, last in historyChanged?(last) }
                .directionPresented()
        }
    }

    @MainActor
    private final class StartReads: TrainDataSource {
        let plan = JournalTestGate()
        let history = JournalTestGate()
        let detail = JournalTestGate()
        var previous: TrainSession?
        var sessions: [SessionSummary] = []
        private let source = MockTrainSource(start: .empty)

        func planToday() async throws -> PlanToday? {
            await plan.wait()
            return nil
        }

        func sessions(from: Date, to: Date) async throws -> [SessionSummary] {
            await history.wait()
            return sessions.filter { (from...to).contains($0.startedAt) }
        }

        func exercises() async throws -> [Exercise] { try await source.exercises() }
        func createExercise(_ e: Exercise) async throws -> Exercise { try await source.createExercise(e) }
        func exerciseHistory(id: UUID) async throws -> ExerciseHistory { try await source.exerciseHistory(id: id) }
        func plans() async throws -> PlansOverview { try await source.plans() }
        func plan(id: UUID) async throws -> Plan { try await source.plan(id: id) }
        func savePlan(_ p: Plan) async throws -> Plan { try await source.savePlan(p) }
        func deletePlan(id: UUID) async throws { try await source.deletePlan(id: id) }
        func enroll(planID: UUID) async throws -> Enrollment { try await source.enroll(planID: planID) }
        func pauseEnrollment() async throws { try await source.pauseEnrollment() }
        func session(id: UUID) async throws -> TrainSession {
            guard let previous, id == previous.id else { return try await source.session(id: id) }
            await detail.wait()
            return previous
        }
        func putSession(_ s: TrainSession) async throws -> SessionPutResult { try await source.putSession(s) }
        func completeSession(id: UUID, _ body: SessionComplete) async throws -> TrainSession { try await source.completeSession(id: id, body) }
        func deleteSession(id: UUID) async throws { try await source.deleteSession(id: id) }
    }

    @Test func addingFromTheSavedLibraryQueuesTheEditAndARefusalLetsTheNextSessionUpload() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        rig.api.faults["putSession"] = .init(.offline)
        await rig.train.sync.flush()
        try #require(!rig.train.sync.isOnline)
        let adapter = rig.adapter(controller)
        let catalog = adapter.catalog(loading: false, offline: true)
        try #require(catalog.offline && catalog.rows.contains { $0.id == MockTrain.inclineDB.id })
        let actions = adapter.actions { _ in }
        #expect(actions.add([MockTrain.inclineDB.id]) == 1)
        let added = try #require(controller.exercises.last)
        #expect(rig.store.pendingOps().contains { $0.sessionId == controller.id && $0.account == rig.owner.id })

        let next = LocalSession(title: "Next queued workout", startedAt: rig.clock.now())
        next.owner = rig.owner.id
        rig.store.insert(next)
        rig.train.sync.sessionChanged(next)
        rig.api.faults["putSession"] = .init(.status(422, retryAfter: nil), times: 1)
        await rig.train.sync.flush()
        #expect(adapter.syncState == .failed)
        #expect(try await rig.api.session(id: next.id).title == next.title)

        actions.notes(added.id, "Newer offline edit")
        await rig.train.sync.flush()
        let served = try await rig.api.session(id: controller.id)
        #expect(served.exercises.last?.exerciseId == MockTrain.inclineDB.id)
        #expect(served.exercises.last?.notes == "Newer offline edit")
        #expect(rig.store.pendingOps().isEmpty)
    }

    @Test func checkingTheLastSetShowsActualCountsAndKeepsAddReachable() async throws {
        let api = MockPlatformAPI(train: MockTrainSource(start: .empty))
        let rig = DirectionLiveHostedTests.Rig(api: api, extraFlags: [.trainEnabled: true], isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        await rig.train.library.refresh()
        let locale = Locale(identifier: "en_US")
        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, locale)) { window in
            rig.train.startEmpty()
            let controller = try #require(rig.train.live)
            defer { controller.stop() }
            try await window.wait("the empty workout is visible") { node("direction.workout.addExercise", in: window) != nil }
            try expectVolumeOnly(in: window)
            let exercise = try #require(controller.add(MockTrain.bench))
            let sets = exercise.orderedSets
            try await window.wait("the set card is visible") { node("direction.workout.addSet", in: window) != nil }
            try expectVolumeOnly(in: window)
            for set in sets.dropLast() { controller.toggleCheck(set, in: exercise) }
            try await window.wait("rest is visible after the penultimate set") { node("direction.workout.skipRest", in: window) != nil }
            #expect(node("direction.workout.allSetsDone", in: window) == nil)
            let last = try #require(sets.last)
            controller.toggleCheck(last, in: exercise)
            try await window.wait("the last set reveals the workout count") {
                node("direction.workout.allSetsDone", in: window)?.label.contains("1 exercise · 3 sets") == true
            }
            try await tap("direction.workout.addAfterCompletion", in: window)
            try await tap("direction.workout.exercise.\(MockTrain.squat.id.uuidString)", in: window)
            try await tap("direction.workout.confirmExercises", in: window)
            try await window.wait("the added exercise leaves the workout with open sets") {
                controller.exercises.count == 2 && !controller.isAllDone
            }
        }
    }

    private func expectVolumeOnly(in window: HostedWindow) throws {
        let nodes = window.presentedNodes() ?? window.nodes()
        try #require(nodes.contains { $0.identifier == "direction.workout.volume" })
        let heartRate = DirectionWorkoutFormat.text("workout_heart_rate", locale: Locale(identifier: "en_US"))
        #expect(!nodes.contains { $0.label.contains(heartRate) })
    }

    private enum PickerFrame: String, CaseIterable {
        case add = "231-2196"
        case replace = "231-2397"
        case loading = "231-2577"
        case noResults = "231-2735"
        case offline = "231-2875"

        @ViewBuilder func view(locale: Locale) -> some View {
            switch self {
            case .add: DirectionWorkoutFixtures.screen(sheet: .picker, locale: locale)
            case .replace:
                let names = locale.language.languageCode?.identifier == "de"
                    ? ["Schrägbankdrücken", "Kurzhantel-Bankdrücken", "Liegestütz", "Kniebeuge", "Langhantelrudern"]
                    : ["Incline bench press", "Dumbbell bench press", "Push-up", "Back squat", "Barbell row"]
                let muscles = locale.language.languageCode?.identifier == "de" ? ["Brust", "Beine", "Oberer Rücken"] : ["Chest", "Legs", "Upper back"]
                let rows = names.enumerated().map { index, name in
                    DirectionWorkoutChoice(id: UUID(), title: name, detail: muscles[max(0, index - 2)], similarRank: index < 3 ? index : nil)
                }
                DirectionWorkoutFixtures.screen(sheet: .replace, catalog: .init(rows: rows), locale: locale)
            case .loading: DirectionWorkoutFixtures.screen(sheet: .picker, catalog: .init(loading: true), locale: locale)
            case .noResults: DirectionWorkoutFixtures.screen(sheet: .picker, catalog: .init(), locale: locale)
            case .offline: DirectionWorkoutFixtures.screen(offline: true, sheet: .picker, locale: locale)
            }
        }
    }

    nonisolated private static let shotsFolder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("build/scratch/u1-shots", isDirectory: true)

    @Test(.enabled(if: FileManager.default.fileExists(atPath: shotsFolder.appendingPathComponent("enabled").path)),
          arguments: PickerFrame.allCases, ["en", "de"])
    private func capturePickerStates(_ frame: PickerFrame, language: String) async throws {
        let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
        let content = frame.view(locale: locale).environment(\.locale, locale)
        let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
        try await HostedWindow.run(width: 393, height: 852, deviceInsets: insets, content) { window in
            try await window.waitForTransitions()
            try await window.settle()
            window.window.layoutIfNeeded()
            let bounds = window.window.bounds
            let actual = window.host.view.safeAreaInsets
            try #require(abs(actual.top - insets.top) < 1 && abs(actual.bottom - insets.bottom) < 1)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            format.opaque = true
            let shot = UIGraphicsImageRenderer(bounds: bounds, format: format).image { _ in
                window.window.drawHierarchy(in: bounds, afterScreenUpdates: true)
            }
            let png = try #require(shot.pngData())
            try png.write(to: Self.shotsFolder.appendingPathComponent("\(frame.rawValue)-\(language)-hosted.png"), options: .atomic)
        }
    }

    private func seedPreviousWorkout(in rig: DirectionLiveHostedTests.Rig, title: String = "Earlier workout") throws {
        let owner = try #require(rig.auth.accountID)
        let previous = LocalSession(title: title, startedAt: rig.clock.now().addingTimeInterval(-3600))
        previous.owner = owner
        previous.status = .completed
        previous.endedAt = rig.clock.now()
        rig.train.sync.store.insert(previous)
    }

    @Test func finishingFromTheCoverShowsSummaryThenTheTrainWorkout() async throws {
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.trainEnabled: true], isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        await rig.train.library.refresh()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await window.wait("the Direction tabs can present a workout") {
                window.nodes().contains { $0.identifier == "direction.tab.today" }
            }
            rig.train.startEmpty()
            let controller = try #require(rig.train.live)
            controller.session.title = "Strength before work"
            controller.session.startedAt = rig.clock.now()
            let exercise = try #require(controller.add(MockTrain.bench))
            for set in exercise.orderedSets {
                controller.edit(set, .kg)
                controller.setWeight(60)
                controller.nextField()
                controller.type("8")
                controller.toggleCheck(set, in: exercise)
            }
            try #require(controller.isAllDone && DirectionLiveWorkout.admits(controller, in: rig.train))
            try await window.wait("the Direction workout cover is presented") {
                window.presentedNodes()?.contains { $0.identifier == "direction.workout.minimise" } == true
            }
            try await tap("direction.workout.finish", in: window)
            try await tap("direction.workout.confirmFinish", in: window)
            let summary = String(localized: "workout_summary", table: "Direction")
            try await window.wait("the finished workout summary is in the cover") {
                rig.train.summary?.id == controller.id
                    && window.presentedNodes()?.contains { $0.label == summary && $0.traits.contains(.header) } == true
            }
            try await tap("direction.workout.done", in: window)
            try await window.wait("Train is selected and the finished session is visible") {
                window.presentedView == nil && rig.state.selectedTab == .strain
                    && window.nodes().contains { $0.label.contains("Strength before work") }
            }
        }
        #expect(rig.train.live == nil && rig.train.summary == nil)
    }

    @Test(arguments: [true, false])
    func homeScreenQuickActionUsesTheLatchedCover(direction: Bool) async throws {
        let rig = DirectionLiveHostedTests.Rig(direction: direction, extraFlags: [.trainEnabled: true], isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        try await rig.withWindow(AppLaunchRoot(flags: rig.env.flags)) { window in
            let saved = (WorkoutLauncher.hasAccount, WorkoutLauncher.isRestoring, WorkoutLauncher.tabsVisible)
            defer {
                WorkoutLauncher.hasAccount = saved.0
                WorkoutLauncher.isRestoring = saved.1
                if !saved.2 { WorkoutLauncher.tabsDisappeared() }
                WorkoutLauncher.discardPending()
            }
            WorkoutLauncher.hasAccount = { rig.auth.isSignedIn }
            WorkoutLauncher.isRestoring = { rig.auth.isRestoring }
            let todayTab = direction ? "direction.tab.today" : "tab.today"
            try await window.wait("the app's tabs are ready for a shortcut") {
                WorkoutLauncher.tabsVisible && window.nodes().contains { $0.identifier == todayTab }
            }
            let shortcut = UIApplicationShortcutItem(type: WorkoutLauncher.startType, localizedTitle: "Start workout")
            #expect(WorkoutLauncher.handle(shortcut, coordinator: rig.train))
            try #require(await eventually { rig.train.live != nil })
            let directionControl = "direction.workout.minimise"
            let legacyControl = "session.finish"
            let expected = direction ? directionControl : legacyControl
            let other = direction ? legacyControl : directionControl
            try await window.wait("the latched workout cover appears") {
                window.presentedNodes()?.contains { $0.identifier == expected } == true
            }
            #expect(window.presentedNodes()?.contains { $0.identifier == other } == false)
        }
        rig.train.live?.stop()
    }

    @Test("T3: a running workout is reachable on all four tabs without the start flag and never follows an account switch")
    func runningPillFollowsTabsAndRejectsAnOldAccount() async throws {
        let rig = DirectionLiveHostedTests.Rig(isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        let owner = AccountBinding(rig.env)
        let locale = Locale(identifier: "en_US")
        rig.train.startEmpty()
        let controller = try #require(rig.train.live)
        defer { controller.stop() }
        controller.session.title = "Upper A"
        controller.session.startedAt = rig.clock.now().addingTimeInterval(-1458)
        rig.train.sync.store.save()
        #expect(DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: locale) == nil)
        rig.train.close()
        let stale = try #require(DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: locale))
        let identifier = "direction.workout.runningPill"
        try await rig.withWindow(DirectionLiveTabs().directionPresented().environment(\.locale, locale)) { window in
            for tab in DirectionTab.allCases {
                rig.state.selectedTab = tab.appTab
                try await window.wait("pill on \(tab.rawValue)") {
                    node("direction.tab.\(tab.rawValue)", in: window)?.isSelected == true
                        && node(identifier, in: window)?.label == "Workout in progress, Upper A, 24:18."
                }
                #expect(node(identifier, in: window)?.traits.contains(.button) == true)
            }
            let next = Session.preview(id: UUID())
            rig.client.emit(.signedIn, next)
            try await window.wait("the other account cannot see the previous workout") {
                rig.auth.accountID == next.user.id.uuidString && node(identifier, in: window) == nil
            }
            #expect(DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: locale) == nil)
            #expect(DirectionLiveWorkout.pill(train: rig.train, owner: AccountBinding(rig.env), env: rig.env, locale: locale) == nil)
            stale.resume()
            #expect(rig.train.live == nil)
        }
    }

    @Test func signingOutImmediatelyRevokesTheRunningPill() async throws {
        let rig = DirectionLiveHostedTests.Rig(isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        let owner = AccountBinding(rig.env)
        let locale = Locale(identifier: "de_DE")
        rig.train.startEmpty()
        rig.train.live?.stop()
        rig.train.close()
        let input = try #require(DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: locale))
        let hold = Hold()
        defer { hold.open() }
        rig.auth.beforeSignOut = { await hold.wait() }
        let signOut = Task { await rig.auth.signOut() }
        try #require(await eventually { rig.auth.isLeaving })
        #expect(DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: locale) == nil)
        input.resume()
        #expect(rig.train.live == nil)
        hold.open()
        await signOut.value
        #expect(DirectionLiveWorkout.pill(train: rig.train, owner: AccountBinding(rig.env), env: rig.env, locale: locale) == nil)
    }

    @Test("T3: the pill stays hidden during opening, the cover, discard, summary and finish")
    func runningPillRespectsOpeningAndSessionEnd() async throws {
        let rig = DirectionLiveHostedTests.Rig(isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        let owner = AccountBinding(rig.env)
        func pill() -> DirectionWorkoutPill.Input? {
            DirectionLiveWorkout.pill(train: rig.train, owner: owner, env: rig.env, locale: Locale(identifier: "en"))
        }
        rig.train.showsStart = true
        rig.train.startEmpty()
        try #require(rig.train.opening != nil && rig.train.live == nil && rig.train.active != nil)
        #expect(pill() == nil)
        let deadline = rig.clock.now().addingTimeInterval(0.45)
        try #require(await eventually { rig.clock.pendingDeadlines.contains(deadline) })
        rig.clock.advance(by: .milliseconds(450))
        try #require(await eventually { rig.train.live != nil })
        let first = try #require(rig.train.live)
        #expect(pill() == nil)
        #expect(rig.train.discard(first) == .discarded)
        #expect(pill() == nil)
        rig.train.startEmpty()
        let second = try #require(rig.train.live)
        let exercise = try #require(second.add(MockTrain.bench))
        let set = try #require(exercise.orderedSets.first)
        set.reps = 8
        set.weightKg = 60
        second.toggleCheck(set, in: exercise)
        second.stop()
        rig.train.close()
        let running = try #require(pill())
        running.resume()
        let resumed = try #require(rig.train.live)
        #expect(resumed.id == second.id && pill() == nil)
        let export = WorkoutHealthExport(health: MockHealthStore(), defaults: .standard, account: { owner.account }, isDemo: { true })
        await rig.train.finish(resumed, export: export)
        #expect(rig.train.summary != nil && pill() == nil)
        rig.train.summaryDone()
        #expect(rig.train.active == nil && pill() == nil)
    }

    @Test func addedConfirmationExpiresOnInjectedDelay() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let adapter = rig.adapter(controller)
        let delay = TestClock()
        let page = DirectionWorkout(data: adapter.data, catalog: adapter.catalog(loading: false, offline: false),
                                    actions: adapter.actions { _ in }, initialSheet: .picker, initialSelection: [MockTrain.squat.id],
                                    confirmationDelay: { try await delay.sleep(for: .seconds(3)) })
            .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await tap("direction.workout.confirmExercises", in: window)
            let id = "direction.workout.addedConfirmation"
            try await window.wait("one confirmed addition") { node(id, in: window)?.label == "1 exercise added" && delay.pendingSleeps == 1 }
            delay.advance(by: .seconds(3))
            try await window.wait("confirmation dismissed") { node(id, in: window) == nil }
        }
    }

    @Test func workoutCopyUsesEnglishAndGerman() {
        let english = Locale(identifier: "en")
        let german = Locale(identifier: "de")
        #expect(DirectionWorkoutFormat.text("workout_empty_session", locale: english) == "New workout")
        #expect(DirectionWorkoutFormat.text("workout_empty_session", locale: german) == "Freies Training")
        #expect(DirectionWorkoutFormat.text("workout_start_empty", locale: english) == "Start from scratch")
        #expect(DirectionWorkoutFormat.text("workout_start_empty", locale: german) == "Freies Training starten")
        #expect(DirectionWorkoutFormat.text("workout_repeat", locale: english) == "Repeat last workout")
        #expect(DirectionWorkoutFormat.text("workout_repeat", locale: german) == "Letztes Training wiederholen")
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: english) == "Finish workout?")
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: german) == "Training beenden?")
        #expect(DirectionWorkoutFormat.text("workout_last_time", locale: german, "Übung 2 von 5", "62,5", 8)
                == "Übung 2 von 5 · zuletzt 62,5 kg × 8")
        #expect(DirectionWorkoutFormat.number(62.5, locale: german) == "62,5")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: english, 1) == "1 exercise added")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: english, 2) == "2 exercises added")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: german, 1) == "1 Übung hinzugefügt")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: german, 2) == "2 Übungen hinzugefügt")
        #expect(DirectionWorkoutFormat.text("workout_running_label", locale: german, "Kraft", "24:18") == "Training läuft, Kraft, 24:18.")
        #expect(DirectionWorkoutFormat.addTitle(1, locale: english) == "Add exercise")
        #expect(DirectionWorkoutFormat.addTitle(2, locale: english) == "Add 2 exercises")
        #expect(DirectionWorkoutFormat.addTitle(1, locale: german) == "Übung hinzufügen")
        #expect(DirectionWorkoutFormat.addTitle(2, locale: german) == "2 Übungen hinzufügen")
        #expect(DirectionWorkoutFormat.counts(exercises: 5, sets: 14, locale: english) == "5 exercises · 14 sets")
        #expect(DirectionWorkoutFormat.counts(exercises: 1, sets: 1, locale: german) == "1 Übung · 1 Satz")
        #expect(DirectionWorkoutFormat.counts(exercises: 5, sets: 14, locale: german) == "5 Übungen · 14 Sätze")
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
    }

    private func field(_ id: String, in window: HostedWindow) -> UITextField? {
        guard let root = window.presentedView ?? window.host.view else { return nil }
        _ = window.nodes(in: root)
        func find(_ view: UIView) -> UITextField? {
            if let field = view as? UITextField, field.accessibilityIdentifier == id { return field }
            return view.subviews.lazy.compactMap(find).first
        }
        return find(root)
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try #require(node(id, in: window)?.activate() == true)
    }

    @MainActor final class Rig {
        final class Owner {
            var id = "account-a"
        }

        let owner = Owner()
        let api: MockPlatformAPI
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_768_435_200))
        let store: TrainStore
        let train: TrainCoordinator
        let export: WorkoutHealthExport
        let liveActivity = WorkoutActivitySpy()

        init(store: TrainStore? = nil, api: MockPlatformAPI = MockPlatformAPI(train: MockTrainSource()),
             connectivity: ConnectivityMonitor? = nil) {
            let store = store ?? TrainStore(inMemory: true)
            self.store = store
            self.api = api
            let defaults = UserDefaults(suiteName: "direction.workout.\(UUID().uuidString)") ?? .standard
            let sync = TrainSyncService(store: store, remote: { [api] in api }, owner: { [owner] in owner.id },
                                        monitorsNetwork: connectivity != nil, connectivity: connectivity, defaults: defaults, clock: clock)
            sync.gate = { _ in nil }
            let library = TrainLibrary(store: store, remote: { [api] in api }, outbox: { sync }, defaults: defaults)
            train = TrainCoordinator(sync: sync, library: library, clock: clock, liveActivity: liveActivity)
            train.sessionLayout = { .list }
            export = WorkoutHealthExport(health: MockHealthStore(), defaults: defaults, account: { [owner] in owner.id }, isDemo: { false })
        }

        func startOptions(now: Date? = nil, isCurrent: @escaping () -> Bool = { true }) -> DirectionLiveWorkoutStart {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            return DirectionLiveWorkoutStart(coordinator: train, locale: Locale(identifier: "en_US"),
                                             now: now ?? clock.now(), calendar: calendar, isCurrent: isCurrent)
        }

        func previousWorkout(_ exercises: [Exercise]) -> LocalSession {
            let previous = LocalSession(title: "Earlier workout", startedAt: clock.now().addingTimeInterval(-3600))
            previous.owner = owner.id
            previous.status = .completed
            previous.endedAt = clock.now()
            store.insert(previous)
            for exercise in exercises { SessionFactory.add(exercise, to: previous, in: store) }
            store.save()
            return previous
        }

        func open() async throws -> SessionController {
            await train.library.refresh()
            train.startEmpty()
            let controller = try #require(train.live)
            controller.session.startedAt = clock.now().addingTimeInterval(-120)
            controller.add(MockTrain.bench)
            controller.add(MockTrain.ohp)
            return controller
        }

        func adapter(_ controller: SessionController, locale: Locale = Locale(identifier: "en")) -> DirectionWorkoutAdapter {
            DirectionWorkoutAdapter(controller: controller, library: train.library, locale: locale) { [train] in
                DirectionLiveWorkout.admits(controller, in: train)
            }
        }
    }

    final class WorkoutActivitySpy: WorkoutLiveActivity {
        var next: String?
        func workout(session _: UUID, title _: String, startedAt _: Date, next: String) { self.next = next }
        // swiftlint:disable:next function_parameter_count
        func show(session _: UUID, title _: String, startedAt _: Date, endsAt _: Date, total _: TimeInterval, exercise _: String, next: String) {
            self.next = next
        }

        func finish(session _: UUID, next: String) { self.next = next }
        func end() {}
        func endAll(except _: UUID?) {}
    }
}
#endif
