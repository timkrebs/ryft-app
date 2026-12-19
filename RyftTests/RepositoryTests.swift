import Foundation
import SwiftData
import Testing
@testable import Ryft

@MainActor
func makeRepo(api: MockPlatformAPI = MockPlatformAPI(),
              now: Date = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: MockData.today)!, online: Bool = true)
    -> (Repository, TestClock, AppEnvironment) {
    let clock = TestClock(now: now)
    let env = AppEnvironment.test(api: api, clock: clock, online: online)
    return (Repository(env: env), clock, env)
}

private func shift(_ date: Date, _ days: Int) -> Date { DayFormat.shift(date, days: days) }

/// Encoded with sorted keys, so two values compare as JSON.
private func json<T: Encodable>(_ value: T) throws -> Data {
    let e = JSONEncoder()
    e.keyEncodingStrategy = .convertToSnakeCase
    e.dateEncodingStrategy = .iso8601
    e.outputFormatting = .sortedKeys
    return try e.encode(value)
}

@Suite("Repository: recognition memory")
@MainActor
struct RepositoryRecognitionMemoryTests {
    private func signedInForPlus(clock: TestClock) -> AuthService {
        let client = MockAuthClient(session: .preview(id: MockData.user.id))
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        return AuthService(client: client, defaults: defaults, wipeLocalData: { _ in true },
                           launchNotificationStep: { _ in },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in }, now: { clock.now() })
    }

    @Test func delayedBodyPatchKeepsTheRecognitionMemoryFromTheNewerGet() async throws {
        let api = MockPlatformAPI(recognitionMemory: .init(enabled: false, applies: true))
        let clock = TestClock(now: MockData.today)
        let state = AppState(env: .test(api: api, clock: clock))
        let repository = state.repository
        try await repository.refreshUser()
        #expect(state.user?.recognitionMemory?.enabled == false)

        let gate = Gate()
        defer { Task { await gate.open() } }
        let answering = DoneFlag()
        api.beforePatchMe = {
            await MainActor.run { answering.on = true }
            await gate.wait()
        }
        let patch = Task { try await state.patchUser(UserPatch(maxHr: 195)) }
        try #require(await eventually { answering.on })

        var newer = try #require(state.user)
        newer.recognitionMemory = .init(enabled: true, applies: true)
        api.meAnswer = newer
        try await repository.refreshUser(mode: .latest)
        #expect(state.user?.recognitionMemory?.enabled == true)

        // The post-PATCH read sees both changes.
        api.meAnswer = try MockDataSource.shared.applying(UserPatch(maxHr: 195), to: newer, now: clock.now())
        await gate.open()
        #expect(try await patch.value)
        #expect(state.user?.maxHr == 195)
        #expect(state.user?.recognitionMemory == newer.recognitionMemory)
        #expect(api.count("me") == 3)
    }

    @Test func overlappingLearningPatchUsesTheFreshGetForTheSwitch() async throws {
        let api = MockPlatformAPI(recognitionMemory: .init(enabled: false, applies: true))
        // Turning learning on needs the photo log (RFT-220: off by default).
        let state = AppState(env: .test(api: api, flags: [.nutritionRecognition: true, .nutritionDiaryEnabled: true]))
        let repository = state.repository
        try await repository.refreshUser()
        let model = RecognitionMemorySettings(state: state)
        let gate = Gate()
        defer { Task { await gate.open() } }
        let answering = DoneFlag()
        api.beforePatchMe = {
            await MainActor.run { answering.on = true }
            await gate.wait()
        }
        let patch = Task { await model.setEnabled(true) }
        try #require(await eventually { answering.on })
        #expect(api.mePatches.first?.recognitionMemory?.enabled == true)

        try await repository.refreshUser(mode: .latest)
        #expect(state.user?.recognitionMemory?.enabled == true)
        var fresh = try #require(state.user)
        fresh.recognitionMemory = .init(enabled: false, applies: true)
        api.meAnswer = fresh

        await gate.open()
        await patch.value
        #expect(api.count("me") == 3)
        #expect(state.user?.recognitionMemory == fresh.recognitionMemory)
        #expect(!model.isWriting && !model.enabled && model.failure == nil)
    }

    @Test func aGetBetweenTheLearningTapAndItsPatchDoesNotRestoreTheOldSwitch() async throws {
        let api = MockPlatformAPI(recognitionMemory: .init(enabled: true, applies: true))
        let clock = TestClock(now: MockData.today)
        let state = AppState(env: .test(api: api, clock: clock))
        let repository = state.repository
        try await repository.refreshUser()
        let change = repository.userChange()
        clock.advance(by: .seconds(1))
        try await repository.refreshUser(mode: .latest)
        try #require(state.user?.recognitionMemory?.enabled == true)

        // The server applies the PATCH, so the read after it answers with learning off.
        var saved = try #require(state.user)
        saved.recognitionMemory = .init(enabled: false, applies: true)
        api.beforePatchMe = { [weak api, saved] in
            guard let api else { return }
            await MainActor.run { api.meAnswer = saved }
        }
        #expect(try await state.patchUser(UserPatch(recognitionMemory: .init(enabled: false)), begun: change, via: api))
        #expect(api.count("me") == 3)
        #expect(state.user?.recognitionMemory?.enabled == false)
    }

    @Test(arguments: [false, true])
    func userReadbackConfirmsOnlyAnAcceptedGetAcrossPlusWrites(_ replacementFails: Bool) async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let env = AppEnvironment.test(api: api, clock: clock, auth: signedInForPlus(clock: clock))
        let repo = Repository(env: env)
        let plus = try Fixture.decode(Plus.self, "plus_grant")
        let inactivePlus = try Fixture.decode(Plus.self, "plus_inactive")
        try await repo.refreshUser()

        // Plus lands first, then the readback starts and stores its own GET.
        try #require(!(await repo.store(plus: inactivePlus, asOf: repo.userChange()).committed()).dropped)
        var afterPlus = try #require(repo.user())
        afterPlus.birthYear = 1985
        api.meAnswer = afterPlus
        #expect(try await repo.readUserBack(since: clock.now()))
        #expect(repo.user()?.birthYear == 1985 && api.count("me") == 2)

        // In the opposite order, the response held at the gate cannot settle the readback.
        var superseded = afterPlus
        superseded.birthYear = 1990
        api.meAnswer = superseded
        let gate = Gate(), replacementGate = Gate()
        defer {
            Task {
                await gate.open()
                await replacementGate.open()
            }
        }
        let answering = DoneFlag(), finished = DoneFlag()
        api.beforeMe = {
            await MainActor.run { answering.on = true }
            await gate.wait()
        }
        let readback = Task {
            defer { finished.on = true }
            return try await repo.readUserBack(since: clock.now())
        }
        try #require(await eventually { answering.on })
        try #require(!(await repo.store(plus: plus, asOf: repo.userChange()).committed()).dropped)

        api.beforeMe = { await replacementGate.wait() }
        var replacement = afterPlus
        replacement.birthYear = 1995
        replacement.plus = plus
        api.meAnswer = replacement
        if replacementFails { api.failNext = APIError.http(429, "", retryAfter: 120) }
        await gate.open()
        if replacementFails {
            #expect((try? await readback.value) != true)
            #expect(repo.user()?.birthYear == 1985)
        } else {
            try #require(await eventually { finished.on || env.reads.joiners(for: ReadKey(.me)) > 0 })
            #expect(!finished.on)
            await replacementGate.open()
            #expect(try await readback.value)
            #expect(repo.user()?.birthYear == 1995 && repo.user()?.plus == plus)
        }
        #expect(api.count("me") == 4)
    }

    @Test func supersededLearningReadbackWithFailedReplacementLeavesTheSwitchUnconfirmedAndStale() async throws {
        let api = MockPlatformAPI(recognitionMemory: .init(enabled: false, applies: true))
        let clock = TestClock()
        // Turning learning on needs the photo log (RFT-220: off by default).
        let state = AppState(env: .test(api: api, clock: clock, auth: signedInForPlus(clock: clock),
                                        flags: [.nutritionRecognition: true, .nutritionDiaryEnabled: true]))
        let repo = state.repository
        let model = RecognitionMemorySettings(state: state)
        let plus = try Fixture.decode(Plus.self, "plus_grant")
        try await repo.refreshUser()
        let patchGate = Gate(), readGate = Gate()
        defer {
            Task {
                await patchGate.open()
                await readGate.open()
            }
        }
        let patchAnswering = DoneFlag(), readAnswering = DoneFlag()
        api.beforePatchMe = {
            await MainActor.run { patchAnswering.on = true }
            await patchGate.wait()
        }
        let patch = Task { await model.setEnabled(true) }
        try #require(await eventually { patchAnswering.on })

        // A GET stored while the PATCH was out means the switch needs a readback after the PATCH.
        api.meAnswer = state.user
        try await repo.refreshUser(mode: .latest)
        api.meAnswer = nil
        api.beforeMe = {
            await MainActor.run { readAnswering.on = true }
            await readGate.wait()
        }
        await patchGate.open()
        try #require(await eventually { readAnswering.on })
        try #require(!(await repo.store(plus: plus, asOf: repo.userChange()).committed()).dropped)

        api.beforeMe = nil
        api.failNext = APIError.http(429, "", retryAfter: 120)
        await readGate.open()
        await patch.value
        #expect(model.failure == .noAnswer && !model.isWriting && !model.enabled)
        #expect(api.count("me") == 4)

        // The retry-after has elapsed, but the cached user is still within its normal TTL.
        clock.advance(by: .seconds(121))
        try await repo.refreshUser(mode: .ifStale)
        #expect(api.count("me") == 5 && model.enabled)
    }
}

