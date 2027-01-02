import Auth
import Foundation
import HealthKit
import Testing
@testable import Ryft

@Suite("Sync engine: late Apple Health access")
@MainActor
struct SyncLateAccessTests {
    private let clock = TestClock()
    private let api = MockPlatformAPI()
    private let hr = HealthStream.quantity(.heartRate)

    private var night: HealthDelta {
        let wake = clock.now().addingTimeInterval(-86_400)
        return HealthDelta(sleep: [SleepSegment(start: wake.addingTimeInterval(-28_800), end: wake, stage: .asleep, source: "Watch")])
    }

    private var readings: HealthDelta {
        HealthDelta(samples: [0.0, 60.0].map { offset in
            let time = clock.now().addingTimeInterval(-86_400 + offset)
            return Sample(type: .heartRate, start: time, end: time, value: 60, unit: "bpm", source: "Watch")
        })
    }

    private func workout(from bundle: String) -> Workout {
        Workout(id: UUID(), activity: "strength", start: clock.now().addingTimeInterval(-3_600), end: clock.now(),
                avgHr: nil, maxHr: nil, energyKcal: nil, distanceM: nil, source: "Watch", sourceBundleId: bundle)
    }

    @Test func lostPageAckKeepsAnchorUntilDuplicateSuccess() async throws {
        let watch = workout(from: "test.watch")
        let health = MockHealthStore(pages: [.workouts: [HealthDelta(workouts: [watch])]])
        health.access = .asked
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let server = PageStore()
        api.refuses = { server.store($0) }
        let first = SyncService.ungated(env: env)
        _ = try? await first.upload()
        try #require(server.calls == 1)
        api.syncResponse = SyncResponse(samples: 0, sleep: 0, workouts: 0, daysTouched: [],
            ignored: SyncIgnored(samples: .none, sleep: .none, workouts: IgnoredCounts(duplicate: 1, outsideWindow: 0, unknownType: 0)))
        _ = try await SyncService.ungated(env: env).upload()
        _ = try await SyncService.ungated(env: env).upload()
        #expect(server.calls == 2 && server.ids == [watch.id])
    }

    private final class PageStore: @unchecked Sendable {
        private let lock = NSLock()
        private(set) var calls = 0
        private(set) var ids: Set<UUID> = []
        func store(_ request: SyncRequest) -> APIError? {
            lock.withLock {
                calls += 1
                ids.formUnion(request.workouts.map(\.id))
                return calls == 1 ? .transport(URLError(.timedOut)) : nil
            }
        }
    }

