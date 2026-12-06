import Foundation
import Testing
@testable import Ryft

/// Answers every request with one scripted reply and records the requests (its own state: other suites' stubs run in
/// parallel with this one).
private final class CoachBriefURLProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var reply: (status: Int, body: Data) = (200, Data())
    nonisolated(unsafe) private static var seen: [URLRequest] = []

    static func script(status: Int, body: Data) {
        lock.withLock { reply = (status, body); seen = [] }
    }

    static var requests: [URLRequest] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let reply = Self.lock.withLock { () -> (status: Int, body: Data) in
            Self.seen.append(request)
            return Self.reply
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

/// `GET /v1/coach/brief[?day=]` on the live client (API.md → Coach — the daily brief).
@Suite("APIClient: the coach brief", .serialized)
struct APIClientCoachTests {
    private func client() -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [CoachBriefURLProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test")!)
    }

    @Test func withoutADayItAsksTheBareRouteAndDecodesTheBrief() async throws {
        CoachBriefURLProtocol.script(status: 200, body: try Fixture.data("coach-brief-mara-build"))
        let brief = try await client().coachBrief(day: nil)
        #expect(brief == (try Fixture.decode(CoachBrief.self, "coach-brief-mara-build")))
        let request = try #require(CoachBriefURLProtocol.requests.only)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://api.test/v1/coach/brief")
        #expect(request.url?.query == nil)
        #expect(request.httpBody == nil)
    }

    @Test func aDayGoesAsTheOnlyQueryParameter() async throws {
        CoachBriefURLProtocol.script(status: 200, body: try Fixture.data("coach-brief-stale"))
        let brief = try await client().coachBrief(day: "2027-01-17")
        #expect(brief.day == "2027-01-17" && brief.stale)
        let request = try #require(CoachBriefURLProtocol.requests.only)
        #expect(request.url?.path == "/v1/coach/brief")
        #expect(request.url?.query == "day=2027-01-17")
    }

    /// The flag off for the account, or a server without the route: hide the brief, drop nothing, don't retry.
    @Test func a404WithoutACodeIsTheEndpointMissing() async throws {
        CoachBriefURLProtocol.script(status: 404, body: Data(#"{"error":"not found"}"#.utf8))
        do {
            _ = try await client().coachBrief(day: nil)
            Issue.record("Expected a 404")
        } catch {
            #expect(error.isEndpointMissing)
            let apiError = try #require(error as? APIError)
            #expect(apiError.status == 404 && apiError.code == nil && apiError.gate == nil)
        }
        #expect(CoachBriefURLProtocol.requests.count == 1)
    }

    /// Logs and signposts name the route, never the day asked for.
    @Test func theLoggedRouteCarriesNoDay() {
        #expect(signpostRoute("/v1/coach/brief?day=2027-01-17") == "/v1/coach/brief")
        #expect(redactedPath("/v1/coach/brief?day=2027-01-17") == "/v1/coach/brief")
    }
}

/// The demo platform's brief: the contract's examples, moved to the account's today.
@Suite("MockPlatformAPI: the coach brief")
struct MockCoachBriefTests {
    /// 2026-12-03 10:00 in Berlin.
    private static let berlinMorning = Date(timeIntervalSince1970: 1_796_288_400)

    private func api(now: Date = berlinMorning, timeZone: String = "Europe/Berlin") -> MockPlatformAPI {
        let api = MockPlatformAPI()
        api.now = { now }
        api.recoveryTimeZone = timeZone
        return api
    }

    private static func date(_ iso: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: iso))
    }

    /// The brief as JSON, without the three fields the move rewrites.
    private static func rest(_ brief: CoachBrief) throws -> NSDictionary {
        let data = try APIClient.jsonEncoder.encode(brief)
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["day", "as_of", "stale"] { object[key] = nil }
        return object as NSDictionary
    }

    @Test func theClockIsTheOneTheTestsMean() throws {
        #expect(Self.berlinMorning == (try Self.date("2026-12-03T09:00:00Z")))
    }

    @Test func byDefaultItServesFixtureOneOnTheAccountsToday() async throws {
        let api = api()
        #expect(api.coachBriefScenario == .mara)
        let brief = try await api.coachBrief(day: nil)
        let fixture = try Fixture.decode(CoachBrief.self, "coach-brief-mara-build")
        #expect(brief.day == "2026-12-03")
        #expect(!brief.stale)
        // 2027-01-18T06:42:17Z, 46 days earlier.
        #expect(brief.asOf == (try Self.date("2026-12-03T06:42:17Z")))
        #expect(try Self.rest(brief) == (try Self.rest(fixture)))
        #expect(api.count("coachBrief") == 1)
        #expect(api.coachBriefDays == [nil])
    }

    @Test func jonasServesFixtureTwo() async throws {
        let api = api()
        api.coachBriefScenario = .jonas
        let brief = try await api.coachBrief(day: nil)
        let fixture = try Fixture.decode(CoachBrief.self, "coach-brief-jonas-ease")
        #expect(brief.day == "2026-12-03" && !brief.stale)
        #expect(brief.asOf == (try Self.date("2026-12-03T07:05:44Z")))
        #expect(brief.stance == CoachStance(rawValue: "ease"))
        #expect(try Self.rest(brief) == (try Self.rest(fixture)))
    }

    @Test func staleServesYesterdaysBriefMarkedStale() async throws {
        let api = api()
        api.coachBriefScenario = .stale
        let brief = try await api.coachBrief(day: nil)
        #expect(brief.day == "2026-12-02")
        #expect(brief.stale)
        // Computed this morning for yesterday: 2027-01-18T05:10:00Z, 46 days earlier.
        #expect(brief.asOf == (try Self.date("2026-12-03T05:10:00Z")))
        #expect(try Self.rest(brief) == (try Self.rest(try Fixture.decode(CoachBrief.self, "coach-brief-stale"))))
    }

    @Test(arguments: MockCoach.Scenario.allCases)
    func everyScenarioIsMovedToTheAccountsDay(_ scenario: MockCoach.Scenario) async throws {
        let api = api()
        api.coachBriefScenario = scenario
        let brief = try await api.coachBrief(day: nil)
        #expect(brief.day == (scenario == .stale ? "2026-12-02" : "2026-12-03"))
        #expect(brief.stale == (scenario == .stale))
        let asOf = try #require(brief.asOf)
        #expect(asOf <= Self.berlinMorning)
        #expect(try Self.rest(brief) == (try Self.rest(scenario.brief)))
    }

    /// Before the example's time of day the brief can't have been computed later than now.
    @Test func asOfIsNeverAfterNow() async throws {
        let early = try Self.date("2026-12-03T05:00:00Z") // 06:00 in Berlin, before 06:42
        let brief = try await api(now: early).coachBrief(day: nil)
        #expect(brief.day == "2026-12-03")
        #expect(brief.asOf == early)
    }

    /// The account's day, not the phone's: 12:00 UTC is already the 4th in Auckland.
    @Test func theDayIsTheAccountsLocalDay() async throws {
        let noon = try Self.date("2026-12-03T12:00:00Z")
        #expect(try await api(now: noon, timeZone: "Pacific/Auckland").coachBrief(day: nil).day == "2026-12-04")
        #expect(try await api(now: noon, timeZone: "America/Los_Angeles").coachBrief(day: nil).day == "2026-12-03")
    }

    @Test func aDayAskedForIsServedForThatDayNotStale() async throws {
        let api = api()
        api.coachBriefScenario = .stale
        let brief = try await api.coachBrief(day: "2026-11-25")
        #expect(brief.day == "2026-11-25" && !brief.stale)
        #expect(api.coachBriefDays == ["2026-11-25"])
    }

    /// Today − 13 … today, the account's (API.md → Coach, check 3).
    @Test(arguments: ["2026-11-20", "2026-12-03"])
    func theWindowsEndsAreServed(_ day: String) async throws {
        #expect(try await api().coachBrief(day: day).day == day)
    }

    @Test(arguments: [("2026-11-19", 422), ("2026-12-04", 422), ("2026-12-3", 400), ("2026-13-01", 400), ("today", 400)])
    func aDayOutsideTheWindowOrNotADateIsRefused(_ day: String, _ status: Int) async throws {
        let api = api()
        // Checked before the flag (check 3 before check 4).
        api.coachBriefLive = false
        do {
            _ = try await api.coachBrief(day: day)
            Issue.record("Expected \(status)")
        } catch {
            #expect((error as? APIError)?.status == status)
            #expect(!error.isEndpointMissing)
        }
    }

    @Test func notLiveAnswers404WithoutACode() async throws {
        let api = api()
        api.coachBriefLive = false
        do {
            _ = try await api.coachBrief(day: nil)
            Issue.record("Expected a 404")
        } catch {
            #expect(error.isEndpointMissing)
            #expect((error as? APIError)?.code == nil)
        }
        #expect(api.count("coachBrief") == 1)
    }

    @Test func anOverrideIsServedAsItIs() async throws {
        let api = api()
        let stale = MockCoach.Scenario.stale.brief
        api.coachBriefOverride = stale
        #expect(try await api.coachBrief(day: nil) == stale)
    }

    @Test func theLaunchArgumentPicksTheScenario() {
        #expect(MockCoach.scenario(launchArgument: nil) == .mara)
        #expect(MockCoach.scenario(launchArgument: "nonsense") == .mara)
        #expect(MockCoach.scenario(launchArgument: "jonas") == .jonas)
        #expect(MockCoach.scenario(launchArgument: "stale") == .stale)
        #expect(Set(MockCoach.Scenario.allCases.map(\.rawValue)) == ["mara", "jonas", "calibrating", "paused", "guardrail",
                                                                     "noFoodLog", "notSetUp", "stale", "nullRecovery"])
        for scenario in MockCoach.Scenario.allCases {
            #expect(MockCoach.scenario(launchArgument: scenario.rawValue) == scenario)
        }
    }

    // MARK: fault injection

    @Test func faultInjectionKnowsTheRoute() {
        #expect(FaultInjection.routes["/v1/coach/brief"] == "coachBrief")
        #expect(FaultInjection.parse("/v1/coach/brief=404") == ["coachBrief": FaultInjection.Rule(.notFound)])
        #expect(FaultInjection.parse("/v1/coach/brief=503:5x1")
            == ["coachBrief": FaultInjection.Rule(.status(503, retryAfter: 5), times: 1)])
    }

    @Test func anInjected404HidesLikeTheFlagOff() async throws {
        let api = api()
        api.faults = FaultInjection.parse("/v1/coach/brief=404")
        do {
            _ = try await api.coachBrief(day: nil)
            Issue.record("Expected a 404")
        } catch {
            #expect(error.isEndpointMissing)
            #expect((error as? APIError)?.code == nil)
        }
    }

    @Test func anInjected503FailsOnlyTheCallsItNames() async throws {
        let api = api()
        api.faults = FaultInjection.parse("/v1/coach/brief=503:5x1")
        do {
            _ = try await api.coachBrief(day: nil)
            Issue.record("Expected a 503")
        } catch {
            #expect((error as? APIError)?.status == 503)
            #expect((error as? APIError)?.retryAfter == 5)
        }
        #expect(try await api.coachBrief(day: nil).day == "2026-12-03")
        #expect(api.count("coachBrief") == 2)
    }
}

