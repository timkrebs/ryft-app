#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionTrainDetailTests {
    @Test func workoutReadsOnlyItsOwnCurveZonesAndMetrics() throws {
        let board = WorkoutPreview.board()
        let page = DirectionTrainDetail.workout(board, locale: .current)
        #expect(page.curve?.points.map(\.value) == board.plot?.points.map(\.bpm))
        #expect(page.metrics.map(\.id) == ["duration", "distance", "pace", "energy", "averageHR", "maxHR"])
        #expect(page.trainingImpulse?.value == board.stats.first { $0.id == "trimp" }?.value)
        #expect(page.zones.map(\.label) == ["1", "2", "3", "4", "5"])
        let missing = DirectionTrainDetail.workout(WorkoutPreview.board(series: false, zones: false), locale: .current)
        #expect(missing.curve == nil && missing.groups.count == 2)
        let loading = DirectionTrainDetail.workout(WorkoutPreview.board(loading: true), locale: .current)
        #expect(loading.loading && loading.groups.isEmpty && loading.curve == nil)
    }

    @Test(arguments: [false, true])
    func sessionFollowsTheVisibleRating(enabled: Bool) async throws {
        let rig = DirectionLiveHostedTests.Rig(extraFlags: [.recoveryCheckin: enabled], isolatedTrain: true)
        rig.env.recoveryGate = { _ in nil }
        var original = WorkoutPreview.workout
        original.sessionRpe = 3
        let model = WorkoutDetailViewModel(workout: original, state: rig.state)
        #expect(model.directionSessionWorkout.sessionRpe == (enabled ? 3 : nil))
        guard enabled else { return }
        await model.sessionRPE.save(7)
        #expect(model.directionSessionWorkout.sessionRpe == 7)
        await model.sessionRPE.clear()
        #expect(model.directionSessionWorkout.sessionRpe == nil)
        #expect(model.workout.sessionRpe == 3)
    }

    @Test func eachBlockOpensItsExercise() throws {
        let content = SessionDetailPreview.scored
        var opened: UUID?
        let page = DirectionTrainDetail.session(content) { opened = $0 }
        let groups = page.groups.filter { $0.link != nil }
        try #require(!groups.isEmpty && groups.count == content.exercises.count)
        for (group, block) in zip(groups, content.exercises) {
            group.link?.open()
            #expect(opened == block.exerciseID)
            #expect(group.lines.map(\.id) == block.sets.map { $0.id.uuidString })
        }
    }

    @Test(arguments: [false, true])
    func phoneLayouts(accessibility: Bool) async throws {
        let rig = DirectionProfileTestRig(flags: [.todayMyDay: true, .activitiesManual: true])
        let run = try #require(MockActivitiesSource.demo().first { $0.splits != nil })
        rig.state.repository.seed(.activities([run], day: DayFormat.string(from: run.start)))
        let model = ActivityDetailViewModel(route: .init(id: run.id, day: run.start), state: rig.state)
        let locale = Locale(identifier: accessibility ? "de_DE" : "en_GB")
        let activity = DirectionTrainDetail.activity(model, locale: locale)
        #expect(activity.groups.first { $0.id == "splits" }?.lines.count == run.splits?.count)
        var workout = DirectionTrainDetail.workout(WorkoutPreview.board(), locale: locale)
        workout.rating = .init(value: 6, prompt: nil, saving: false, error: nil, save: { _ in }, clear: {})
        let completed = MockTrain.completed
        let content = SessionDetailContent(summary: SessionSummary(completed), session: completed, loaded: true, locale: locale) { id in
            MockTrain.exercises.first { $0.id == id }
        }
        var linked = WorkoutPreview.workout
        linked.sessionRpe = 7.5
        linked.sessionId = completed.id
        let session = DirectionTrainDetail.session(content, session: completed, workout: linked, locale: locale) { _ in }
        let records = try #require(session.groups.first { $0.id == "records" })
        #expect(records.lines.first?.label.contains(PRKind.e1rm.title) == true)
        let effort = try #require(session.metrics.first { $0.id == "effort" })
        #expect(effort.value == (accessibility ? "7,5" : "7.5"))
        linked.sessionId = nil
        let unrelated = DirectionTrainDetail.session(content, session: completed, workout: linked, locale: locale) { _ in }
        #expect(!unrelated.metrics.contains { $0.id == "effort" })
        for page in [activity, workout, session] {
            let view = page.directionPresented().environment(\.locale, locale)
            try await HostedWindow.run(width: 393, height: 852, typeSize: accessibility ? .accessibility3 : .large,
                                       category: accessibility ? .accessibilityExtraLarge : .large,
                                       deviceInsets: .init(top: 59, left: 0, bottom: 34, right: 0), view) { window in
                try await window.settle()
                let header = try #require(window.nodes().first { $0.identifier == page.prefix + ".header" })
                #expect(header.label == page.title)
                let back = try #require(window.nodes().first { $0.identifier == page.prefix + ".back" })
                #expect(back.frame.height >= 44 && back.frame.width >= 44)
                let scroll = try #require(window.pageScrollView())
                #expect(scroll.contentSize.width <= scroll.bounds.width + 1)
                let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                    .deletingLastPathComponent().appendingPathComponent("build/TrainDetails")
                guard FileManager.default.fileExists(atPath: folder.path) else { return }
                for edge in ["top", "bottom"] {
                    if edge == "bottom" {
                        scroll.setContentOffset(.init(x: 0, y: max(0, scroll.contentSize.height - scroll.bounds.height)), animated: false)
                        try await window.settle()
                    }
                    let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                        window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                    }
                    let name = "\(page.prefix)-\(locale.identifier)-\(edge).png"
                    try #require(image.pngData()).write(to: folder.appendingPathComponent(name))
                }
            }
        }
    }
}
#endif