@Suite("Repository: freshness")
@MainActor
struct RepositoryFreshnessTests {
    @Test func todayIsFreshForFiveMinutes() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        try await repo.refreshDay(clock.now())
        try await repo.refreshDay(clock.now())
        #expect(api.count("day") == 1)
        clock.advance(by: .seconds(4 * 60))
        try await repo.refreshDay(clock.now())
        #expect(api.count("day") == 1)
        clock.advance(by: .seconds(2 * 60))
        try await repo.refreshDay(clock.now())
        #expect(api.count("day") == 2)
    }

    @Test func aLaterFetchCanReplaceAScoreWithAnEarlierCalculationTime() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        let date = clock.now()
        let remote = try await MockDataSource.shared.day(date)
        let computedAt = try #require(remote.score.computedAt)
        var cached = remote
        cached.score.computedAt = computedAt.addingTimeInterval(3_600)
        cached.score.recovery = 12
        await repo.store(detail: cached).committed()

        clock.advance(by: .seconds(6 * 60))
        try await repo.refreshDay(date)
        #expect(repo.latestScore(remote.score.day)?.computedAt == computedAt)
        #expect(repo.latestScore(remote.score.day)?.recovery == remote.score.recovery)
        #expect(repo.detailFetchedAt(remote.score.day) == clock.now())
        try await repo.refreshDay(date)
        #expect(api.count("day") == 1)
    }

    #if DEBUG
    @Test(.timeLimit(.minutes(1)))
    func aLateDetailKeepsTheNewerRangeScoreAndRefreshesTheOtherFields() async throws {
        let api = MockPlatformAPI(recoveryDemo: .checkin)
        api.recoveryTimeZone = Calendar.current.timeZone.identifier
        let (repo, clock, _) = makeRepo(api: api)
        let date = clock.now()
        let day = DayFormat.string(from: date)
        let captured = Gate()
        let release = Gate()
        api.beforeDayAnswer = {
            await captured.open()
            await release.wait()
        }
        let late = Task { try await repo.refreshDay(date, mode: .latest) }
        await captured.wait()

        // The held detail was read while the demo withheld wearable recovery for Today.
        // Once the day ends, the range serves that day's wearable recovery.
        clock.advance(by: .seconds(24 * 3_600))
        let rangeFetchedAt = clock.now()
        do {
            try await repo.refreshHistory(from: shift(date, -1), to: date, mode: .latest)
        } catch {
            await release.open()
            throw error
        }
        let recovered = repo.newestScore(day)?.recovery
        #expect(recovered != nil)
        #expect(repo.scoreFetchedAt(day) == rangeFetchedAt)
        #expect(repo.detailFetchedAt(day) == nil)
        clock.advance(by: .seconds(60))
        await release.open()
        _ = try await late.value

        #expect(repo.scoreFetchedAt(day) == rangeFetchedAt)
        #expect(repo.detailFetchedAt(day) == clock.now())
        #expect(repo.isDetailFresh(day))
        let detail = try #require(repo.day(day))
        #expect(detail.score.recovery == recovered)
        #expect(detail.score == repo.newestScore(day))
    }
    #endif

    @Test func aPastDayFetchedAfterItEndedIsFreshForADay() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        let yesterday = shift(clock.now(), -1)
        try await repo.refreshDay(yesterday)
        clock.advance(by: .seconds(23 * 3600))
        try await repo.refreshDay(yesterday)
        #expect(api.count("day") == 1)
        clock.advance(by: .seconds(2 * 3600))
        try await repo.refreshDay(yesterday)
        #expect(api.count("day") == 2)
    }

    @Test func todaysCopyIsStaleOnceTheDayIsOver() async throws {
        let api = MockPlatformAPI()
        let lateEvening = Calendar.current.date(bySettingHour: 23, minute: 58, second: 0, of: MockData.today)!
        let (repo, clock, _) = makeRepo(api: api, now: lateEvening)
        try await repo.refreshDay(lateEvening)
        clock.advance(by: .seconds(10 * 60)) // 00:08 the next day
        try await repo.refreshDay(lateEvening) // now yesterday, fetched before it ended
        #expect(api.count("day") == 2)
    }

    @Test func browsingCachedHistoryMakesNoRequests() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        let noon = clock.now()
        clock.advance(by: .seconds(60)) // past days were "fetched after they ended"
        for d in 1...5 { try await repo.refreshDay(shift(noon, -d)) }
        try await repo.refreshHistory(from: shift(noon, -89), to: noon)
        let calls = api.calls.count
        clock.advance(by: .seconds(60))
        for d in 1...5 { try await repo.refreshDay(shift(noon, -d)) }
        try await repo.refreshHistory(from: shift(noon, -89), to: noon)
        #expect(api.calls.count == calls)
        #expect(repo.day(DayFormat.string(from: shift(noon, -3))) != nil)
        #expect(!repo.history(from: shift(noon, -89), to: noon).isEmpty)
    }

    @Test func todayCachedByAScreenDoesNotStandInForTheHistory() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        let noon = clock.now()
        try await repo.refreshDay(noon) // Strain's own load, first
        try await repo.refreshHistory(from: shift(noon, -89), to: noon)
        #expect(api.count("days") == 1)
        #expect(repo.history(from: shift(noon, -89), to: noon).count > 1)
        try await repo.refreshHistory(from: shift(noon, -89), to: noon)
        #expect(api.count("days") == 1) // now it is cached and fresh
    }

    @Test func trendsAreFreshForAnHour() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        try await repo.refreshTrend(.hrv, .month)
        clock.advance(by: .seconds(59 * 60))
        try await repo.refreshTrend(.hrv, .month)
        #expect(api.count("trends") == 1)
        clock.advance(by: .seconds(2 * 60))
        try await repo.refreshTrend(.hrv, .month)
        #expect(api.count("trends") == 2)
        #expect(repo.trend(.hrv, .month)?.metric == "hrv")
    }

    @Test func forceFetchesEvenWhenFresh() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        try await repo.refreshDay(clock.now())
        try await repo.refreshDay(clock.now(), force: true)
        #expect(api.count("day") == 2)
    }
}

