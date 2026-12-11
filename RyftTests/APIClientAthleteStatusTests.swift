import Foundation
import Testing
@testable import Ryft

/// Answers every request with one scripted reply and records method and URL (its own state: other suites' stubs run in
/// parallel with this one).
private final class AthleteStatusURLProtocol: URLProtocol {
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
                                       headerFields: ["Content-Type": "application/json",
                                                      "X-Request-ID": "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

/// Records what `APIStatus` passes on to the gates (`ConsentState`, the upload gates listen through `onGate`).
@MainActor
private final class GateLog {
    var calls: [(APIErrorCode, Bool)] = []
}

/// The status switch's gate rule on the live client (design note K1): a status `PUT`'s `403` never moves an app-wide gate,
/// nor does the status read (`GET`, review A6); `DELETE` reports gates like any other route. Not `APIClientStatusTests` (the HTTP-status suite).
@Suite("APIClient: the athlete status and the gates", .serialized)
@MainActor
struct APIClientAthleteStatusTests {
    private func client(_ status: APIStatus) -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [AthleteStatusURLProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test")!, status: status)
    }

    private func codeBody(_ code: String) -> Data {
        Data(#"{"error":"\#(code.replacingOccurrences(of: "_", with: " "))","code":"\#(code)"}"#.utf8)
    }

    private func observed(_ status: APIStatus) -> GateLog {
        let log = GateLog()
        status.onGate = { code, refused in log.calls.append((code, refused)) }
        return log
    }

    /// The highest risk of PR A (note §8.3): a status `403 consent_required` reaching `APIStatus.observe` would close every
    /// upload gate and put up the consent screen.
    @Test(arguments: [StatusInput.sick, .injured, .travelling, .onBreak])
    func putStatus403DoesNotReportGates(_ input: StatusInput) async throws {
        let status = APIStatus()
        let log = observed(status)
        AthleteStatusURLProtocol.script(status: 403, body: codeBody("consent_required"))
        await #expect {
            _ = try await client(status).putStatus(StatusPut(status: input))
        } throws: { error in
            let e = error as? APIError
            return e?.status == 403 && e?.gate == .consentRequired
                && e?.requestID == "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
        }
        #expect(status.gates.isEmpty)
        #expect(log.calls.isEmpty, "no gate moves: ConsentState and the upload gates never hear of it")
        #expect(!status.inviteBlocked)
        // The failure is still recorded for Sync details (status, code, request ID; never the body).
        #expect(status.failures.first?.code == "consent_required")
        #expect(AthleteStatusURLProtocol.requests.count == 1, "one attempt: a 403 is never retried")
    }

    @Test(arguments: [true, false], [APIErrorCode.consentRequired, .inviteRequired])
    func nutritionCoaching403OnlyReportsInviteRequired(briefing: Bool, code: APIErrorCode) async throws {
        let status = APIStatus()
        let log = observed(status)
        let api = client(status)
        AthleteStatusURLProtocol.script(status: 403, body: codeBody(code.rawValue))
        await #expect {
            if briefing {
                _ = try await api.nutritionBriefing()
            } else {
                _ = try await api.nutritionGuidance()
            }
        } throws: { error in error.gate == code }
        if code == .inviteRequired {
            #expect(status.gates == [.inviteRequired] && status.inviteBlocked)
            #expect(log.calls.map(\.0) == [.inviteRequired] && log.calls.map(\.1) == [true])
        } else {
            #expect(status.gates.isEmpty && !status.inviteBlocked && log.calls.isEmpty)
        }
        let path = briefing ? "/v1/coaching/daily-briefing" : "/v1/nutrition/guidance/current"
        #expect(AthleteStatusURLProtocol.requests.map { $0.url?.path } == [path])
    }

    /// `invite_required` on `PUT` is learned from `GET /v1/me/sync`, not from the status write.
    @Test func putStatusInviteRequiredDoesNotReportGates() async throws {
        let status = APIStatus()
        let log = observed(status)
        AthleteStatusURLProtocol.script(status: 403, body: codeBody("invite_required"))
        await #expect(throws: APIError.self) {
            _ = try await client(status).putStatus(StatusPut(status: .sick))
        }
        #expect(status.gates.isEmpty && !status.inviteBlocked && log.calls.isEmpty)
    }

