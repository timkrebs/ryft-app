import Foundation
import Testing
@testable import Ryft

extension LiveSyncSteps {
    /// A word of the ledger as it is now.
    func awaiting(_ days: [String]) { awaiting(days, generation: ledgerGeneration) }
}

/// How an upload that outlived its account ended.
enum UploadEnding: String, CaseIterable, Sendable {
    case cancelled, failed, finished
}

/// What took over from the account an upload began for.
enum LedgerSwitch: String, CaseIterable, Sendable {
    case anotherAccount, demoData
}

/// The platform's day reads, scripted: the days the test put in, and today unscored until it puts today in.
private final class ScriptedDays: RyftDataSource, @unchecked Sendable {
    private let lock = NSLock()
    private var rows: [String: DailyScore] = [:]
    private var unscored: ScoringState = .waitingForSleep
    private let base = MockDataSource.shared

    /// A scored (or calibrating) row, from now on.
    func put(_ row: DailyScore) { lock.withLock { rows[row.day] = row } }
    /// What an unscored day's `scoring_state` says.
    func unscoredState(_ state: ScoringState) { lock.withLock { unscored = state } }

    func days(from: Date, to: Date) async throws -> [DailyScore] {
        let lo = DayFormat.string(from: from), hi = DayFormat.string(from: to)
        return lock.withLock { rows.values.filter { $0.day >= lo && $0.day <= hi }.sorted { $0.day < $1.day } }
    }

    func day(_ date: Date) async throws -> DayDetail {
        let key = DayFormat.string(from: date)
        // API.md: a day not scored yet comes with `computed_at` 0001-01-01.
        let row = lock.withLock {
            rows[key] ?? DailyScore(day: key, computedAt: Date(timeIntervalSince1970: -62_135_596_800), scoringState: unscored)
        }
        return DayDetail(score: row, sleep: nil, workouts: [])
    }

    func me() async throws -> User { try await base.me() }
    func patchMe(_ p: UserPatch) async throws -> User { try await base.patchMe(p) }
    func sleep(range: SleepRangeKind) async throws -> SleepRange { try await base.sleep(range: range) }
    func workouts(from: Date, to: Date) async throws -> [Workout] { [] }
    func workout(id: UUID) async throws -> WorkoutDetail { try await base.workout(id: id) }
    func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries {
        try await base.trends(metric: metric, range: range)
    }
    func insights() async throws -> [Insight] { [] }
    func age() async throws -> RyftAge { RyftAge(status: .unavailable) }
    func recompute(from: Date, to: Date) async throws {}
    func deleteMe() async throws -> AccountDeleted { try await base.deleteMe() }
}

/// An account and a demo switch a test can flip: a real `AuthService` on `MockAuthClient` and `Settings` of its own
/// (never `Settings.shared`), as `RyftApp` has them.
@MainActor
private final class Switches {
    nonisolated static let a = UUID(uuidString: "0000000A-0000-4000-8000-00000000000A") ?? UUID()
    nonisolated static let b = UUID(uuidString: "0000000B-0000-4000-8000-00000000000B") ?? UUID()
    let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
    let settings: Settings
    let client = MockAuthClient(session: .preview(id: Switches.a))
    let auth: AuthService

    init() {
        let settings = Settings(defaults: defaults)
        settings.demoMode = false
        self.settings = settings
        auth = AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { _ in true },
                           deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                           postAppleAuthorization: { _ in })
    }

    func env(api: MockPlatformAPI, health: MockHealthStore, clock: TestClock) -> AppEnvironment {
        let demoAPI = MockPlatformAPI()
        api.now = { clock.now() }
        demoAPI.now = { clock.now() }
        let env = AppEnvironment(settings: settings, health: health, liveAPI: api, demoAPI: demoAPI, auth: auth,
                                 persistence: TrainStore(inMemory: true), clock: clock, notifier: MockNotifier(),
                                 flags: StaticFlags([:]), connectivity: .preview(online: true), defaults: defaults,
                                 demoOverride: nil)
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        return env
    }

    func signIn(_ id: UUID) async {
        client.signInSession = .preview(id: id)
        _ = await auth.logIn(email: "someone@example.com", password: "0123456789")
    }
}

/// Today's view model on the live pipeline (`LiveSyncSteps` over `SyncService`), `MockHealthStore`, the mock
/// platform and `TestClock`, at 07:30 with yesterday scored at 76.
@MainActor
private final class Harness {
    static let now = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0,
                                           of: Date(timeIntervalSince1970: 1_792_600_000))!
    let today = DayFormat.string(from: now)
    let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
    let days = ScriptedDays()
    let api: MockPlatformAPI
    let health: MockHealthStore
    let clock: TestClock
    let state: AppState
    let sync: SyncService
    let pipeline: SyncCoordinator
    let vm: TodayViewModel
    static let stream = HealthStream.quantity(.heartRate)

    /// `firstSync`: no anchors yet (the first score's window goes first, the backfill after it) and nothing scored.
    /// `expected`: the upload's `expected_within_sec`. `switches`: an account and a demo switch the test can flip.
    init(inBackground: Bool = false, firstSync: Bool = false, night: Bool = true, expected: Int = 20,
         switches: Switches? = nil) {
        api = MockPlatformAPI(screens: days)
        let stream = Self.stream
        health = MockHealthStore(streams: [stream])
        // Anchors are the account's, as on a phone (`HealthKitManager.anchorKey`): the next account starts with none.
        if let switches { health.scope = switches.auth.accountID }
        if firstSync {
            if night { health.recent = [stream: [Self.night()]] }
        } else {
            // A phone that synced before: the night is what's new.
            health.commit(HealthPage(delta: HealthDelta(), anchor: nil, more: false), for: stream)
            if night { health.pages = [stream: [Self.night()]] }
        }
        clock = TestClock(now: Self.now)
        let env = switches?.env(api: api, health: health, clock: clock) ?? AppEnvironment.test(api: api, health: health, clock: clock)
        state = AppState(env: env)
        // Live demo binding, so not the test env: this harness keeps away from the real widget file.
        if switches != nil { state.repository.widgetFile = nil }
        sync = SyncService.ungated(env: env)
        pipeline = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock, inBackground: inBackground)
        vm = TodayViewModel(state: state, sync: sync, coordinator: pipeline, apiStatus: APIStatus())
        api.syncResponse = SyncResponse(samples: 2, sleep: 0, workouts: 0, daysTouched: firstSync ? [yesterday, today] : [today],
                                        scoring: SyncScoring(queuedDays: [today], expectedWithinSec: expected))
        if !firstSync {
            let row = DailyScore(day: yesterday, readiness: 76, state: .balanced, recovery: 75, baselineDays: 30,
                                 calibrating: false, computedAt: Self.now.addingTimeInterval(-86_400), scoringState: .scored)
            days.put(row)
            state.history = [row]
        }
        waitsForSleep()
    }

    /// Last night's heart rate, as the watch wrote it.
    static func night() -> HealthDelta {
        let start = now.addingTimeInterval(-5 * 3_600)
        return HealthDelta(samples: (0..<2).map {
            Sample(type: .heartRate, start: start.addingTimeInterval(Double($0) * 60),
                   end: start.addingTimeInterval(Double($0) * 60), value: 52, unit: "bpm", source: "Watch")
        })
    }

    // MARK: the platform

    /// Before the night is uploaded.
    func waitsForSleep() {
        api.scoringToday = TodayState(day: today, state: .waitingForSleep, scoredAt: nil, modelVersion: "2026.10.1")
        api.pendingDays = []
        days.unscoredState(.waitingForSleep)
    }

    /// The upload was accepted: today is being scored.
    func lists(_ pending: [String]? = nil) {
        api.scoringToday = TodayState(day: today, state: .pending, scoredAt: nil, modelVersion: "2026.10.1")
        api.pendingDays = pending ?? [today]
        days.unscoredState(.pending)
    }

    /// Scoring finished: today's row with a readiness, or a calibrating one without (the first week).
    func scores(readiness: Int? = 74, calibrating: Bool = false) {
        days.put(DailyScore(day: today, readiness: readiness, state: readiness == nil ? nil : .balanced, recovery: 72,
                            baselineDays: calibrating ? 2 : 30, calibrating: calibrating, computedAt: clock.now(),
                            scoringState: .scored))
        api.scoringToday = TodayState(day: today, state: .scored, scoredAt: clock.now(), modelVersion: "2026.10.1")
        api.pendingDays = []
    }

    // MARK: waits

    /// Under the mock's lock: the stale refresh's reads append to its calls from other threads meanwhile (an unlocked
    /// `api.calls` read once saw none).
    var statusReads: Int { api.count("syncStatus") }

    /// The scoring wait sleeps on the clock (the only sleeper left). `phase`: the run uploaded first, so `SyncService`
    /// shows the wait (a `daysChanged` run starts from idle, which `SyncMachine` doesn't lead to `awaitingScores`).
    func waitsOnTheClock(phase: Bool = true) async -> Bool {
        await eventually { (!phase || sync.phase == .awaitingScores) && clock.pendingSleeps == 1 }
    }

    /// A pull's own waits on the clock (its 2 s head start, 3 s spinner cap and 60 s upload cap) end once it has seen
    /// the upload and its reads. Until then "one wait pending" can be one of them, not the scoring wait: that wait
    /// computes its sleep before it registers it, so advancing then makes it count from after the advance, and the
    /// ask never comes (Avrea, run 46638101430 attempt 2). `start`: the clock when the pull began.
    func pullsOwnWaitsEnded(start: Date) async -> Bool {
        await state.pullUploaded?.value
        await state.pullPhases?.value
        let caps = [AppState.uploadHeadStart, AppState.spinnerCap, AppState.uploadWaitCap]
            .map { start.addingTimeInterval($0.timeInterval) }
        return await eventually { !clock.pendingDeadlines.contains(where: caps.contains) }
    }

    /// Advances to the wait's next ask and returns once its answer is stored.
    func nextPoll(after seconds: Int, phase: Bool = true) async {
        let asked = statusReads
        #expect(await waitsOnTheClock(phase: phase))
        clock.advance(by: .seconds(seconds))
        #expect(await eventually { statusReads == asked + 1 && sync.statusReadAt == clock.now() })
    }

    // MARK: what Today shows

    /// Row C's scoring variant: "Scoring your night…", not "Waiting for last night's sleep".
    var scoresTheNight: Bool {
        if case .pending(let night) = vm.hero { return !night.waitingForSleep }
        return false
    }

    func lands(readiness: Int = 74) async -> Bool {
        await eventually { vm.hero == .score && vm.readiness == Double(readiness) }
    }

    // MARK: uploads held open

    /// `pages` pages of the night; `page`'s answer waits `seconds` on the clock, and from it on the platform answers
    /// with `days` (the harness's own until then).
    func holdsPage(_ page: Int, pages: Int = 3, for seconds: Int = 1, touching days: [String]? = nil) {
        health.pages = [Self.stream: (0..<pages).map { _ in Self.night() }]
        let answer = days.map(Self.touching)
        api.beforeSync = { [api, clock] in
            guard api.count("sync") == page else { return }
            if let answer { api.syncResponse = answer }
            try? await clock.sleep(for: .seconds(seconds))
        }
    }

    /// A page's answer that touches `days`.
    static func touching(_ days: [String]) -> SyncResponse {
        SyncResponse(samples: 2, sleep: 0, workouts: 0, daysTouched: days,
                     scoring: SyncScoring(queuedDays: days, expectedWithinSec: 20))
    }

    /// `page` of the upload is on its way, and the pages before it are accepted.
    func uploadsPage(_ page: Int) async -> Bool {
        await eventually { clock.pendingSleeps == 1 && api.count("sync") == page }
    }

    /// The silent push, on its way: queued behind the running upload once its word is said.
    func pushes(_ day: String) async -> Task<SyncCoordinator.Outcome, Never> {
        let pipeline = pipeline
        let binding = AccountBinding(state.env)
        let push = Task { await pipeline.run(.silentPush(days: [day], binding: binding)) }
        #expect(await eventually { sync.scoringLedger[day]?.kind == .scored })
        return push
    }

    /// The rerun behind the upload is `trigger` (the coordinator's own state, polled).
    func queues(_ trigger: SyncCoordinator.Trigger) async -> Bool {
        for _ in 0..<5_000 {
            if await pipeline.queuedRunTrigger == trigger { return true }
            try? await Task.sleep(for: .milliseconds(1))
        }
        return false
    }

    /// The pipeline was told the app left the foreground (`windDown`).
    func windsDown() async -> Bool {
        for _ in 0..<5_000 {
            if await pipeline.inBackground { return true }
            try? await Task.sleep(for: .milliseconds(1))
        }
        return false
    }

    /// The widget's file, somewhere of the test's own.
    func widgetFile() -> URL {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("ledger-\(UUID().uuidString).json")
        state.repository.widgetFile = file
        state.repository.reloadWidget = {}
        return file
    }

    /// What the widget's file shows.
    func widgetKind(_ file: URL) -> ReadinessSnapshot.Kind? {
        (try? Data(contentsOf: file)).flatMap { try? ReadinessSnapshot.decoder.decode(ReadinessSnapshot.self, from: $0) }?.kind
    }

    /// Scored, with the row's calibrating night: what stays "Scoring your night…" if the word stays pending.
    func scoredCalibrating() {
        scores(readiness: nil, calibrating: true)
    }

    // MARK: the switches, as RyftApp reacts

    /// `.onChange(of: auth.accountID)`.
    func accountChanged(from old: String?) {
        let pipeline = pipeline
        Task { await pipeline.cancel() }
        // `AccountScope` follows the session: the anchors are the new account's from here on.
        if health.scope != nil { health.scope = state.env.auth.accountID ?? "signed-out" }
        state.accountChanged(from: old)
        sync.accountChanged()
    }

    /// Account A hands over to account B, or demo data goes on. Each as the app does it.
    func switches(_ to: LedgerSwitch, _ world: Switches) async {
        switch to {
        case .anotherAccount:
            let old = world.auth.accountID
            await world.signIn(Switches.b)
            #expect(world.auth.accountID != old && world.auth.isSignedIn)
            accountChanged(from: old)
        case .demoData:
            world.settings.demoMode = true
            sync.forgetScoringWords()
        }
    }
}