@Suite("Repository: offline and failures")
@MainActor
struct RepositoryOfflineTests {
    @Test func offlineRequestsNothingAndServesTheCache() async throws {
        let api = MockPlatformAPI()
        // Mid-morning, so the hour below never crosses midnight.
        let (repo, clock, env) = makeRepo(api: api, now: Date(timeIntervalSince1970: 1_792_400_000))
        try await repo.refreshDay(clock.now())
        env.connectivityMonitor.update(false)
        clock.advance(by: .seconds(3600)) // stale
        let d = try await repo.refreshDay(clock.now())
        #expect(d != nil)
        #expect(api.count("day") == 1)
    }

    @Test func offlineWithoutACopyHasNothing() async {
        let api = MockPlatformAPI()
        let (_, clock, env) = makeRepo(api: api, online: false)
        let state = AppState(env: env)
        await #expect(throws: APIError.self) { _ = try await state.dayDetail(for: clock.now()) }
        #expect(api.calls.isEmpty)
    }

    @Test func aFailureKeepsTheCachedCopy() async throws {
        let api = MockPlatformAPI()
        let (repo, clock, _) = makeRepo(api: api)
        try await repo.refreshDay(clock.now())
        api.failure = APIError.http(503, "")
        let d = try await repo.refreshDay(clock.now(), force: true)
        #expect(d != nil)
    }

    @Test func aFailureWithoutACopyThrows() async {
        let api = MockPlatformAPI()
        api.failure = APIError.http(500, "")
        let (repo, clock, _) = makeRepo(api: api)
        await #expect(throws: APIError.self) { try await repo.refreshDay(clock.now()) }
    }
}

@Suite("Repository: storage")
@MainActor
struct RepositoryStorageTests {
    @Test func historyIsRangedSortedAndCapped() async {
        let (repo, clock, _) = makeRepo()
        let now = clock.now()
        await repo.store(scores: (0..<450).map { DailyScore(day: DayFormat.string(from: shift(now, -$0)), strain: Double($0 % 21)) }).committed()
        let week = repo.history(from: shift(now, -6), to: now)
        #expect(week.count == 7)
        #expect(week.map(\.day) == week.map(\.day).sorted())
        #expect(repo.history(from: shift(now, -449), to: now).count == Repository.maxHistoryRows)
    }

    @Test func aDetailWinsOverTheListScore() async {
        let (repo, clock, _) = makeRepo()
        let key = DayFormat.string(from: clock.now())
        await repo.store(scores: [DailyScore(day: key, strain: 4)]).committed()
        var detail = MockData.todayDetail
        detail.score = DailyScore(day: key, strain: 12)
        await repo.store(detail: detail).committed()
        #expect(repo.score(key)?.strain == 12)
    }