    @Test func lateAccessBringsTheHistory() async throws {
        let watch = workout(from: "com.garmin.connect.mobile")
        // The records already exist when HealthKit first answers. A committed end anchor would skip them.
        let health = MockHealthStore(pages: [.sleep: [night], hr: [readings], .workouts: [HealthDelta(workouts: [watch])]])
        health.access = .asked
        health.unreadable = [.sleep, hr]
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))

        _ = try await sync.upload()
        try #require(api.syncRequests.flatMap(\.workouts).map(\.id) == [watch.id])
        #expect(api.syncRequests.count == 1)
        #expect(sync.awaitsFirstHealthData)

        health.unreadable = []
        _ = try await sync.upload()
        #expect(api.syncRequests.flatMap(\.sleep).map(\.start) == night.sleep.map(\.start))
        #expect(api.syncRequests.flatMap(\.samples).map(\.start) == readings.samples.map(\.start))
        #expect(api.syncRequests.flatMap(\.workouts).map(\.id) == [watch.id])
    }

    @Test func anEmptyStreamKeepsNoAnchor() async throws {
        let health = MockHealthStore(streams: [.sleep])
        let sync = SyncService.ungated(env: .test(health: health, clock: clock))

        for run in 1...2 {
            _ = try await sync.upload()
            #expect(!health.hasAnchor(for: .sleep))
            #expect(health.anchoredReads == run)
        }
    }

    /// Passes today by design. An empty stream still counts as drained for progress.
    @Test func anEmptyForGoodStreamDoesNotKeepTheImportOpen() async throws {
        let health = MockHealthStore(streams: [.sleep, hr], pages: [hr: [readings]])
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))

        for _ in 1...2 {
            _ = try await sync.upload()
            #expect(sync.engineState.backfillDone)
            #expect(sync.backlogBytes == nil)
            #expect(sync.engineState.streams["sleep"]?.backfilled == true)
            #expect(api.syncRequests.map(\.samples.count) == [2])
            #expect(api.syncRequests.flatMap(\.sleep).isEmpty)
        }
    }

    @Test func aCompletedPassLeavesNothingToSchedule() async throws {
        let health = MockHealthStore(streams: [.sleep, .workouts, hr, .quantity(.bodyMass)], pages: [.sleep: [night], hr: [readings]])
        health.unreadable = [.sleep, .quantity(.bodyMass)]
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)

        _ = try await sync.upload()
        #expect(health.streams.allSatisfy { sync.engineState.streams[$0.anchorID]?.backfilled == true })
        #expect(sync.backlogBytes == nil)
        #expect(SyncService.ungated(env: env).backlogBytes == nil)
    }

    @Test func aCancelledLateImportStaysEligible() async throws {
        let pages = (1...3).map { _ in
            clock.advance(by: .seconds(86_400))
            return night
        }
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: pages])
        health.unreadable = [.sleep]
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        _ = try await sync.upload()
        try #require(sync.engineState.backfillDone && sync.backlogBytes == nil)

        health.unreadable = []
        // The mock accepts the in-flight second page. Cancellation leaves the third for the next run.
        api.beforeSync = { [weak api] in
            if api?.count("sync") == 2 { withUnsafeCurrentTask { $0?.cancel() } }
        }
        await #expect(throws: CancellationError.self) { _ = try await sync.upload() }
        api.beforeSync = nil
        let relaunched = SyncService.ungated(env: env)
        try #require(api.syncRequests.count == 2 && relaunched.engineState.streams["sleep"]?.backfilled == false)
        #expect(relaunched.engineState.backlogBytes == 0)
        #expect(relaunched.backlogBytes != nil)
        _ = try await relaunched.upload()
        #expect(api.syncRequests.flatMap(\.sleep).map(\.start) == pages.flatMap(\.sleep).map(\.start))
        #expect(relaunched.backlogBytes == nil)
    }

    @Test func stoppingDuringLateHistoryLeavesABacklog() async throws {
        let health = MockHealthStore(streams: [.sleep, hr])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        _ = try await sync.upload()
        try #require(sync.engineState.backfillDone)

        // Append after the empty pass so even an engine that kept its anchor reaches the stop.
        health.pages = [hr: readings.samples.map { HealthDelta(samples: [$0]) }]
        api.beforeSync = { [weak sync] in await sync?.stopAfterCurrentPage() }
        _ = try await sync.upload()
        try #require(sync.hasBacklog && api.syncRequests.count == 1)
        #expect(sync.engineState.streams["sleep"]?.backfilled == true)
        #expect(sync.engineState.streams[hr.anchorID]?.backfilled == false)
        let partial = try #require(sync.engineState.streams[hr.anchorID])
        let expected = SyncEngineState.unmeasuredStreamBytes - partial.bytes
        #expect(sync.engineState.backlogBytes == expected)
        #expect(sync.backlogBytes == expected)

        api.beforeSync = nil
        let relaunched = SyncService.ungated(env: env)
        #expect(relaunched.backlogBytes == expected)
        _ = try await relaunched.upload()
        #expect(api.syncRequests.flatMap(\.samples).count == 2)
        #expect(relaunched.backlogBytes == nil)
    }

    @Test func onlyMeasuredStreamsSetTheAverage() {
        var blind = SyncEngineState.StreamProgress()
        blind.backfilled = true
        var measured = blind
        measured.bytes = 400
        var partial = SyncEngineState.StreamProgress()
        partial.bytes = 500
        let streams = ["sleep": blind, "steps": measured, hr.anchorID: partial]
        #expect(SyncEngineState.backlogEstimate(streams, remaining: ["workouts", hr.anchorID]) == 400)
        #expect(SyncEngineState.backlogEstimate(streams, remaining: [hr.anchorID]) == 1)
    }

    @Test func ownWorkoutsAloneCommitNoAnchor() async throws {
        let own = try #require(SyncEngine.ownBundleID)
        let page = HealthDelta(workouts: [workout(from: own)])
        let health = MockHealthStore(streams: [.workouts], pages: [.workouts: [page]])
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))

        _ = try await sync.upload()
        #expect(api.syncRequests.isEmpty)
        #expect(!health.hasAnchor(for: .workouts))
    }

    @Test func aDeletionsOnlyPageStillCommits() async throws {
        let health = MockHealthStore(streams: [.sleep])
        let deleted = UUID()
        health.deletions = [.sleep: [deleted]]
        let env = AppEnvironment.test(health: health, clock: clock)
        let account = try #require(env.auth.accountID)
        let sync = SyncService.ungated(env: env)

        _ = try await sync.upload()
        #expect(health.hasAnchor(for: .sleep))
        #expect(sync.engineState.pendingDeletions == 1)
        _ = try await sync.upload()
        let kept = PendingDeletions.load(account: account, defaults: env.defaults)
        #expect(kept["sleep"] == [deleted.uuidString.lowercased()])
    }

    private let oldState = Data("""
    {"phase":"idle","recentDone":true,"backfillDone":true,"streams":{
      "sleep":{"records":0,"backfilled":true},"heart_rate":{"records":2,"backfilled":true}
    }}
    """.utf8)

    @Test func aStateBeforeBlindAnchorMigrationDecodes() throws {
        let state = try JSONDecoder().decode(SyncEngineState.self, from: oldState)
        #expect(state.blindAnchorsChecked.isEmpty)
        #expect(state.streams[hr.anchorID]?.records == 2)
    }

    @Test func caughtInstallsLoseOnlyTheBlindAnchorsOnce() async throws {
        // A scripted empty page makes the restart observable and keeps sleep eligible for a mistaken second drop.
        let health = MockHealthStore(streams: [.sleep, hr], pages: [.sleep: [HealthDelta()], hr: [readings]],
                                     recent: [.sleep: [night]])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let account = try #require(env.auth.accountID)
        env.defaults.set(oldState, forKey: SyncEngineState.keyPrefix + account)
        let end = try await health.nextPage(.sleep, after: nil, limit: 1)
        health.commit(end, for: .sleep, scope: health.anchorScope)
        let sent = try await health.nextPage(hr, after: nil, limit: 2)
        health.commit(sent, for: hr, scope: health.anchorScope)
        let before = health.pageReads
        let sync = SyncService.ungated(env: env)

        _ = try await sync.upload()
        #expect(health.dropped == [.sleep])
        #expect(health.pageReads == before + 1)
        #expect(!health.hasAnchor(for: .sleep))
        #expect(health.hasAnchor(for: hr))
        #expect(sync.engineState.recentDone && sync.engineState.blindAnchorsChecked == ["sleep", hr.anchorID])
        #expect(health.recentReads == 0 && api.syncRequests.isEmpty)

        health.commit(end, for: .sleep, scope: health.anchorScope)
        _ = try await sync.upload()
        #expect(health.dropped == [.sleep])
        #expect(health.hasAnchor(for: .sleep))
        #expect(health.pageReads == before + 1)
        #expect(sync.engineState.recentDone && health.recentReads == 0)
    }

    @Test func aStreamEnabledLaterIsCheckedThen() async throws {
        let health = MockHealthStore(streams: [.sleep], pages: [hr: [readings]])
        let end = try await health.nextPage(hr, after: nil, limit: 2)
        health.commit(end, for: hr)
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))

        _ = try await sync.upload()
        try #require(health.hasAnchor(for: hr) && sync.engineState.blindAnchorsChecked == ["sleep"])
        health.streams.append(hr)
        _ = try await sync.upload()
        #expect(health.dropped == [.sleep, hr])
        #expect(sync.engineState.blindAnchorsChecked == ["sleep", hr.anchorID])
        #expect(api.syncRequests.flatMap(\.samples).count == 2)
    }

    @Test func aStreamEnabledDuringARunWaitsForItsCheck() async throws {
        let pages = readings.samples.map { HealthDelta(samples: [$0]) }
        let health = MockHealthStore(streams: [.sleep], pages: [hr: Array(pages.prefix(1))], recent: [.sleep: [night]])
        health.unreadable = [hr]
        let end = try await health.nextPage(hr, after: nil, limit: 1)
        health.commit(end, for: hr)
        health.pages[hr] = pages
        health.unreadable = []
        let before = health.anchoredReads
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))
        // Force a recent window despite the seeded anchor. Its upload enables heart rate before the anchored drain.
        sync.resendRecent()
        api.beforeSync = { [hr] in health.streams = [.sleep, hr] }
        _ = try await sync.upload()
        api.beforeSync = nil
        try #require(health.streams.contains(hr) && sync.engineState.backfillDone)
        #expect(health.anchoredReads == before + 1)
        #expect(api.syncRequests.flatMap(\.samples).isEmpty)

        _ = try await sync.upload()
        #expect(health.dropped == [.sleep, hr])
        #expect(api.syncRequests.flatMap(\.samples).map(\.start) == readings.samples.map(\.start))
    }

    private func recentOnlySync(_ health: MockHealthStore) throws -> SyncService {
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let account = try #require(env.auth.accountID)
        var state = SyncEngineState()
        state.recentDone = true
        state.backfillDone = true
        state.streams["sleep", default: .init()].recentRecords = 1
        state.streams["sleep"]?.backfilled = true
        state.save(account: account, defaults: env.defaults)
        return SyncService.ungated(env: env)
    }

    @Test func recentUploadsDontProtectABlindAnchor() async throws {
        let history = night
        clock.advance(by: .seconds(4 * 86_400))
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: [history]])
        let end = try await health.nextPage(.sleep, after: nil, limit: 1)
        health.commit(end, for: .sleep)
        let sync = try recentOnlySync(health)

        _ = try await sync.upload()
        #expect(health.dropped == [.sleep])
        #expect(api.syncRequests.flatMap(\.sleep).map(\.start) == history.sleep.map(\.start))
    }

    @Test func aRecentWindowAloneDoesNotCommitAnEmptyRead() async throws {
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: [night]])
        health.unreadable = [.sleep]
        let sync = try recentOnlySync(health)

        _ = try await sync.upload()
        #expect(health.anchoredReads == 1)
        #expect(!health.hasAnchor(for: .sleep))
        #expect(!sync.lastRunFoundNoHealthData)
    }

    @Test func aStreamWithRecordsBehavesAsBefore() async throws {
        let health = MockHealthStore(streams: [hr], pages: [hr: [readings]])
        let sync = SyncService.ungated(env: .test(api: api, health: health, clock: clock))

        for _ in 1...3 {
            _ = try await sync.upload()
            #expect(api.syncRequests.map(\.samples.count) == [2])
            #expect(health.hasAnchor(for: hr))
        }
    }

    @Test func aFailedFirstPageLeavesNoAnchorOrRecord() async throws {
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: [night]])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        api.failNext = APIError.http(500, "")
        await #expect(throws: APIError.self) { _ = try await sync.upload() }
        let saved = SyncEngineState.load(account: env.auth.accountID, defaults: env.defaults)
        #expect(saved.streams["sleep"]?.hasReturned != true)
        #expect(!health.hasAnchor(for: .sleep))

        _ = try await sync.upload()
        #expect(api.syncRequests.flatMap(\.sleep).count == 1)
        #expect(health.hasAnchor(for: .sleep))
        #expect(sync.engineState.streams["sleep"]?.hasReturned == true)
    }

    @Test func aRunThatLostItsAccountDoesNotSpendTheMigration() async throws {
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: [night]])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let account = try #require(env.auth.accountID)
        let sync = SyncService.ungated(env: env)
        health.scope = account
        let end = try await health.nextPage(.sleep, after: nil, limit: 1)
        health.commit(end, for: .sleep)
        health.scope = "other"
        health.commit(end, for: .sleep)
        health.scope = account
        // The scope changes after the service captures it, before the engine tries to drop the anchor.
        sync.gate = {
            health.scope = "other"
            return nil
        }
        await #expect(throws: CancellationError.self) { _ = try await sync.upload() }
        #expect(health.dropped.isEmpty && health.hasAnchor(for: .sleep))
        #expect(SyncEngineState.load(account: account, defaults: env.defaults).blindAnchorsChecked.isEmpty)

        health.scope = account
        try #require(health.hasAnchor(for: .sleep))
        sync.gate = { nil }
        _ = try await sync.upload()
        #expect(health.dropped == [.sleep] && sync.engineState.blindAnchorsChecked == ["sleep"])
        #expect(api.syncRequests.flatMap(\.sleep).count == 1)
    }

    @Test func heldAndDeclinedRunsLeaveTheMigrationPending() async throws {
        let health = MockHealthStore(streams: [.sleep])
        health.commit(HealthPage(delta: HealthDelta(), anchor: nil, more: false), for: .sleep)
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        env.settings.healthIntroDone = true
        let sync = SyncService(env: env)
        _ = try await sync.upload()
        env.settings.healthIntroDeclined = true
        sync.gate = { nil }
        _ = try await sync.upload()
        #expect(health.hasAnchor(for: .sleep) && health.dropped.isEmpty)
        #expect(health.limits.isEmpty && api.syncRequests.isEmpty)
        #expect(SyncEngineState.load(account: env.auth.accountID, defaults: env.defaults).blindAnchorsChecked.isEmpty)
    }

    @Test func onlyACompletedPassCanReportMissingHealthData() async throws {
        let watch = workout(from: "com.garmin.connect.mobile")
        let health = MockHealthStore(streams: [.sleep, .workouts], pages: [.workouts: [HealthDelta(workouts: [watch])]])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        _ = try await sync.upload()
        #expect(sync.lastRunFoundNoHealthData)
        sync.accountChanged()
        #expect(!sync.lastRunFoundNoHealthData)

        _ = try await sync.upload()
        #expect(sync.lastRunFoundNoHealthData)
        env.settings.healthIntroDeclined = true
        _ = try await sync.upload()
        #expect(!sync.lastRunFoundNoHealthData)

        env.settings.healthIntroDeclined = false
        health.pages[.sleep] = [night]
        _ = try await sync.upload()
        #expect(!sync.lastRunFoundNoHealthData && sync.awaitsFirstHealthData)
    }

    private func switchingEnvironment(health: MockHealthStore) throws -> (AppEnvironment, Session) {
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)"))
        let next = Session.preview(id: UUID())
        let client = MockAuthClient(session: .preview(), signInSession: next)
        // Keep both accounts' state in the same defaults so a wipe can't hide a scope error.
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true }, now: { [clock] in clock.now() }, authEntry: .legacy, restoreClock: clock)
        let env = AppEnvironment.test(api: api, health: health, clock: clock, auth: auth, defaults: defaults)
        return (env, next)
    }

    @Test func oneAccountsEmptyStreamsDontMakeTheNextSkip() async throws {
        let health = MockHealthStore(streams: [.sleep, hr], pages: [.sleep: [night], hr: [readings]])
        let (env, next) = try switchingEnvironment(health: health)
        let auth = env.auth
        let defaults = env.defaults
        let sync = SyncService.ungated(env: env)
        let first = try #require(auth.accountID)
        health.scope = first
        health.unreadable = [.sleep, hr]
        _ = try await sync.upload()
        let empty = sync.engineState
        try #require(empty.backfillDone && api.syncRequests.isEmpty)

        await auth.handle(SupabaseConfig.redirectURL)
        let second = next.user.id.uuidString
        try #require(auth.accountID == second && first != second)
        health.scope = second
        health.unreadable = []
        sync.accountChanged()
        #expect(!health.hasAnchors)
        #expect(sync.engineState == SyncEngineState())
        _ = try await sync.upload()

        #expect(api.syncRequests.flatMap(\.sleep).count == 1)
        #expect(api.syncRequests.flatMap(\.samples).count == 2)
        #expect(SyncEngineState.load(account: first, defaults: defaults) == empty)
        let saved = SyncEngineState.load(account: second, defaults: defaults)
        #expect(saved.streams["sleep"]?.records == 1 && saved.streams[hr.anchorID]?.records == 2)
    }
}