/// D3b (`architecture.md` §D3b): after a write that touches today, every refresh path shows "Scoring your night…"
/// while the platform lists today, and lands the score once it's done, on Today and the widget alike.
@Suite("Today: pending on every refresh path")
@MainActor
struct TodayPendingPathTests {
    @Test func pullToRefreshShowsTheNightBeingScoredUntilItLands() async {
        let h = Harness()
        let start = h.clock.now()
        let pull = Task { await h.vm.refresh() }
        // The pull's own status read answered before the upload went up (its 10 s cache, or simply first).
        #expect(await eventually { h.api.count("sync") == 1 && h.sync.statusReadAt != nil })
        #expect(await h.pullsOwnWaitsEnded(start: start))
        #expect(await h.waitsOnTheClock())
        h.lists()
        #expect(h.scoresTheNight, "right after the upload: \(h.vm.hero)")
        await h.nextPoll(after: 20)
        #expect(h.scoresTheNight, "the platform lists today: \(h.vm.hero)")
        h.scores()
        await h.nextPoll(after: 40)
        #expect(await h.lands())
        await pull.value
    }

    @Test func aDeliveryWhileTheUserLooksShowsTheNightBeingScored() async {
        let h = Harness()
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        h.lists()
        #expect(h.scoresTheNight, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .pending)
        h.scores()
        await h.nextPoll(after: 20)
        #expect(await h.lands())
        _ = await run.value
    }

    @Test func aBackgroundDeliveryThenOpeningTheAppShowsTheNightBeingScoredAndItLands() async {
        let h = Harness(inBackground: true)
        let outcome = await h.pipeline.run(.healthKit)
        #expect(outcome.touched == [h.today] && h.statusReads == 0) // no status read in the background
        h.lists()
        #expect(h.scoresTheNight, "after the background upload: \(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .pending) // the widget says the same
        await backgroundThenForeground(h)
    }

    @Test func aBackgroundRefreshTaskThenOpeningTheAppShowsTheNightBeingScoredAndItLands() async {
        let h = Harness(inBackground: true)
        let outcome = await h.pipeline.run(.background)
        #expect(outcome.touched == [h.today] && h.statusReads == 0)
        h.lists()
        #expect(h.scoresTheNight, "after BGAppRefresh: \(h.vm.hero)")
        await backgroundThenForeground(h)
    }

    @Test(arguments: [true, false])
    func recentBackgroundUploadResumesScoringFromPendingToday(listed: Bool) async throws {
        let h = Harness(inBackground: true)
        let home = HomeSyncModel(state: h.state, sync: h.sync, coordinator: h.pipeline)
        await h.pipeline.run(.healthKit)
        try #require(h.api.count("sync") == 1 && h.statusReads == 0)
        h.lists(listed ? [h.today] : [])
        h.clock.advance(by: .seconds(120))

        let foreground = Task { await home.enterForeground() }
        try #require(await eventually { home.runInFlight && h.sync.phase == .awaitingScores })
        try #require(await h.pullsOwnWaitsEnded(start: h.clock.now()))
        try #require(await h.waitsOnTheClock())
        let dayReads = h.api.count("day")
        let healthReads = h.health.limits.count
        #expect(h.statusReads == 1 && h.api.count("sync") == 1)

        var joined = false
        let concurrentTrigger = Task {
            joined = true
            return await home.sync(trigger: .homescreenTopRight)
        }
        try #require(await eventually { joined })
        h.scores()
        await h.nextPoll(after: 20)
        await foreground.value
        #expect(await concurrentTrigger.value == .success)
        #expect(h.api.count("day") > dayReads && h.state.syncTodayReloadedAt == h.clock.now())
        #expect(await h.lands())
        #expect(h.api.count("sync") == 1 && h.health.limits.count == healthReads)
    }

    @Test func recentForegroundRerunRespectsWithdrawnConsent() async throws {
        let h = Harness(inBackground: true)
        let home = HomeSyncModel(state: h.state, sync: h.sync, coordinator: h.pipeline)
        await h.pipeline.run(.healthKit)
        try #require(h.api.count("sync") == 1)
        h.health.pages = [Harness.stream: [Harness.night(), Harness.night()]]
        h.lists()
        h.clock.advance(by: .seconds(120))
        var consentChecks = 0
        h.sync.gate = {
            consentChecks += 1
            return .gate(.consentRequired)
        }

        let foreground = Task { await home.enterForeground() }
        try #require(await eventually { consentChecks == 1 })
        try #require(await h.pullsOwnWaitsEnded(start: h.clock.now()))
        try #require(await eventually { h.clock.pendingSleeps == 1 })
        h.scores()
        h.clock.advance(by: .seconds(20))
        await foreground.value
        #expect(h.api.count("sync") == 1 && h.health.pageReads == 1)
    }

