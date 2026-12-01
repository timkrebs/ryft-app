import Auth
import Foundation
import Testing
@testable import Ryft

/// `GET /v1/age` as the model sees it: its first request waits at `gate` and then answers `first`; every later one
/// answers `later` at once. Everything else is `MockDataSource`'s.
private final class HeldAge: RyftDataSource, @unchecked Sendable {
    let gate = Gate()
    private let first: RyftAge
    private let later: Result<RyftAge, Error>
    private let lock = NSLock()
    private var asked = 0
    private let rest = MockDataSource.shared

    init(first: RyftAge = MockRyftAge.ok,
         later: Result<RyftAge, Error> = .failure(APIError.transport(URLError(.timedOut)))) {
        self.first = first
        self.later = later
    }

    func age() async throws -> RyftAge {
        let number = lock.withLock { () -> Int in
            asked += 1
            return asked
        }
        guard number == 1 else { return try later.get() }
        await gate.wait()
        return first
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
    }
}

@Suite("RYFT Age view model")
@MainActor
struct RyftAgeViewModelTests {
    private func model(_ api: MockPlatformAPI, clock: TestClock = TestClock()) -> RyftAgeViewModel {
        RyftAgeViewModel(env: .test(api: api, clock: clock, flags: [.ageEnabled: true]))
    }

    // MARK: transient failures keep the session's answer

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
        #expect(age.presentation?.isStale == false, "the next good answer shows again")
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

    @Test(.timeLimit(.minutes(1)))
    func anOlderAnswerDoesNotReplaceANewerOne() async throws {
        let rig = HeldRig(.otherAccount, source: HeldAge(first: MockRyftAge.ok, later: .success(MockRyftAge.preliminary)))
        let loading = await rig.startHeldLoad()

        await rig.model.load()
        #expect(rig.model.presentation?.answer == MockRyftAge.preliminary)

        await rig.source.gate.open()
        await loading.value

        #expect(rig.model.presentation?.answer == MockRyftAge.preliminary)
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
        let age = RyftAgeViewModel(env: .test(api: api, flags: [.ageEnabled: true]), storedUser: { stored.user })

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

    @Test func anOkAnswerBelowTheCalendarMinimumOrWithAnAbsurdValueShowsNothing() async throws {
        var young = MockRyftAge.ok
        young.chronologicalAge = 17
        var sleepy = MockRyftAge.ok
        sleepy.components = sleepy.components.map { component in
            guard component.input == .sleepDuration else { return component }
            return RyftAgeComponent(input: component.input, value: 1e300, unit: component.unit, years: component.years,
                                    state: component.state, quality: component.quality, source: component.source,
                                    needs: component.needs)
        }
        var nan = MockRyftAge.ok
        nan.age = .nan

        for answer in [young, sleepy, nan] {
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