    /// Codex #157 finding 2: a range refresh newer than the cached detail is the day's newest score (Fitness reads it,
    /// its load is computed on read); a later detail is newest again. `score(_:)` keeps preferring the detail.
    @Test func aLaterRangeRefreshIsTheNewestScore() async {
        let (repo, clock, _) = makeRepo()
        let key = DayFormat.string(from: shift(clock.now(), -1))
        var detail = MockData.todayDetail
        detail.score = DailyScore(day: key, strain: 12, vo2max: 47.5)
        await repo.store(detail: detail).committed()
        #expect(repo.newestScore(key)?.vo2max == 47.5)
        await repo.store(scores: [DailyScore(day: key, strain: 12, vo2max: 48.1)]).committed()
        #expect(repo.newestScore(key)?.vo2max == 48.1)
        #expect(repo.score(key)?.vo2max == 47.5)
        await repo.store(detail: detail).committed()
        #expect(repo.newestScore(key)?.vo2max == 47.5)
    }

    @Test func readsAreObservableThroughTheRevision() async {
        let (repo, clock, _) = makeRepo()
        let before = repo.revision
        await repo.store(scores: [DailyScore(day: DayFormat.string(from: clock.now()), strain: 4)]).committed()
        #expect(repo.revision == before + 1)
    }

    @Test func wipingTheStoreEmptiesEveryReadModel() async throws {
        let (repo, clock, env) = makeRepo()
        await repo.store(detail: MockData.todayDetail).committed()
        await repo.store(user: MockData.user).committed()
        await repo.store(insights: MockData.insights).committed()
        env.persistence.wipe()
        repo.invalidate()
        #expect(repo.day(DayFormat.string(from: clock.now())) == nil)
        #expect(repo.user() == nil && repo.insights().isEmpty)
    }

    @Test func demoDataNeverReachesTheAccountStore() async throws {
        let env = AppEnvironment.preview()   // demo on
        let repo = Repository(env: env)
        await repo.store(detail: MockData.todayDetail).committed()
        #expect(repo.day(MockData.todayDetail.score.day) != nil)
        let rows = try env.persistence.context.fetch(FetchDescriptor<CachedDay>())
        #expect(rows.isEmpty)
    }

    @Test func everyCachedTypeRoundTrips() async throws {
        let (repo, _, _) = makeRepo()
        let detail = try Fixture.decode(DayDetail.self, "day_detail")
        await repo.store(detail: detail).committed()
        #expect(try json(repo.day(detail.score.day)) == json(detail))

        let days = try Fixture.decode([DailyScore].self, "days")
        await repo.store(scores: days).committed()
        #expect(try json(days.compactMap { repo.score($0.day) }) == json(days.map { d in
            d.day == detail.score.day ? detail.score : d
        }))

        let trend = try Fixture.decode(TrendSeries.self, "trends")
        await repo.store(trend: trend, metric: .hrv, range: .week).committed()
        #expect(try json(repo.trend(.hrv, .week)) == json(trend))

        let insights = try Fixture.decode([Insight].self, "insights")
        await repo.store(insights: insights).committed()
        #expect(try json(repo.insights()) == json(insights))

        let user = try Fixture.decode(User.self, "me")
        await repo.store(user: user).committed()
        #expect(try json(repo.user()) == json(user))

        let sleep = try Fixture.decode(SleepRange.self, "sleep_range")
        await repo.store(sleepRange: sleep).committed()
        #expect(try json(repo.sleepRange(SleepRangeKind(rawValue: sleep.range) ?? .week)) == json(sleep))

        let workout = try Fixture.decode(WorkoutDetail.self, "workout_detail")
        await repo.store(workout: workout).committed()
        #expect(try json(repo.workout(workout.workout.id)) == json(workout))
    }

    @Test func trainDocumentsRoundTrip() throws {
        let store = TrainStore(inMemory: true)
        let plans = try Fixture.decode(PlansOverview.self, "train_plans")
        store.saveDocument(plans, key: "train.plans")
        #expect(try json(store.document(PlansOverview.self, key: "train.plans")) == json(plans))
        let today = try Fixture.decode(PlanToday.self, "train_plan_today")
        store.saveDocument(today, key: "train.today")
        #expect(try json(store.document(PlanToday.self, key: "train.today")) == json(today))
        let history = try Fixture.decode(ExerciseHistory.self, "train_exercise_history")
        store.saveDocument(history, key: "h")
        #expect(try json(store.document(ExerciseHistory.self, key: "h")) == json(history))
        let sessions = try Fixture.decode([SessionSummary].self, "train_sessions")
        store.saveDocument(sessions, key: "s")
        #expect(try json(store.document([SessionSummary].self, key: "s")) == json(sessions))
        store.removeDocument(key: "s")
        #expect(store.document([SessionSummary].self, key: "s") == nil)
    }
}

/// A detail requested before a range read keeps the range's score (request order), unless the detail's score was computed
/// later: a rescore between the two reads must not be lost (class 2, stale state; flag off too).
@Suite("Read model: a late detail against a later range")
@MainActor
struct LateDetailScoreTests {
    private func apply(range rangeAt: TimeInterval, detail detailAt: TimeInterval) async throws -> (row: DailyScore?, detail: DailyScore?) {
        let store = TrainStore(inMemory: true)
        let context = ModelContext(store.container)
        var receipt = WriteReceipt()
        let remote = try await MockDataSource.shared.day(MockData.today)
        let base = remote.score.computedAt ?? MockData.today
        var range = remote.score
        range.computedAt = base.addingTimeInterval(rangeAt)
        range.recovery = 40
        var late = remote
        late.score.computedAt = base.addingTimeInterval(detailAt)
        late.score.recovery = 70
        ReadModelWrites.apply(.scores([range]), in: context, now: MockData.today, into: &receipt)
        ReadModelWrites.apply(.detail(late, keepsScore: true), in: context, now: MockData.today, into: &receipt)
        let day = remote.score.day
        let row = try #require(try context.fetch(FetchDescriptor<CachedDay>()).first { $0.day == day })
        return (WireCoding.decode(DailyScore.self, row.scoreData), WireCoding.decode(DayDetail.self, row.detailData)?.score)
    }

    @Test func aDetailComputedLaterKeepsItsScore() async throws {
        let stored = try await apply(range: 0, detail: 3_600)
        #expect(stored.row?.recovery == 70 && stored.detail?.recovery == 70, "the rescore stays: \(stored)")
    }