    private func cutOffHomeScoring(_ h: Harness) async throws {
        h.lists()
        let run = Task { await h.pipeline.runHomeSync(.appActive, afterUpload: {}) }
        try #require(await h.waitsOnTheClock())
        h.clock.advance(by: .seconds(180))
        #expect(await run.value.scoringTimedOut)
        try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(.seconds(185)) })
    }

    @Test(arguments: [true, false])
    func olderOnboardingStatusCannotUndoCurrentFollowUp(olderAnswerFirst: Bool) async throws {
        let h = Harness(expected: 180)
        try await cutOffHomeScoring(h)
        h.clock.advance(by: .seconds(4))
        let oldAsked = h.clock.now()
        let hold = RequestHold()
        h.api.beforeConfig = { await hold.wait() }
        defer { hold.release() }
        let onboarding = OnboardingCoordinator(state: h.state, apiStatus: APIStatus()) {}
        var storedByOnboarding = 0
        onboarding.statusReceived = { status, asked in
            storedByOnboarding += 1
            h.sync.receive(status, requestedAt: asked)
        }
        let check = Task { await onboarding.check(force: true) }
        try #require(await eventually {
            hold.waiting == 1 && h.statusReads == 1 && !h.state.env.reads.inFlight.contains(ReadKey(.syncStatus))
        })
        if olderAnswerFirst {
            hold.release()
            await check.value
            #expect(h.state.syncStatusAskedAt == oldAsked && h.state.syncStatus?.today.state == .pending)
        }

        h.scores()
        h.clock.advance(by: .seconds(1))
        try #require(await eventually { h.state.syncTodayReloadedAt == h.clock.now() })
        let currentAsked = h.clock.now()
        if !olderAnswerFirst {
            hold.release()
            await check.value
        }
        #expect(storedByOnboarding == (olderAnswerFirst ? 1 : 0))
        #expect(h.state.syncStatusAskedAt == currentAsked && h.state.syncStatus?.today.state == .scored)
        #expect(h.sync.scoringWaitStart == nil)
        try #require(await eventually { h.clock.pendingSleeps == 0 })
        h.clock.advance(by: .seconds(60))
        #expect(h.statusReads == 2 && h.state.syncTodayReloadedAt == currentAsked)
    }

    @Test(arguments: [true, false])
    func currentFollowUpWaitsForVerifiedDayWithoutMorePolling(recovers: Bool) async throws {
        let h = Harness(expected: 180)
        try await cutOffHomeScoring(h)
        let reads = h.health.pageReads
        var attempts = 0
        h.state.activeNutritionBriefing = (UUID(), {
            attempts += 1
            return recovers && attempts == 2
        })
        h.scores()
        h.clock.advance(by: .seconds(5))
        try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(.seconds(187)) && attempts == 1 })
        #expect(h.state.syncTodayReloadedAt == nil)
        h.clock.advance(by: .seconds(2))
        try #require(await eventually { attempts == 2 && (h.state.syncTodayReloadedAt != nil) == recovers })
        h.clock.advance(by: .seconds(60))
        #expect(attempts == 2 && h.statusReads == 1)
        #expect(h.health.pageReads == reads && h.api.count("sync") == 1)
        #expect((h.state.syncTodayReloadedAt != nil) == recovers)
    }

    @Test func manualCheckAfterTheLastFollowUpFinishesWithoutReopeningOrUploading() async throws {
        let h = Harness(expected: 180)
        try await cutOffHomeScoring(h)
        for (next, count) in [(185, 1), (195, 2), (225, 3)] {
            h.clock.advance(by: .seconds(next) - h.clock.uptime())
            try #require(await eventually { h.statusReads == count })
            if count < 3 {
                let deadline = Duration.seconds(count == 1 ? 195 : 225)
                try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(deadline) })
            }
        }
        try #require(await eventually { h.state.syncStatus?.today.state == .pending && h.clock.pendingSleeps == 0 })
        let reads = h.health.pageReads
        h.clock.advance(by: .seconds(15))
        h.scores()
        try await h.pipeline.recheckScores(binding: AccountBinding(h.state.env))
        #expect(h.statusReads == 4 && h.api.count("sync") == 1 && h.health.pageReads == reads)
        #expect(h.state.syncTodayReloadedAt == h.clock.now() && h.state.syncStatus?.today.state == .scored)
    }

    @Test func aLatePushChecksThePreviousPendingStatusOnceAfterCacheExpiry() async throws {
        let h = Harness(expected: 180)
        try await cutOffHomeScoring(h)
        h.clock.advance(by: .seconds(5))
        try #require(await eventually { h.statusReads == 1 && h.state.syncStatus?.today.state == .pending })
        let reads = h.health.pageReads
        h.scores()
        let push = await h.pushes(h.today)
        _ = await push.value
        try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(.seconds(195)) })
        h.clock.advance(by: .seconds(9))
        #expect(h.statusReads == 1 && h.state.syncStatus?.today.state == .pending)
        h.clock.advance(by: .seconds(1))
        try #require(await eventually { h.state.syncTodayReloadedAt == h.clock.now() })
        h.clock.advance(by: .seconds(120))
        #expect(h.state.syncStatus?.today.state == .scored && h.statusReads == 2)
        #expect(h.health.pageReads == reads && h.api.count("sync") == 1)
    }

    @Test(arguments: [true, false])
    func aLatePushDoesNotRecheckAcrossBackgroundOrAccountChange(background: Bool) async throws {
        let accounts = Switches()
        let h = Harness(expected: 180, switches: accounts)
        h.state.bindAccountHooks(accounts.auth, apiStatus: APIStatus())
        try await cutOffHomeScoring(h)
        h.scores()
        let push = await h.pushes(h.today)
        _ = await push.value
        try #require(await h.pipeline.hasScoringFollowUp)
        if background {
            await h.pipeline.windDown()
        } else {
            await h.switches(.anotherAccount, accounts)
            await h.pipeline.cancelStaleFollowUp()
        }
        h.clock.advance(by: .seconds(60))
        #expect(await !h.pipeline.hasScoringFollowUp)
        #expect(h.statusReads == 0 && h.state.syncTodayReloadedAt == nil)
    }

    enum DuringDayRetry: CaseIterable, Sendable {
        case unchanged, background, withdrawal, switchAccount, newerPendingStatus
    }

    @Test(arguments: DuringDayRetry.allCases)
    func manualRetryRevalidatesAccessAndStatusBeforeReadingAgain(change: DuringDayRetry) async throws {
        let accounts = Switches()
        let h = Harness(switches: accounts)
        h.state.bindAccountHooks(accounts.auth, apiStatus: APIStatus())
        let owner = AccountBinding(h.state.env)
        h.scores()
        var attempts = 0
        h.state.activeNutritionBriefing = (UUID(), {
            attempts += 1
            return attempts == 2
        })
        let check = Task { try await h.pipeline.recheckScores(binding: owner) }
        defer { check.cancel() }
        try #require(await eventually { attempts == 1 && h.clock.pendingUptimeDeadlines.contains(.seconds(2)) })
        let reads = h.api.count("day")
        try #require(reads == 1 && h.state.syncTodayReloadedAt == nil)

        switch change {
        case .unchanged: break
        case .background: await h.pipeline.windDown()
        case .withdrawal: h.state.env.consent.withdrawalRequestStarted()
        case .switchAccount: await h.switches(.anotherAccount, accounts)
        case .newerPendingStatus:
            h.lists()
            let pending = try await h.api.syncStatus()
            try #require(h.state.setSyncStatus(pending, askedAt: h.clock.now()))
        }
        let statusReads = h.statusReads
        h.clock.advance(by: .seconds(2))
        try await check.value

        let retry = change == .unchanged
        #expect(attempts == (retry ? 2 : 1))
        #expect(h.api.count("day") == reads + (retry ? 1 : 0))
        #expect((h.state.syncTodayReloadedAt != nil) == retry)
        #expect(h.statusReads == statusReads && h.api.count("sync") == 0 && h.health.pageReads == 0)
        if change == .withdrawal { h.state.env.consent.withdrawalRequestEnded() }
    }

    @Test func manualScoreCheckCannotReloadTheNewAccount() async throws {
        let accounts = Switches()
        let h = Harness(switches: accounts)
        h.state.bindAccountHooks(accounts.auth, apiStatus: APIStatus())
        let owner = AccountBinding(h.state.env)
        let hold = RequestHold()
        defer { hold.release() }
        h.api.beforeSyncStatus = { await hold.wait() }
        let check = Task { try? await h.pipeline.recheckScores(binding: owner) }
        try #require(await eventually { hold.waiting == 1 })
        await h.switches(.anotherAccount, accounts)
        hold.release()
        _ = await check.value
        #expect(h.statusReads == 1 && h.state.syncStatus == nil && h.state.syncTodayReloadedAt == nil)
        #expect(h.api.count("sync") == 0 && h.health.pageReads == 0)
    }

    @Test func accountSwitchCancelsAnInFlightFollowUp() async throws {
        let accounts = Switches()
        let h = Harness(expected: 180, switches: accounts)
        let home = HomeSyncModel(state: h.state, sync: h.sync, coordinator: h.pipeline)
        h.state.bindAccountHooks(accounts.auth, apiStatus: APIStatus())
        try await cutOffHomeScoring(h)
        let hold = RequestHold()
        h.api.beforeSyncStatus = { await hold.wait() }
        defer { hold.release() }

        h.clock.advance(by: .seconds(5))
        try #require(await eventually { hold.waiting == 1 })
        #expect(!home.runInFlight)
        await h.switches(.anotherAccount, accounts)
        try #require(await eventually { h.clock.pendingSleeps == 0 })
        hold.release()
        h.clock.advance(by: .seconds(60))
        #expect(h.statusReads == 1 && h.state.syncStatus == nil && h.state.syncTodayReloadedAt == nil)
        #expect(h.sync.scoringLedger.isEmpty)
    }

    @Test func rateLimitedFollowUpKeepsLastStatusAndChecksAtTheNextAvailableSlot() async throws {
        let h = Harness(expected: 180)
        let steps = LiveSyncSteps(state: h.state, sync: h.sync, apiStatus: APIStatus())
        h.lists()
        let pending = try await steps.syncStatus()
        try await cutOffHomeScoring(h)
        h.api.faults["syncStatus"] = .init(.status(429, retryAfter: 20), times: 1)

        h.clock.advance(by: .seconds(5))
        try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(.seconds(195)) })
        #expect(h.statusReads == 2 && h.state.syncStatus == pending)
        h.clock.advance(by: .seconds(10))
        try #require(await eventually { h.clock.pendingUptimeDeadlines.contains(.seconds(225)) })
        #expect(h.statusReads == 2 && h.state.syncStatus == pending)

        h.scores()
        h.clock.advance(by: .seconds(30))
        try #require(await eventually { h.state.syncTodayReloadedAt == h.clock.now() })
        #expect(h.statusReads == 3 && h.state.syncStatus?.today.state == .scored)
    }

    /// An hour later the user opens the app; nothing new to upload. The platform still lists today.
    private func backgroundThenForeground(_ h: Harness) async {
        h.clock.advance(by: .seconds(3_600))
        await h.pipeline.enterForeground()
        let run = Task { await h.pipeline.run(.appActive) }
        #expect(await h.waitsOnTheClock())
        #expect(h.scoresTheNight, "after opening: \(h.vm.hero)")
        h.scores()
        await h.nextPoll(after: 20) // the estimate of the status this run just read
        #expect(await h.lands())
        _ = await run.value
    }

    @Test func theFirstMorningSaysScoringRightAfterTheUploadNotWaitingForSleep() async {
        let h = Harness()
        await h.pipeline.refreshStatus() // the launch check: no night on the platform yet
        #expect(h.state.syncStatus?.today.state == .waitingForSleep)
        let run = Task { await h.pipeline.run(.appActive) }
        #expect(await h.waitsOnTheClock())
        // Right after the upload the platform may still answer from its 10 s cache: no night there yet.
        await h.pipeline.refreshStatus()
        #expect(h.state.syncStatus?.today.state == .waitingForSleep)
        #expect(h.scoresTheNight, "\(h.vm.hero)")
        h.lists()
        await h.nextPoll(after: 20)
        h.scores()
        await h.nextPoll(after: 40)
        #expect(await h.lands())
        _ = await run.value
    }

    @Test func theImportCardHandsOverToThePendingGaugeAfterTheFirstScore() async {
        let h = Harness(firstSync: true)
        let run = Task { await h.pipeline.run(.appActive) }
        #expect(await h.waitsOnTheClock())
        guard case .importing = h.vm.hero else { Issue.record("expected the import card: \(h.vm.hero)"); return }
        // Yesterday is scored, today still pending, the backfill not done: the gauge takes over, scoring the night.
        h.days.put(DailyScore(day: h.yesterday, readiness: 76, state: .balanced, recovery: 75, baselineDays: 30,
                              calibrating: false, computedAt: h.clock.now(), scoringState: .scored))
        h.lists([h.today])
        await h.nextPoll(after: 20)
        // The backfill that follows goes up slowly: the import isn't over while the gauge takes over.
        h.health.pages = [.quantity(.heartRate): [Harness.night()]]
        h.api.beforeSync = { [clock = h.clock] in try? await clock.sleep(for: .seconds(86_400)) }
        #expect(await h.waitsOnTheClock())
        h.clock.advance(by: SyncCoordinator.maximumScoringWait) // the cut-off: the days are refreshed anyway
        #expect(await eventually { h.vm.facts.hasScoredDay })
        #expect(!h.sync.engineState.backfillDone)
        #expect(h.scoresTheNight, "\(h.vm.hero)")
        await h.pipeline.cancel()
        _ = await run.value
    }

    @Test func aSilentPushThatEndsTheWaitLandsACalibratingDayOnTheBaselines() async {
        let h = Harness()
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        h.lists()
        await h.nextPoll(after: 20) // pending
        #expect(h.scoresTheNight)
        // The first week: scored, calibrating, no readiness. The push ends the wait before the next ask.
        h.scores(readiness: nil, calibrating: true)
        await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        _ = await run.value
        #expect(await eventually { h.vm.hero == .calibrating(nights: 2) }, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .scored)
    }

    @Test func aSilentPushWhileNobodyWaitsClearsTodayFromPending() async {
        let h = Harness()
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        h.lists()
        await h.nextPoll(after: 20)
        #expect(await h.waitsOnTheClock())
        h.clock.advance(by: SyncCoordinator.maximumScoringWait) // the cut-off: still pending
        _ = await run.value
        #expect(h.scoresTheNight)
        h.scores(readiness: nil, calibrating: true)
        await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(await eventually { h.vm.hero == .calibrating(nights: 2) }, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .scored)
    }

    @Test func aDaysChangedRunShowsTheDayBeingScoredUntilItLands() async {
        let h = Harness(night: false)
        h.lists() // the training import was accepted
        let run = Task { await h.pipeline.run(.daysChanged(days: [h.today])) }
        #expect(await h.waitsOnTheClock(phase: false))
        #expect(h.scoresTheNight, "\(h.vm.hero)")
        h.scores()
        await h.nextPoll(after: 30, phase: false)
        #expect(await h.lands())
        _ = await run.value
    }

    @Test func aRelaunchWithTodayStillPendingPollsUntilItLands() async {
        let h = Harness(night: false)
        h.lists()
        await h.pipeline.refreshStatus() // the launch check sees today pending: the first sighting
        let sighted = h.clock.now()
        #expect(h.sync.scoringWaitStart == sighted && h.scoresTheNight)
        h.clock.advance(by: .seconds(5))
        let run = Task { await h.pipeline.run(.appActive) } // nothing new to upload
        #expect(await h.waitsOnTheClock())
        #expect(h.statusReads == 1) // the launch check's answer is 5 s old: the platform would answer from its cache
        #expect(h.sync.scoringWaitStart == sighted) // "Taking longer than usual" keeps its clock
        h.scores() // no push comes
        await h.nextPoll(after: 20)
        #expect(await h.lands())
        _ = await run.value
    }

    /// Review F1: a platform that says it scores within 3 s. Its first ask then could be answered from the status
    /// cache, from before the night went up; the wait asks no sooner than the cache allows.
    @Test func aFastScorerLandsACalibratingDayWithoutAPush() async {
        let h = Harness(expected: 3)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        let asked = h.statusReads
        h.scores(readiness: nil, calibrating: true) // scored within the 3 s
        h.clock.advance(by: .seconds(3))
        #expect(await h.waitsOnTheClock()) // still the first wait: no ask yet (an ask would be sent within 0.2 s)
        #expect(!(await eventually(timeout: .milliseconds(200)) { h.statusReads > asked }))
        h.clock.advance(by: .seconds(7))
        #expect(await eventually { h.statusReads == asked + 1 && h.sync.statusReadAt == h.clock.now() })
        _ = await run.value
        #expect(await eventually { h.vm.hero == .calibrating(nights: 2) }, "\(h.vm.hero)")
        #expect(h.sync.scoringLedger.isEmpty && h.state.repository.widgetFacts.scoringState == .scored)
        #expect(h.statusReads == asked + 1) // one ask, at 10 s
    }

    /// Review R1: a poll that joins a flight asked under the cache time after the write (a pull on a slow network)
    /// gets an answer that may be from before the write. The ledger keeps the word, so the wait goes on until a read
    /// asked late enough answers it.
    @Test func aPollThatJoinsAnEarlierFlightKeepsWaitingUntilALateReadAnswers() async {
        let h = Harness(expected: 3)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        let reads = h.statusReads
        h.clock.advance(by: .seconds(2))
        // A pull 2 s after the write, on a slow network; the platform answers from its cache, from before the write.
        let cached = SyncStatus(gate: nil, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                                today: TodayState(day: h.today, state: .waitingForSleep, scoredAt: nil,
                                                  modelVersion: "2026.10.1"),
                                pendingDays: [], expectedWithinSec: 20, resyncRequestedAt: nil)
        let clock = h.clock
        let pull = Task {
            try await h.state.env.reads.run(ReadKey(.syncStatus)) { () async throws -> SyncStatus in
                try await clock.sleep(for: .seconds(15))
                return cached
            }
        }
        #expect(await eventually { h.clock.pendingSleeps == 2 })
        h.clock.advance(by: .seconds(8)) // the wait's first ask, 10 s after the write: it joins the pull
        // Joined (not merely asked), and the next wait is on the clock.
        #expect(await eventually {
            h.state.env.reads.joiners(for: ReadKey(.syncStatus)) == 1 && h.clock.pendingSleeps == 2
        })
        h.clock.advance(by: .seconds(7)) // the pull lands, 17 s after the write
        _ = try? await pull.value
        #expect(h.statusReads == reads) // the ask joined the pull: no read of its own
        #expect(!(await eventually(timeout: .milliseconds(200)) { h.sync.phase != .awaitingScores }),
                "the wait ended on an answer asked 2 s after the write")
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending && h.scoresTheNight, "\(h.vm.hero)")
        // The next ask, 30 s after the write, is a read of its own: the platform's word.
        h.scores()
        await h.nextPoll(after: 13)
        #expect(await h.lands())
        _ = await run.value
        #expect(h.sync.scoringLedger.isEmpty && h.statusReads == reads + 1)
    }

    /// Review F2: a daytime sync's push for a day the platform scored without a night. "Scored" rules out
    /// "being scored", not "waiting for last night's sleep".
    @Test func aPushOnANightlessDayLeavesItWaitingForSleep() async {
        let h = Harness(night: false)
        h.days.put(DailyScore(day: h.today, readiness: nil, state: nil, recovery: nil, baselineDays: 30, calibrating: false,
                              computedAt: h.clock.now(), scoringState: .waitingForSleep))
        await h.pipeline.refreshStatus()
        h.clock.advance(by: .seconds(30))
        _ = await h.pipeline.run(.appActive)
        let before = h.vm.hero
        guard case .pending(let night) = before, night.waitingForSleep else {
            Issue.record("expected waiting for sleep: \(before)")
            return
        }
        await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger[h.today]?.kind == .scored)
        #expect(h.vm.hero == before, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .waitingForSleep)
    }

    /// Review F3: the app opened under 10 s after a background upload. The platform's (cached) answer lists nothing
    /// yet; the phone's word is waited for all the same.
    @Test func openingTheAppRightAfterABackgroundUploadWaitsForItsWord() async {
        let h = Harness(inBackground: true)
        let home = HomeSyncModel(state: h.state, sync: h.sync, coordinator: h.pipeline)
        _ = await h.pipeline.run(.healthKit)
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending)
        h.clock.advance(by: .seconds(5))
        let run = Task { await home.enterForeground() } // the status still says waiting for sleep
        #expect(await eventually { home.runInFlight && h.sync.phase == .awaitingScores })
        #expect(await h.pullsOwnWaitsEnded(start: h.clock.now()))
        #expect(await h.waitsOnTheClock())
        #expect(h.state.syncStatus?.pendingDays == [] && h.scoresTheNight, "\(h.vm.hero)")
        h.scores()
        await h.nextPoll(after: 20)
        #expect(await h.lands())
        await run.value
        #expect(h.api.count("sync") == 1)
    }
}