    /// Review A6: the read (Profile's switch, the data export) moves no gate either. A gate is the account's and
    /// `GET /v1/me/sync` reports it; the export's read must not close every upload gate on its own.
    @Test(arguments: [APIErrorCode.consentRequired, .inviteRequired])
    func getStatus403DoesNotReportGates(_ code: APIErrorCode) async throws {
        let status = APIStatus()
        let log = observed(status)
        AthleteStatusURLProtocol.script(status: 403, body: codeBody(code.rawValue))
        await #expect {
            _ = try await client(status).status()
        } throws: { error in
            let e = error as? APIError
            return e?.status == 403 && e?.gate == code && e?.requestID == "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
        }
        #expect(status.gates.isEmpty)
        #expect(log.calls.isEmpty, "no gate moves")
        #expect(!status.inviteBlocked)
        #expect(status.failures.first?.code == code.rawValue, "still recorded for Sync details")
    }

    /// A served `GET` decodes the state and reports nothing.
    @Test func getStatusAnswerDecodes() async throws {
        let status = APIStatus()
        let log = observed(status)
        AthleteStatusURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        let state = try await client(status).status()
        #expect(state == (try Fixture.decode(StatusState.self, "status-state")))
        #expect(status.gates.isEmpty && log.calls.isEmpty)
    }

    /// `DELETE` keeps reporting (the contract refuses it for no gate of its own): the control for the tests above, so
    /// they can't pass by a stub that never reports anything.
    @Test func deleteReportsGates() async throws {
        let erase = APIStatus()
        let log = observed(erase)
        AthleteStatusURLProtocol.script(status: 403, body: codeBody("consent_required"))
        await #expect(throws: APIError.self) { try await client(erase).deleteStatus() }
        #expect(erase.gates == [.consentRequired])
        #expect(log.calls.map(\.0) == [.consentRequired])
    }

    /// A served `PUT` decodes the state and reports nothing (no warn-mode header reaches the gates either).
    @Test func putStatusAnswerDecodes() async throws {
        let status = APIStatus()
        let log = observed(status)
        AthleteStatusURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        let state = try await client(status).putStatus(StatusPut(status: .sick, until: "2026-12-03"))
        #expect(state == (try Fixture.decode(StatusState.self, "status-state")))
        #expect(status.gates.isEmpty && log.calls.isEmpty)
    }

    /// An answer this build can't read keeps its status and request ID.
    @Test func putStatusUnreadableAnswerKeepsTheRequestID() async throws {
        let status = APIStatus()
        AthleteStatusURLProtocol.script(status: 200, body: Data(#"["not a state"]"#.utf8))
        await #expect {
            _ = try await client(status).putStatus(StatusPut(status: .normal))
        } throws: { error in
            (error as? APIError)?.status == 200 && (error as? APIError)?.requestID == "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
        }
    }

    /// One path, three methods.
    @Test func paths() async throws {
        let api = client(APIStatus())
        var seen: [URLRequest] = []
        AthleteStatusURLProtocol.script(status: 200, body: try Fixture.data("status-state"))
        _ = try await api.status()
        _ = try await api.putStatus(StatusPut(status: .normal))
        seen += AthleteStatusURLProtocol.requests
        AthleteStatusURLProtocol.script(status: 204, body: Data())
        try await api.deleteStatus()
        seen += AthleteStatusURLProtocol.requests
        #expect(seen.map(\.httpMethod) == ["GET", "PUT", "DELETE"])
        #expect(seen.map { $0.url?.absoluteString } == Array(repeating: "https://api.test/v1/me/status", count: 3))
        #expect(seen.allSatisfy { $0.value(forHTTPHeaderField: "X-RYFT-Device-ID") != nil })
    }
}