    @Test func aDetailNotComputedLaterTakesTheRangeScore() async throws {
        for detailAt: TimeInterval in [0, -3_600] {
            let stored = try await apply(range: 0, detail: detailAt)
            #expect(stored.row?.recovery == 40 && stored.detail?.recovery == 40, "request order: \(stored)")
        }
    }
}

@Suite("Legacy cache migration")
@MainActor
struct LegacyCacheMigrationTests {
    @Test func importsOnceAndDeletesTheFiles() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let snapshot = LegacyCacheMigration.TodaySnapshot(
            today: MockData.todayDetail, history: Array(MockData.history.suffix(10)), user: MockData.user,
            insights: MockData.insights, readinessWeek: MockData.trend(.readiness, range: .week), fetchedAt: .now)
        try APIClient.jsonEncoder.encode(snapshot).write(to: dir.appendingPathComponent("today.json"))
        try APIClient.jsonEncoder.encode(Fixture.decode(PlansOverview.self, "train_plans"))
            .write(to: dir.appendingPathComponent("train.plans.json"))

        let (repo, _, env) = makeRepo()
        // One store for both, as in the app (`train: .shared` beside the Repository's own): a second container, made
        // after the Repository's, was the only one of the two that took inserts on iOS 17.0 (T0.6).
        let store = try #require(env.persistence as? TrainStore)
        let defaults = env.defaults
        LegacyCacheMigration.runOnce(into: repo, train: store, defaults: defaults, directory: dir)

        #expect(repo.day(MockData.todayDetail.score.day) != nil)
        #expect(repo.user()?.id == MockData.user.id)
        #expect(repo.insights().count == MockData.insights.count)
        #expect(repo.trend(.readiness, .week) != nil)
        #expect(store.document(PlansOverview.self, key: "train.plans") != nil)
        #expect(!FileManager.default.fileExists(atPath: dir.path))
        #expect(defaults.bool(forKey: LegacyCacheMigration.doneKey))

        // A second launch doesn't touch anything.
        env.persistence.wipe()
        repo.invalidate()
        LegacyCacheMigration.runOnce(into: repo, train: store, defaults: defaults, directory: dir)
        #expect(repo.user() == nil)
    }
}

@Suite("Repository: invalidation per kind")
@MainActor
struct RepositoryInvalidationTests {
    @Test func aTrendsWriteKeepsTheDecodedDays() async {
        let env = AppEnvironment.test()
        let repo = Repository(env: env)
        let key = DayFormat.string(from: env.clock.now())
        await repo.store(detail: MockData.todayDetail.with(day: key)).committed()
        _ = repo.day(key)
        let decoded = repo.decodes
        let days = repo.daysRevision

        await repo.store(trend: MockData.trend(.readiness, range: .week), metric: .readiness, range: .week).committed()

        _ = repo.day(key)
        #expect(repo.decodes == decoded) // the day wasn't decoded again
        #expect(repo.daysRevision == days) // and a view showing only days isn't re-rendered
        #expect(repo.trendsRevision > 0)
    }

    @Test func aDayWriteDecodesThatKindAgain() async {
        let env = AppEnvironment.test()
        let repo = Repository(env: env)
        let key = DayFormat.string(from: env.clock.now())
        await repo.store(detail: MockData.todayDetail.with(day: key)).committed()
        _ = repo.day(key)
        _ = repo.user()
        let decoded = repo.decodes

        await repo.store(scores: [DailyScore(day: key, strain: 3)]).committed()
        _ = repo.day(key)
        _ = repo.user()

        #expect(repo.decodes == decoded + 1) // the day again, not the user
    }

    @Test func invalidatingForgetsEveryKind() {
        let env = AppEnvironment.test()
        let repo = Repository(env: env)
        // Seeded, not written through: the user read below is the memo's, which `invalidate()` must forget.
        repo.seed(.user(MockData.user))
        _ = repo.user()
        let before = repo.revision
        repo.invalidate()
        #expect(repo.revision == before + Repository.Kind.allCases.count)
        let decoded = repo.decodes
        _ = repo.user()
        #expect(repo.decodes == decoded + 1)
    }
}

private extension DayDetail {
    func with(day: String) -> DayDetail {
        var d = self
        d.score = DailyScore(day: day, readiness: score.readiness, strain: score.strain)
        return d
    }
}

@Suite("Readiness widget snapshot")
@MainActor
struct ReadinessSnapshotTests {
    private let day = "2026-10-21"
    private let now = Date(timeIntervalSince1970: 1_792_560_000)

    /// A scored row has a `computed_at`; one without a readiness or the calibrating flag is the unscored placeholder.
    private func score(_ readiness: Int?, calibrating: Bool = false, nights: Int = 30, state: ScoringState? = nil) -> DailyScore {
        DailyScore(day: day, readiness: readiness, baselineDays: nights, calibrating: calibrating,
                   computedAt: readiness != nil || calibrating ? now : nil, scoringState: state)
    }

    private func make(_ today: DailyScore?, prior: [DailyScore] = [], state: ScoringState?) -> ReadinessSnapshot? {
        ReadinessSnapshot.make(day: day, presentation: .decide(TodayScoreFacts(day: day, today: today, scoringState: state,
                                                                               prior: prior)),
                               now: now)
    }

    /// 30 scored days before `day`, the newest (yesterday) at `readiness`; with HRV and resting HR unless `vitals` is false.
    private func history(readiness: Int = 76, vitals: Bool = true) -> [DailyScore] {
        let today = DayFormat.date(from: day)!
        return (1...30).reversed().map { offset in
            DailyScore(day: DayFormat.string(from: DayFormat.shift(today, days: -offset)), readiness: offset == 1 ? readiness : 70,
                       hrvMs: vitals ? 55 : nil, rhr: vitals ? 50 : nil, baselineDays: 30, computedAt: now)
        }
    }

