#if DEBUG
import Auth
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
        let expected = storedTitle == "Oberkörper A" ? storedTitle : "Workout"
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
        options.data.repeatLast()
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
            try await window.wait("Empty session starts a live workout") { rig.train.live != nil }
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
        let hasChoices = await current.onOpen()
        #expect(!hasChoices)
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
                    && node("direction.workout.sheet.close", in: window)?.isEnabled == true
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

        var body: some View {
            DirectionWorkoutStart(data: options.data, close: {})
                .directionPresented()
        }
    }

    @MainActor
    private final class StartReads: TrainDataSource {
        let plan = JournalTestGate()
        let history = JournalTestGate()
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
        func session(id: UUID) async throws -> TrainSession { try await source.session(id: id) }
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
                        && node(identifier, in: window)?.label == "Workout running, Upper A, 24:18."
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
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: english) == "Finish workout?")
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: german) == "Workout beenden?")
        #expect(DirectionWorkoutFormat.text("workout_last_time", locale: german, "Übung 2 von 5", "62,5", 8)
                == "Übung 2 von 5 · zuletzt 62,5 kg × 8")
        #expect(DirectionWorkoutFormat.number(62.5, locale: german) == "62,5")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: english, 1) == "1 exercise added")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: english, 2) == "2 exercises added")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: german, 1) == "1 Übung hinzugefügt")
        #expect(DirectionWorkoutFormat.text("workout_exercises_added", locale: german, 2) == "2 Übungen hinzugefügt")
        #expect(DirectionWorkoutFormat.text("workout_running_label", locale: german, "Kraft", "24:18") == "Workout läuft, Kraft, 24:18.")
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

        init(store: TrainStore? = nil, api: MockPlatformAPI = MockPlatformAPI(train: MockTrainSource())) {
            let store = store ?? TrainStore(inMemory: true)
            self.store = store
            self.api = api
            let defaults = UserDefaults(suiteName: "direction.workout.\(UUID().uuidString)") ?? .standard
            let sync = TrainSyncService(store: store, remote: { [api] in api }, owner: { [owner] in owner.id }, monitorsNetwork: false,
                                        defaults: defaults, clock: clock)
            sync.gate = { _ in nil }
            let library = TrainLibrary(store: store, remote: { [api] in api }, outbox: { sync }, defaults: defaults)
            train = TrainCoordinator(sync: sync, library: library, clock: clock, liveActivity: liveActivity)
            train.sessionLayout = { .list }
            export = WorkoutHealthExport(health: MockHealthStore(), defaults: defaults, account: { [owner] in owner.id }, isDemo: { false })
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