/// The record itself (`ScoringWord`, `SyncService.scoringLedger`): who answers it, and what it's read as.
@Suite("Scoring ledger")
@MainActor
struct ScoringLedgerTests {
    private let t0 = Harness.now
    private var today: String { DayFormat.string(from: t0) }

    private func status(_ state: ScoringState, pending: [String]) -> SyncStatus {
        SyncStatus(gate: nil, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                   today: TodayState(day: today, state: state, scoredAt: nil, modelVersion: "2026.10.1"),
                   pendingDays: pending, expectedWithinSec: 20, resyncRequestedAt: nil)
    }

    @Test func theWordWinsUntilAStatusRequestedAfterTheCacheTimeAnswers() {
        let row = DailyScore(day: today, computedAt: nil, scoringState: .waitingForSleep)
        let waiting = TodayState(day: today, state: .waitingForSleep, scoredAt: nil, modelVersion: "2026.10.1")
        // No word: the status when it's about the day, else the row.
        #expect(ScoringWord.state(day: today, word: nil, status: waiting, row: nil) == .waitingForSleep)
        let yesterday = TodayState(day: "2026-10-18", state: .pending, scoredAt: nil, modelVersion: "2026.10.1")
        #expect(ScoringWord.state(day: today, word: nil, status: yesterday, row: row) == .waitingForSleep)
        #expect(ScoringWord.state(day: today, word: nil, status: nil, row: nil) == nil)
        // A word wins over both.
        let pending = ScoringWord(kind: .pending, at: t0), scored = ScoringWord(kind: .scored, at: t0)
        #expect(ScoringWord.state(day: today, word: pending, status: waiting, row: row) == .pending)
        #expect(ScoringWord.state(day: today, word: scored, status: status(.pending, pending: [today]).today, row: row) == .scored)
        // Answered only by a read asked for at least the cache's 10 s later.
        #expect(!pending.isAnswered(byStatusRequestedAt: t0.addingTimeInterval(9.9)))
        #expect(pending.isAnswered(byStatusRequestedAt: t0.addingTimeInterval(ScoringWord.statusCacheTime)))
        #expect(!pending.isAnswered(byStatusRequestedAt: t0.addingTimeInterval(-1)))
    }