extension SyncLateAccessTests {
    private func home(_ env: AppEnvironment, sync: SyncService) -> (HomeSyncModel, FakeSteps) {
        let steps = FakeSteps(clock: clock)
        steps.currentBinding = AccountBinding(env)
        steps.touched = []
        steps.onUpload = { await sync.syncNow() }
        let coordinator = SyncCoordinator(steps: steps, clock: clock)
        return (HomeSyncModel(state: AppState(env: env), sync: sync, coordinator: coordinator), steps)
    }

    private func foreground(after delay: Duration, access: HealthAccess = .asked, declined: Bool = false,
                            withSleepAndVitals: Bool = false) async throws -> (HomeSyncModel, FakeSteps) {
        let health = withSleepAndVitals ? MockHealthStore(streams: [.sleep, hr], pages: [.sleep: [night], hr: [readings]])
            : MockHealthStore(streams: [.sleep])
        health.access = access
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        try #require(health.anchoredReads == health.streams.count && model.lastSync == clock.now())
        env.settings.healthIntroDeclined = declined
        clock.advance(by: delay)
        await model.enterForeground()
        return (model, steps)
    }

    @Test func theFirstForegroundSyncLeavesTheThirtySeconds() async throws {
        let health = MockHealthStore(streams: [.sleep])
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let (model, steps) = home(env, sync: SyncService.ungated(env: env))
        try #require(model.lastSync == nil)
        await model.enterForeground()
        try #require(health.anchoredReads == 1 && model.lastSync == clock.now())

        clock.advance(by: .seconds(31))
        await model.enterForeground()
        #expect(steps.count("upload") == 2)
        #expect(health.anchoredReads == 2)
    }