    @Test func itShowsWhatTodayShows() {
        let previous = DailyScore(day: "2026-10-20", readiness: 76)
        #expect(make(score(84), prior: [previous], state: .pending)?.kind == .score)
        let pending = make(nil, prior: [previous], state: .pending)
        #expect(pending?.kind == .pending && pending?.previousReadiness == 76 && pending?.readiness == nil)
        #expect(make(score(nil, calibrating: true, nights: 3), state: .waitingForSleep)?.kind == .waitingForSleep) // the night first
        let calibrating = make(score(nil, calibrating: true, nights: 3), state: .scored)
        #expect(calibrating?.kind == .calibrating && calibrating?.baselineNights == 3)
        #expect(make(nil, prior: [previous], state: nil)?.kind == .waitingForSleep)
        #expect(make(nil, state: nil) == nil)
    }

    /// design.md §7 → Widget: one mapping per gauge.
    @Test func eachRowHasItsWidgetKind() throws {
        // D, today's readiness: the score (the widget has no note).
        let screenshot = DailyScore(day: day, readiness: 80, recovery: 75, strain: 0.9, baselineDays: 0, calibrating: true,
                                    computedAt: now, scoringState: .scored)
        let d = try #require(make(screenshot, prior: history(), state: .scored))
        #expect(d.kind == .score && d.readiness == 80 && d.previousReadiness == 76)
        // D from yesterday (today scored, no readiness): yesterday's readiness, dimmed.
        let noReadiness = score(nil, calibrating: true, nights: 0, state: .scored)
        let dYesterday = try #require(make(noReadiness, prior: history(readiness: 76), state: .scored))
        #expect(dYesterday.kind == .waitingForSleep && dYesterday.previousReadiness == 76 && dYesterday.readiness == nil)
        // B over a long history without HRV, with a readiness: the score on both (Today has the note).
        let b = try #require(make(screenshot, prior: history(vitals: false), state: .scored))
        #expect(b.kind == .score && b.readiness == 80 && b.previousReadiness == 76)
        // ... without one: the baselines, the heart-rate nights counted, and the latest readiness kept for tomorrow
        // (the widget's `asOf` dims it once the day turns).
        let bNights = try #require(make(noReadiness, prior: history(vitals: false), state: .scored))
        #expect(bNights.kind == .calibrating && bNights.baselineNights == 0 && bNights.previousReadiness == 76)
        // C from the unknown day: pending, never the baselines.
        let c = try #require(make(.empty(day: day), prior: history(), state: .pending))
        #expect(c.kind == .pending && c.previousReadiness == 76)
        // E: nothing to show.
        #expect(make(.empty(day: day), state: nil) == nil)
    }

    /// T2 criterion 7: Today and the widget read the same store and decide through the same function.
    @Test func theWidgetAndTodayAgree() throws {
        let screenshot = DailyScore(day: day, readiness: 80, recovery: 75, strain: 0.9, sleepActualMin: 430, baselineDays: 0,
                                    calibrating: true, computedAt: now, scoringState: .scored)
        let placeholder = DailyScore(day: day, state: .calibrating, computedAt: Date(timeIntervalSince1970: -62_135_596_800),
                                     scoringState: .pending)
        var twoHeartRateNights = history(vitals: false)
        for i in twoHeartRateNights.indices.suffix(2) { twoHeartRateNights[i].hrvMs = 55; twoHeartRateNights[i].rhr = 50 }
        // (today, history, GET /v1/me/sync's today, the backfill done, the widget's kind and number)
        let cases: [(DailyScore?, [DailyScore], ScoringState?, Bool, ReadinessSnapshot.Kind?, Int?)] = [
            (score(84), history(), .scored, true, .score, 84),                                    // A
            (score(nil, calibrating: true, nights: 3), Array(history().suffix(3)), .scored, true, .calibrating, 3), // B
            (screenshot, history(vitals: false), .scored, true, .score, 80),                     // B, needs HRV
            (score(nil, calibrating: true, nights: 0), twoHeartRateNights, .scored, true, .calibrating, 2), // B, no readiness
            (placeholder, history(), .pending, true, .pending, 76),                               // C, unscored today
            (nil, history(), .waitingForSleep, true, .waitingForSleep, 76),                       // C, no night yet
            (screenshot, history(), .scored, true, .score, 80),                                   // D, the screenshot
            (score(nil, calibrating: true, nights: 0), history(), .scored, true, .waitingForSleep, 76), // D from yesterday
            (nil, [], nil, false, nil, nil),                                                      // E, importing
            (nil, [], nil, true, nil, nil),                                                       // E, backfill done
        ]
        // Local noon on `day`: the repository's and the view model's "today" is `day` in any time zone.
        let noon = try #require(DayFormat.date(from: day)).addingTimeInterval(12 * 3_600)
        for (index, (today, prior, scoring, backfillDone, kind, number)) in cases.enumerated() {
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("readiness-\(UUID().uuidString).json")
            defer { try? FileManager.default.removeItem(at: file) }
            let env = AppEnvironment.test(clock: TestClock(now: noon))
            if backfillDone, let account = env.auth.accountID {
                var engine = SyncEngineState()
                engine.backfillDone = true
                engine.save(account: account, defaults: env.defaults)
            }
            let state = AppState(env: env)
            state.repository.widgetFile = file
            state.repository.reloadWidget = {}
            state.history = prior
            if let today { state.today = DayDetail(score: today, sleep: nil, workouts: []) }
            if let scoring {
                state.syncStatus = SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: nil, latest: [:],
                                              today: TodayState(day: day, state: scoring, scoredAt: nil, modelVersion: "x"),
                                              pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil)
            }
            state.repository.publishWidget()
            let sync = SyncService.ungated(env: env)
            let vm = TodayViewModel(state: state, sync: sync,
                                    coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                    apiStatus: APIStatus())
            let written = (try? Data(contentsOf: file)).flatMap { try? ReadinessSnapshot.decoder.decode(ReadinessSnapshot.self, from: $0) }
            // The same facts on both sides, and the same decision.
            let today = vm.facts.scores
            #expect(state.repository.widgetFacts.today == today.today, "case \(index)")
            #expect(state.repository.widgetFacts.prior == today.prior, "case \(index)")
            #expect(state.repository.widgetFacts.scoringState == today.scoringState, "case \(index)")
            let widgetSays = TodayPresentation.decide(state.repository.widgetFacts)
            #expect(widgetSays.row == vm.presentation.row && widgetSays.tiles == vm.presentation.tiles, "case \(index)")
            // What each shows.
            #expect(written?.kind == kind, "case \(index)")
            let shown = written?.kind == .score ? written?.readiness
                : written?.kind == .calibrating ? written?.baselineNights : written?.previousReadiness
            #expect(shown == number, "case \(index)")
            switch vm.hero {
            case .score where !vm.tilesDimmed && vm.readiness != nil:
                #expect(written?.kind == .score && written?.readiness == vm.readiness.map { Int($0) }, "case \(index)")
            case .score where vm.presentation.row == .firstImport:
                // E after the import: nothing scored, no widget, no tiles.
                #expect(written == nil && !vm.showsTiles && backfillDone, "case \(index)")
            case .score:
                #expect(written?.kind == .waitingForSleep && written?.previousReadiness == vm.readiness.map { Int($0) },
                        "case \(index)")
            case .calibrating(let nights):
                #expect(written?.kind == .calibrating && written?.baselineNights == nights, "case \(index)")
            case .pending(let night):
                #expect(written?.kind == (night.waitingForSleep ? .waitingForSleep : .pending), "case \(index)")
                #expect(written?.previousReadiness == night.previousReadiness.map { Int($0) }, "case \(index)")
            case .importing:
                // A signed-in test account with nothing scored is importing: the card, and no widget.
                #expect(vm.presentation.row == .firstImport && written == nil && !backfillDone, "case \(index)")
            }
        }
    }

    @Test func itIsWrittenOnlyWhenWhatItShowsChanged() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("readiness-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let a = try #require(make(score(84), state: nil))
        #expect(ReadinessSnapshot.publish(a, to: file))
        var later = a
        later.updatedAt = now.addingTimeInterval(600)
        #expect(!ReadinessSnapshot.publish(later, to: file)) // the same on the widget: no reload
        later.readiness = 85
        #expect(ReadinessSnapshot.publish(later, to: file))
        // The widget's copy decodes the same JSON (its keys and its ISO 8601 dates).
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
        #expect(json?["kind"] as? String == "score" && json?["readiness"] as? Int == 85)
        #expect(json?["updatedAt"] is String)
        #expect(ReadinessSnapshot.publish(nil, to: file)) // signed out: gone
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func theRepositoryPublishesAfterARefreshAndOnTheServersWord() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("readiness-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let (repo, clock, _) = makeRepo()
        #expect(repo.widgetFile == nil) // tests and previews never write the shared file
        repo.widgetFile = file
        let reloads = Counter()
        repo.reloadWidget = { reloads.add() }

        try await repo.refreshDay(clock.now())
        let written = try #require(ReadinessSnapshot.decoder.decode(ReadinessSnapshot.self, from: Data(contentsOf: file)) as ReadinessSnapshot?)
        #expect(written.kind == .score && written.day == DayFormat.string(from: clock.now()))
        #expect(reloads.value == 1)

        try await repo.refreshDay(clock.now(), force: true) // the same score again
        #expect(reloads.value == 1)
        repo.todayStatus = TodayState(day: "1999-01-01", state: .pending, scoredAt: nil, modelVersion: "x") // another day's
        #expect(reloads.value == 1)
    }
}

