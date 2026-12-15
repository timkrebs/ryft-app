import Foundation
import Testing
@testable import Ryft

@Suite("Session effort")
@MainActor
struct SessionRPEModelTests {
    @Test func flagOffHidesTheEditorAndMakesNoRequest() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: false])
        var workout = try Fixture.decode(Workout.self, "workout_rpe_response")
        workout.sessionRpe = 8
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        await model.save(7)
        await model.clear()
        #expect(!model.isVisible && !model.showsPrompt && api.calls.isEmpty)
    }

    @Test func noHeartRateAndNoRatingPromptsForEffort() throws {
        let env = AppEnvironment.test(flags: [.recoveryCheckin: true])
        let workouts = try Fixture.decode([Workout].self, "workouts")
        let workout = try #require(workouts.first { $0.avgHr == nil })
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        #expect(model.isVisible && model.showsPrompt && model.rating == nil)
        let withHR = try #require(workouts.first { $0.avgHr != nil })
        let quieter = SessionRPEModel(env: env, workoutID: withHR.id, workout: withHR)
        #expect(quieter.isVisible && !quieter.showsPrompt)
    }

    @Test func ratingPersistsOnTheMockWorkoutAndOnlyThePutTracks() async throws {
        let api = MockPlatformAPI()
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true, .analyticsEnabled: true], analyticsSink: sink)
        let flags = try #require(env.flags as? StaticFlags)
        flags.analytics = AnalyticsFixture.config
        env.analytics.setOptIn(true)

        let workout = try #require(MockData.allWorkouts.first)
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        await model.save(8)
        #expect(model.rating == 8 && model.error == nil)
        let saved = try await api.workout(id: workout.id).workout
        #expect(saved.sessionRpe == 8)
        #expect(saved.sessionRpeLoad == Int((workout.duration / 60).rounded()) * 8)
        await model.clear()
        #expect(model.rating == nil)
        #expect(try await api.workout(id: workout.id).workout.sessionRpe == nil)
        #expect(sink.captures == [.init(name: "feature_used", properties: ["feature": "session_rpe_saved"])])
    }

    @Test func readFromBeforeAcknowledgementKeepsTheSavedRating() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.recoveryCheckin: true])
        let workout = try #require(MockData.allWorkouts.first)
        let cached = try await api.workout(id: workout.id).workout
        let fetchedAt = clock.now()
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: cached)

        clock.advance(by: .seconds(1))
        await model.save(8)
        try #require(model.rating == 8 && cached.sessionRpe != 8)
        model.seed(from: cached, readAt: fetchedAt)
        #expect(model.rating == 8)
    }

    @Test func readAfterAcknowledgementUpdatesDirectionEffort() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock(now: MockData.today)
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.recoveryCheckin: true], demo: true)
        let state = AppState(env: env)
        let reads = DirectionLiveMeasurements(state: state, day: MockData.today, calendar: MockData.calendar, locale: Locale(identifier: "en"))
        let effort = DirectionLiveEffort()

        try await state.repository.refreshDay(reads.day, mode: .latest)
        let workout = try #require(reads.workout)
        effort.seed(workout, from: reads, fetchedAt: state.repository.detailFetchedAt(reads.key))
        let editor = try #require(effort.input(for: workout, from: reads))
        try #require(await editor.save(8))
        #expect(effort.input(for: workout, from: reads)?.data.initial == 8)

        clock.advance(by: .seconds(1))
        _ = try await api.putWorkoutRPE(id: workout.id, WorkoutRPEPut(sessionRpe: 9))
        try await state.repository.refreshDay(reads.day, mode: .latest)
        let fresh = try #require(reads.workout)
        try #require(fresh.id == workout.id && fresh.sessionRpe == 9)
        effort.seed(fresh, from: reads, fetchedAt: state.repository.detailFetchedAt(reads.key))
        #expect(effort.input(for: fresh, from: reads)?.data.initial == 9)
    }

    @Test func aPut404HidesTheEditorAndStopsFurtherWrites() async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        let model = SessionRPEModel(env: env, workoutID: UUID())
        api.failNext = APIError.http(404, "")
        await model.save(8)
        await model.save(9)
        #expect(!model.isVisible && model.error == nil && api.calls == ["putWorkoutRPE"])
    }

    @Test func delete404ClearsTheRating() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        let workout = try Fixture.decode(Workout.self, "workout_rpe_response")
        let model = SessionRPEModel(env: env, workoutID: workout.id, workout: workout)
        api.failNext = APIError.http(404, "")
        await model.clear()
        #expect(model.isVisible && model.rating == nil && model.error == nil)
        #expect(api.calls == ["deleteWorkoutRPE"])
    }

    @Test func offlineAndFieldFailuresStayInline() async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false)
        let model = SessionRPEModel(env: env, workoutID: UUID())
        await model.save(8)
        #expect(model.error != nil && model.rating == nil && api.calls.isEmpty)
        env.connectivityMonitor.update(true)
        api.failNext = APIError.http(422, "Rating outside range.", requestID: "test")
        await model.save(8)
        #expect(model.error?.message == "Rating outside range." && model.error?.details?.contains("test") == true)
        #expect(model.rating == nil && model.isVisible && api.calls == ["putWorkoutRPE"])
    }

    @Test func consentRefusalReachesTheExistingGate() async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        let apiStatus = APIStatus()
        let model = SessionRPEModel(env: env, workoutID: UUID(), apiStatus: apiStatus)
        api.failNext = APIError.http(403, "", code: .consentRequired)
        await model.save(8)
        #expect(apiStatus.gates.contains(.consentRequired) && model.rating == nil && model.error == nil)
    }
}