    @Test func aStarvedAccountSyncsAgainOnTheNextForegroundEntry() async throws {
        let health = MockHealthStore(streams: [.sleep], pages: [.sleep: [night]])
        health.unreadable = [.sleep]
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        try #require(health.anchoredReads == 1 && api.syncRequests.isEmpty)

        health.unreadable = []
        clock.advance(by: .seconds(60))
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
        #expect(health.anchoredReads == 2)
        #expect(api.syncRequests.flatMap(\.sleep).count == 1)
    }

    @Test func missingSleepAloneRetriesAfterOneMinute() async throws {
        let health = MockHealthStore(streams: [.sleep, hr], pages: [.sleep: [night], hr: [readings]])
        health.unreadable = [.sleep]
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        try #require(api.syncRequests.flatMap(\.samples).count == 2 && !sync.lastRunFoundNoHealthData)

        health.unreadable = []
        clock.advance(by: .seconds(60))
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
        #expect(api.syncRequests.flatMap(\.sleep).count == 1)
        #expect(!sync.awaitsFirstHealthData)
    }

    @Test func retriesBackOffToFiveMinutes() async throws {
        let (model, steps) = try await foreground(after: .seconds(31))
        try #require(steps.count("upload") == 1)
        for (index, floor) in [60, 120, 240, 300, 300].enumerated() {
            clock.advance(by: .seconds(31))
            await model.enterForeground()
            #expect(steps.count("upload") == index + 1)
            clock.advance(by: .seconds(floor - 31))
            await model.enterForeground()
            #expect(steps.count("upload") == index + 1)
            clock.advance(by: .seconds(1))
            await model.enterForeground()
            #expect(steps.count("upload") == index + 2)
        }
    }