    /// Review R3: a push over a cached `stale` (no new data for 20 h, then the night arrived) says scored. A push over
    /// `waiting_for_sleep` leaves it (F2), and a pending word still wins.
    @Test func aPushOverAStaleDayIsScored() {
        let stale = TodayState(day: today, state: .stale, scoredAt: nil, modelVersion: "2026.10.1")
        let waiting = TodayState(day: today, state: .waitingForSleep, scoredAt: nil, modelVersion: "2026.10.1")
        let pushed = ScoringWord(kind: .scored, at: t0), written = ScoringWord(kind: .pending, at: t0)
        #expect(ScoringWord.state(day: today, word: pushed, status: stale, row: nil) == .scored)
        let staleRow = DailyScore(day: today, computedAt: nil, scoringState: .stale)
        #expect(ScoringWord.state(day: today, word: pushed, status: nil, row: staleRow) == .scored)
        #expect(ScoringWord.state(day: today, word: nil, status: stale, row: nil) == .stale)
        #expect(ScoringWord.state(day: today, word: pushed, status: waiting, row: nil) == .waitingForSleep)
        #expect(ScoringWord.state(day: today, word: written, status: stale, row: nil) == .pending)
    }

    /// Review R4: a word for many days (a resync's) changes the ledger once, so the widget is republished once.
    @Test func aWordForManyDaysRepublishesTheWidgetOnce() {
        let sync = SyncService.ungated(env: AppEnvironment.test(clock: TestClock(now: t0)))
        var changes = 0
        sync.ledgerChanged = { changes += 1 }
        let days = (0..<90).map { DayFormat.string(from: DayFormat.shift(t0, days: -$0)) }
        sync.awaiting(days)
        #expect(changes == 1 && sync.scoringLedger.count == 90)
        sync.scored(Array(days.prefix(3)))
        #expect(changes == 2 && sync.scoringLedger.values.filter { $0.kind == .scored }.count == 3)
        sync.scored([])
        #expect(changes == 2) // nothing changed
    }

    /// Review R6 (N1): a word said after a sign-out (it raced the pipeline's cancel) is nobody's: dropped.
    @Test func aWordSaidAfterASignOutIsDropped() async {
        let env = AppEnvironment.test(clock: TestClock(now: t0))
        let sync = SyncService.ungated(env: env)
        let steps = LiveSyncSteps(state: AppState(env: env), sync: sync)
        steps.awaiting([today])
        #expect(sync.scoringLedger[today]?.kind == .pending)
        await env.auth.signOut()
        steps.awaiting(["2026-10-12"])
        #expect(sync.scoringLedger["2026-10-12"] == nil)
    }

