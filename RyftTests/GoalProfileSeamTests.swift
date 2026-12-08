import Foundation
import Testing
@testable import Ryft

/// Records each request and repeats the last scripted reply once the earlier replies are used.
private final class GoalProfileURLProtocol: URLProtocol {
    struct Reply {
        let status: Int
        var body = Data()
        var retryAfter: Int?
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var replies = [Reply(status: 200)]
    nonisolated(unsafe) private static var seen: [(request: URLRequest, body: Data?)] = []

    static func script(status: Int, body: Data) {
        script(Reply(status: status, body: body))
    }

    static func script(_ first: Reply, then rest: Reply...) {
        lock.withLock {
            replies = [first] + rest
            seen = []
        }
    }

    static var requests: [(request: URLRequest, body: Data?)] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read)
        let reply = Self.lock.withLock {
            Self.seen.append((request, body))
            return Self.replies.count > 1 ? Self.replies.removeFirst() : Self.replies[0]
        }
        var headers = ["Content-Type": "application/json"]
        headers["Retry-After"] = reply.retryAfter.map(String.init)
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: headers)!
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

/// The Nutrition goal profile on `PlatformAPI` (design note §6: the coach's setup writes goal and height through the
/// seam, so it runs in Demo and tests). Live: the same routes `NutritionSettingsView` uses on `APIClient`.
@Suite("PlatformAPI: the Nutrition goal profile", .serialized)
@MainActor
struct GoalProfileSeamTests {
    private static let profile = NutritionGoalProfile(
        goal: .marathon, raceDate: nil, heightCm: 178, bodyFatPct: nil, ftpW: nil, hrMax: nil, hrRest: nil,
        gutTrained: false, recreational: true, sweatNaMgPerL: nil, goalAdjustment: nil, trainLow: false)

    private func live() -> any PlatformAPI {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [GoalProfileURLProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test")!, status: APIStatus())
    }

    @Test func mockStartsEmptyAndStoresTheWholeProfile() async throws {
        let mock = MockPlatformAPI()
        let api: any PlatformAPI = mock
        let none = try await api.nutritionGoalProfile()
        #expect(none == nil)

        var first = Self.profile
        let saved = try await api.saveNutritionGoalProfile(first)
        #expect(saved == first)
        // Read, modify, write: the second PUT carries every field of the first, changed only where asked.
        let reread = try await api.nutritionGoalProfile()
        var read = try #require(reread)
        read.heightCm = 181
        let again = try await api.saveNutritionGoalProfile(read)
        first.heightCm = 181
        #expect(again == first)
        #expect(mock.goalProfilePuts == [Self.profile, first])
        #expect(mock.count("nutritionGoalProfile") == 2 && mock.count("saveNutritionGoalProfile") == 2)
        let stored = try #require(mock.goalProfile)
        #expect(stored.goal == .marathon && stored.heightCm == 181)
    }

    @Test func mockFailuresStoreNothing() async throws {
        let mock = MockPlatformAPI()
        mock.failNext = APIError.http(503, "unavailable")
        await #expect(throws: APIError.self) { _ = try await mock.saveNutritionGoalProfile(Self.profile) }
        #expect(mock.goalProfile == nil && mock.goalProfilePuts.isEmpty)
        #expect(mock.count("saveNutritionGoalProfile") == 1)
    }

    /// `-RyftFault` names the read by its path and writes with their method first.
    @Test func faultRoutesNameEachMethod() async throws {
        let faults = FaultInjection.parse("/v1/users/goal-profile=404,PUT /v1/users/goal-profile=503x1,DELETE /v1/users/goal-profile=404")
        #expect(faults["nutritionGoalProfile"] == FaultInjection.Rule(.notFound))
        #expect(faults["saveNutritionGoalProfile"] == FaultInjection.Rule(.unavailable, times: 1))
        #expect(faults["deleteNutritionGoalProfile"] == FaultInjection.Rule(.notFound))

        let mock = MockPlatformAPI()
        mock.faults = faults
        await #expect { _ = try await mock.nutritionGoalProfile() } throws: { ($0 as? APIError)?.status == 404 }
        await #expect { _ = try await mock.saveNutritionGoalProfile(Self.profile) } throws: {
            ($0 as? APIError)?.status == 503
        }
        // The write's fault was for one call only.
        let saved = try await mock.saveNutritionGoalProfile(Self.profile)
        #expect(saved == Self.profile && mock.goalProfilePuts == [Self.profile])
    }

    @Test(arguments: [GoalProfilePrecondition.unconditional, .ifMatch("original"), .ifAbsent])
    func liveReadsAndWritesTheGoalProfileRoute(_ precondition: GoalProfilePrecondition) async throws {
        let api = live()
        let body = try APIClient.jsonEncoder.encode(Self.profile)
        GoalProfileURLProtocol.script(status: 200, body: body)
        let read = try await api.nutritionGoalProfile()
        #expect(read == Self.profile)
        let saved = try await api.saveNutritionGoalProfile(Self.profile, precondition: precondition)
        #expect(saved == Self.profile)

        let requests = GoalProfileURLProtocol.requests
        try #require(requests.count == 2)
        #expect(requests[0].request.httpMethod == "GET" && requests[0].request.url?.path == "/v1/users/goal-profile")
        #expect(requests[1].request.httpMethod == "PUT" && requests[1].request.url?.path == "/v1/users/goal-profile")
        let match = requests[1].request.value(forHTTPHeaderField: "If-Match")
        let noneMatch = requests[1].request.value(forHTTPHeaderField: "If-None-Match")
        switch precondition {
        case .unconditional: #expect(match == nil && noneMatch == nil)
        case .ifMatch: #expect(match == "\"original\"" && noneMatch == nil)
        case .ifAbsent: #expect(match == nil && noneMatch == "*")
        }
        let sent = try #require(requests[1].body)
        let sentProfile = try APIClient.jsonDecoder.decode(NutritionGoalProfile.self, from: sent)
        #expect(sentProfile == Self.profile)
    }

