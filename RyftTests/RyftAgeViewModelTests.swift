import Auth
import Foundation
import Testing
@testable import Ryft

/// `GET /v1/age` as the model sees it: its first request waits at `gate` and then answers `first`; every later one
/// answers `later` at once. Everything else is `MockDataSource`'s.
private final class HeldAge: RyftDataSource, @unchecked Sendable {
    let gate = Gate()
    let secondGate = Gate()
    private let holdSecond: Bool
    private let first: RyftAge
    private let later: Result<RyftAge, Error>
    private let lock = NSLock()
    private var asked = 0
    private let rest = MockDataSource.shared

    init(first: RyftAge = MockRyftAge.ok,
         later: Result<RyftAge, Error> = .failure(APIError.transport(URLError(.timedOut))), holdSecond: Bool = false) {
        self.holdSecond = holdSecond
        self.first = first
        self.later = later
    }

    func age() async throws -> RyftAge {
        let number = lock.withLock { () -> Int in
            asked += 1
            return asked
        }
        if number == 1 {
            await gate.wait()
            return first
        }
        if holdSecond { await secondGate.wait() }
        return try later.get()
    }

    func me() async throws -> Ryft.User { try await rest.me() }
    func patchMe(_ p: UserPatch) async throws -> Ryft.User { try await rest.patchMe(p) }
    func days(from: Date, to: Date) async throws -> [DailyScore] { try await rest.days(from: from, to: to) }
    func day(_ date: Date) async throws -> DayDetail { try await rest.day(date) }
    func sleep(range: SleepRangeKind) async throws -> SleepRange { try await rest.sleep(range: range) }
    func workouts(from: Date, to: Date) async throws -> [Workout] { try await rest.workouts(from: from, to: to) }
    func workout(id: UUID) async throws -> WorkoutDetail { try await rest.workout(id: id) }
    func trends(metric: TrendMetric, range: TrendRange) async throws -> TrendSeries {
        try await rest.trends(metric: metric, range: range)
    }
    func insights() async throws -> [Insight] { try await rest.insights() }
    func recompute(from: Date, to: Date) async throws { try await rest.recompute(from: from, to: to) }
    func deleteMe() async throws -> AccountDeleted { try await rest.deleteMe() }
}

/// What changes whose data the model's answer belongs to.
enum AgeBindingChange {
    case otherAccount, demoData
}

/// An environment on a `HeldAge` platform, with a way to change the binding under a request.
@MainActor
private struct HeldRig {
    let kind: AgeBindingChange
    let source: HeldAge
    let api: MockPlatformAPI
    let clock = TestClock()
    let model: RyftAgeViewModel
    private let client = MockAuthClient(session: .preview())
    private let settings: Settings
    private let env: AppEnvironment

    init(_ kind: AgeBindingChange, source: HeldAge = HeldAge()) {
        self.kind = kind
        self.source = source
        api = MockPlatformAPI(screens: source)
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        settings = Settings(defaults: defaults)
        settings.demoMode = false
        let auth = AuthService(client: client, defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        let env: AppEnvironment
        switch kind {
        case .otherAccount:
            env = .test(api: api, clock: clock, auth: auth, flags: [.ageEnabled: true])
        case .demoData:
            // `isDemo` follows the setting here; `.test` pins it off.
            env = AppEnvironment(settings: settings, health: MockHealthStore(), liveAPI: api, demoAPI: api, auth: auth,
                                 persistence: TrainStore(inMemory: true), clock: clock, notifier: MockNotifier(),
                                 flags: StaticFlags([.ageEnabled: true]), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: nil)
        }
        self.env = env
        allowRyftAge(in: env)
        model = RyftAgeViewModel(env: env)
        accountAtStart = auth.accountID
        self.auth = auth
    }

    private let auth: AuthService
    private let accountAtStart: String?

    /// Starts `load()` and returns once its request is on its way (and so held at the gate).
    func startHeldLoad() async -> Task<Void, Never> {
        let model = model
        let loading = Task { await model.load() }
        #expect(await eventually { api.count("age") == 1 })
        return loading
    }

    func change() async {
        switch kind {
        case .otherAccount:
            // Lets the auth service's session observation start listening.
            for _ in 0..<20 { await Task.yield() }
            client.emit(.signedIn, .preview(id: UUID()))
            #expect(await eventually { auth.accountID != accountAtStart })
        case .demoData:
            settings.demoMode = true
        }
        env.reads.reset()
    }
}

@MainActor
func allowRyftAge(in env: AppEnvironment) {
    let grant = Consent(policyVersion: "2026-12-01", grantedAt: env.clock.now())
    env.confirmedConsent = { grant }
}

@Suite("RYFT Age view model")
@MainActor
struct RyftAgeViewModelTests {
    private func model(_ api: MockPlatformAPI, clock: TestClock = TestClock()) -> RyftAgeViewModel {
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let age = RyftAgeViewModel(env: env)
        age.random = { $0.lowerBound }
        return age
    }