    @Test func aHeldRetryUsesItsStartTime() async throws {
        let env = AppEnvironment.test(api: api, clock: clock)
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        let last = clock.now()
        sync.gate = { .gate(.consentRequired) }
        clock.advance(by: .seconds(299))
        await model.enterForeground()
        try #require(steps.count("upload") == 1 && model.lastSync == last)

        clock.advance(by: .seconds(31))
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
        clock.advance(by: .seconds(30))
        await model.enterForeground()
        #expect(steps.count("upload") == 2)
    }

    @Test func anotherAccountStartsAtThirtySeconds() async throws {
        let (env, next) = try switchingEnvironment(health: MockHealthStore())
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        clock.advance(by: .seconds(31))
        await model.enterForeground()
        try #require(steps.count("upload") == 1)

        await env.auth.handle(SupabaseConfig.redirectURL)
        try #require(env.auth.accountID == next.user.id.uuidString)
        sync.accountChanged()
        steps.currentBinding = AccountBinding(env)
        _ = try await sync.upload()
        clock.advance(by: .seconds(31))
        await model.enterForeground()
        #expect(steps.count("upload") == 2)
    }

    @Test func decliningResetsTheRetryFloor() async throws {
        let env = AppEnvironment.test(api: api, clock: clock)
        let sync = SyncService.ungated(env: env)
        let (model, steps) = home(env, sync: sync)
        _ = try await sync.upload()
        clock.advance(by: .seconds(31))
        await model.enterForeground()
        try #require(steps.count("upload") == 1)

        env.settings.healthIntroDeclined = true
        await model.enterForeground()
        env.settings.healthIntroDeclined = false
        clock.advance(by: .seconds(31))
        await model.enterForeground()
        #expect(steps.count("upload") == 2)
    }

