#if DEBUG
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
        action.add([MockTrain.bench.id])
        #expect(controller.exercises.last?.exerciseId == MockTrain.bench.id && selected == controller.exercises.last?.id)
        #expect(await action.create("Tempo press", .weight, "chest"))
        #expect(controller.exercises.last?.name == "Tempo press")
        #expect(rig.train.discard(controller) == .discarded)
        #expect(rig.train.live == nil && rig.store.storedSession(id: controller.id) == nil)
    }

    @Test func replacingAndUndoKeepTheSessionRowIdentity() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        let row = try #require(controller.exercises.first)
        let actions = rig.adapter(controller).actions { _ in }
        actions.replace(row.id, MockTrain.inclineDB.id, false)
        try #require(await eventually { row.exerciseId == MockTrain.inclineDB.id && controller.undo != nil })
        #expect(controller.exercises.first?.id == row.id)
        actions.undo()
        #expect(controller.exercises.first?.id == row.id && row.exerciseId == MockTrain.bench.id)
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
        let options = DirectionLiveWorkoutStart(coordinator: rig.train, locale: Locale(identifier: "en"), now: rig.clock.now(),
                                               calendar: .current) { true }
        #expect(options.data.plan == nil)
        await rig.train.library.refresh()
        let today = try #require(rig.train.library.today)
        rig.store.saveDocument(today, key: "train.today", at: rig.clock.now())
        try #require(options.data.plan != nil)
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

    @Test func quickAddAndSelectActivityBothOpenStartOptions() async throws {
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.trainEnabled: true], isolatedTrain: true)
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()
        try await rig.withWindow(DirectionLiveRoot()) { window in
            try await tap("direction.quick-add", in: window)
            try await tap("direction.quick.start", in: window)
            try await window.wait("Quick Add opens Start workout in the presented cover") {
                window.presentedNodes()?.contains { $0.identifier == "direction.workout.startEmpty" && $0.isEnabled } == true
            }
            let close = String(localized: "close", table: "Direction")
            try #require(window.presentedNodes()?.first { $0.label == close && $0.traits.contains(.button) }?.activate() == true)
            try await tap("direction.activity.\(Sport.strength.rawValue)", in: window)
            try await tap("direction.workout.startEmpty", in: window)
            try await window.wait("Direction workout cover") {
                window.presentedNodes()?.contains { $0.identifier == "direction.workout.minimise" } == true
            }
            #expect(rig.train.live?.exercises.isEmpty == true)
        }
        rig.train.live?.stop()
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

    @Test func workoutCopyUsesEnglishAndGerman() {
        let english = Locale(identifier: "en")
        let german = Locale(identifier: "de")
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: english) == "Finish workout?")
        #expect(DirectionWorkoutFormat.text("workout_finish_question", locale: german) == "Workout beenden?")
        #expect(DirectionWorkoutFormat.text("workout_last_time", locale: german, "Übung 2 von 5", "62,5", 8)
                == "Übung 2 von 5 · zuletzt 62,5 kg × 8")
        #expect(DirectionWorkoutFormat.number(62.5, locale: german) == "62,5")
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        (window.presentedNodes() ?? window.nodes()).first { $0.identifier == id }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try #require(node(id, in: window)?.activate() == true)
    }

    @MainActor private final class Rig {
        final class Owner {
            var id = "account-a"
        }

        let owner = Owner()
        let api = MockPlatformAPI()
        let clock = TestClock(now: MockData.today)
        let store: TrainStore
        let train: TrainCoordinator
        let export: WorkoutHealthExport
        let liveActivity = WorkoutActivitySpy()

        init(store: TrainStore? = nil) {
            let store = store ?? TrainStore(inMemory: true)
            self.store = store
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

        func adapter(_ controller: SessionController) -> DirectionWorkoutAdapter {
            DirectionWorkoutAdapter(controller: controller, library: train.library, locale: Locale(identifier: "en")) { [train] in
                DirectionLiveWorkout.admits(controller, in: train)
            }
        }
    }

    private final class WorkoutActivitySpy: WorkoutLiveActivity {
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
