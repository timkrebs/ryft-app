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

    @Test func missingWorkoutReconcilesOnlyItsDayWithoutGuessingAnotherID() async throws {
        let api = MockPlatformAPI()
        let state = AppState(env: .test(api: api))
        let other = try #require(MockData.todayDetail.workouts.first)
        let old = Workout(id: UUID(), activity: other.activity, start: other.start, end: other.end,
                          avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: other.distanceM, source: other.source, strain: nil)
        var stale = MockData.todayDetail
        stale.workouts = [old, other]
        state.repository.seed(.detail(stale))
        let model = WorkoutDetailViewModel(workout: old, state: state)
        await model.load()
        #expect(api.count("workout") == 1)
        #expect(api.count("day") == 1)
        let latest = try #require(state.repository.day(stale.score.day))
        #expect(!latest.workouts.contains { $0.id == old.id })
        #expect(latest.workouts.contains { $0.id == other.id })
        #expect(model.detail == nil)
        #expect(model.workout.id == old.id)
        #expect(model.board.failure?.action == .noButton)
        #expect(model.board.failure?.details == nil)
    }

    @Test func workoutStillInDayAfter404CanRecoverByID() async throws {
        let api = MockPlatformAPI()
        let state = AppState(env: .test(api: api))
        let row = try #require(MockData.todayDetail.workouts.first)
        let model = WorkoutDetailViewModel(workout: row, state: state)
        api.failNext = APIError.http(404, "missing")
        await model.load()
        #expect(api.count("workout") == 1)
        #expect(api.count("day") == 1)
        #expect(model.board.failure?.action == .retry)
        #expect(model.board.failure?.details == nil)
        await model.load()
        #expect(model.detail?.workout.id == row.id)
        #expect(model.board.failure == nil)
        #expect(api.count("day") == 1)
    }

    @Test func missingDetailAndFailedDayReadKeepTheCachedList() async throws {
        let api = MockPlatformAPI()
        let state = AppState(env: .test(api: api))
        let day = MockData.todayDetail
        state.repository.seed(.detail(day))
        let row = try #require(day.workouts.first)
        let model = WorkoutDetailViewModel(workout: row, state: state)
        api.failure = APIError.http(404, "missing")
        await model.load()
        #expect(model.missingOnServer)
        #expect(model.failure?.action == .retry)
        #expect(api.count("day") == 1)
        #expect(state.repository.day(day.score.day)?.workouts.map(\.id) == day.workouts.map(\.id))
        state.repository.invalidate()
        await model.load()
        #expect(api.count("workout") == 1)
        #expect(api.count("day") == 1)
    }

    @Test func lateMissingWorkoutAnswerIsDiscardedAfterAccountChange() async throws {
        let api = MockPlatformAPI()
        let state = AppState(env: .test(api: api))
        let row = try #require(MockData.todayDetail.workouts.first)
        let model = WorkoutDetailViewModel(workout: row, state: state)
        api.failNext = APIError.http(404, "missing")
        api.beforeDayAnswer = { await MainActor.run { state.repository.invalidate() } }
        await model.load()
        #expect(api.count("day") == 1)
        #expect(!model.loaded)
        #expect(model.failure == nil)
    }

    @Test func newerDaySupersedesAnOlderDetailForTheSameID() throws {
        let clock = TestClock()
        let state = AppState(env: .test(api: MockPlatformAPI(), clock: clock))
        var day = MockData.todayDetail
        var row = try #require(day.workouts.first)
        row.strain = 4
        state.repository.seed(.workout(WorkoutDetail(workout: row)))
        clock.advance(by: .seconds(60))
        row.strain = 7
        day.workouts = [row]
        state.repository.seed(.detail(day))
        let board = WorkoutDetailViewModel(workout: row, state: state).board
        #expect(board.detail?.workout.strain == 4)
        #expect(board.workout.strain == 7)
    }

    @Test func dayCorrectionUpdatesAnOpenDetailWithoutRevealingAHiddenSession() throws {
        let clock = TestClock()
        let state = AppState(env: .test(api: MockPlatformAPI(), clock: clock))
        var day = MockData.todayDetail
        var row = try #require(day.workouts.first)
        row.sessionId = nil
        row.strain = 4
        day.workouts = [row]
        state.repository.seed(.detail(day))
        let model = WorkoutDetailViewModel(workout: row, state: state)
        #expect(model.board.workout.strain == 4)

        clock.advance(by: .seconds(60))
        row.sessionId = UUID()
        row.strain = 7
        state.repository.seed(.workout(WorkoutDetail(workout: row)))
        #expect(model.board.workout.strain == 7)
        #expect(model.board.sessionRow == nil)

        clock.advance(by: .seconds(60))
        row.strain = 8
        day.workouts = [row]
        state.repository.seed(.detail(day))
        #expect(model.board.workout.strain == 8)
        #expect(model.board.workout.sessionId == nil)
        #expect(model.board.sessionRow == nil)
    }

    @Test func loadedDetailSuppliesDerivedHeartRateAndStrainWithoutRestoringHiddenSession() throws {
        let state = AppState(env: .test(api: MockPlatformAPI()))
        let w = WorkoutPreview.workout
        let stub = Workout(id: w.id, activity: w.activity, start: w.start, end: w.end, avgHr: nil, maxHr: nil,
                           energyKcal: w.energyKcal, distanceM: w.distanceM, source: w.source, strain: nil)
        var fresh = w
        fresh.sessionId = UUID()
        state.repository.seed(.workout(WorkoutDetail(workout: fresh)))
        let board = WorkoutDetailViewModel(workout: stub, state: state).board
        #expect(board.workout.avgHr == w.avgHr && board.workout.avgHr != nil)
        #expect(board.workout.maxHr == w.maxHr && board.workout.maxHr != nil)
        #expect(board.workout.strain == w.strain && board.workout.strain != nil)
        #expect(board.sessionRow == nil)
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
        var missing = DirectionTrainDetail.workout(WorkoutPreview.board(failure: .init(reason: .unexpected)), locale: locale)
        missing.notice = DirectionDetailFormat.text("train_workout_missing", locale: locale)
        for page in [activity, workout, session, missing] {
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
                    let prefix = page.notice == nil ? page.prefix : "workout-missing"
                    let name = "\(prefix)-\(locale.identifier)-\(edge).png"
                    try #require(image.pngData()).write(to: folder.appendingPathComponent(name))
                }
            }
        }
    }
}
#endif
