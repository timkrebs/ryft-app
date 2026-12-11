import Foundation
import Testing
@testable import Ryft

/// Answers every request with one scripted reply and records the requests with their bodies (its own state: other suites'
/// stubs run in parallel with this one).
private final class StatusSwitchURLProtocol: URLProtocol {
    struct Seen { let request: URLRequest; let body: Data }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var reply: (status: Int, body: Data) = (200, Data())
    nonisolated(unsafe) private static var seen: [Seen] = []

    static func script(status: Int, body: Data) {
        lock.withLock { reply = (status, body); seen = [] }
    }

    static var requests: [Seen] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read) ?? Data()
        let reply = Self.lock.withLock { () -> (status: Int, body: Data) in
            Self.seen.append(Seen(request: request, body: body))
            return Self.reply
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let n = stream.read(&buffer, maxLength: buffer.count)
            guard n > 0 else { break }
            data.append(buffer, count: n)
        }
        return data
    }
}

/// `GET`, `PUT`, `DELETE /v1/me/status` on the live client (API.md → the status switch, D332).
@Suite("APIClient: the status switch", .serialized)
struct APIClientStatusSwitchTests {
    private func client() -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StatusSwitchURLProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test")!)
    }

    private func codeBody(_ code: String) -> Data {
        Data(#"{"error":"\#(code.replacingOccurrences(of: "_", with: " "))","code":"\#(code)"}"#.utf8)
    }

    @Test func getAsksTheBareRouteAndDecodesTheState() async throws {
        StatusSwitchURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        let state = try await client().status()
        #expect(state == (try Fixture.decode(StatusState.self, "status-state")))
        let seen = try #require(StatusSwitchURLProtocol.requests.only)
        #expect(seen.request.httpMethod == "GET")
        #expect(seen.request.url?.absoluteString == "https://api.test/v1/me/status")
        #expect(seen.body.isEmpty)
    }

    @Test func putSendsTheContractsBodyAndDecodesTheAnswer() async throws {
        StatusSwitchURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        let body = try Fixture.decode(StatusPut.self, "status-put")
        let state = try await client().putStatus(body)
        #expect(state.status == .sick && state.periods.count == 2)
        let seen = try #require(StatusSwitchURLProtocol.requests.only)
        #expect(seen.request.httpMethod == "PUT")
        #expect(seen.request.url?.absoluteString == "https://api.test/v1/me/status")
        #expect(seen.request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let sent = try #require(try JSONSerialization.jsonObject(with: seen.body) as? NSDictionary)
        #expect(sent == (try JSONSerialization.jsonObject(with: Fixture.data("status-put")) as? NSDictionary))
    }

    @Test(arguments: [
        (StatusPut(status: .normal), ["status": "normal"]),
        (StatusPut(status: .onBreak, until: "2026-12-20"), ["status": "on_break", "until": "2026-12-20"]),
        (StatusPut(status: .travelling, from: "2026-12-01"), ["status": "travelling", "from": "2026-12-01"]),
    ])
    func absentDatesAreNotSent(_ put: StatusPut, _ expected: [String: String]) async throws {
        StatusSwitchURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        _ = try await client().putStatus(put)
        let seen = try #require(StatusSwitchURLProtocol.requests.only)
        #expect(try JSONSerialization.jsonObject(with: seen.body) as? NSDictionary == expected as NSDictionary)
    }

    @Test func deleteSendsNoBodyAndAcceptsA204() async throws {
        StatusSwitchURLProtocol.script(status: 204, body: Data())
        try await client().deleteStatus()
        let seen = try #require(StatusSwitchURLProtocol.requests.only)
        #expect(seen.request.httpMethod == "DELETE")
        #expect(seen.request.url?.absoluteString == "https://api.test/v1/me/status")
        #expect(seen.body.isEmpty)
    }

    /// An older server answers every route `404` without a `code`; the flag off answers a `PUT` of a status so: hide the
    /// switch, drop nothing local, don't retry.
    @Test func a404WithoutACodeIsTheEndpointMissing() async throws {
        StatusSwitchURLProtocol.script(status: 404, body: Data(#"{"error":"not found"}"#.utf8))
        do {
            _ = try await client().putStatus(StatusPut(status: .sick))
            Issue.record("Expected a 404")
        } catch {
            #expect(error.isEndpointMissing)
            let apiError = try #require(error as? APIError)
            #expect(apiError.status == 404 && apiError.code == nil && apiError.gate == nil)
        }
        #expect(StatusSwitchURLProtocol.requests.count == 1)
    }

    /// A status the consent doesn't name: the consent screen, never a sign-out.
    @Test func a403ConsentRequiredIsAGate() async throws {
        StatusSwitchURLProtocol.script(status: 403, body: codeBody("consent_required"))
        do {
            _ = try await client().putStatus(StatusPut(status: .injured))
            Issue.record("Expected a 403")
        } catch {
            #expect(error.gate == .consentRequired)
            #expect((error as? APIError)?.status == 403)
        }
        #expect(StatusSwitchURLProtocol.requests.count == 1)
    }

    /// A date outside the limits is a field error: shown, never retried, never a sign-out.
    @Test func a422IsNotRetried() async throws {
        StatusSwitchURLProtocol.script(status: 422, body: Data(#"{"error":"until is after today + 180 days"}"#.utf8))
        do {
            _ = try await client().putStatus(StatusPut(status: .sick, until: "2027-12-01"))
            Issue.record("Expected a 422")
        } catch {
            #expect((error as? APIError)?.status == 422 && error.gate == nil)
        }
        #expect(StatusSwitchURLProtocol.requests.count == 1)
    }

    /// API.md → Errors: `GET` and `DELETE` are outside the beta gate (D332), `PUT` is behind it.
    @Test func readingAndErasingStayOpenBehindTheInviteGate() {
        #expect(APIClient.isOpenBehindInviteGate("GET", "/v1/me/status"))
        #expect(APIClient.isOpenBehindInviteGate("DELETE", "/v1/me/status"))
        #expect(!APIClient.isOpenBehindInviteGate("PUT", "/v1/me/status"))
    }
}

/// The demo platform's status: the contract's painting rules on a fixed clock.
@Suite("MockPlatformAPI: the status switch")
struct MockStatusSwitchTests {
    /// 2026-12-03 10:00 in Berlin: today is 2026-12-03.
    private static let berlinMorning = Date(timeIntervalSince1970: 1_796_288_400)

    private func api(now: Date = berlinMorning) -> MockPlatformAPI {
        let api = MockPlatformAPI(flags: ["today.recommendation": true])
        api.now = { now }
        api.recoveryTimeZone = "Europe/Berlin"
        return api
    }

    /// The periods as `status from…until`, newest first.
    private func spans(_ state: StatusState) -> [String] {
        state.periods.map { "\($0.status.rawValue) \($0.from)…\($0.until ?? "open")" }
    }

    private func refused(_ status: Int, _ body: StatusPut, on api: MockPlatformAPI) async {
        do {
            _ = try await api.putStatus(body)
            Issue.record("Expected \(status)")
        } catch {
            #expect((error as? APIError)?.status == status)
        }
    }

    @Test func nothingIsStoredAtFirst() async throws {
        #expect(try await api().status() == .empty)
    }

    @Test func sickFromTodayIsOpen() async throws {
        let api = api()
        let state = try await api.putStatus(StatusPut(status: .sick))
        #expect(spans(state) == ["sick 2026-12-03…open"])
        #expect(state.status == .sick && state.current == state.periods.first)
        #expect(state.current?.updatedAt == Date(timeIntervalSince1970: 1_796_288_400))
        #expect(try await api.status() == state)
    }

    /// "this is how an end date is set on a running status"
    @Test func anEndDateOnARunningStatus() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28"))
        let state = try await api.putStatus(StatusPut(status: .sick, until: "2026-12-03"))
        #expect(spans(state) == ["sick 2026-11-28…2026-12-03"])
    }

    @Test func aStatusEndsByItselfTheDayAfterItsEnd() async throws {
        let api = api(now: Date(timeIntervalSince1970: 1_796_288_400 + 86_400))   // 2026-12-04
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-12-01", until: "2026-12-03"))
        let state = try await api.status()
        #expect(state.status == .normal && state.current == nil)
        #expect(spans(state) == ["sick 2026-12-01…2026-12-03"])
    }

    @Test func normalEndsTodayOnAndKeepsThePast() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28"))
        let state = try await api.putStatus(StatusPut(status: .normal))
        #expect(spans(state) == ["sick 2026-11-28…2026-12-02"])
        #expect(state.status == .normal && state.current == nil)
    }

    @Test func normalRemovesAPeriodThatStartedToday() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick))
        #expect(try await api.putStatus(StatusPut(status: .normal)) == .empty)
    }

    @Test func normalOverPastDaysRemovesOnlyThose() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .travelling, from: "2026-11-08", until: "2026-11-20"))
        let state = try await api.putStatus(StatusPut(status: .normal, from: "2026-11-10", until: "2026-11-14"))
        #expect(spans(state) == ["travelling 2026-11-15…2026-11-20", "travelling 2026-11-08…2026-11-09"])
    }

    @Test func aDifferentStatusReplacesWhatItCoversAndKeepsTheRest() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28"))
        let state = try await api.putStatus(StatusPut(status: .injured, until: "2026-12-05"))
        #expect(spans(state) == ["sick 2026-12-06…open", "injured 2026-12-03…2026-12-05", "sick 2026-11-28…2026-12-02"])
        #expect(state.status == .injured)
    }

    @Test func theSameStatusIsEndedByUntil() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28", until: "2026-12-10"))
        let state = try await api.putStatus(StatusPut(status: .sick, from: "2026-12-01", until: "2026-12-05"))
        #expect(spans(state) == ["sick 2026-11-28…2026-12-05"])
    }

    @Test func aPeriodOfTheSameStatusEndingTheDayBeforeIsJoined() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .injured, from: "2026-11-20", until: "2026-11-25"))
        let state = try await api.putStatus(StatusPut(status: .injured, from: "2026-11-26", until: "2026-11-30"))
        #expect(spans(state) == ["injured 2026-11-20…2026-11-30"])
        // One day's gap is not joined.
        let apart = try await api.putStatus(StatusPut(status: .injured, from: "2026-12-02"))
        #expect(spans(apart) == ["injured 2026-12-02…open", "injured 2026-11-20…2026-11-30"])
    }

    @Test func theSameBodyTwiceLeavesTheSamePeriods() async throws {
        let api = api()
        let body = StatusPut(status: .sick, from: "2026-11-29", until: "2026-12-03")
        let first = try await api.putStatus(body)
        let second = try await api.putStatus(body)
        #expect(spans(first) == spans(second) && spans(second) == ["sick 2026-11-29…2026-12-03"])
    }

    @Test func aNeighbourAWriteShortenedGetsTheTimeOfThatWrite() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28"))
        let later = Date(timeIntervalSince1970: 1_796_288_400 + 3_600)
        api.now = { later }
        let state = try await api.putStatus(StatusPut(status: .travelling, until: "2026-12-04"))
        #expect(state.periods.allSatisfy { $0.updatedAt == later })
    }

    @Test func deleteRemovesEveryPeriodAndIsIdempotent() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28", until: "2026-11-30"))
        _ = try await api.putStatus(StatusPut(status: .injured))
        try await api.deleteStatus()
        try await api.deleteStatus()
        #expect(try await api.status() == .empty)
        #expect(api.storedStatus.isEmpty)
    }

    // MARK: the contract's checks, in its order

    @Test(arguments: ["2026-13-01", "12/03/2026", "today", "2026-12-3"])
    func aMalformedDateIs400(_ day: String) async {
        let api = api()
        await refused(400, StatusPut(status: .sick, from: day), on: api)
        await refused(400, StatusPut(status: .sick, until: day), on: api)
    }

    @Test func theLimitsAre422() async {
        let api = api()
        await refused(422, StatusPut(status: .sick, from: "2026-12-04"), on: api)                      // after today
        await refused(422, StatusPut(status: .sick, from: "2026-11-02"), on: api)                      // 31 days back
        await refused(422, StatusPut(status: .sick, from: "2026-12-01", until: "2026-11-30"), on: api)  // before `from`
        await refused(422, StatusPut(status: .sick, until: "2027-06-02"), on: api)                     // today + 181
        await refused(422, StatusPut(status: .normal, from: "2026-12-04"), on: api)
        #expect(api.storedStatus.isEmpty)
    }

    @Test func theLimitsAreInclusive() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-03", until: "2027-06-01"))
        #expect(spans(try await api.status()) == ["sick 2026-11-03…2027-06-01"])
        // A status removed has no limit back.
        _ = try await api.putStatus(StatusPut(status: .normal, from: "2025-01-01", until: "2025-01-05"))
    }

    @Test func theFlagOffHidesTheSwitchButNotReadingOrRemoving() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick))
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: .now, ttlSec: 21_600,
                                        privacyPolicyVersion: MockData.policyVersion,
                                        privacyPolicyUrl: "https://ryftlab.de/privacy")
        do {
            _ = try await api.putStatus(StatusPut(status: .injured))
            Issue.record("Expected a 404")
        } catch {
            #expect(error.isEndpointMissing && (error as? APIError)?.code == nil)
        }
        #expect(spans(try await api.status()) == ["sick 2026-12-03…open"])
        #expect(try await api.putStatus(StatusPut(status: .normal)) == .empty)
        try await api.deleteStatus()
        // Checked after the limits (check 1), before consent (check 3).
        await refused(422, StatusPut(status: .sick, from: "2026-12-04"), on: api)
    }

    @Test func aConsentThatDoesNotNameTheStatusRefusesEverythingButNormal() async throws {
        let api = api()
        api.statusConsentNamed = false
        do {
            _ = try await api.putStatus(StatusPut(status: .sick))
            Issue.record("Expected a 403")
        } catch {
            #expect(error.gate == .consentRequired)
        }
        #expect(try await api.putStatus(StatusPut(status: .normal)) == .empty)
        #expect(api.storedStatus.isEmpty)
    }

    @Test func notLiveAnswers404WithoutACodeOnEveryRoute() async {
        let api = api()
        api.statusLive = false
        for call in [{ _ = try await api.status() }, { _ = try await api.putStatus(StatusPut(status: .normal)) },
                     { try await api.deleteStatus() }] as [() async throws -> Void] {
            do {
                try await call()
                Issue.record("Expected a 404")
            } catch {
                #expect(error.isEndpointMissing && (error as? APIError)?.code == nil)
            }
        }
    }

    // MARK: calls, faults, the coach brief

    @Test func eachCallIsRecordedByName() async throws {
        let api = api()
        _ = try await api.status()
        _ = try await api.putStatus(StatusPut(status: .sick))
        try await api.deleteStatus()
        #expect(api.calls == ["status", "putStatus", "deleteStatus"])
    }

    @Test func faultInjectionKnowsTheRoutes() {
        #expect(FaultInjection.routes["/v1/me/status"] == "status")
        #expect(FaultInjection.parse("/v1/me/status=404") == ["status": FaultInjection.Rule(.notFound)])
        #expect(FaultInjection.parse("PUT /v1/me/status=503:5x1")
            == ["putStatus": FaultInjection.Rule(.status(503, retryAfter: 5), times: 1)])
        #expect(FaultInjection.parse("DELETE /v1/me/status=timeout").keys.sorted() == ["deleteStatus"])
    }

    @Test func anInjectedFaultFailsOnlyTheMethodItNames() async throws {
        let api = api()
        api.faults = FaultInjection.parse("PUT /v1/me/status=503:5x1")
        do {
            _ = try await api.putStatus(StatusPut(status: .sick))
            Issue.record("Expected a 503")
        } catch {
            #expect((error as? APIError)?.status == 503 && (error as? APIError)?.retryAfter == 5)
        }
        #expect(try await api.status() == .empty)
        #expect(try await api.putStatus(StatusPut(status: .sick)).status == .sick)
    }

    /// In Demo the paused brief (fixture 4) follows the status on the day it covers.
    @Test func theCoachBriefIsPausedWhileAStatusIsSet() async throws {
        let api = api()
        #expect(try await api.coachBrief(day: nil).stance == .build)
        _ = try await api.putStatus(StatusPut(status: .sick))
        let paused = try await api.coachBrief(day: nil)
        #expect(paused.stance == .paused && paused.day == "2026-12-03")
        try await api.deleteStatus()
        #expect(try await api.coachBrief(day: nil).stance == .build)
    }

    @Test func aPastStatusDoesNotPauseToday() async throws {
        let api = api()
        _ = try await api.putStatus(StatusPut(status: .sick, from: "2026-11-28", until: "2026-12-01"))
        #expect(try await api.coachBrief(day: nil).stance == .build)
        #expect(try await api.coachBrief(day: "2026-11-30").stance == .paused)
    }
}

private extension Array {
    /// The single element, or nil when there are none or several.
    var only: Element? { count == 1 ? first : nil }
}
