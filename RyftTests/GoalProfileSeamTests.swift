import Foundation
import Testing
@testable import Ryft

/// Answers every request with one scripted reply and records method, URL and body (its own state: other suites' stubs
/// run in parallel with this one).
private final class GoalProfileURLProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var reply: (status: Int, body: Data) = (200, Data())
    nonisolated(unsafe) private static var seen: [(request: URLRequest, body: Data?)] = []

    static func script(status: Int, body: Data) {
        lock.withLock { reply = (status, body); seen = [] }
    }

    static var requests: [(request: URLRequest, body: Data?)] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read)
        let reply = Self.lock.withLock { () -> (status: Int, body: Data) in
            Self.seen.append((request, body))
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

    /// `-RyftFault` names both routes: the read by its path, the write with its method first.
    @Test func faultRoutesNameBothCalls() async throws {
        let faults = FaultInjection.parse("/v1/users/goal-profile=404,PUT /v1/users/goal-profile=503x1")
        #expect(faults["nutritionGoalProfile"] == FaultInjection.Rule(.notFound))
        #expect(faults["saveNutritionGoalProfile"] == FaultInjection.Rule(.unavailable, times: 1))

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

    @Test func liveReadsAndWritesTheGoalProfileRoute() async throws {
        let api = live()
        let body = try APIClient.jsonEncoder.encode(Self.profile)
        GoalProfileURLProtocol.script(status: 200, body: body)
        let read = try await api.nutritionGoalProfile()
        #expect(read == Self.profile)
        let saved = try await api.saveNutritionGoalProfile(Self.profile)
        #expect(saved == Self.profile)

        let requests = GoalProfileURLProtocol.requests
        try #require(requests.count == 2)
        #expect(requests[0].request.httpMethod == "GET" && requests[0].request.url?.path == "/v1/users/goal-profile")
        #expect(requests[1].request.httpMethod == "PUT" && requests[1].request.url?.path == "/v1/users/goal-profile")
        let sent = try #require(requests[1].body)
        let sentProfile = try APIClient.jsonDecoder.decode(NutritionGoalProfile.self, from: sent)
        #expect(sentProfile == Self.profile)
    }

    @Test func liveReadsNoProfileAsNil() async throws {
        GoalProfileURLProtocol.script(status: 200, body: Data("null".utf8))
        let read = try await live().nutritionGoalProfile()
        #expect(read == nil)
    }
}