/// `today.recommendation`, its gate, Sync details and the cache's wipe.
@Suite("Coach brief: flag, gate, read resource")
@MainActor
struct CoachBriefFlagTests {
    /// What the screens show and the newest answer, set apart (`StaticFlags` has them equal).
    private final class SplitFlags: FeatureFlagProvider {
        var shown: Bool
        var newestValue: Bool
        var onNewest: (@MainActor () -> Void)?
        init(shown: Bool, newest: Bool) { self.shown = shown; newestValue = newest }
        func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation ? shown : flag.compiledDefault }
        func source(of flag: FeatureFlag) -> FlagSource { .override }
        func newest(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation ? newestValue : flag.compiledDefault }
        var newestAnalytics: AnalyticsConfig? { nil }
        var plusConfig: PlusConfig? { nil }
        var newestPlus: PlusConfig? { nil }
        func known(_ flag: FeatureFlag) -> Bool? { newest(flag) }
    }

    @Test func theFlagIsDarkUnlessTheDemoPlatformTurnsItOnInDebug() {
        let flag = FeatureFlag.todayRecommendation
        #expect(flag.rawValue == "today.recommendation")
        #expect(!flag.compiledDefault)
        #expect(!StaticFlags().isOn(flag))
        #if DEBUG
        #expect(MockPlatformAPI.demoFlags[flag.rawValue] == true)
        #else
        #expect(MockPlatformAPI.demoFlags[flag.rawValue] == nil)
        #endif
        #expect(MockPlatformAPI().remoteConfig.flags[flag.rawValue] == MockPlatformAPI.demoFlags[flag.rawValue])
    }

    /// `isOn && newest && (isDemo || signed in)` (design note §3).
    @Test(arguments: [
        (true, true, false, true, true),
        (false, true, false, true, false),
        (true, false, false, true, false),
        (true, true, false, false, false),
        (true, true, true, false, true),
        (false, true, true, false, false),
        (true, false, true, false, false),
    ])
    func theGate(_ shown: Bool, _ newest: Bool, _ demo: Bool, _ signedIn: Bool, _ enabled: Bool) {
        let defaults = UserDefaults(suiteName: "ryft.test.coach.gate.\(UUID().uuidString)") ?? .standard
        let api = MockPlatformAPI()
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                 demoAPI: api, auth: .preview(signedIn: signedIn), persistence: TrainStore(inMemory: true),
                                 clock: TestClock(), notifier: MockNotifier(),
                                 flags: SplitFlags(shown: shown, newest: newest), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: demo)
        #expect(env.coachBriefEnabled == enabled)
    }

    @Test func theReadResourceIsNamedForSyncDetails() {
        #expect(ReadResource.coachBrief.rawValue == "coachBrief")
        #expect(ReadResource.coachBrief.priority == .normal)
        #expect(ReadResource.coachBrief.displayName == "Coach brief")
    }

    /// Profile → Sync details → Loaded data lists the brief's read only while the brief can show.
    @Test(arguments: [false, true])
    func syncDetailsListsTheBriefOnlyWhileItsOn(_ on: Bool) {
        let env = AppEnvironment.test(flags: [.todayRecommendation: on])
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let model = SyncDetailsModel(state: state, sync: sync,
                                     coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync),
                                                                  clock: env.clock),
                                     apiStatus: APIStatus())
        #expect(model.resources.contains { $0.resource == .coachBrief } == on)
    }

    /// The cached brief is a `CachedDocument`: every account wipe deletes it with the other read models.
    @Test func theWipeDeletesTheCachedBrief() throws {
        let store = TrainStore(inMemory: true)
        store.saveDocument(MockCoach.Scenario.mara.brief, key: Repository.coachBriefKey)
        try #require(store.document(CoachBrief.self, key: Repository.coachBriefKey) == MockCoach.Scenario.mara.brief)
        #expect(store.wipe())
        #expect(store.document(CoachBrief.self, key: Repository.coachBriefKey) == nil)
        #expect(Repository.coachBriefKey == "coach.brief")
    }
}

private extension Array {
    /// The single element, or nil when there are none or several.
    var only: Element? { count == 1 ? first : nil }
}