// MARK: - T0: "Baselines · 0 of 7" beside scored tiles
//
// Item 3. The decisive questions, answered by tests: can the app lose or invent `baseline_days` / `calibrating`
// on its own (c)? Can an unscored today produce the gauge (a)? What wire row does produce exactly the screenshot (b)?

@Suite("T0: calibration on Today")
@MainActor
struct CalibrationSourceTests {
    /// `GET /v1/days` example from API.md, trimmed to the fields that matter here.
    private func wire(baseline: String, readiness: String = "80", computedAt: String = "2026-10-21T16:02:11.123456Z") -> Data {
        Data("""
        {"day":"2026-10-21","readiness":\(readiness),"state":"balanced","recovery":75,"strain":0.9,"sleep_actual_min":430,
         "hrv_ms":58.2,"rhr":48.9,\(baseline)"computed_at":"\(computedAt)","scoring_state":"scored"}
        """.utf8)
    }

    private func decode(_ data: Data) throws -> DailyScore { try APIClient.jsonDecoder.decode(DailyScore.self, from: data) }

    // MARK: (c) the app's own round trip: negative results

    @Test func theWireFieldsSurviveTheReadModelRoundTrip() async throws {
        let env = AppEnvironment.test()
        let repo = Repository(env: env)
        for (days, calibrating) in [(0, true), (3, true), (30, false), (0, false)] {
            let key = "2026-10-21"
            let score = DailyScore(day: key, readiness: 80, recovery: 75, baselineDays: days, calibrating: calibrating,
                                   computedAt: env.clock.now(), scoringState: .scored)
            await repo.store(detail: DayDetail(score: score, sleep: nil, workouts: [])).committed()
            let viaDetail = try #require(repo.day(key)).score
            #expect(viaDetail.baselineDays == days && viaDetail.calibrating == calibrating)
            // The history list reads the same row; the detail wins over the list score, and both agree.
            await repo.store(scores: [score]).committed()
            let viaList = try #require(repo.history(from: DayFormat.date(from: key)!, to: DayFormat.date(from: key)!).first)
            #expect(viaList.baselineDays == days && viaList.calibrating == calibrating)
            #expect(repo.score(key)?.calibrating == calibrating)
        }
    }

    @Test func theLegacyCacheImportKeepsThemToo() throws {
        // LegacyCacheMigration stores the old JSON through the same encode/decode; it has no field of its own.
        let score = DailyScore(day: "2026-10-21", readiness: 80, baselineDays: 5, calibrating: true)
        let back = try #require(WireCoding.decode(DailyScore.self, WireCoding.encode(score)))
        #expect(back.baselineDays == 5 && back.calibrating)
    }

    // MARK: (a) an unscored today cannot make the gauge: negative results

    @Test func absentFieldsDecodeToNotCalibrating() throws {
        // A cached copy from before the field existed, or a platform that omits it: 0 days, calibrating false.
        let absent = try decode(wire(baseline: ""))
        #expect(absent.baselineDays == 0 && !absent.calibrating)
        var f = TodaySyncFacts(now: Date(timeIntervalSince1970: 1_792_600_000))
        f.today = absent
        f.hasScoredDay = true // the history is scored: not the first import
        #expect(TodayStates.hero(f) == .score) // never "0 of 7" from a missing field
    }

