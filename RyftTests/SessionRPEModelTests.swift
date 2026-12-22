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

    @Test func offlineSaveSurvivesUntilAFieldRejection() async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false)
        let model = SessionRPEModel(env: env, workoutID: UUID())
        await model.save(8)
        #expect(model.error == nil && model.rating == 8 && api.calls.isEmpty)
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

    @Test func offlineEditsCoalesceAcrossRelaunchAndClearOverlaysStaleReads() async throws {
        let api = MockPlatformAPI()
        let disk = TrainStore(inMemory: true)
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false, persistence: disk)
        let workout = try #require(MockData.allWorkouts.first)
        let model = SessionRPEModel(env: env, workoutID: workout.id)
        await model.save(5)
        await model.save(8)
        await model.save(8)
        #expect(SessionRPEModel.pendingCount(in: env) == 1 && api.calls.isEmpty)

        let next = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], persistence: disk)
        let restored = SessionRPEModel(env: next, workoutID: workout.id)
        #expect(restored.rating == 8)
        await SessionRPEModel.replay(in: next)
        await SessionRPEModel.replay(in: next)
        #expect(api.count("putWorkoutRPE") == 1 && SessionRPEModel.pendingCount(in: next) == 0)
        let cached = try await api.workout(id: workout.id).workout
        #expect(cached.sessionRpe == 8)
        next.connectivityMonitor.update(false)
        await restored.clear()
        let last = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], persistence: disk)
        let editor = SessionRPEModel(env: last, workoutID: workout.id, workout: cached)
        editor.seed(from: cached, readAt: nil)
        #expect(editor.rating == nil && SessionRPEModel.pendingCount(in: last) == 1)
        await SessionRPEModel.replay(in: last)
        #expect(api.count("deleteWorkoutRPE") == 1 && SessionRPEModel.pendingCount(in: last) == 0)
    }

    @Test func withdrawalDropsDataButKeepsErasure() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false)
        let workout = try Fixture.decode(Workout.self, "workout_rpe_response")
        await SessionRPEModel(env: env, workoutID: UUID()).save(5)
        await SessionRPEModel(env: env, workoutID: workout.id, workout: workout).clear()
        #expect(SessionRPEModel.pendingCount(in: env) == 2)
        env.recoveryGate = { $0 == .data ? .gate(.consentRequired) : nil }
        SessionRPEOutbox.shared(in: env).consentClosed(in: env)
        env.connectivityMonitor.update(true)
        await SessionRPEModel.replay(in: env)
        #expect(api.calls == ["deleteWorkoutRPE"] && SessionRPEModel.pendingCount(in: env) == 0)
    }

    @Test func anotherAccountCannotReadOrReplayTheQueue() async throws {
        let disk = TrainStore(inMemory: true)
        let env = AppEnvironment.test(flags: [.recoveryCheckin: true], online: false, persistence: disk)
        let id = UUID()
        await SessionRPEModel(env: env, workoutID: id).save(6)
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID())"))
        let auth = AuthService(client: MockAuthClient(session: .preview(id: UUID())), settings: Settings(defaults: defaults),
                               defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let api = MockPlatformAPI()
        let other = AppEnvironment.test(api: api, auth: auth, flags: [.recoveryCheckin: true], persistence: disk)
        await SessionRPEModel.replay(in: other)
        #expect(SessionRPEModel(env: other, workoutID: id).rating == nil && api.calls.isEmpty)
        #expect(SessionRPEModel.pendingCount(in: env) == 1 && SessionRPEModel.pendingCount(in: other) == 0)
    }

    @Test(.timeLimit(.minutes(1)))
    func editDuringReplayWinsAndConcurrentReplayDoesNotDuplicate() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false)
        let workout = try #require(MockData.allWorkouts.first)
        let editor = SessionRPEModel(env: env, workoutID: workout.id)
        await editor.save(5)
        let started = Gate()
        let release = Gate()
        api.beforeWorkoutRating = {
            await started.open()
            await release.wait()
        }
        env.connectivityMonitor.update(true)
        let replay = Task { await SessionRPEModel.replay(in: env) }
        await started.wait()
        await SessionRPEModel.replay(in: env)
        await editor.save(9)
        await release.open()
        await replay.value
        #expect(api.count("putWorkoutRPE") == 2 && editor.rating == 9)
        #expect(try await api.workout(id: workout.id).workout.sessionRpe == 9)
        #expect(SessionRPEModel.pendingCount(in: env) == 0)
    }

    @Test func sharedHooksRestoreConfirmedGrantAndFlushAfterColdStart() async throws {
        let rig = DirectionProfileTestRig(flags: [.recoveryCheckin: true])
        await rig.ready()
        let workout = try #require(MockData.allWorkouts.first)
        rig.env.connectivityMonitor.update(false)
        await SessionRPEModel(env: rig.env, workoutID: workout.id).save(7)
        #expect(rig.screens.pendingEditCount == 1)
        let next = DirectionProfileTestRig(flags: [.recoveryCheckin: true], relaunching: rig)
        await next.ready()
        #expect(next.screens.pendingEditCount == 1)
        await next.screens.flushPendingEdits()
        #expect(next.screens.pendingEditCount == 0 && rig.api.count("putWorkoutRPE") == 1)
    }

    @Test func laterGrantCannotAuthorizeEarlierRating() async {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false)
        env.confirmedConsent = { Consent(policyVersion: "1", grantedAt: .distantPast) }
        let editor = SessionRPEModel(env: env, workoutID: UUID())
        await editor.save(7)
        #expect(SessionRPEModel.pendingCount(in: env) == 1)
        env.confirmedConsent = { Consent(policyVersion: "1", grantedAt: .distantFuture) }
        env.connectivityMonitor.update(true)
        await SessionRPEModel.replay(in: env)
        #expect(editor.rating == nil && api.calls.isEmpty && SessionRPEModel.pendingCount(in: env) == 0)
    }

    @Test func wipeInvalidatesExistingEditorsAndRemovesQueuedEffort() async {
        let api = MockPlatformAPI()
        let disk = TrainStore(inMemory: true)
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true], online: false, persistence: disk)
        let editor = SessionRPEModel(env: env, workoutID: UUID())
        await editor.save(7)
        #expect(SessionRPEModel.pendingCount(in: env) == 1)
        #expect(disk.wipe())
        env.connectivityMonitor.update(true)
        await editor.save(9)
        await SessionRPEModel.replay(in: env)
        #expect(!editor.isVisible && editor.rating == nil && api.calls.isEmpty)
        #expect(SessionRPEModel.pendingCount(in: env) == 0)
    }

    @Test func lostConnectionRetainsChangeUntilOnlineReplay() async throws {
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, flags: [.recoveryCheckin: true])
        let workout = try #require(MockData.allWorkouts.first)
        let editor = SessionRPEModel(env: env, workoutID: workout.id)
        api.failNext = APIError.transport(URLError(.networkConnectionLost))
        await editor.save(7)
        #expect(editor.rating == 7 && SessionRPEModel.pendingCount(in: env) == 1)
        await SessionRPEModel.replay(in: env)
        #expect(api.count("putWorkoutRPE") == 2 && SessionRPEModel.pendingCount(in: env) == 0)
    }

    @Test func logoutCountsHabitChangesAndProfileConflictsAfterSend() async throws {
        let first = DirectionProfileTestRig()
        await first.ready()
        first.env.connectivityMonitor.update(false)
        try #require(ProfileOutbox.box(in: first.state).enqueue(.year(1983)))
        var remote = try #require(first.state.user)
        remote.birthYear = 1978
        first.api.meAnswer = remote
        let next = DirectionProfileTestRig(relaunching: first)
        await next.screens.flushPendingEdits()
        #expect(next.screens.verifiedPendingEditCount == 1)
        #expect(ProfileOutbox.box(in: next.state).note([.year], locale: next.locale)?.contains("review") == true)
        let account = try #require(next.auth.accountID)
        _ = try JournalOutbox.access(next.store, account: account) { box in
            box.habits.append(.init(id: UUID(), action: .enable(UUID(), false)))
            box.habits.append(.init(id: UUID(), action: .enable(UUID(), true), conflict: true))
        }
        #expect(next.screens.verifiedPendingEditCount == 3)
        #expect(next.screens.pendingEditCount == 3)
    }

    @Test(arguments: ["profile.edits.v1.", "journal.outbox.v1.", "recovery.effort.v1."])
    func unreadableCommittedQueueCannotAuthorizeLogout(prefix: String) async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let account = try #require(rig.auth.accountID)
        rig.env.connectivityMonitor.update(false)
        #expect(rig.screens.verifiedPendingEditCount == 0)
        rig.store.saveDocumentData(Data([0xff]), key: prefix + account)
        await rig.screens.flushPendingEdits()
        #expect(rig.screens.verifiedPendingEditCount == nil)
        #expect(rig.screens.pendingEditCount > 0)
    }

    @Test func protectedDataUnavailableKeepsLogoutWarning() async {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.env.consent.isProtectedDataAvailable = { false }
        #expect(rig.screens.verifiedPendingEditCount == nil)
        #expect(rig.screens.pendingEditCount > 0)
        rig.env.consent.isProtectedDataAvailable = { true }
        #expect(rig.screens.verifiedPendingEditCount == 0)
    }
}