    /// Review R6: an upload that ends after the account went keeps none of its days for whoever comes next
    /// (`touchedSoFar` is empty once the account is gone): cancelled by the account change, failed, or finished.
    /// #230 r1: no page leaves after the account went, so every ending stops before the third page.
    @Test(arguments: UploadEnding.allCases)
    func anUploadThatEndsAfterTheAccountWentKeepsNoneOfItsDays(ending: UploadEnding) async throws {
        let clock = TestClock(now: t0)
        let stream = HealthStream.quantity(.heartRate)
        let health = MockHealthStore(streams: [stream])
        health.commit(HealthPage(delta: HealthDelta(), anchor: nil, more: false), for: stream)
        health.pages = [stream: [Harness.night(), Harness.night(), Harness.night()]]
        let api = MockPlatformAPI()
        api.syncResponse = SyncResponse(samples: 2, sleep: 0, workouts: 0, daysTouched: [today])
        let secondPage = RequestHold()
        defer { secondPage.release() }
        api.beforeSync = { [weak api] in
            if api?.count("sync") == 2 { await secondPage.wait() }
        }
        let refused = Counter()
        api.refuses = { [weak api] _ in
            guard ending == .failed, api?.count("sync") == 2 else { return nil }
            refused.add()
            return APIError.http(422, "bad")
        }
        let authClient = MockAuthClient(session: .preview())
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.late-sync.\(UUID().uuidString)"))
        let auth = AuthService(client: authClient, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in }, now: { clock.now() })
        let env = AppEnvironment.test(api: api, health: health, clock: clock, auth: auth, defaults: defaults)
        let sync = SyncService.ungated(env: env)
        let run = Task { try await sync.upload() }
        try #require(await eventually { secondPage.waiting == 1 })
        await auth.signOut()
        if ending == .cancelled { sync.accountChanged() }
        let next = UUID()
        authClient.emit(.signedIn, .preview(id: next))
        try #require(await eventually { auth.accountID == next.uuidString })
        secondPage.release()
        if ending == .failed {
            await #expect {
                _ = try await run.value
            } throws: { ($0 as? APIError)?.status == 422 }
            #expect(refused.value == 1 && api.syncRequests.count == 1)
        } else {
            await #expect(throws: CancellationError.self) { _ = try await run.value }
            #expect(api.count("sync") == 2)
        }
        #expect(sync.lastDaysTouched.isEmpty && sync.scoringLedger.isEmpty)
        #expect(sync.lastError == nil && sync.lastErrorDetails == nil && sync.uploadFailure == nil && sync.phase == .idle)
    }

    @Test func aStatusReadAnswersTheWordsItWasRequestedAfter() {
        let clock = TestClock(now: t0)
        let sync = SyncService.ungated(env: AppEnvironment.test(clock: clock))
        sync.awaiting([today, "2026-10-12"])
        #expect(sync.scoringLedger[today] == ScoringWord(kind: .pending, at: t0))
        sync.receive(status(.waitingForSleep, pending: []), requestedAt: t0.addingTimeInterval(5)) // may be cached
        #expect(sync.scoringLedger.count == 2)
        sync.receive(status(.waitingForSleep, pending: [])) // asked at an unknown time (the launch check)
        #expect(sync.scoringLedger.count == 2)
        clock.advance(by: .seconds(12))
        sync.awaiting(["2026-10-12"]) // written again later: its own word
        sync.receive(status(.pending, pending: [today]), requestedAt: t0.addingTimeInterval(10))
        #expect(sync.scoringLedger.keys.sorted() == ["2026-10-12"]) // today's is the platform's again, whatever it says
    }

    @Test func aStatusRequestedBeforeThePushCannotMakeTheDayPendingAgain() async {
        let clock = TestClock(now: t0)
        let api = MockPlatformAPI()
        api.scoringToday = TodayState(day: today, state: .pending, scoredAt: nil, modelVersion: "2026.10.1")
        api.pendingDays = [today]
        let env = AppEnvironment.test(api: api, clock: clock)
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        // A status read in flight (slow network) when the push says today is scored; it lands after the push.
        let read = Task {
            try await env.reads.run(ReadKey(.syncStatus), storeAsked: { (status: SyncStatus, asked: Date) in
                state.syncStatus = status
                sync.receive(status, requestedAt: asked)
            }) {
                try await clock.sleep(for: .seconds(15))
                return try await api.syncStatus()
            }
        }
        #expect(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: .seconds(5))
        steps.scored([today], binding: AccountBinding(env))
        clock.advance(by: .seconds(10))
        _ = try? await read.value
        #expect(state.syncStatus?.today.state == .pending) // the raw answer is kept as it came
        #expect(sync.scoringLedger[today]?.kind == .scored)
        #expect(state.repository.widgetFacts.scoringState == .scored)
        // A read asked for 10 s after the push is the platform's word again.
        _ = try? await steps.syncStatus()
        #expect(sync.scoringLedger[today] == nil && state.repository.scoringLedger().isEmpty)
        #expect(state.repository.widgetFacts.scoringState == .pending)
    }

    @Test func theStatusStoreLearnsWhenTheFlightWasAsked() async throws {
        let clock = TestClock(now: t0)
        let env = AppEnvironment.test(clock: clock)
        var asked: [Date] = []
        // The launch check starts the flight without a store; a poll joins it 5 s later with one.
        let first = Task {
            try await env.reads.run(ReadKey(.syncStatus)) { () async throws -> Int in
                try await clock.sleep(for: .seconds(15))
                return 1
            }
        }
        #expect(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: .seconds(5))
        let joined = Task {
            try await env.reads.run(ReadKey(.syncStatus), storeAsked: { (_: Int, at: Date) in asked.append(at) }) { 2 }
        }
        await reachesTheFlight()
        clock.advance(by: .seconds(10))
        _ = try await first.value
        #expect(try await joined.value == 1)
        #expect(asked == [t0]) // the flight's start, not the joiner's
    }

    /// A task this (main-actor) test started has run up to its first real suspension: the main actor runs its jobs
    /// in the order they were enqueued, so one enqueued after it runs after.
    private func reachesTheFlight() async {
        await Task { @MainActor in }.value
    }

    /// Review F6, through the real step: a read that joins a flight started under 10 s after the word leaves the word,
    /// though it's asked, and lands, 10 s or more after it.
    @Test func aReadJoiningAnEarlierFlightLeavesTheWordsThatFlightCouldNotAnswer() async throws {
        let clock = TestClock(now: t0)
        let api = MockPlatformAPI()
        api.scoringToday = TodayState(day: today, state: .waitingForSleep, scoredAt: nil, modelVersion: "2026.10.1")
        let env = AppEnvironment.test(api: api, clock: clock)
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        steps.awaiting([today])
        clock.advance(by: .seconds(5))
        // The launch check's read, 5 s after the word, on a slow network.
        let launch = Task {
            try await env.reads.run(ReadKey(.syncStatus)) { () async throws -> SyncStatus in
                try await clock.sleep(for: .seconds(15))
                return try await api.syncStatus()
            }
        }
        #expect(await eventually { clock.pendingSleeps == 1 })
        clock.advance(by: .seconds(6)) // 11 s after the word: the wait's read joins it
        let joined = Task { try await steps.syncStatus() }
        await reachesTheFlight()
        clock.advance(by: .seconds(9)) // it lands 20 s after the word
        _ = try await launch.value
        #expect(try await joined.value.today.state == .waitingForSleep)
        #expect(api.count("syncStatus") == 1) // one flight: the read joined it
        #expect(sync.statusReadAt == clock.now())
        #expect(sync.scoringLedger[today]?.kind == .pending)
        #expect(state.repository.widgetFacts.scoringState == .pending)
        // Its own read, now: the platform's word again.
        _ = try await steps.syncStatus()
        #expect(sync.scoringLedger.isEmpty && state.repository.widgetFacts.scoringState == .waitingForSleep)
    }

    /// Review R2: `touchedSoFar` is the days of an upload `upload()` started. One it didn't start (signed out, demo
    /// data, no platform) reports none, not the last real upload's.
    @Test func anUploadThatDidNotStartReportsNoDaysTouched() async throws {
        let clock = TestClock(now: t0)
        let api = MockPlatformAPI()
        api.syncResponse = SyncResponse(samples: 2, sleep: 0, workouts: 0, daysTouched: [today])
        let stream = HealthStream.quantity(.heartRate)
        let health = MockHealthStore(streams: [stream])
        health.commit(HealthPage(delta: HealthDelta(), anchor: nil, more: false), for: stream)
        health.pages = [stream: [Harness.night()]]
        let env = AppEnvironment.test(api: api, health: health, clock: clock)
        let steps = LiveSyncSteps(state: AppState(env: env), sync: SyncService.ungated(env: env))
        #expect(try await steps.upload() == [today])
        #expect(steps.touchedSoFar == [today])
        await env.auth.signOut()
        #expect(try await steps.upload().isEmpty)
        #expect(steps.touchedSoFar.isEmpty)
    }

    @Test func theLedgerIsEmptyAfterAnAccountChangeAndTheWidgetSaysSo() {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("ledger-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let env = AppEnvironment.test(clock: TestClock(now: t0))
        let state = AppState(env: env)
        state.repository.widgetFile = file
        state.repository.reloadWidget = {}
        state.syncStatus = status(.waitingForSleep, pending: [])
        let sync = SyncService.ungated(env: env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        state.repository.publishWidget()
        #expect(widgetKind(file) == .waitingForSleep)
        steps.awaiting([today])
        #expect(state.repository.widgetFacts.scoringState == .pending)
        #expect(widgetKind(file) == .pending) // republished with the word
        let generation = steps.ledgerGeneration
        sync.accountChanged()
        #expect(steps.ledgerGeneration != generation) // the days a wait gave up on go too (R5)
        #expect(sync.scoringLedger.isEmpty && state.repository.scoringLedger().isEmpty)
        #expect(state.repository.widgetFacts.scoringState == .waitingForSleep)
        #expect(widgetKind(file) == .waitingForSleep)
    }

    /// What the widget's file shows.
    private func widgetKind(_ file: URL) -> ReadinessSnapshot.Kind? {
        (try? Data(contentsOf: file)).flatMap { try? ReadinessSnapshot.decoder.decode(ReadinessSnapshot.self, from: $0) }?.kind
    }

    @Test func switchingDemoDataOnOrOffForgetsTheWords() {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("ledger-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let env = AppEnvironment.test(clock: TestClock(now: t0))
        let state = AppState(env: env)
        state.repository.widgetFile = file
        state.repository.reloadWidget = {}
        state.syncStatus = status(.waitingForSleep, pending: [])
        let sync = SyncService.ungated(env: env)
        let steps = LiveSyncSteps(state: state, sync: sync)
        let profile = ProfileViewModel(state: state, sync: sync, coordinator: SyncCoordinator(steps: steps, clock: env.clock))
        for on in [true, false] {
            steps.awaiting([today])
            #expect(state.repository.widgetFacts.scoringState == .pending)
            #expect(widgetKind(file) == .pending)
            let generation = steps.ledgerGeneration
            profile.demoModeChanged(on)
            #expect(steps.ledgerGeneration != generation, "demo \(on)") // the days a wait gave up on go too (R5)
            #expect(sync.scoringLedger.isEmpty, "demo \(on)")
            #expect(state.repository.widgetFacts.scoringState == .waitingForSleep, "demo \(on)")
            #expect(widgetKind(file) == .waitingForSleep, "demo \(on)") // republished
        }
    }
}

/// Review round 4 of #88: who may say a word, and which of two words about a day stands.
@Suite("Scoring ledger: whose word, and which came last")
@MainActor
struct ScoringWordOrderTests {
    // MARK: a push and the upload around it

    /// Finding 1: a push for the first page, while the second is on its way. The upload's word comes after the push,
    /// about a write from before it: in the background nothing else would answer it, and a calibrating night stays on
    /// "Scoring your night…" although its push arrived.
    @Test func aPushForAnEarlierPageOutlivesTheUploadsWord() async {
        let h = Harness(inBackground: true)
        h.holdsPage(2, pages: 2, touching: [h.yesterday])
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        h.scoredCalibrating()
        let push = await h.pushes(h.today)
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        _ = await push.value
        #expect(h.sync.scoringLedger[h.today]?.kind == .scored)
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .pending) // the second page's: nothing answered it
        #expect(await eventually { h.vm.hero == .calibrating(nights: 2) }, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .scored)
    }

    /// The other way round: the page accepted after the push wrote the day again, so that push can't have scored it.
    @Test func aPageAcceptedAfterThePushWritesTheDayAgain() async {
        let h = Harness(inBackground: true)
        h.holdsPage(2, pages: 2)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        let push = await h.pushes(h.today)
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        _ = await push.value
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending)
        // Its own push answers it.
        _ = await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger[h.today]?.kind == .scored)
    }

    /// The page before a transient failure is accepted, the push comes during the backoff, and the retry writes other days.
    @Test func aPushDuringTheBackoffOutlivesTheRetrysWord() async {
        let h = Harness(inBackground: true)
        h.holdsPage(0, pages: 2)
        let answer = Harness.touching([h.yesterday])
        h.api.beforeSync = { [api = h.api] in
            if api.count("sync") == 1 { api.failNext = APIError.transport(URLError(.timedOut)) }
            if api.count("sync") == 3 { api.syncResponse = answer }
        }
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await eventually { h.clock.pendingSleeps == 1 && h.api.count("sync") == 2 }) // the backoff
        let push = await h.pushes(h.today)
        h.clock.advance(by: SyncCoordinator.firstBackoff)
        _ = await run.value
        _ = await push.value
        #expect(h.api.count("sync") == 3)
        #expect(h.sync.scoringLedger[h.today]?.kind == .scored)
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .pending)
    }

    /// Review scenario A: a late read answers the push's word, so the ledger no longer holds it when the upload ends.
    /// The user left meanwhile: the upload finishes in the background, where no wait would answer its word.
    @Test func aPushAnsweredWhileTheUploadRunsStaysAnswered() async {
        let h = Harness()
        h.holdsPage(2, pages: 2, for: 60, touching: [h.yesterday])
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        h.scoredCalibrating()
        let push = await h.pushes(h.today)
        h.clock.advance(by: .seconds(12))
        await h.pipeline.refreshStatus() // a pull, late enough to answer the push's word
        #expect(h.sync.scoringLedger[h.today] == nil)
        let down = Task { await h.pipeline.windDown() }
        #expect(await h.windsDown())
        h.clock.advance(by: .seconds(60))
        await down.value
        _ = await run.value
        _ = await push.value
        #expect(h.sync.scoringLedger[h.today] == nil, "\(h.sync.scoringLedger)")
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .pending)
        #expect(h.state.repository.widgetFacts.scoringState == .scored)
    }

    /// Review scenario B: the running wait's poll answers the push's word while the merged run is queued.
    @Test func aPushAnsweredBehindAWaitIsNotPendingInTheMergedRun() async {
        let h = Harness(), pushed = "2026-10-12"
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        let push = await h.pushes(pushed)
        let changed = Task { await h.pipeline.run(.daysChanged(days: [h.yesterday])) }
        #expect(await h.queues(.daysChanged(days: [pushed, h.yesterday])))
        h.scores()
        await h.nextPoll(after: 20) // ends the wait, and answers the push's word
        #expect(h.sync.scoringLedger[pushed] == nil)
        #expect(await eventually { h.sync.scoringLedger[h.yesterday]?.kind == .pending })
        #expect(h.sync.scoringLedger[pushed] == nil, "\(h.sync.scoringLedger)")
        await h.pipeline.cancel()
        _ = await run.value
        _ = await push.value
        _ = await changed.value
    }

    /// The order is the calls', not the clock's: set back an hour, a page accepted after the push is still a new write.
    @Test func aClockSetBackDoesNotHideAWrite() {
        let clock = TestClock(now: Harness.now), day = "2026-10-19"
        let sync = SyncService.ungated(env: AppEnvironment.test(clock: clock))
        sync.scored([day])
        clock.set(Harness.now.addingTimeInterval(-3_600))
        sync.accepted([day])
        sync.awaiting([day])
        #expect(sync.scoringLedger[day]?.kind == .pending)
    }

    /// A push of the side that left says nothing about the next: forgotten with the ledger.
    @Test func aPushIsForgottenWithTheLedger() {
        let sync = SyncService.ungated(env: AppEnvironment.test(clock: TestClock(now: Harness.now))), day = "2026-10-19"
        sync.scored([day])
        sync.forgetScoringWords()
        sync.awaiting([day])
        #expect(sync.scoringLedger[day]?.kind == .pending)
    }

    /// A push merged into a queued `.daysChanged` run is one wait for all the days, not a write to the pushed day.
    @Test func aPushMergedIntoADaysChangedRunStaysScored() async {
        let h = Harness(inBackground: true)
        h.holdsPage(1, pages: 1)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(1))
        let push = await h.pushes("2026-10-12")
        let changed = Task { await h.pipeline.run(.daysChanged(days: [h.yesterday])) }
        #expect(await h.queues(.daysChanged(days: ["2026-10-12", h.yesterday])))
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        _ = await push.value
        _ = await changed.value
        #expect(h.sync.scoringLedger["2026-10-12"]?.kind == .scored)
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .pending)
    }

    /// A `.daysChanged` queued behind the upload was accepted before the push that follows it. A later write to the
    /// pushed day stays a write.
    @Test func aDaysChangedKeepsToItsOrderWithThePush() async {
        let h = Harness(inBackground: true)
        h.holdsPage(1, pages: 1)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(1))
        let changed = Task { await h.pipeline.run(.daysChanged(days: [h.yesterday])) }
        #expect(await h.queues(.daysChanged(days: [h.yesterday])))
        let push = await h.pushes(h.yesterday)
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        _ = await changed.value
        _ = await push.value
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .scored)
        // Written again after that push.
        h.clock.advance(by: .seconds(1))
        _ = await h.pipeline.run(.daysChanged(days: [h.yesterday]))
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .pending)
    }

    // MARK: whose word: an upload that outlives its side

    @Test func switchBeforeScoredDropsTheLedgerWordAndRefresh() async {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        let binding = AccountBinding(h.state.env)
        await world.signIn(Switches.b)
        #expect(world.auth.accountID == Switches.b.uuidString)
        let before = h.api.calls
        _ = await h.pipeline.run(.silentPush(days: [h.yesterday], binding: binding))
        #expect(h.sync.scoringLedger.isEmpty)
        #expect(h.api.calls == before)
    }

    @Test(.timeLimit(.minutes(1))) func pushReadsWaitingForARequestSlotDropTheOldAccount() async throws {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        let budget = RequestBudget(clock: h.clock, maxInFlight: 1, maxStarts: .max)
        h.state.env.reads.budget = budget
        try await budget.acquire(.normal)
        let binding = AccountBinding(h.state.env)
        let run = Task { await h.pipeline.run(.silentPush(days: [h.yesterday], binding: binding)) }
        while await budget.waiting == 0 {
            try Task.checkCancellation()
            await Task.yield()
        }
        await world.signIn(Switches.b)
        await budget.release()
        _ = await run.value
        #expect(h.api.calls.isEmpty)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func queuedPushesRefreshOnlyDaysForTheCurrentBinding(includingCurrent: Bool) async throws {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        let entered = Hold(), release = Hold()
        h.api.beforeSync = {
            entered.open()
            await release.wait()
        }
        let upload = Task { await h.pipeline.run(.healthKit) }
        await entered.wait()
        let first = SyncCoordinator.Trigger.silentPush(days: ["2026-10-12"], binding: AccountBinding(h.state.env))
        let old = Task { await h.pipeline.run(first) }
        defer { release.open() }
        while await h.pipeline.queuedRunTrigger != first {
            try Task.checkCancellation()
            await Task.yield()
        }
        await world.signIn(Switches.b)
        let second = SyncCoordinator.Trigger.silentPush(days: [h.today], binding: AccountBinding(h.state.env))
        let current = includingCurrent ? Task { await h.pipeline.run(second) } : nil
        if includingCurrent {
            while await h.pipeline.queuedRunTrigger != second {
                try Task.checkCancellation()
                await Task.yield()
            }
        }
        release.open()
        _ = await upload.value
        let rerun = await old.value
        if let current { #expect(await current.value == rerun) }
        #expect(rerun.touched == (includingCurrent ? [h.today] : []))
        #expect(h.api.count("day") == (includingCurrent ? 1 : 0))
        #expect(h.api.count("insights") == (includingCurrent ? 1 : 0))
    }

    /// Finding 2: an upload of A's ends after the switch, however it ends. `LiveSyncSteps.awaiting` checked only that
    /// somebody is signed in, and `SyncService.upload` returns the days on success whoever is signed in by then.
    @Test(arguments: LedgerSwitch.allCases, UploadEnding.allCases)
    func anUploadThatOutlivesItsSideSaysNothing(to: LedgerSwitch, ending: UploadEnding) async {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        let file = h.widgetFile()
        defer { try? FileManager.default.removeItem(at: file) }
        await h.pipeline.refreshStatus()
        h.state.repository.publishWidget()
        h.holdsPage(2, pages: ending == .finished ? 2 : 3)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        await h.switches(to, world)
        switch ending {
        case .cancelled: await h.pipeline.cancel()
        case .failed: h.api.failNext = APIError.http(422, "bad") // the third page
        case .finished: break // the last page's answer was on its way
        }
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        #expect(h.sync.scoringLedger.isEmpty, "\(h.sync.scoringLedger)")
        #expect(h.widgetKind(file) != .pending)
    }

    /// Finding 2: the days a failed attempt's pages touched, kept across the backoff. The retry finds demo data on and
    /// sends nothing, or the account's cancel ends the backoff: the kept days were still said.
    @Test(arguments: LedgerSwitch.allCases)
    func daysKeptAcrossABackoffDieWithTheirSide(to: LedgerSwitch) async {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        let file = h.widgetFile()
        defer { try? FileManager.default.removeItem(at: file) }
        await h.pipeline.refreshStatus()
        h.state.repository.publishWidget()
        h.holdsPage(0, pages: 2)
        h.api.beforeSync = { [api = h.api] in
            if api.count("sync") == 1 { api.failNext = APIError.transport(URLError(.timedOut)) }
        }
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await eventually { h.clock.pendingSleeps == 1 && h.api.count("sync") == 2 }) // the backoff
        await h.switches(to, world)
        if to == .demoData { h.clock.advance(by: SyncCoordinator.firstBackoff) }
        _ = await run.value
        #expect(h.sync.scoringLedger.isEmpty, "\(h.sync.scoringLedger)")
        #expect(h.widgetKind(file) != .pending)
    }

    /// The upload's account is still in, and no switch happened: the day is its word, as ever.
    @Test func anUploadThatStaysOnItsSideSaysItsDays() async {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        h.holdsPage(2, pages: 2)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending)
    }

    /// The switch forgets the words of the side that left, not the next side's: a run that starts after it says its own.
    @Test func theRunAfterTheSwitchSaysItsOwnWord() async {
        let world = Switches()
        let h = Harness(inBackground: true, switches: world)
        h.holdsPage(2, pages: 2)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.uploadsPage(2))
        await h.switches(.anotherAccount, world)
        h.clock.advance(by: .seconds(1))
        _ = await run.value
        #expect(h.sync.scoringLedger.isEmpty)
        // B's first read on this phone: its anchors are its own, so A's two pages moved nothing of B's. One page to send.
        h.health.pages = [Harness.stream: [Harness.night()]]
        h.api.beforeSync = nil
        let syncs = h.api.count("sync")
        _ = await h.pipeline.run(.healthKit)
        #expect(h.api.count("sync") == syncs + 1)
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending)
    }

    // MARK: whose word: a push

    /// Finding 3: a delayed push after the sign-out cleared the ledger. The word came back for nobody.
    @Test func aPushAfterASignOutSaysNothing() async {
        let world = Switches()
        let h = Harness(switches: world)
        let old = world.auth.accountID
        await world.auth.signOut()
        h.accountChanged(from: old)
        _ = await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger.isEmpty, "\(h.sync.scoringLedger)")
    }

    /// Finding 3: the real account's delayed push in demo data: the word isn't demo's, and Today and the widget are.
    @Test func aPushInDemoDataSaysNothing() async {
        let world = Switches()
        let h = Harness(switches: world)
        let file = h.widgetFile()
        defer { try? FileManager.default.removeItem(at: file) }
        await h.switches(.demoData, world)
        h.state.syncStatus = SyncStatus(gate: nil, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                                        today: TodayState(day: h.today, state: .pending, scoredAt: nil, modelVersion: "2026.10.1"),
                                        pendingDays: [h.today], expectedWithinSec: 20, resyncRequestedAt: nil)
        _ = await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger.isEmpty, "\(h.sync.scoringLedger)")
        #expect(h.state.repository.widgetFacts.scoringState == .pending)
    }

    /// ADR 0013's exception to rule 5: `run` signals the wait whatever the admission said, so the refused push ends
    /// demo's wait early and the wait's own word stays for the next status read.
    @Test func aPushRefusedInDemoDataEndsTheWaitAndLeavesItsWord() async {
        let world = Switches()
        let h = Harness(switches: world)
        await h.switches(.demoData, world)
        let run = Task { await h.pipeline.run(.daysChanged(days: [h.today])) }
        #expect(await h.waitsOnTheClock(phase: false))
        await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(await run.value.polls == 0)
        #expect(h.sync.scoringLedger[h.today]?.kind == .pending)
    }

    /// Out of demo data again, a push is the account's.
    @Test func aPushForTheSignedInAccountIsItsWord() async {
        let world = Switches()
        let h = Harness(switches: world)
        _ = await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger[h.today]?.kind == .scored)
        await h.switches(.demoData, world)
        world.settings.demoMode = false
        h.sync.forgetScoringWords()
        _ = await h.pipeline.run(.silentPush(days: [h.yesterday], binding: AccountBinding(h.state.env)))
        #expect(h.sync.scoringLedger[h.yesterday]?.kind == .scored)
    }

    // MARK: a push over a cached `waiting_for_sleep`

    /// Finding 4: a push before the first poll. The status from before the upload still says `waiting_for_sleep`, the
    /// refresh brought the scored, calibrating row, and the push ended the polling that would have corrected it.
    @Test func aPushBeforeTheFirstPollLandsACalibratingDayOverACachedWaiting() async {
        let h = Harness()
        await h.pipeline.refreshStatus()
        #expect(h.state.syncStatus?.today.state == .waitingForSleep)
        let run = Task { await h.pipeline.run(.healthKit) }
        #expect(await h.waitsOnTheClock())
        h.scoredCalibrating()
        await h.pipeline.run(.silentPush(days: [h.today], binding: AccountBinding(h.state.env)))
        _ = await run.value
        #expect(h.state.syncStatus?.today.state == .waitingForSleep) // no poll came
        #expect(await eventually { h.vm.hero == .calibrating(nights: 2) }, "\(h.vm.hero)")
        #expect(h.state.repository.widgetFacts.scoringState == .scored)
    }

    @Test func aScoredRowBeatsACachedWaitingOnlyAfterAPush() {
        let day = "2026-10-19", at = Harness.now
        let waiting = TodayState(day: day, state: .waitingForSleep, scoredAt: nil, modelVersion: "2026.10.1")
        let scoredRow = DailyScore(day: day, computedAt: at, scoringState: .scored)
        let pushed = ScoringWord(kind: .scored, at: at), written = ScoringWord(kind: .pending, at: at)
        #expect(ScoringWord.state(day: day, word: pushed, status: waiting, row: scoredRow) == .scored)
        // A row that doesn't say so: nothing scored the night (F2).
        for state in [ScoringState.waitingForSleep, .pending, .stale, nil] {
            let row = DailyScore(day: day, computedAt: at, scoringState: state)
            #expect(ScoringWord.state(day: day, word: pushed, status: waiting, row: row) == .waitingForSleep)
        }
        #expect(ScoringWord.state(day: day, word: pushed, status: waiting, row: nil) == .waitingForSleep)
        // No push: the platform's status rules over the row. A pending word wins over both.
        #expect(ScoringWord.state(day: day, word: nil, status: waiting, row: scoredRow) == .waitingForSleep)
        #expect(ScoringWord.state(day: day, word: written, status: waiting, row: scoredRow) == .pending)
    }
}

