import Foundation
import Testing
@testable import Ryft

/// Answers `POST /v1/sync` with the scripted status (a `Retry-After` with it) until told to serve, then with the
/// `sync_response` fixture; counts the POSTs. Its own statics, so it never shares a script with another suite.
final class SyncDeclineStubURLProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var status = 503
    nonisolated(unsafe) private static var served = Data()
    nonisolated(unsafe) private static var posts: [Data] = []

    static func reset(status: Int, served: Data) {
        lock.withLock { self.status = status; self.served = served; posts = [] }
    }

    static func serve() { lock.withLock { status = 200 } }

    /// Every `POST /v1/sync` body that left, in order.
    static var bodies: [Data] { lock.withLock { posts } }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read) ?? Data()
        let (status, served) = Self.lock.withLock { () -> (Int, Data) in
            if request.httpMethod == "POST", url.path == "/v1/sync" { Self.posts.append(body) }
            return (Self.status, Self.served)
        }
        let headers = status == 200 ? [:] : ["Retry-After": "1"]
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: status == 200 ? served : Data(#"{"error":"busy"}"#.utf8))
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

/// Not now on Apple Health while the live client waits: for a token, or out a `503`/`429`'s `Retry-After`. The decline
/// is asked right before every attempt, so the page is never sent again, its anchor stays, and the next sync after a
/// reconnect sends it from that checkpoint (Codex r3 on #181, finding 1).
@Suite("APIClient: a decline holds through the sync's retries", .serialized)
struct APIClientSyncDeclineTests {
    private static let t = Date(timeIntervalSince1970: 1_792_300_000)

    /// Thread-safe Not now, as `Settings.healthIntroDeclined` reads for the engine.
    final class Decline: @unchecked Sendable {
        private let lock = NSLock()
        private var _on = false
        var on: Bool {
            get { lock.withLock { _on } }
            set { lock.withLock { _on = newValue } }
        }
    }

    /// Tapping Not now while the client waits for a bearer.
    final class DecliningTokens: AccessTokenProvider, @unchecked Sendable {
        let decline: Decline
        init(_ decline: Decline) { self.decline = decline }
        func accessToken() async throws -> String {
            decline.on = true
            return "token-1"
        }
        func refreshedAccessToken() async throws -> String { "token-2" }
        func rejectedAfterRefresh() async {}
    }

    private func client(tokens: AccessTokenProvider, sleep: @escaping @Sendable (Int) async throws -> Void) async throws
        -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [SyncDeclineStubURLProtocol.self]
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.sync-decline.\(UUID().uuidString)"))
        return APIClient(session: URLSession(configuration: config), tokens: tokens, sleep: sleep,
                         baseURL: URL(string: "https://api.test"), ingestURL: URL(string: "https://ingest.test"),
                         status: await APIStatus(), settings: Settings(defaults: defaults))
    }

    private func health() -> MockHealthStore {
        let page = HealthDelta(samples: [Sample(type: .heartRate, start: Self.t, end: Self.t, value: 60, unit: "bpm",
                                                source: "Watch")])
        return MockHealthStore(streams: [.quantity(.heartRate)], pages: [.quantity(.heartRate): [page]])
    }

    private var context: SyncEngine.Context {
        SyncEngine.Context(account: "acct", deviceID: UUID(), deviceName: nil, appVersion: "1.0.0 (1)",
                           osVersion: "iOS 27.1", now: Self.t)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [503, 429])
    func aDeclineDuringARetryWaitSendsThePageNoMore(status: Int) async throws {
        SyncDeclineStubURLProtocol.reset(status: status, served: try Fixture.data("sync_response"))
        let decline = Decline()
        // Not now lands while the client waits out the `Retry-After`.
        let api = try await client(tokens: FakeTokens(), sleep: { _ in decline.on = true })
        let health = health()
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.sync-decline.\(UUID().uuidString)"))
        let engine = SyncEngine(health: health, api: api, defaults: defaults)

        let result = try await engine.run(context, gate: { nil }, declined: { decline.on }, report: { _ in })

        #expect(result.declined)
        #expect(SyncDeclineStubURLProtocol.bodies.count == 1, "no second POST after Not now")
        #expect(health.committed.isEmpty, "the unsent page keeps its anchor")
        #expect(result.uploaded == 0 && result.touched.isEmpty)

        // Today's Connect Apple Health, then a sync once the platform serves: the page goes from its checkpoint.
        decline.on = false
        SyncDeclineStubURLProtocol.serve()
        _ = try await engine.run(context, gate: { nil }, declined: { decline.on }, report: { _ in })
        let pages = try SyncDeclineStubURLProtocol.bodies.map {
            try APIClient.jsonDecoder.decode(SyncRequest.self, from: $0).samples.map { [$0.start, $0.end] }
        }
        #expect(pages.count == 2 && pages.last == pages.first && pages.first?.isEmpty == false,
                "the same page, sent again")
        #expect(health.committed == [.quantity(.heartRate)])
    }

    @Test(.timeLimit(.minutes(1)))
    func aDeclineDuringTheAuthWaitSendsNothing() async throws {
        SyncDeclineStubURLProtocol.reset(status: 200, served: try Fixture.data("sync_response"))
        let decline = Decline()
        let api = try await client(tokens: DecliningTokens(decline), sleep: { _ in })
        let health = health()
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.sync-decline.\(UUID().uuidString)"))
        let engine = SyncEngine(health: health, api: api, defaults: defaults)

        let result = try await engine.run(context, gate: { nil }, declined: { decline.on }, report: { _ in })

        #expect(result.declined)
        #expect(SyncDeclineStubURLProtocol.bodies.isEmpty, "the first attempt never leaves")
        #expect(health.committed.isEmpty)
    }
}