    @Test(arguments: ["2026-12-17", "2027-01-01"])
    func aLaterGrantOpensAgeAndARefusalOffersReviewOnlyForANewerPolicy(policyVersion: String) async throws {
        let clock = TestClock()
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.ageEnabled: true])
        let state = AppState(env: env)
        let onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        var offers = 0
        let insights = InsightsViewModel(state: state, offerAgeConsent: {
            offers += 1
            onboarding.offerConsent()
        })
        let version = "2026-12-17"
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600, privacyPolicyVersion: version)
        let grant = Consent(policyVersion: version, grantedAt: clock.now())
        api.accountConsent = grant
        await onboarding.check()
        onboarding.reachedTabs()
        try #require(onboarding.uploadGate(for: .healthKit) == nil)
        await insights.age.load()
        try #require(insights.age.presentation != nil)
        let priorCalls = api.calls.count

        clock.advance(by: .seconds(1))
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600, privacyPolicyVersion: policyVersion)
        api.failNext = APIError.http(403, "", code: .consentRequired)
        await insights.age.load()

        let policyChanged = policyVersion != version
        #expect(Array(api.calls.dropFirst(priorCalls)) == ["age", "config", "me"])
        #expect(state.repository.confirmedConsent() == grant)
        #expect(env.consent.latestPolicyVersion == policyVersion)
        #expect(offers == (policyChanged ? 1 : 0))
        #expect(onboarding.sheetStep == (policyChanged ? .consent : nil))
        #expect(!env.consent.refusals.contains(.consentRequired))
        #expect(!onboarding.facts.reported.contains(.consentRequired))
        if !policyChanged { #expect(onboarding.uploadGate(for: .healthKit) == nil) }
        #expect(insights.age.presentation == nil && insights.age.entryAvailability == .hidden)
        await insights.age.load()
        #expect(api.count("age") == 2, "the denied grant does not trigger a retry")
    }

    @Test(arguments: ["age_ok", "age_preliminary"])
    func heldAgeHeadlineUsesTheNewestCommittedWeeksDates(_ fixture: String) throws {
        // Build the held wire reply from the platform example's newest committed week.
        let example = try Fixture.data(fixture)
        let live = try #require(JSONSerialization.jsonObject(with: example) as? [String: Any])
        let history = try #require(live["history"] as? [[String: Any]])
        let latest = try #require(history.first)
        let headlineKeys = ["status", "age", "chronological_age", "delta", "interval", "confidence", "floor_applied",
                            "components", "model_version"]
        var held = latest.filter { headlineKeys.contains($0.key) }
        held["history"] = history
        held["window"] = NSNull()
        held["locked"] = NSNull()
        held["trend"] = NSNull()
        held["options"] = [] as [Any]
        let answer = try APIClient.jsonDecoder.decode(RyftAge.self, from: JSONSerialization.data(withJSONObject: held))
        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        guard case .reading(let reading) = presentation.content else {
            Issue.record("Expected a held reading")
            return
        }
        #expect(answer.status == (fixture == "age_ok" ? .ok : .preliminary))
        #expect(reading.age == latest["age"] as? Double)
        #expect(reading.heldWeek?.windowFrom == latest["window_from"] as? String)
        #expect(reading.heldWeek?.weekEnd == latest["week_end"] as? String)
        #expect(reading.window == nil)
        #expect(RyftAgePresentation.visibleOptions(presentation.answer).isEmpty)
    }

    // MARK: transient failures keep the session's answer

    @Test(arguments: ["locked", "not_enough_data"])
    func aRescoreShowsCollectingWithoutInventingProgress(_ status: String) throws {
        let json = """
        {"status":"\(status)","locked":{"reason":"not_enough_data","progress":null},"window":null,
         "floor_applied":false,"components":[],"options":[],"history":[]}
        """
        let answer = try APIClient.jsonDecoder.decode(RyftAge.self, from: Data(json.utf8))
        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        #expect(presentation.content == .collecting(nil))
    }

    @Test(arguments: [URLError.Code.timedOut, .cannotConnectToHost])
    func aTransportFailureKeepsTheAnswerStale(code: URLError.Code) async throws {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        let before = try #require(age.presentation)
        #expect(!before.isStale)

        // As APIClient throws it: wrapped, not a bare URLError.
        api.failNext = APIError.transport(URLError(code))
        await age.load()

        #expect(api.count("age") == 2)
        let kept = try #require(age.presentation)
        #expect(kept.isStale)
        #expect(kept.answer == before.answer)
        #expect(kept.updatedAt == before.updatedAt)
    }

    @Test func aTransportFailureDoesNotHoldBackTheNextLoad() async throws {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        api.failNext = APIError.transport(URLError(.timedOut))
        await age.load()
        #expect(age.presentation?.isStale == true)

        await age.load()
        #expect(api.count("age") == 3)
        let refreshed = try #require(age.presentation)
        #expect(!refreshed.isStale)
    }

    @Test(arguments: [429, 503])
    func aBusyAnswerKeepsTheAnswerAndSendsNothingBeforeRetryAfter(status: Int) async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        await age.load()
        let before = try #require(age.presentation)

        api.failNext = APIError.http(status, "", retryAfter: 30)
        await age.load()
        #expect(api.count("age") == 2)
        #expect(age.presentation?.answer == before.answer)
        #expect(age.presentation?.isStale == true)

        clock.advance(by: .seconds(29))
        await age.load()
        #expect(api.count("age") == 2, "one second early")
        #expect(age.presentation?.isStale == true)

        clock.advance(by: .seconds(1))
        await age.load()
        #expect(api.count("age") == 3, "at the retry time")
        #expect(age.presentation?.isStale == false)
    }

    @Test(arguments: [(429, 1), (503, 5)])
    func withoutRetryAfterTheWaitIsOneSecondFor429AndFiveFor503(status: Int, seconds: Int) async {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        await age.load()

        api.failNext = APIError.http(status, "")
        await age.load()
        clock.advance(by: .seconds(seconds - 1))
        await age.load()
        #expect(api.count("age") == 2)

        clock.advance(by: .seconds(1))
        await age.load()
        #expect(api.count("age") == 3)
    }

    @Test(arguments: [429, 503])
    func directionRetriesAnEmptyFailedCardWhenTheHoldEnds(status: Int) async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.failNext = APIError.http(status, "", retryAfter: 30)
        await age.load()
        #expect(age.entryAvailability == .failed(requestID: nil) && age.presentation == nil)
        let deadline = try #require(age.retryDeadline)
        let retry = Task { await age.waitToRetry(at: deadline) }
        defer { retry.cancel() }
        try #require(await eventually { clock.pendingUptimeDeadlines.contains(deadline) })

        clock.advance(by: .seconds(29))
        age.retry()
        await age.load()
        #expect(api.count("age") == 1 && age.retryRevision == 1)
        clock.advance(by: .seconds(1))
        await retry.value
        #expect(age.retryRevision == 2, "the timer asks the view's load task to restart")
        await age.load()
        #expect(api.count("age") == 2 && age.presentation != nil && age.retryDeadline == nil)
    }

    /// PR #255 review, 3: Health open, nothing cached, and RYFT answers every `GET /v1/age` with a `429` or `503`. The
    /// failed card asks again by itself on the outboxes' schedule (`RetrySchedule`: 30 s, 2 min, 10 min; never sooner, a
    /// `Retry-After: 0` or a `429` without one included; a longer `Retry-After` wins), three times, then waits for Try again.
    /// Without a reading there's no quiet retry before the card, a `503` with `Retry-After: 0` included (round 2, 1).
    @Test(arguments: [(429, nil, [30, 120, 600]), (429, 0, [30, 120, 600]), (503, 0, [30, 120, 600]),
                      (503, 5, [30, 120, 600]), (503, nil, [30, 120, 600]), (503, 45, [45, 120, 600]),
                      (429, 900, [900, 900, 900])]
          as [(Int, Int?, [Int])])
    func anEmptyFailedCardRetriesOnTheBackoffThenWaitsForTryAgain(status: Int, retryAfter: Int?, waits: [Int]) async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.faults["age"] = .init(.status(status, retryAfter: retryAfter))
        await age.load(retriesQuietly: true)

        var seen: [Int] = []
        while age.retryDeadline != nil, seen.count < 10 {
            seen.append(try await retryWhenDue(age, clock: clock))
        }
        #expect(seen == waits)
        #expect(api.count("age") == waits.count + 1)

        // The card stays: no timer, however long Health stays open.
        clock.advance(by: .seconds(7_200))
        #expect(age.retryDeadline == nil && clock.pendingUptimeDeadlines.isEmpty && api.count("age") == waits.count + 1)
        guard case .failed = age.entryAvailability else {
            Issue.record("Expected the failed card, got \(age.entryAvailability)")
            return
        }
        #expect(age.presentation == nil)

        // Try again asks at once, and the schedule starts over.
        age.retry()
        await age.load(retriesQuietly: true)
        #expect(api.count("age") == waits.count + 2)
        let restarted = try #require(age.retryDeadline)
        #expect(restarted - clock.uptime() == .seconds(max(30, retryAfter ?? 0)))
    }

    /// Round 2, 2: the third automatic retry is refused with `Retry-After: 900`, so no timer is left. Try again during that
    /// hold asks once when it ends, however often it's tapped, and its request starts the schedule over.
    @Test func tryAgainDuringTheLastHoldAsksOnceWhenItEnds() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.faults["age"] = .init(.status(429, retryAfter: 900))
        await age.load(retriesQuietly: true)
        for _ in 0..<RyftAgeViewModel.automaticRetryLimit { try await retryWhenDue(age, clock: clock) }
        try #require(age.retryDeadline == nil && api.count("age") == 1 + RyftAgeViewModel.automaticRetryLimit)
        let asked = api.count("age")

        clock.advance(by: .seconds(100))
        for _ in 0..<3 {
            age.retry()
            await age.load(retriesQuietly: true)
        }
        #expect(api.count("age") == asked, "held back by the server's hold")
        let deadline = try #require(age.retryDeadline, "the tap waits for the hold to end")
        #expect(deadline - clock.uptime() == .seconds(800))

        #expect(try await retryWhenDue(age, clock: clock) == 800)
        #expect(api.count("age") == asked + 1, "one request for three taps")
        let next = try #require(age.retryDeadline, "its request starts the automatic retries over")
        #expect(next - clock.uptime() == .seconds(900))
    }

    /// Round 2, 3: a sync that settles during each hold is held back with nothing sent, so it doesn't start the count
    /// over: three automatic retries in all, and then none.
    @Test func syncsDuringTheHoldsDoNotStartTheRetriesOver() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.faults["age"] = .init(.status(429, retryAfter: 900))
        await age.load(retriesQuietly: true)

        for round in 0..<RyftAgeViewModel.automaticRetryLimit {
            let asked = api.count("age")
            let settled = clock.uptime() + RyftAgeViewModel.syncSettle
            let sync = Task { await age.loadAfterSync(Date(timeIntervalSince1970: Double(round + 1) * 3_600)) }
            try #require(await eventually { clock.pendingUptimeDeadlines.contains(settled) })
            clock.advance(by: RyftAgeViewModel.syncSettle)
            await sync.value
            #expect(api.count("age") == asked, "the sync waits out the hold")
            try await retryWhenDue(age, clock: clock)
            #expect(api.count("age") == asked + 1)
        }
        #expect(age.retryDeadline == nil, "three automatic retries, syncs or not")
        #expect(api.count("age") == 1 + RyftAgeViewModel.automaticRetryLimit)
    }

    /// The view: the deadline starts the timer, the timer restarts the load task. Returns the wait, in seconds.
    @discardableResult
    private func retryWhenDue(_ age: RyftAgeViewModel, clock: TestClock) async throws -> Int {
        let deadline = try #require(age.retryDeadline)
        let wait = Int((deadline - clock.uptime()).timeInterval)
        let revision = age.retryRevision
        let timer = Task { await age.waitToRetry(at: deadline) }
        if deadline > clock.uptime() {
            try #require(await eventually { clock.pendingUptimeDeadlines.contains(deadline) })
            clock.advance(by: deadline - clock.uptime())
        }
        await timer.value
        try #require(age.retryRevision == revision + 1, "the timer restarts the view's load task")
        await age.load(retriesQuietly: true)
        return wait
    }

    @Test func aRetryTimerDropsItsRequestWhenTheAgeBasisIsForgotten() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let age = model(api, clock: clock)
        api.failNext = APIError.http(503, "", retryAfter: 30)
        await age.load()
        let deadline = try #require(age.retryDeadline)
        let retry = Task { await age.waitToRetry(at: deadline) }
        defer { retry.cancel() }
        try #require(await eventually { clock.pendingUptimeDeadlines.contains(deadline) })

        age.forget()
        clock.advance(by: .seconds(30))
        await retry.value
        #expect(age.retryRevision == 0 && api.count("age") == 1)
    }

    @Test(arguments: [URLError(.cancelled) as Error, CancellationError(), APIError.transport(URLError(.cancelled))])
    func aCancelledRequestLeavesTheAnswerAsItWas(error: Error) async throws {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        let before = try #require(age.presentation)

        api.failNext = error
        await age.load()

        #expect(age.presentation == before)
        #expect(age.presentation?.isStale == false)
    }

    // MARK: everything else clears it

    @Test(arguments: [(404, nil as APIErrorCode?), (403, .consentRequired)])
    func aRefusalClearsTheAnswerAndATimeoutDoesNotBringItBack(status: Int, code: APIErrorCode?) async {
        let api = MockPlatformAPI()
        let age = model(api)
        await age.load()
        #expect(age.presentation != nil)

        api.failNext = APIError.http(status, "", code: code)
        await age.load()
        #expect(age.presentation == nil)

        api.failNext = APIError.transport(URLError(.timedOut))
        await age.load()
        #expect(age.presentation == nil, "nothing left to mark stale")

        await age.load()
        if code == .consentRequired {
            #expect(age.presentation == nil, "the same grant cannot reopen a refused feature")
            #expect(api.count("age") == 2)
        } else {
            #expect(age.presentation?.isStale == false, "the next good answer shows again")
        }
    }

    // MARK: answers that arrive late

    @Test(.timeLimit(.minutes(1)), arguments: [AgeBindingChange.otherAccount, .demoData], [false, true])
    func anAnswerThatArrivesAfterTheAccountChangedIsNotShown(change: AgeBindingChange, loadsAgain: Bool) async {
        let rig = HeldRig(change)
        let loading = await rig.startHeldLoad()

        await rig.change()
        if loadsAgain {
            // The screen asks again for the new binding; its own request fails, so nothing of its own is shown.
            await rig.model.load()
            #expect(rig.api.count("age") == 2)
        }
        #expect(rig.model.presentation == nil)

        await rig.source.gate.open()
        await loading.value

        #expect(rig.model.presentation == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func anAnswerThatArrivesAfterForgetIsNotShown() async {
        let rig = HeldRig(.otherAccount)
        let loading = await rig.startHeldLoad()

        rig.model.forget()
        // A request for the same binding after forget(): only it may answer.
        await rig.model.load()
        #expect(rig.api.count("age") == 2)
        #expect(rig.model.presentation == nil)

        await rig.source.gate.open()
        await loading.value

        #expect(rig.model.presentation == nil)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func directionKeepsTheNewestRequestedAgeInBothDeliveryOrders(olderArrivesFirst: Bool) async throws {
        let source = HeldAge(first: MockRyftAge.ok, later: .success(MockRyftAge.preliminary), holdSecond: olderArrivesFirst)
        let rig = HeldRig(.otherAccount, source: source)
        let loading = await rig.startHeldLoad()

        let newest = Task { await rig.model.load() }
        #expect(await eventually { rig.api.count("age") == 2 })
        if olderArrivesFirst {
            await source.gate.open()
            await loading.value
            #expect(rig.model.presentation == nil)
            await source.secondGate.open()
        }
        await newest.value
        await source.gate.open()
        await loading.value

        let entry = DirectionLiveAge.entry(rig.model, enabled: true, locale: Locale(identifier: "en_US"))
        guard case .reading(let data, _)? = entry.page else { Issue.record("The newer age did not render"); return }
        #expect(data.age == MockRyftAge.preliminary.age)
    }

    @Test(.timeLimit(.minutes(1)))
    func directionDropsTheOpenAgePageOnAnAccountSwitch() async throws {
        let rig = HeldRig(.otherAccount, source: HeldAge(first: MockRyftAge.ok, later: .success(MockRyftAge.ok)))
        let first = await rig.startHeldLoad()
        await rig.source.gate.open()
        await first.value
        let locale = Locale(identifier: "en_US")
        #expect(DirectionLiveAge.entry(rig.model, enabled: true, locale: locale).visibility == .available)

        await rig.change()
        let entry = DirectionLiveAge.entry(rig.model, enabled: true, locale: locale)
        guard case .loading? = entry.page else { Issue.record("The new account should have no prior reading"); return }
        #expect(rig.model.presentation == nil)
    }

    // MARK: the basis: a withdrawal, a birth year (Codex round 1, finding 2)

    /// A signed-in account, so `ConsentState` keeps a withdrawal for it.
    private func signedIn(_ api: MockPlatformAPI) -> AppEnvironment {
        let client = MockAuthClient(session: .preview())
        let auth = AuthService(client: client, defaults: UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard,
                               wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in })
        return .test(api: api, auth: auth, flags: [.ageEnabled: true])
    }

    @Test func aWithdrawalHidesTheAnswerAndOfflineInsightsShowsNothing() async throws {
        let api = MockPlatformAPI()
        let env = signedIn(api)
        try #require(env.auth.accountID != nil)
        allowRyftAge(in: env)
        let age = RyftAgeViewModel(env: env)
        await age.load()
        try #require(age.presentation != nil)

        env.connectivityMonitor.update(false)
        env.consent.withdrew(at: env.clock.now())
        #expect(age.presentation == nil, "the screen and the Insights entry hide at once")

        // Back on Insights: its task loads again, offline. Nothing stale comes back, and nothing is asked.
        await age.load()
        #expect(age.presentation == nil)
        env.connectivityMonitor.update(true)
        await age.load()
        #expect(age.presentation == nil, "no request while withdrawn")
        #expect(api.count("age") == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func aChangedBirthYearClearsTheAnswerAndDropsOneStillOut() async throws {
        final class Stored { var user: Ryft.User? }
        let stored = Stored()
        stored.user = Ryft.User(id: UUID(), name: "", tz: "Europe/Berlin", maxHr: 190, sleepBaseMin: 480, birthYear: 1997)
        let source = HeldAge(first: MockRyftAge.ok, later: .success(MockRyftAge.ok))
        let api = MockPlatformAPI(screens: source)
        let env = AppEnvironment.test(api: api, flags: [.ageEnabled: true])
        allowRyftAge(in: env)
        let age = RyftAgeViewModel(env: env, storedUser: { stored.user })

        // A request out when the confirmed birth year changes: its answer is for the old year and is dropped.
        let loading = Task { await age.load() }
        #expect(await eventually { api.count("age") == 1 })
        stored.user = Ryft.User(id: UUID(), name: "", tz: "Europe/Berlin", maxHr: 190, sleepBaseMin: 480, birthYear: 1990)
        await source.gate.open()
        await loading.value
        #expect(age.presentation == nil)

        // A fresh answer for the new year shows; another change hides it again, with no request yet.
        await age.load()
        #expect(age.presentation != nil)
        stored.user = nil
        #expect(age.presentation == nil)
    }

    // MARK: answers out of the contract's ranges (Codex round 1, finding 3)

    @Test func anOkAnswerBelowTheCalendarMinimumOrWithAnAbsurdHeadlineShowsNothing() async throws {
        var young = MockRyftAge.ok
        young.chronologicalAge = 17
        var nan = MockRyftAge.ok
        nan.age = .nan

        for answer in [young, nan] {
            #expect(RyftAgePresentation(answer, at: .now) == nil)
            var source = MockDataSource()
            source.ageAnswer = answer
            let api = MockPlatformAPI(screens: source)
            let age = model(api)
            await age.load()
            #expect(age.presentation == nil)
        }
        // The formatters never trap on such a number either.
        let copy = RyftAgeCopy(locale: Locale(identifier: "en_US"))
        #expect(copy.value(1e300, for: .sleepDuration) == nil)
        #expect(copy.value(1e300, for: .sleepDuration, spoken: true) == nil)
        #expect(copy.value(.nan, for: .sleepDuration) == nil)
        #expect(copy.value(450, for: .sleepDuration) != nil)
        // The contract's own answers still show.
        #expect(RyftAgePresentation(MockRyftAge.ok, at: .now) != nil)
        #expect(RyftAgePresentation(MockRyftAge.preliminary, at: .now) != nil)
    }

    // MARK: one implausible value costs only itself (RFT-142 follow-up, Codex review of #171)

    private static func replacing(_ input: RyftAgeInput, in components: [RyftAgeComponent], value: Double?,
                                  expected: Double?) -> [RyftAgeComponent] {
        components.map { c in
            guard c.input == input else { return c }
            return RyftAgeComponent(input: c.input, value: value, unit: c.unit, years: c.years, state: c.state,
                                    quality: c.quality, source: c.source, needs: c.needs, expected: expected)
        }
    }

    private static func week(_ week: RyftAgeWeek, components: [RyftAgeComponent]) -> RyftAgeWeek {
        RyftAgeWeek(weekEnd: week.weekEnd, windowFrom: week.windowFrom, status: week.status, age: week.age,
                    chronologicalAge: week.chronologicalAge, delta: week.delta, interval: week.interval,
                    confidence: week.confidence, validWeeks: week.validWeeks, floorApplied: week.floorApplied,
                    components: components, modelVersion: week.modelVersion, computedAt: week.computedAt)
    }

    /// A woman of 65 at 130 kg expects 79.9 − 0.39·65 − 13.7 − 0.127·286.6 = 4.45 ml/kg/min (RYFT_AGE.md §3).
    @Test func aValidExpectedVO2maxBelowFiveShowsInTheResultAndInAHistoryWeek() async throws {
        var answer = MockRyftAge.ok
        answer.chronologicalAge = 65
        answer.age = 65 + (answer.delta ?? 0)
        if let interval = answer.interval, let age = answer.age {
            answer.interval = RyftAgeInterval(low: age - (MockRyftAge.ok.age! - interval.low),
                                              high: age + (interval.high - MockRyftAge.ok.age!), level: interval.level)
        }
        answer.components = Self.replacing(.vo2max, in: answer.components, value: 21, expected: 4.5)
        let newest = try #require(answer.history.first)
        let lowWeek = RyftAgeWeek(weekEnd: newest.weekEnd, windowFrom: newest.windowFrom, status: newest.status,
                                  age: 65 + newest.delta, chronologicalAge: 65, delta: newest.delta, interval: nil,
                                  confidence: newest.confidence, validWeeks: newest.validWeeks,
                                  floorApplied: newest.floorApplied,
                                  components: Self.replacing(.vo2max, in: newest.components, value: 21, expected: 4.5),
                                  modelVersion: newest.modelVersion, computedAt: newest.computedAt)
        answer.history[0] = lowWeek
        #expect(RyftAgeBounds.expectedVO2max(calendarAge: 65).contains(4.45))
        #expect(RyftAgeBounds.expectedVO2max(calendarAge: 106).lowerBound < -70, "a woman of 106 at 350 kg")
        #expect(RyftAgeBounds.isValid(answer))

        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        #expect(presentation.answer.components.first { $0.input == .vo2max }?.expected == 4.5)
        #expect(presentation.history.first == lowWeek)

        var source = MockDataSource()
        source.ageAnswer = answer
        let age = model(MockPlatformAPI(screens: source))
        await age.load()
        #expect(age.presentation?.answer == answer, "nothing left out, the screen shows")
    }

    /// An out-of-range value costs only that value: the row and its years stay, so the rows still add up to the total
    /// and the confidence counts are the server's (code review and Codex review of the RFT-142 follow-up).
    @Test func anImplausibleValueHidesOnlyItselfAndTheRowsStillAddUp() throws {
        var answer = MockRyftAge.ok
        // A measured reading the platform never sends, and a sleep value no night holds.
        answer.components = Self.replacing(.vo2max, in: answer.components, value: 400, expected: 47.6)
        answer.components = Self.replacing(.sleepDuration, in: answer.components, value: 1e300, expected: nil)
        // An expected value no profile gives, in a week: the week row shows only its date and age, so it stays.
        let newest = try #require(answer.history.first)
        answer.history[0] = Self.week(newest, components: Self.replacing(.vo2max, in: newest.components, value: 40,
                                                                          expected: 90))
        #expect(!RyftAgeBounds.isValid(answer))

        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        let shown = presentation.answer.components
        #expect(presentation.answer.age == MockRyftAge.ok.age, "the headline stays")
        #expect(shown.map(\.input) == RyftAgeInput.all, "every row stays")
        #expect(shown.map(\.years) == MockRyftAge.ok.components.map(\.years), "the rows still add up to the delta")
        let vo2 = try #require(shown.first { $0.input == .vo2max })
        #expect(vo2.value == nil && vo2.expected == 47.6)
        #expect(shown.first { $0.input == .sleepDuration }?.value == nil)
        #expect(RyftAgeCopy.confidenceCounts(shown) == RyftAgeCopy.confidenceCounts(MockRyftAge.ok.components))
        #expect(presentation.history.first == answer.history[0])
        // Refreshing with the same data shows the same thing.
        #expect(RyftAgePresentation(answer, at: .now)?.answer == presentation.answer)
    }

    @Test func aWeekWithAnImpossibleAgeOrARowWithImpossibleYearsGoesAlone() throws {
        var answer = MockRyftAge.ok
        let newest = try #require(answer.history.first)
        answer.history[0] = RyftAgeWeek(weekEnd: newest.weekEnd, windowFrom: newest.windowFrom, status: newest.status,
                                        age: .nan, chronologicalAge: newest.chronologicalAge, delta: newest.delta,
                                        interval: newest.interval, confidence: newest.confidence,
                                        validWeeks: newest.validWeeks, floorApplied: newest.floorApplied,
                                        components: newest.components, modelVersion: newest.modelVersion,
                                        computedAt: newest.computedAt)
        answer.components = answer.components.map { c in
            guard c.input == .sleepRegularity else { return c }
            return RyftAgeComponent(input: c.input, value: c.value, unit: c.unit, years: 1e9, state: c.state,
                                    quality: c.quality, source: c.source, needs: c.needs, expected: c.expected)
        }
        let presentation = try #require(RyftAgePresentation(answer, at: .now))
        #expect(!presentation.answer.components.contains { $0.input == .sleepRegularity })
        #expect(presentation.answer.history.count == MockRyftAge.ok.history.count - 1)
        #expect(!presentation.history.contains { $0.weekEnd == newest.weekEnd })
    }

    // MARK: the flag

    @Test func theFlagOffSendsNothingAndShowsNothing() async {
        let api = MockPlatformAPI()
        let age = RyftAgeViewModel(env: .test(api: api, flags: [.ageEnabled: false]))
        await age.load()
        await age.load()
        #expect(api.calls.isEmpty)
        #expect(age.presentation == nil)
    }
}