/// The wait's start when the platform already listed the days (no write of this phone's), and who may ask.
@Suite("Scoring ledger: the wait for listed days")
@MainActor
struct ListedDaysWaitTests {
    private let t0 = Harness.now

    private func pending() -> SyncStatus {
        let day = DayFormat.string(from: t0)
        return SyncStatus(gate: nil, lastSyncAt: nil, lastSyncDevice: nil, latest: [:],
                          today: TodayState(day: day, state: .pending, scoredAt: nil, modelVersion: "2026.10.1"),
                          pendingDays: [day], expectedWithinSec: 20, resyncRequestedAt: nil)
    }

    @Test func aWaitForListedDaysKeepsTheFirstSightingAndEndsLikeAnyOther() {
        let clock = TestClock(now: t0)
        let sync = SyncService.ungated(env: AppEnvironment.test(clock: clock))
        sync.receive(pending()) // first sighting
        clock.advance(by: .seconds(400)) // the user comes back later; nothing new to send
        sync.advance(to: .reading)
        sync.advance(to: .awaitingScores)
        #expect(sync.scoringWaitStart == t0)
        // Scored 30 s into this wait: the wait wasn't cut off, so its start goes, however old.
        clock.advance(by: .seconds(30))
        sync.advance(to: .refreshing)
        #expect(sync.scoringWaitStart == nil)
        // A write starts the next wait's clock anew, even after a sighting.
        sync.advance(to: .done)
        sync.receive(pending())
        clock.advance(by: .seconds(5))
        sync.advance(to: .reading)
        sync.awaiting([DayFormat.string(from: t0)])
        sync.advance(to: .awaitingScores)
        #expect(sync.scoringWaitStart == clock.now())
    }

    @Test func onlyAnAccountThatCanReadTheStatusAsks() async {
        let env = AppEnvironment.test(clock: TestClock(now: t0))
        let steps = LiveSyncSteps(state: AppState(env: env), sync: SyncService.ungated(env: env))
        #expect(steps.readsScoringStatus)
        await env.auth.signOut()
        #expect(!steps.readsScoringStatus)
    }
}