    @Test func notBeforeTheFloor() async throws {
        let (_, steps) = try await foreground(after: .seconds(10))
        #expect(steps.count("upload") == 0)
    }

    @Test func theRetryStartsWithUploadOnlyAfterThirtySeconds() async throws {
        let (_, atFloor) = try await foreground(after: .seconds(30))
        #expect(atFloor.count("upload") == 0)
        let (_, due) = try await foreground(after: .seconds(31))
        #expect(due.events.first == "upload")
    }

    @Test func notWhenDeclined() async throws {
        let (_, steps) = try await foreground(after: .seconds(60), declined: true)
        #expect(steps.count("upload") == 0)
    }

    @Test func notWhenNeverAsked() async throws {
        let (_, steps) = try await foreground(after: .seconds(60), access: .notAsked)
        #expect(steps.count("upload") == 0)
    }

    @Test func anAccountWithSleepKeepsTheFiveMinutes() async throws {
        let (model, steps) = try await foreground(after: .seconds(299), withSleepAndVitals: true)
        #expect(steps.count("upload") == 0)
        clock.advance(by: .seconds(2))
        await model.enterForeground()
        #expect(steps.count("upload") == 1)
    }
}

// Share the serialized suite with the other tests that temporarily change the live account scope.
extension AnchorScopeTests {
    @Test func anotherAccountsCommitAndDropChangeNothing() throws {
        let storage = UserDefaults.standard
        let store = HealthKitManager.shared
        let previous = AccountScope.current(storage)
        let a = "test-a.\(UUID().uuidString)"
        let b = "test-b.\(UUID().uuidString)"
        let stream = HealthStream.quantity(.vo2max)
        defer {
            storage.set(previous, forKey: AccountScope.defaultsKey)
            for account in [a, b] { storage.removeObject(forKey: "hk.anchor.\(account).\(stream.anchorID)") }
        }
        storage.set(b, forKey: AccountScope.defaultsKey)
        let data = try NSKeyedArchiver.archivedData(withRootObject: HKQueryAnchor(fromValue: 42), requiringSecureCoding: true)
        let page = HealthPage(delta: HealthDelta(), anchor: data, more: false)

        store.commit(page, for: stream, scope: a)
        store.commit(page, for: stream, scope: nil)
        #expect(store.anchor(for: stream.anchorID) == nil)
        store.commit(page, for: stream, scope: b.uppercased())
        try #require(store.anchor(for: stream.anchorID) != nil)
        store.dropAnchor(for: stream, scope: a)
        store.dropAnchor(for: stream, scope: nil)
        #expect(store.anchor(for: stream.anchorID) != nil)
        store.dropAnchor(for: stream, scope: b.uppercased())
        #expect(store.anchor(for: stream.anchorID) == nil)
    }

    @Test func theDeveloperKeyModeStillCommits() throws {
        let storage = UserDefaults.standard
        let store = HealthKitManager.shared
        let stream = HealthStream.quantity(.vo2max)
        let key = "hk.anchor.signed-out.\(stream.anchorID)"
        let previous = AccountScope.current(storage)
        let saved = storage.object(forKey: key)
        defer {
            storage.set(saved, forKey: key)
            storage.set(previous, forKey: AccountScope.defaultsKey)
        }
        storage.removeObject(forKey: AccountScope.defaultsKey)
        storage.removeObject(forKey: key)
        try #require(store.anchorScope == nil)
        let data = try NSKeyedArchiver.archivedData(withRootObject: HKQueryAnchor(fromValue: 42), requiringSecureCoding: true)
        let page = HealthPage(delta: HealthDelta(), anchor: data, more: false)
        store.commit(page, for: stream, scope: nil)
        #expect(storage.data(forKey: key) == data)
        store.dropAnchor(for: stream, scope: "previous")
        #expect(store.anchor(for: stream.anchorID) != nil)
        store.dropAnchor(for: stream, scope: nil)
        #expect(storage.data(forKey: key) == nil)
    }
}