    @Test func anUnscoredDayIsNotCalibratingEither() throws {
        // API.md → GET /v1/days/{day}: all numbers null, state "calibrating", calibrating false, computed_at 0001.
        let unscored = try decode(Data((#"{"day":"2026-10-21","state":"calibrating","baseline_days":0,"calibrating":false,"#
            + #""computed_at":"0001-01-01T00:00:00Z"}"#).utf8))
        #expect(!TodayStates.isScored(unscored))
        var f = TodaySyncFacts(now: Date(timeIntervalSince1970: 1_792_600_000))
        f.today = unscored
        f.hasScoredDay = true
        #expect(TodayStates.hero(f) == .score)
        let empty = DailyScore.empty(day: "2026-10-21") // MockData.detail(for:) / unknown days
        #expect(empty.resolvedState == .calibrating && !empty.calibrating && empty.baselineDays == 0)
        f.today = empty
        #expect(TodayStates.hero(f) == .score)
        // And the tiles of such a row are blank, they cannot show "Recovery 75 %": the screenshot's today was scored.
        #expect(empty.recovery == nil && unscored.recovery == nil)
    }

    // MARK: (b) the row that reproduces the screenshot

    @Test func aScoredRowWithCalibratingTrueAndZeroBaselineDaysIsTheScreenshot() throws {
        let row = try decode(wire(baseline: #""baseline_days":0,"calibrating":true,"#))
        #expect(row.readiness == 80 && row.recovery == 75 && row.calibrating && row.baselineDays == 0)
        var f = TodaySyncFacts(now: Date(timeIntervalSince1970: 1_792_600_000))
        f.today = row
        f.hasScoredDay = true
        // Without a history behind it (a new account), Today's gauge is Baselines 0 of 7 ...
        #expect(TodayStates.hero(f) == .calibrating(nights: 0))
        // ... and the widget, deciding from the same facts (T2), agrees instead of showing the score.
        let widget = ReadinessSnapshot.make(day: row.day, presentation: .decide(f.scores),
                                            now: Date(timeIntervalSince1970: 1_792_600_000))
        #expect(widget?.kind == .calibrating && widget?.baselineNights == 0)
    }

    /// Desired (brief §2 table): a calibrating flag on a scored today with ≥ 7 scored days behind it is not
    /// "0 of 7 nights"; the latest scored day's readiness shows with a "Recalculating" note. T2 decides the exact
    /// state; what must hold is that the gauge does not contradict its own tiles and the widget.
    @Test func todayDoesNotShowBaselinesBesideItsScoredTiles() throws {
        let row = try decode(wire(baseline: #""baseline_days":0,"calibrating":true,"#))
        let now = Date(timeIntervalSince1970: 1_792_600_000)
        var f = TodaySyncFacts(now: now)
        f.today = row
        f.hasScoredDay = true
        // 30 scored days with HRV and resting HR: the baselines the platform says it lacks are there.
        f.prior = (1...30).reversed().map {
            DailyScore(day: DayFormat.string(from: DayFormat.shift(now, days: -$0)), readiness: 78, hrvMs: 55, rhr: 50,
                       baselineDays: 30)
        }
        #expect(TodayStates.hero(f) != .calibrating(nights: 0))
        let p = TodayPresentation.decide(f.scores)
        #expect(p.row == .recalculating && p.gauge == .readiness(80) && p.note == .recalculating)
        #expect(p.tiles.source == row && !p.tiles.isEarlierDay) // the gauge's day, the tiles' day
        #expect(ReadinessSnapshot.make(day: row.day, presentation: p, now: now)?.kind == .score)
    }

    /// `resolvedState` keeps the platform's D4 reading (null state, no readiness → calibrating; design.md §7), so
    /// the unknown day's own state is `standing`, and nothing presents it as calibrating.
    @Test func theUnknownDayHasItsOwnState() {
        let empty = DailyScore.empty(day: "2026-10-21")
        #expect(empty.state == nil && !empty.calibrating)
        #expect(empty.standing == .unscored)
    }

    /// The whole path in the app: wire row → repository → AppState.today → TodayViewModel: tiles say 75 %, the
    /// hero says baselines, from one `DailyScore`.
    @Test func gaugeAndTilesComeFromTheSameRow() async throws {
        let env = AppEnvironment.test()
        let state = AppState(env: env)
        let row = try decode(wire(baseline: #""baseline_days":0,"calibrating":true,"#))
        state.history = (1...30).map { DailyScore(day: DayFormat.string(from: DayFormat.shift(env.clock.now(), days: -$0)),
                                                  readiness: 70, baselineDays: 30) }
        state.today = DayDetail(score: DailyScore(day: DayFormat.string(from: env.clock.now()), readiness: row.readiness,
                                                  recovery: row.recovery, strain: row.strain,
                                                  sleepActualMin: row.sleepActualMin, baselineDays: 0, calibrating: true,
                                                  computedAt: env.clock.now(), scoringState: .scored),
                                sleep: nil, workouts: [])
        let sync = SyncService.ungated(env: env)
        let vm = TodayViewModel(state: state, sync: sync,
                                coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                apiStatus: APIStatus())
        // The history has no HRV or resting HR: legitimately calibrating (row B). Not "0 of 7" beside these tiles
        // (lead decision 2, amended): the platform's readiness from the same row, and the note says why.
        #expect(vm.recovery == 75 && vm.tileCaption == nil)                   // tile
        #expect(vm.hero == .score && vm.readiness == 80 && vm.readinessDelta == nil) // gauge
        #expect(vm.gaugeNote == .needsVitals)
        // With HRV and resting HR in the history it's the screenshot: the score, from the same row (row D).
        state.history = (1...30).map { DailyScore(day: DayFormat.string(from: DayFormat.shift(env.clock.now(), days: -$0)),
                                                  readiness: 70, hrvMs: 55, rhr: 50, baselineDays: 30) }
        #expect(vm.hero == .score && vm.readiness == 80 && vm.readinessDelta == nil)
        #expect(vm.recovery == 75 && !vm.tilesDimmed)
        #expect(vm.gaugeNote == .recalculating)
    }
}