    @Test(arguments: ["original", nil] as [String?])
    func liveDeletesWithIfMatchWhenVersionIsKnown(_ version: String?) async throws {
        GoalProfileURLProtocol.script(status: 204, body: Data())
        try await live().deleteNutritionGoalProfile(ifMatch: version)
        let requests = GoalProfileURLProtocol.requests
        try #require(requests.count == 1)
        let request = requests[0].request
        #expect(request.httpMethod == "DELETE" && request.url?.path == "/v1/users/goal-profile")
        #expect(request.value(forHTTPHeaderField: "If-Match") == version.map { "\"\($0)\"" })
        #expect(request.value(forHTTPHeaderField: "If-None-Match") == nil)
    }

    @Test(arguments: [503, 429])
    func liveUnconditionalDeleteSurfacesRetryableFailureWithoutResending(_ status: Int) async throws {
        let retryAfter = status == 503 ? 7 : nil
        GoalProfileURLProtocol.script(.init(status: status, retryAfter: retryAfter), then: .init(status: 204))
        let api = live()

        await #expect { try await api.deleteNutritionGoalProfile(ifMatch: nil) } throws: {
            let error = $0 as? APIError
            return error?.status == status && error?.retryAfter == retryAfter
        }
        let requests = GoalProfileURLProtocol.requests
        try #require(requests.count == 1)
        let request = requests[0].request
        #expect(request.httpMethod == "DELETE" && request.url?.path == "/v1/users/goal-profile")
        #expect(request.value(forHTTPHeaderField: "If-Match") == nil)
    }

    @Test func liveConditionalDeleteRetriesAfterServiceUnavailable() async throws {
        GoalProfileURLProtocol.script(.init(status: 503, retryAfter: 7), then: .init(status: 204))

        try await live().deleteNutritionGoalProfile(ifMatch: "original")

        let requests = GoalProfileURLProtocol.requests
        #expect(requests.count == 2)
        #expect(requests.allSatisfy {
            $0.request.httpMethod == "DELETE" && $0.request.url?.path == "/v1/users/goal-profile"
                && $0.request.value(forHTTPHeaderField: "If-Match") == "\"original\""
        })
    }

    @Test(arguments: ["PUT", "DELETE"])
    func liveThrowsTypedPreconditionFailureWithoutRetrying(_ method: String) async throws {
        GoalProfileURLProtocol.script(status: 412, body: try Fixture.data("goal_profile_412_profile"))
        let api = live()
        await #expect {
            if method == "PUT" {
                _ = try await api.saveNutritionGoalProfile(Self.profile, precondition: .ifMatch("original"))
            } else {
                try await api.deleteNutritionGoalProfile(ifMatch: "original")
            }
        } throws: { error in
            guard let failure = error as? GoalProfilePreconditionFailed, case .profile(let current) = failure.current else {
                return false
            }
            return failure.code == .preconditionFailed && current.version == "9766826c-36da-440b-be26-8b2cf14fe0fe"
        }
        #expect(GoalProfileURLProtocol.requests.count == 1)
    }

    @Test func liveReadsNoProfileAsNil() async throws {
        GoalProfileURLProtocol.script(status: 200, body: Data("null".utf8))
        let read = try await live().nutritionGoalProfile()
        #expect(read == nil)
    }
}

struct GoalProfileDecodingTests {
    @Test(arguments: [("goal_profile_versioned", "c8bab22f-f702-44d1-84b9-be820cd3e020"),
                      ("goal_profile_legacy", nil)] as [(String, String?)])
    func profileFixture(_ fixture: String, _ version: String?) throws {
        let profile = try Fixture.decode(NutritionGoalProfile.self, fixture)
        #expect(profile == NutritionGoalProfile(goal: .marathon, raceDate: "2027-04-25", heightCm: 178, bodyFatPct: 17,
                                                hrMax: 191, hrRest: 53, gutTrained: false, recreational: true,
                                                trainLow: false, version: version))
    }

    @Test(arguments: [
        ("goal_profile_412_profile", GoalProfilePreconditionFailed.Current.profile(
            NutritionGoalProfile(goal: .marathon, heightCm: 179, gutTrained: false, recreational: true, trainLow: false,
                                 version: "9766826c-36da-440b-be26-8b2cf14fe0fe"))),
        ("goal_profile_412_null", .missing),
        ("goal_profile_412_omitted", .omitted),
    ])
    func preconditionFailureFixture(_ fixture: String, _ current: GoalProfilePreconditionFailed.Current) throws {
        let failure = try Fixture.decode(GoalProfilePreconditionFailed.self, fixture)
        #expect(failure.error == "human-readable message")
        #expect(failure.code == .preconditionFailed && failure.requestId == "01a14ffa-eb7c-73e3-9cf9-262c70d5ed9c")
        #expect(failure.current == current)
    }
}
