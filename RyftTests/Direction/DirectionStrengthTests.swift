#if DEBUG
import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionStrengthTests {
    private typealias Rig = DirectionLiveWorkoutTests.Rig

    @Test func doubleTapCannotCompleteTheFollowingSet() {
        var gate = DirectionSetTapGuard()
        let start = ContinuousClock.Instant.now
        let first = gate.accepts(at: start)
        let second = gate.accepts(at: start.advanced(by: .milliseconds(210)))
        let next = gate.accepts(at: start.advanced(by: .milliseconds(510)))
        #expect(first && !second && next)
    }

    @Test func decimalCommaValidationCorrectionAndUndo() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let model = rig.adapter(controller, locale: Locale(identifier: "de_DE"))
        let actions = model.actions { _ in }
        let row = try #require(controller.exercises.first)
        let set = try #require(row.orderedSets.first)
        actions.edit(set.id, .weight)
        for key in ["6", "2", ",", "5", ",", "0", "7"] { actions.type(key) }
        #expect(set.weightKg == 62.5)
        #expect(model.data.current?.sets.first?.buffer == "62,50")
        actions.nextField()
        actions.type("8")
        actions.type(".")
        actions.addSet(row.id)
        #expect(controller.focus?.setID == set.id)
        actions.check(set.id)
        #expect(model.data.volume == 500 && model.data.checked == 1)
        actions.edit(set.id, .weight)
        actions.setWeight(60)
        #expect(model.data.volume == 480 && model.data.checked == 1)
        actions.closeKeypad()
        actions.undoSet(set.id)
        actions.undoSet(set.id)
        #expect(!set.isCompleted && model.data.volume == 0 && model.data.checked == 0)
        #expect(model.data.rest == nil)
    }

    @Test func extendingRestPreservesPlanAndRestoresOnlySameBinding() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let model = rig.adapter(controller)
        let actions = model.actions { _ in }
        let row = try #require(controller.exercises.first)
        let set = try #require(row.orderedSets.first)
        actions.setRest(row.id, 90)
        actions.check(set.id)
        let deadline = try #require(model.data.rest?.end)
        actions.adjustRest(30)
        #expect(model.data.rest?.end == deadline.addingTimeInterval(30))
        #expect(row.restSec == 90)
        rig.train.remember(controller, exercise: row.id, offset: 140, lastSet: set.id)
        controller.stop()
        rig.train.close()
        rig.train.resume()
        let live = try #require(rig.train.live)
        defer { live.stop() }
        #expect(rig.train.position(for: controller) == nil)
        let position = try #require(rig.train.position(for: live))
        #expect(position.exercise == row.id && position.lastSet == set.id && position.offset == 140)
        #expect(live.rest.endsAt == deadline.addingTimeInterval(30))
        #expect(live.restsEnded == 0)
        actions.skipRest()
        #expect(live.rest.isRunning)
        rig.adapter(live).actions { _ in }.skipRest()
        #expect(!live.rest.isRunning && row.restSec == 90)
        rig.train.accountChanged()
        #expect(rig.train.position(for: live) == nil)
    }

    @Test func zeroRestAndOpenCountUseTheSession() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let model = rig.adapter(controller)
        let actions = model.actions { _ in }
        let row = try #require(controller.exercises.first)
        let set = try #require(row.orderedSets.first)
        let before = model.data.openCount
        actions.setRest(row.id, 0)
        actions.check(set.id)
        #expect(model.data.rest == nil)
        #expect(model.data.openCount == before - 1)
        #expect(model.data.activeSet?.id != set.id)
        #expect(DirectionWorkoutFormat.clock(3_665) == "1:01:05")
    }

    @Test func reviewNeverFillsMissingValuesWithSuggestions() {
        let set = DirectionWorkoutSet(id: UUID(), weight: 120, reps: 12, checked: true, current: false, logged: (nil, 6))
        let text = DirectionStrengthReview.description(set, locale: Locale(identifier: "en_US"))
        #expect(text == "6 reps")
        let stored = DirectionWorkoutSet(id: UUID(), weight: 60, reps: 10, checked: true, current: false,
                                         storedValue: "1:45", logged: (nil, nil))
        #expect(DirectionStrengthReview.description(stored, locale: .current) == "1:45")
    }

    @Test func provisionalReviewIsReversibleAndDoesNotSave() async throws {
        let rig = Rig()
        let controller = try await rig.open()
        defer { controller.stop() }
        let model = rig.adapter(controller)
        let row = try #require(controller.exercises.first)
        let set = try #require(row.orderedSets.first)
        var actions = model.actions { _ in }
        actions.check(set.id)
        var saved = 0
        actions.finish = { saved += 1 }
        let page = DirectionWorkout(data: model.data, actions: actions, initialSheet: .finish).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            try await window.wait("review with open sets") {
                window.nodes().contains { $0.identifier == "direction.workout.openSets" }
            }
            let back = try #require(window.nodes().first { $0.identifier == "direction.workout.keepGoing" })
            #expect(back.activate())
            try await window.wait("set editing restored") {
                window.nodes().contains { $0.identifier == "direction.workout.checkSet" }
            }
            #expect(saved == 0 && controller.isUnderway && set.isCompleted)
        }
    }
}
#endif
