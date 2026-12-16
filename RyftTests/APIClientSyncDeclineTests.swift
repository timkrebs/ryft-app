import Auth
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

    @MainActor
    @Test(.timeLimit(.minutes(1)))
    func withdrawingConsentDuringARetryHoldsTheHeartRatePage() async throws {
        let clock = TestClock()
        let api = try await client(tokens: FakeTokens(), sleep: { try await clock.sleep(for: .seconds($0)) })
        SyncDeclineStubURLProtocol.reset(status: 503, served: try Fixture.data("sync_response"))
        let health = health()
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.sync-withdrawal.\(UUID().uuidString)"))
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: health, liveAPI: api, demoAPI: MockPlatformAPI(),
                                 auth: .preview(), persistence: TrainStore(inMemory: true), clock: clock, notifier: MockNotifier(),
                                 flags: StaticFlags([.syncGzip: false]), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: false)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: clock.now())
        env.confirmedConsent = { grant }
        let account = try #require(env.auth.accountID)
        var engineState = SyncEngineState()
        engineState.recentDone = true
        engineState.save(account: account, defaults: defaults)
        let stream = HealthStream.quantity(.heartRate)
        let deleted = UUID()
        PendingDeletions.add([deleted], stream: stream, account: account, defaults: defaults)
        let sync = SyncService.ungated(env: env)
        let upload = Task { try await sync.upload() }
        defer { upload.cancel() }
        try #require(await eventually { clock.pendingSleeps == 1 })
        try #require(SyncDeclineStubURLProtocol.bodies.count == 1)

        env.consent.withdrawalUnresolved(since: clock.now())
        env.consent.withdrawalRequestStarted()
        defer { env.consent.withdrawalRequestEnded() }
        SyncDeclineStubURLProtocol.serve()
        clock.advance(by: .seconds(1))

        #expect(try await upload.value.isEmpty)
        #expect(SyncDeclineStubURLProtocol.bodies.count == 1)
        #expect(sync.pausedFor == .gate(.consentRequired) && sync.lastError == nil)
        #expect(health.committed.isEmpty)
        #expect(PendingDeletions.load(account: account, defaults: defaults)[stream.anchorID] == [deleted.uuidString.lowercased()])
    }

    enum WeighInChange: CaseIterable, Sendable {
        case pilot, optOut, gate, account, grant, withdrawal, resolvedWithdrawal
    }

    @MainActor
    @Test(.timeLimit(.minutes(1)), arguments: WeighInChange.allCases)
    func aPrefetchedWeighInStaysUntilSharingResumes(change: WeighInChange) async throws {
        let clock = TestClock(now: MockData.today)
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let api = try await client(tokens: credentials, sleep: { _ in })
        SyncDeclineStubURLProtocol.reset(status: 200, served: try Fixture.data("sync_response"))
        let stream = HealthStream.quantity(.bodyMass)
        let sample = Sample(type: .bodyMass, start: clock.now(), end: clock.now(), value: 72, unit: "kg", source: "Scale")
        let health = MockHealthStore(streams: [stream], pages: [stream: [HealthDelta(samples: [sample])]])
        let flags = StaticFlags([.nutritionEnabled: true, .syncGzip: false])
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.weigh-in.\(UUID().uuidString)"))
        let authClient = MockAuthClient(session: .preview())
        let auth = AuthService(client: authClient, settings: Settings(defaults: defaults), defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in }, now: { clock.now() })
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: health, liveAPI: api, demoAPI: MockPlatformAPI(),
                                 auth: auth, persistence: TrainStore(inMemory: true), clock: clock, notifier: MockNotifier(),
                                 flags: flags, connectivity: .preview(online: true), defaults: defaults, demoOverride: false)
        let account = try #require(env.auth.accountID)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: clock.now())
        env.confirmedConsent = { grant }
        health.bodyMassSharingAccount = account
        let sync = SyncService.ungated(env: env)
        let upload = Task { try await sync.upload() }
        try #require(await eventually { credentials.hold.waiting == 1 })
        let platform = MockPlatformAPI()
        platform.now = { clock.now() }
        platform.accountConsent = grant
        let deletion = RequestHold()
        defer { deletion.release() }
        var revoke: Task<Void, Error>?
        switch change {
        case .pilot: flags.overrides[.nutritionEnabled] = false
        case .optOut: health.bodyMassSharingAccount = nil
        case .gate: sync.gate = { .gate(.consentRequired) }
        case .withdrawal, .resolvedWithdrawal:
            env.consent.consented(to: grant.policyVersion, at: clock.now(), settled: true, grant: grant.grantedAt)
            env.consent.withdrawalUnresolved(since: clock.now())
            env.consent.withdrawalRequestStarted()
            platform.beforeRevokeConsent = { await deletion.wait() }
            revoke = Task { try await platform.revokeConsent() }
            try #require(await eventually { deletion.waiting == 1 })
            let user = try await platform.me()
            try #require(user.consent == grant)
            env.consent.heard(user, askedAt: clock.now())
            #expect(env.consent.withdrawalUnresolvedSince != nil)
            if change == .resolvedWithdrawal {
                // Even if reconciliation finishes before credentials return, this page predates the withdrawal.
                deletion.release()
                try await revoke?.value
                env.consent.withdrawalRequestEnded()
                env.consent.heard(user, askedAt: clock.now())
                #expect(env.consent.withdrawalUnresolvedSince == nil)
            }
        case .account:
            let next = UUID()
            authClient.emit(.signedIn, .preview(id: next))
            try #require(await eventually { auth.accountID == next.uuidString })
        case .grant:
            let replacement = Consent(policyVersion: grant.policyVersion, grantedAt: clock.now().addingTimeInterval(1))
            env.confirmedConsent = { replacement }
        }
        credentials.hold.release()
        if change == .account {
            await #expect(throws: CancellationError.self) { _ = try await upload.value }
            #expect(sync.lastDaysTouched.isEmpty && sync.lastScoring == nil)
        } else {
            _ = try await upload.value
            switch change {
            case .gate, .grant, .withdrawal, .resolvedWithdrawal:
                #expect(sync.pausedFor == .gate(.consentRequired))
            case .pilot, .optOut, .account:
                #expect(sync.pausedFor == nil)
            }
        }

        #expect(SyncDeclineStubURLProtocol.bodies.isEmpty)
        #expect(health.committed.isEmpty)
        let pending = try await health.nextPage(stream, after: nil, limit: 1)
        #expect(pending.delta.samples.map(\.value) == [sample.value])
        if change == .withdrawal {
            deletion.release()
            try await revoke?.value
            env.consent.withdrawalRequestEnded()
            env.consent.consented(to: grant.policyVersion, at: clock.now(), settled: true, grant: grant.grantedAt)
        }
        guard change != .account else { return }
        sync.gate = { nil }
        flags.overrides[.nutritionEnabled] = true
        health.bodyMassSharingAccount = account
        _ = try await sync.upload()
        let posted = try SyncDeclineStubURLProtocol.bodies.map { try APIClient.jsonDecoder.decode(SyncRequest.self, from: $0) }
        #expect(posted.map { $0.samples.map(\.value) } == [[sample.value]])
        #expect(health.committed == [stream])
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

        let result = try await engine.run(context, gate: { nil }, declined: { _ in decline.on }, report: { _ in })

        #expect(result.declined)
        #expect(SyncDeclineStubURLProtocol.bodies.count == 1, "no second POST after Not now")
        #expect(health.committed.isEmpty, "the unsent page keeps its anchor")
        #expect(result.uploaded == 0 && result.touched.isEmpty)

        // Today's Connect Apple Health, then a sync once the platform serves: the page goes from its checkpoint.
        decline.on = false
        SyncDeclineStubURLProtocol.serve()
        _ = try await engine.run(context, gate: { nil }, declined: { _ in decline.on }, report: { _ in })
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

        let result = try await engine.run(context, gate: { nil }, declined: { _ in decline.on }, report: { _ in })

        #expect(result.declined)
        #expect(SyncDeclineStubURLProtocol.bodies.isEmpty, "the first attempt never leaves")
        #expect(health.committed.isEmpty)
    }
}
