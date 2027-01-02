import Auth
import Foundation
import Testing
@testable import Ryft

/// Serves scripted responses in order and records the requests it saw.
final class StubURLProtocol: URLProtocol {
    struct Reply {
        var status: Int
        var headers: [String: String] = [:]
        var body = Data("{}".utf8)
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var replies: [Reply] = []
    nonisolated(unsafe) private static var seen: [URLRequest] = []

    static func script(_ r: [Reply]) {
        lock.withLock { replies = r; seen = [] }
    }

    static var requests: [URLRequest] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let reply = Self.lock.withLock { () -> Reply in
            Self.seen.append(request)
            return Self.replies.isEmpty ? Reply(status: 500) : Self.replies.removeFirst()
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: reply.headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class FakeTokens: AccessTokenProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var _refreshes = 0
    private var _rejections = 0
    var refreshes: Int { lock.withLock { _refreshes } }
    var rejections: Int { lock.withLock { _rejections } }

    func accessToken() async throws -> String { "token-1" }
    func refreshedAccessToken() async throws -> String {
        lock.withLock { _refreshes += 1 }
        return "token-2"
    }
    func rejectedAfterRefresh() async { lock.withLock { _rejections += 1 } }
}

final class HeldCredentials: AccessTokenProvider {
    let hold = RequestHold()
    func accessToken() async throws -> String {
        await hold.wait()
        return "token"
    }
    func refreshedAccessToken() async throws -> String { "token" }
    func rejectedAfterRefresh() async {}
}

final class SleepLog: @unchecked Sendable {
    private let lock = NSLock()
    private var _waits: [Int] = []
    var waits: [Int] { lock.withLock { _waits } }
    func record(_ s: Int) { lock.withLock { _waits.append(s) } }
}

/// APIClient status handling per API.md → Errors, against a stub URLProtocol.
@Suite("APIClient status handling", .serialized)
struct APIClientStatusTests {
    let tokens = FakeTokens()
    let sleeps = SleepLog()
    let base = URL(string: "https://api.test")!

    private func client(credentials: AccessTokenProvider? = nil, sleep: (@Sendable (Int) async throws -> Void)? = nil, status: APIStatus? = nil,
                        fuelEnvironment: (@MainActor @Sendable () -> AppEnvironment)? = nil,
                        fuelWritesPaused: (@MainActor @Sendable () -> Bool)? = nil,
                        allowsFeature: (@MainActor @Sendable (FeatureRoute) -> Bool)? = nil) -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let sleeps = self.sleeps
        return APIClient(session: URLSession(configuration: config), tokens: credentials ?? tokens,
                         sleep: sleep ?? { sleeps.record($0) }, baseURL: base, status: status, allowsFeature: allowsFeature,
                         fuelEnvironment: fuelEnvironment, fuelWritesPaused: fuelWritesPaused)
    }

    @MainActor
    @Test func transportAllowsDeclinesDeletesAndCoreRoutesWithFeaturesOff() async throws {
        let c = client(allowsFeature: { _ in false })
        StubURLProtocol.script([.init(status: 204), .init(status: 204), .init(status: 204), .init(status: 200)])
        let id = UUID()
        let path = "/v1/hydration/logs/\(id)"
        await #expect(throws: CancellationError.self) { _ = try await c.data("POST", path: path, body: ["water": 200]) }
        await #expect(throws: CancellationError.self) {
            try await c.postAIConsent(.init(choice: .granted, policyVersion: "policy", appVersion: "test", purpose: .mealPhoto))
        }
        try await c.postAIConsent(.init(choice: .declined, policyVersion: "policy", appVersion: "test", purpose: .mealPhoto))
        _ = try await c.data("DELETE", path: path, body: Optional<Int>.none)
        try await c.discardMealRecognition(id: id)
        _ = try await c.data("GET", path: "/v1/days", body: Optional<Int>.none)
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["POST", "DELETE", "DELETE", "GET"])
    }

    @MainActor
    @Test func ageDispatchRechecksConsentAfterCredentialsArrive() async throws {
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let api = client(credentials: credentials, status: APIStatus())
        let state = AppEnvironment.test()
        allowRyftAge(in: state)
        StubURLProtocol.script([.init(status: 200, body: try Fixture.data("age_ok"))])
        let load = Task {
            try await APIClient.$ageRequestAllowed.withValue({ state.confirmedConsent() != nil }) {
                try await api.age()
            }
        }
        try #require(await eventually { credentials.hold.waiting == 1 })
        state.confirmedConsent = { nil }
        credentials.hold.release()
        await #expect(throws: CancellationError.self) { _ = try await load.value }
        #expect(StubURLProtocol.requests.isEmpty)
    }

    @MainActor
    @Test func aConfirmedStickerDeletionOpensOnlyItsOwnLookup() async throws {
        let api = client(allowsFeature: { _ in false })
        let body = try Fixture.data("hydration_tag")
        let fixture = try APIClient.jsonDecoder.decode(HydrationTag.self, from: body)
        let id = fixture.tagId
        StubURLProtocol.script([.init(status: 200, body: body)])
        await #expect(throws: CancellationError.self) { _ = try await api.hydrationTag(id: id) }
        let fetched = try await APIClient.$hydrationDeletionLookup.withValue(id) {
            await #expect(throws: CancellationError.self) { _ = try await api.hydrationTag(id: UUID()) }
            await #expect(throws: CancellationError.self) { _ = try await api.hydrationTags() }
            return try await api.hydrationTag(id: id)
        }
        #expect(fetched == fixture)
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["GET"])
        let path = try #require(StubURLProtocol.requests.first?.url?.path)
        #expect(signpostRoute(path) == "{private}")
    }

    @MainActor
    @Test func anActivityRemovalCanStartACoreCoordinatorRunWithTheManualFlagOff() async throws {
        let h = UploadHarness()
        let id = try #require(h.save())
        await h.uploader.flush()
        h.env.connectivityMonitor.update(false)
        h.uploader.deleted(id)
        let flags = try #require(h.env.flags as? StaticFlags)
        flags.overrides = [:]
        let c = client(allowsFeature: { $0.isAvailable(in: flags) })
        StubURLProtocol.script([.init(status: 200), .init(status: 200)])
        let steps = FakeSteps(clock: h.clock)
        steps.touched = []
        steps.onUpload = {
            _ = try? await c.data("GET", path: "/v1/days", body: Optional<Int>.none)
            _ = try? await c.data("POST", path: "/v1/sync", body: ["test": 1], base: self.base)
        }
        let coordinator = SyncCoordinator(steps: steps, clock: h.clock)
        var run: Task<Void, Never>?
        h.uploader.onRemoved = { _, _ in
            #expect(APIClient.uploadFeature == nil)
            run = Task { _ = await coordinator.run(.userInitiated) }
        }
        h.env.connectivityMonitor.update(true)
        await h.uploader.flush()
        let started = try #require(run)
        await started.value
        #expect(StubURLProtocol.requests.compactMap { $0.url?.path } == ["/v1/days", "/v1/sync"])
    }

    @MainActor
    @Test func automaticMealRetryRechecksConsentBeforeItsNextAttempt() async throws {
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let account = try #require(env.auth.accountID)
        let meal = NutritionMealWrite(clientRequestId: UUID(), consumedAt: env.clock.now(), timezone: "UTC", mealType: "dinner",
                                      inputMethod: "manual_search", name: "", notes: "",
                                      items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
        env.confirmedConsent = { Consent(policyVersion: MockData.policyVersion, grantedAt: MockData.today) }
        let c = client(sleep: { _ in await MainActor.run { env.nutritionDiaryGate = { .gate(.consentRequired) } } })
        let diary = NutritionDiaryModel(env: env, api: c, account: account, timezone: "UTC")
        env.connectivityMonitor.update(false)
        await #expect(throws: NutritionInputError.offline) { try await diary.create(meal) }
        env.connectivityMonitor.update(true)
        StubURLProtocol.script([.init(status: 503, headers: ["Retry-After": "1"]), .init(status: 200)])
        await env.mealOutbox.resume(in: env, api: c)
        #expect(env.nutritionDiaryGate() == .gate(.consentRequired))
        #expect(StubURLProtocol.requests.count == 1)
        #expect(env.mealOutbox.pending(account, in: env) == meal)
    }

    @MainActor
    @Test func withdrawingDuringResumedImportCredentialsKeepsTheOriginalBatch() async throws {
        let clock = TestClock(now: MockData.today)
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let api = client(credentials: credentials, status: APIStatus())
        let h = ImportUploadHarness(flag: false, clock: clock, transport: api)
        let plan = ImportUploadPlan(sessions: ImportUploadHarness.sessions(2))
        try #require(await h.run(plan))
        let jobID = try #require(h.jobs().first?.id)
        let uploader = h.relaunch()
        let consent = h.env.consent
        uploader.gate = { _ in consent.withdrawalUnresolvedSince == nil ? nil : .gate(.consentRequired) }
        StubURLProtocol.script([.init(status: 400)])
        h.flags.overrides[.trainImport] = true
        let replay = Task { await uploader.resume() }
        try #require(await eventually { credentials.hold.waiting == 1 })
        h.env.consent.withdrawalUnresolved(since: clock.now())
        credentials.hold.release()
        await replay.value

        #expect(StubURLProtocol.requests.isEmpty)
        #expect(uploader.status?.phase == .paused(.gated(.gate(.consentRequired))))
        let row = try #require(h.jobs().first)
        #expect(row.id == jobID && row.finishedAt == nil)
        #expect(try APIClient.jsonDecoder.decode(ImportUploadPlan.self, from: row.payload) == plan)
        let progress = try JSONDecoder().decode(ImportJobProgress.self, from: row.progressData)
        #expect(plan.sessions.allSatisfy { progress.isPending($0.id) })
    }

    @MainActor
    private func queuedMeal(credentials: HeldCredentials, persistence: Persistence? = nil) async throws
        -> (AppEnvironment, NutritionDiaryModel, NutritionMealWrite, APIClient) {
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), flags: [.nutritionDiaryEnabled: true], online: false, persistence: persistence)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: env.clock.now())
        env.confirmedConsent = { grant }
        let api = client(credentials: credentials, status: APIStatus())
        let account = try #require(env.auth.accountID)
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let saved = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = NutritionMealWrite(clientRequestId: saved.clientRequestId, consumedAt: env.clock.now(), timezone: "UTC", mealType: "dinner",
                                      inputMethod: "manual_search", name: "My meal", notes: "Keep my notes",
                                      items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
        await #expect(throws: NutritionInputError.offline) { try await diary.create(meal) }
        env.connectivityMonitor.update(true)
        StubURLProtocol.script([.init(status: 200, body: Data(NutritionDiaryFixtures.meal.utf8))])
        return (env, diary, meal, api)
    }

    @MainActor
    @Test(arguments: [403, 404])
    func refusedFuelRefreshesConfigWithoutAutomaticMealReplay(_ status: Int) async throws {
        let credentials = HeldCredentials()
        let (env, diary, meal, _) = try await queuedMeal(credentials: credentials)
        credentials.hold.release()
        let api = client(status: APIStatus(), fuelEnvironment: { env })
        let now = env.clock.now()
        let open = PurposeState(read: true, write: .open)
        var config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: "2026-12-31",
                                  purposes: .init(foodDiary: open, hydration: open))
        env.consent.received(config, at: now, binding: AccountBinding(env))
        let platform = try #require(env.api as? MockPlatformAPI)
        config.purposes = .init(foodDiary: .init(read: true, write: .notSupported), hydration: open)
        platform.remoteConfig = config
        StubURLProtocol.script([.init(status: status, body: status == 403 ? Self.codeBody("consent_required") : Data())])
        await env.mealOutbox.resume(in: env, api: api)
        #expect(await eventually { platform.count("config") == 1 && env.purposeWrite(water: false) == .notSupported })
        #expect(!env.waterWritesPaused && diary.pending == meal && diary.pendingNeedsResubmission)
        config.purposes = .init(foodDiary: open, hydration: open)
        env.consent.received(config, at: now, binding: AccountBinding(env))
        await env.mealOutbox.resume(in: env, api: api)
        #expect(StubURLProtocol.requests.count == 1)
        #expect(diary.pending == meal)
    }

    @MainActor
    @Test(arguments: [403, 404, 409])
    func mealRefusalSurvivesAFailedDocumentUpdateAndRelaunch(_ status: Int) async throws {
        let documents = DocumentRefusingPersistence(base: TrainStore(inMemory: true))
        let credentials = HeldCredentials()
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials, persistence: documents)
        let account = try #require(env.auth.accountID)
        credentials.hold.release()
        documents.refuses = true
        let refusal = status == 403 ? Self.codeBody("consent_required") : Data()
        StubURLProtocol.script([.init(status: status, body: refusal),
                                .init(status: 200, body: Data(NutritionDiaryFixtures.meal.utf8))])
        await env.mealOutbox.resume(in: env, api: api)
        #expect(diary.pending == meal && diary.pendingNeedsResubmission)
        documents.refuses = false
        let reopened = AppEnvironment.test(clock: TestClock(now: env.clock.now()), auth: env.auth, flags: [.nutritionDiaryEnabled: true],
                                          persistence: documents.base, defaults: env.defaults)
        reopened.confirmedConsent = env.confirmedConsent
        let next = NutritionDiaryModel(env: reopened, api: api, account: account, timezone: "UTC")
        await reopened.mealOutbox.resume(in: reopened, api: api)
        #expect(StubURLProtocol.requests.count == 1)
        #expect(next.pending == meal && next.pendingNeedsResubmission)
        _ = try await next.create(meal)
        #expect(StubURLProtocol.requests.count == 2)
        #expect(next.pending == nil)
    }

    @MainActor
    @Test func uncommittedMealResubmissionCannotBeSentByAnotherSave() async throws {
        let documents = DocumentRefusingPersistence(base: TrainStore(inMemory: true))
        let credentials = HeldCredentials()
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials, persistence: documents)
        credentials.hold.release()
        StubURLProtocol.script([.init(status: 404, body: Data()),
                                .init(status: 200, body: Data(NutritionDiaryFixtures.meal.utf8))])
        await env.mealOutbox.resume(in: env, api: api)
        try #require(diary.pendingNeedsResubmission)
        documents.context.autosaveEnabled = false
        documents.refuses = true
        documents.stagesRefusedUpdate = true
        await #expect(throws: NutritionInputError.storage) { try await diary.create(meal) }
        #expect(diary.pendingNeedsResubmission && diary.pending == meal)
        documents.refuses = false
        try #require(documents.save())
        let fresh = NutritionMealOutbox()
        await fresh.resume(in: env, api: api)
        #expect(StubURLProtocol.requests.count == 1)
        #expect(diary.pendingNeedsResubmission)
        _ = try await diary.create(meal)
        #expect(StubURLProtocol.requests.count == 2 && diary.pending == nil)
    }

    @MainActor
    @Test(arguments: [200, 201, 409])
    func explicitResaveStopsOnConflict(_ response: Int) async throws {
        let credentials = HeldCredentials()
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials)
        credentials.hold.release()
        StubURLProtocol.script([.init(status: 404, body: Data()),
                                .init(status: response, body: Data((response == 409 ? "{}" : NutritionDiaryFixtures.meal).utf8))])
        await env.mealOutbox.resume(in: env, api: api)
        #expect(diary.pendingNeedsResubmission)
        if response == 409 {
            await #expect(throws: APIError.self) { try await diary.create(meal) }
            #expect(diary.pendingNeedsResubmission && diary.pending == meal)
        } else {
            _ = try await diary.create(meal)
            #expect(diary.pending == nil)
        }
        await env.mealOutbox.resume(in: env, api: api)
        #expect(StubURLProtocol.requests.count == 2)
    }

    @MainActor
    @Test func pilotPreservesStagedMealsAndBlocksNewAttempts() async throws {
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials)
        let at = env.clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: at, ttlSec: 60, privacyPolicyVersion: "2026-12-17")
        env.consent.received(config, at: at, binding: AccountBinding(env))
        #expect(diary.isReadOnly)
        await #expect(throws: NutritionInputError.diaryReadOnly) { try await diary.create(meal) }
        await env.mealOutbox.resume(in: env, api: api)
        #expect(credentials.hold.waiting == 0)
        #expect(StubURLProtocol.requests.isEmpty)
        let account = try #require(env.auth.accountID)
        #expect(NutritionMealOutbox().pending(account, in: env) == meal)
    }

    @MainActor
    @Test func pilotStillAllowsLookupsAndErasure() async throws {
        let api = client(fuelWritesPaused: { true })
        StubURLProtocol.script(Array(repeating: .init(status: 204), count: 4))
        for (method, path) in [("POST", "nutrition/meals"), ("PATCH", "nutrition/meals/123"),
                               ("PUT", "nutrition/goals"), ("POST", "hydration/logs"), ("PUT", "hydration/tags/123")] {
            await #expect(throws: CancellationError.self) {
                _ = try await api.data(method, path: "/v1/" + path, body: ["sample": 1])
            }
        }
        for (method, path) in [("POST", "nutrition/foods/search"), ("POST", "nutrition/foods/barcode"),
                               ("GET", "nutrition/meals?limit=1"), ("DELETE", "hydration/logs/123")] {
            _ = try await api.data(method, path: "/v1/" + path, body: Optional<Int>.none)
        }
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["POST", "POST", "GET", "DELETE"])
    }

    @MainActor
    @Test func withdrawalAndRegrantDuringCredentialsRequireAnExplicitMealSave() async throws {
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials)
        let replay = Task { await env.mealOutbox.resume(in: env, api: api) }
        try #require(await eventually { credentials.hold.waiting == 1 })
        env.consent.withdrawalUnresolved(since: env.clock.now())
        #expect(diary.pendingNeedsResubmission)
        env.consent.withdrew(at: env.clock.now())
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: env.clock.now().addingTimeInterval(1))
        env.consent.consented(to: grant.policyVersion, at: grant.grantedAt, settled: true, grant: grant.grantedAt)
        env.confirmedConsent = { grant }
        credentials.hold.release()
        await replay.value
        let relaunched = NutritionMealOutbox()
        await relaunched.resume(in: env, api: api)
        #expect(StubURLProtocol.requests.isEmpty)
        let account = try #require(env.auth.accountID)
        #expect(relaunched.pending(account, in: env) == meal)
        #expect(relaunched.needsResubmission(account, in: env))
        _ = try await diary.create(meal)
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["POST"])
        #expect(diary.pending == nil)
    }

    @MainActor
    @Test func aLegacyMealWithoutAGrantStaysLocalUntilExplicitlySaved() async throws {
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), flags: [.nutritionDiaryEnabled: true])
        let account = try #require(env.auth.accountID)
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: env.clock.now())
        env.confirmedConsent = { grant }
        let meal = NutritionMealWrite(clientRequestId: UUID(), consumedAt: env.clock.now(), timezone: "UTC", mealType: "dinner",
                                      inputMethod: "manual_search", name: "Original", notes: "My notes",
                                      items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
        env.persistence.saveDocument(meal, key: "nutrition.pending.\(account)", at: env.clock.now())
        let api = client(status: APIStatus())
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        StubURLProtocol.script([.init(status: 200, body: Data(NutritionDiaryFixtures.meal.utf8))])
        await env.mealOutbox.resume(in: env, api: api)
        #expect(StubURLProtocol.requests.isEmpty && diary.pendingNeedsResubmission)
        #expect(diary.pending == meal)
        _ = try await diary.create(meal)
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["POST"] && diary.pending == nil)
    }

    @MainActor
    @Test func discardingDuringReplayCredentialsPreventsTheMealPost() async throws {
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials)
        let replay = Task { await env.mealOutbox.resume(in: env, api: api) }
        try #require(await eventually { credentials.hold.waiting == 1 })
        #expect(diary.pending == meal && diary.sendingPending && !diary.pendingDispatched)
        diary.discardPending(meal)
        credentials.hold.release()
        await replay.value
        #expect(StubURLProtocol.requests.isEmpty)
        let account = try #require(env.auth.accountID)
        #expect(NutritionMealOutbox().pending(account, in: env) == nil)
    }

    @MainActor
    @Test(arguments: [false, true])
    func refusedMealDiscardBlocksReplayUntilDurableRemoval(memoryOnlyRemoval: Bool) async throws {
        let documents = DocumentRefusingPersistence(base: TrainStore(inMemory: true))
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let (env, diary, meal, api) = try await queuedMeal(credentials: credentials, persistence: documents)
        let account = try #require(env.auth.accountID)
        let replay = Task { await env.mealOutbox.resume(in: env, api: api) }
        try #require(await eventually { credentials.hold.waiting == 1 })
        documents.refuses = true
        documents.hidesRefusedRemoval = memoryOnlyRemoval
        diary.discardPending(meal)
        #expect(diary.discardFailed)
        credentials.hold.release()
        await replay.value
        #expect(StubURLProtocol.requests.isEmpty)

        let reopened = AppEnvironment.test(clock: TestClock(now: env.clock.now()), auth: env.auth, flags: [.nutritionDiaryEnabled: true],
                                          persistence: documents.base, defaults: env.defaults)
        reopened.confirmedConsent = env.confirmedConsent
        let next = NutritionDiaryModel(env: reopened, api: api, account: account, timezone: "UTC")
        await reopened.mealOutbox.resume(in: reopened, api: api)
        #expect(next.pending == meal && next.discardFailed)
        await #expect(throws: NutritionInputError.discardFailed) { try await next.create(meal) }
        #expect(StubURLProtocol.requests.isEmpty)
        next.retryDiscard()
        #expect(next.pending == nil && !next.discardFailed)
        #expect(try documents.base.committedDocumentData(key: "nutrition.pending.\(account)") == nil)
    }

    @MainActor
    @Test(arguments: [false, true])
    func oldMealAndImportBindingsSurviveACrashButRequireExplicitResubmission(legacy: Bool) async throws {
        let clock = TestClock(now: MockData.today)
        let h = ImportUploadHarness(flag: false, clock: clock)
        let account = h.account
        let grant = try #require(h.env.confirmedConsent())
        h.env.consent.consented(to: grant.policyVersion, at: clock.now(), settled: true, grant: grant.grantedAt)
        let sessions = ImportUploadHarness.sessions(2)
        try #require(await h.run(ImportUploadPlan(sessions: sessions)))
        let row = try #require(h.jobs().first)
        if legacy {
            row.withdrawalGeneration = nil
            try #require(h.persistence.save())
        }

        let api = client(status: APIStatus())
        let fixture = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let meal = NutritionMealWrite(clientRequestId: fixture.clientRequestId, consumedAt: clock.now(), timezone: "UTC", mealType: "dinner",
                                      inputMethod: "manual_search", name: "", notes: "",
                                      items: [.init(foodId: NutritionDiaryFixtures.foodID, quantity: 150, unit: "g")])
        h.flags.overrides[.nutritionDiaryEnabled] = true
        h.env.nutritionDiaryGate = { nil }
        h.connectivity.update(false)
        let editor = NutritionDiaryModel(env: h.env, api: api, account: account, timezone: "UTC")
        await #expect(throws: NutritionInputError.offline) { try await editor.create(meal) }
        if legacy {
            struct LegacyEntry: Encodable {
                let meal: NutritionMealWrite
                let grant: Consent
            }
            h.persistence.saveDocument(LegacyEntry(meal: meal, grant: grant), key: "nutrition.pending.\(account)", at: clock.now())
        }

        // Simulate exit after the defaults write: neither document store write reaches the surviving store.
        let interrupted = AppEnvironment.test(clock: clock, auth: h.auth, defaults: h.env.defaults)
        interrupted.consent.withdrawalUnresolved(since: clock.now())
        let reopened = AppEnvironment.test(api: h.live, clock: clock, auth: h.auth, flags: [.nutritionDiaryEnabled: true, .trainImport: true],
                                          persistence: h.persistence, defaults: h.env.defaults)
        reopened.confirmedConsent = { grant }
        try #require(reopened.consent.withdrawalUnresolvedSince != nil)
        h.live.accountConsent = grant
        reopened.consent.heard(try await h.live.me(), askedAt: clock.now())
        try #require(reopened.consent.withdrawalUnresolvedSince == nil && !reopened.consentWithdrawn)
        let uploader = TrainImportUploader(env: reopened)
        uploader.gate = { _ in nil }
        StubURLProtocol.script([.init(status: 200, body: Data(NutritionDiaryFixtures.meal.utf8))])
        await reopened.mealOutbox.resume(in: reopened, api: api)
        await uploader.resume()
        let diary = NutritionDiaryModel(env: reopened, api: api, account: account, timezone: "UTC")
        #expect(diary.pending == meal && diary.pendingNeedsResubmission && StubURLProtocol.requests.isEmpty)
        #expect(uploader.status?.phase == .paused(.needsConfirmation) && h.requests.isEmpty)

        clock.advance(by: .seconds(1))
        let fresh = Consent(policyVersion: grant.policyVersion, grantedAt: clock.now())
        reopened.consent.consented(to: fresh.policyVersion, at: clock.now(), settled: true, grant: fresh.grantedAt)
        reopened.confirmedConsent = { fresh }
        _ = try await diary.create(meal)
        await uploader.tryAgain()
        #expect(diary.pending == nil && StubURLProtocol.requests.compactMap(\.httpMethod) == ["POST"])
        #expect(h.requests.map(\.sessionIDs) == [sessions.map(\.id)] && uploader.status?.phase == .finished)
    }

    @MainActor
    @Test func theOfflinePrivacyMealListLoadsWhenConnectivityReturns() async throws {
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), online: false)
        let model = NutritionPrivacyRemovals(env: env, api: client(status: APIStatus()))
        let page = "{\"meals\":[\(NutritionDiaryFixtures.meal)],\"next_after\":null}"
        StubURLProtocol.script([.init(status: 200, body: Data(page.utf8))])
        try await HostedWindow.run(width: 390, height: 900, NutritionPrivacyMeals(model: model)) { window in
            try await window.wait("offline meal notice") { window.node("You're offline. Connect to load or delete your meals.") != nil }
            #expect(StubURLProtocol.requests.isEmpty && !model.available)
            env.connectivityMonitor.update(true)
            try await window.wait("saved meals after reconnect") { model.loaded }
            #expect(model.meals.map(\.id) == [NutritionDiaryFixtures.mealID])
            #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["GET"])
        }
    }

    @MainActor
    @Test func privacyListsAndDeletesSavedMealsAndRecoveryProfileWithNutritionOff() async throws {
        let clock = TestClock(now: MockData.today)
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.privacy-removals.\(UUID().uuidString)"))
        let authClient = MockAuthClient(session: .preview())
        let auth = AuthService(client: authClient, settings: Settings(defaults: defaults), defaults: defaults, wipeLocalData: { _ in true },
                               deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                               postAppleAuthorization: { _ in }, now: { clock.now() })
        let env = AppEnvironment.test(clock: clock, auth: auth, defaults: defaults)
        let api = client(status: APIStatus(), allowsFeature: { $0.isAvailable(in: env.flags) })
        let model = NutritionPrivacyRemovals(env: env, api: api)
        let id = NutritionDiaryFixtures.mealID
        let page = "{\"meals\":[\(NutritionDiaryFixtures.meal)],\"next_after\":\"\(id.uuidString)\"}"
        StubURLProtocol.script([.init(status: 200, body: Data(page.utf8)), .init(status: 200, body: Data(#"{"meals":[]}"#.utf8)),
                                .init(status: 204), .init(status: 204)])
        #expect(env.flags.nutritionAccess == .unavailable)
        await model.loadMeals()
        #expect(model.meals.map(\.id) == [id] && model.nextAfter == id)
        await model.loadMeals()
        #expect(model.nextAfter == nil)
        await model.deleteMeal(id)
        await model.deleteRecoveryProfile()
        #expect(model.meals.isEmpty && model.profileDeleted && model.failure == nil)
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let held = NutritionPrivacyRemovals(env: env, api: client(credentials: credentials, status: APIStatus()))
        let deletion = Task { await held.deleteRecoveryProfile() }
        try #require(await eventually { credentials.hold.waiting == 1 })
        let other = UUID()
        authClient.emit(.signedIn, .preview(id: other))
        try #require(await eventually { auth.accountID == other.uuidString })
        credentials.hold.release()
        await deletion.value
        #expect(!held.profileDeleted && held.failure == nil)
        #expect(StubURLProtocol.requests.compactMap(\.httpMethod) == ["GET", "GET", "DELETE", "DELETE"])
        #expect(StubURLProtocol.requests.compactMap { $0.url?.path } == [
            "/v1/me/nutrition-export", "/v1/me/nutrition-export", "/v1/nutrition/meals/\(id.uuidString.lowercased())", "/v1/nutrition/n2r/profile",
        ])
        let nextPage = try #require(StubURLProtocol.requests.dropFirst().first)
        #expect(nextPage.url?.query?.contains("after=\(id.uuidString.lowercased())") == true)
    }

    private func get(_ c: APIClient) async throws -> Data {
        try await c.data("GET", path: "/v1/me", body: Optional<Int>.none, base: base)
    }

    private var bearers: [String?] {
        StubURLProtocol.requests.map { $0.value(forHTTPHeaderField: "Authorization") }
    }

    private static func errorBody(_ message: String, requestID: String? = nil) -> Data {
        var json: [String: String] = ["error": message]
        json["request_id"] = requestID
        return try! JSONSerialization.data(withJSONObject: json)
    }

    @MainActor
    @Test func glucoseBatchesRequireExplicitPilotAccessAndCurrentConsentAtDispatch() async throws {
        let platform = MockPlatformAPI()
        let env = AppEnvironment.test(api: platform, flags: [.nutritionDiaryEnabled: true])
        let flags = try #require(env.flags as? StaticFlags)
        let account = try #require(env.auth.accountID)
        let repository = Repository(env: env)
        let model = NutritionDiaryModel(env: env, api: client(sleep: { _ in
            await env.consent.withdrawalRequestStarted()
        }, status: APIStatus()), account: account, timezone: "UTC", repository: repository)
        let batch = NutritionGlucoseBatch(samples: [.init(timestamp: env.clock.now(), glucoseMgDl: 100)])
        StubURLProtocol.script([])

        #expect(model.hasCurrentAccount && !model.hasFullAccess)
        await #expect(throws: CancellationError.self) { try await model.uploadGlucoseBatch(batch) }
        #expect(StubURLProtocol.requests.isEmpty)

        flags.overrides[.nutritionEnabled] = true
        await #expect(throws: CancellationError.self) { try await model.uploadGlucoseBatch(batch) }
        #expect(StubURLProtocol.requests.isEmpty)

        platform.remoteConfig = RemoteConfig(flags: ["nutrition.enabled": true], evaluatedAt: env.clock.now(),
                                             ttlSec: 3600, privacyPolicyVersion: MockData.policyVersion)
        platform.accountConsent = nil
        await #expect(throws: NutritionInputError.glucoseConsent) { try await model.uploadGlucoseBatch(batch) }
        #expect(StubURLProtocol.requests.isEmpty)

        platform.accountConsent = .init(policyVersion: MockData.policyVersion, grantedAt: env.clock.now())
        StubURLProtocol.script([.init(status: 204), .init(status: 429), .init(status: 204)])
        try await model.uploadGlucoseBatch(batch)
        await #expect(throws: NutritionInputError.glucoseConsent) { try await model.uploadGlucoseBatch(batch) }
        #expect(platform.count("me") == 3)
        #expect(StubURLProtocol.requests.map { $0.url?.path } == ["/v1/nutrition/glucose", "/v1/nutrition/glucose"])
        #expect(StubURLProtocol.requests.allSatisfy { $0.httpMethod == "PUT" })
        env.consent.withdrawalRequestEnded()
    }

    @MainActor
    @Test(arguments: [0, 1, 2])
    func glucoseBatchesRequireAnAcceptedAccountRead(supersededReads: Int) async throws {
        let platform = MockPlatformAPI()
        let clock = TestClock()
        let env = AppEnvironment.test(api: platform, clock: clock, flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let repository = Repository(env: env)
        let model = NutritionDiaryModel(env: env, api: client(), account: account, timezone: "UTC", repository: repository)
        let initialRead = clock.now()
        let grant = Consent(policyVersion: MockData.policyVersion, grantedAt: initialRead)
        platform.remoteConfig = RemoteConfig(flags: [FeatureFlag.nutritionEnabled.rawValue: true], evaluatedAt: initialRead,
                                             ttlSec: 3600, privacyPolicyVersion: grant.policyVersion)
        platform.accountConsent = grant
        try #require(try await repository.readUserBack(since: initialRead))
        try #require(repository.confirmedConsent() == grant)

        clock.advance(by: .seconds(1))
        let began = clock.now()
        if supersededReads == 2 { platform.accountConsent = nil }
        platform.beforeMe = { @MainActor in
            let reads = platform.count("me")
            guard reads <= supersededReads + 1, var patched = repository.user() else { return }
            let change = repository.userChange()
            patched.birthYear = 1990 + reads
            clock.advance(by: .seconds(1))
            await repository.store(user: patched, asOf: change).committed()
        }
        defer { platform.beforeMe = nil }
        let batch = NutritionGlucoseBatch(samples: [.init(timestamp: began, glucoseMgDl: 100)])
        StubURLProtocol.script([.init(status: 204)])

        if supersededReads == 2 {
            await #expect(throws: NutritionInputError.glucoseConsent) { try await model.uploadGlucoseBatch(batch) }
            #expect(StubURLProtocol.requests.isEmpty)
            #expect(repository.user()?.birthYear == 1993)
            #expect(repository.confirmedConsentRecord()?.askedAt == initialRead)
        } else {
            try await model.uploadGlucoseBatch(batch)
            #expect(StubURLProtocol.requests.map { $0.url?.path } == ["/v1/nutrition/glucose"])
            #expect(StubURLProtocol.requests.map(\.httpMethod) == ["PUT"])
            #expect(repository.confirmedConsentRecord()?.askedAt == clock.now())
        }
        #expect(platform.count("me") == min(supersededReads, 1) + 2)
    }

    @MainActor
    @Test func glucoseBatchesDoNotDispatchAfterSignOutDuringTheAccountRead() async throws {
        let platform = MockPlatformAPI()
        let env = AppEnvironment.test(api: platform, flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let repository = Repository(env: env)
        let model = NutritionDiaryModel(env: env, api: client(), account: account, timezone: "UTC", repository: repository)
        platform.remoteConfig = RemoteConfig(flags: [FeatureFlag.nutritionEnabled.rawValue: true], evaluatedAt: env.clock.now(),
                                             ttlSec: 3600, privacyPolicyVersion: MockData.policyVersion)
        platform.beforeMe = { await env.auth.signOut() }
        defer { platform.beforeMe = nil }
        let batch = NutritionGlucoseBatch(samples: [.init(timestamp: env.clock.now(), glucoseMgDl: 100)])
        StubURLProtocol.script([.init(status: 204)])

        await #expect(throws: CancellationError.self) { try await model.uploadGlucoseBatch(batch) }
        #expect(env.auth.accountID == nil)
        #expect(platform.count("me") == 1)
        #expect(StubURLProtocol.requests.isEmpty)
    }

    @MainActor
    @Test func aMissingNutritionDiaryHidesLoggingUntilAFreshReadSucceeds() async throws {
        let missing = StubURLProtocol.Reply(status: 404, body: Data("404 page not found".utf8))
        let daily = NutritionDiaryFixtures.daily.trimmingCharacters(in: .whitespacesAndNewlines)
        let combined = daily.dropLast() + #","meals":[],"next_offset":null}"#
        let served = StubURLProtocol.Reply(status: 200, body: Data(combined.utf8))
        StubURLProtocol.script([missing, missing])
        // The diary is off by default since RFT-220; this test is about a served diary going missing.
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let account = try #require(env.auth.accountID)
        let model = NutritionDiaryModel(env: env, api: client(), account: account, timezone: "UTC")

        await model.load()
        #expect(model.error == NutritionDiaryModel.unavailableMessage)
        #expect(!model.canLogMeal && !model.loading)

        StubURLProtocol.script([served, served])
        await model.load(force: true)
        #expect(model.error == nil && model.canLogMeal)
        #expect(model.daily?.mealCount == 1 && model.meals.isEmpty)
    }

    @Test func successUsesTheSessionToken() async throws {
        StubURLProtocol.script([.init(status: 200)])
        _ = try await get(client())
        #expect(bearers == ["Bearer token-1"])
        #expect(tokens.refreshes == 0)
    }

    @MainActor
    @Test func scannedAndManualEanUseTheSameCatalogAndNeverCacheEmptyResults() async throws {
        let digits = "4006381333931"
        guard case .code(let read) = DirectionScanResult.barcode([digits]) else {
            Issue.record("Valid EAN-13 rejected")
            return
        }
        let query = NutritionBarcodeQuery(barcode: read, market: "DE")
        let manual = NutritionBarcodeQuery(barcode: digits, market: "DE")
        #expect(FuelBarcodeCheck.valid(read))
        #expect(query == manual)
        let encoded = try JSONEncoder().encode(query)
        #expect(try JSONDecoder().decode([String: String].self, from: encoded) == ["barcode": digits, "market": "DE"])
        let miss = NutritionCatalogFixtures.barcodeMiss.replacingOccurrences(of: "00012345678905", with: "0" + digits)
        let hit = miss.replacingOccurrences(of: "[]", with: """
        [{"id":"a7e40c6e-bfb4-47eb-ad64-aea61136db03","name":"Example","brand":"","type":"branded","quality":"source_reported"}]
        """)
        StubURLProtocol.script([.init(status: 200, body: Data(miss.utf8)), .init(status: 200, body: Data(hit.utf8))])
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let diary = NutritionDiaryModel(env: env, api: client(), account: try #require(env.auth.accountID), timezone: "Europe/Berlin")
        let first = try await diary.barcode(query)
        #expect(first.gtin == "0" + digits && first.matches.isEmpty)
        let second = try await diary.barcode(manual)
        #expect(second.matches.first?.name == "Example")
        #expect(StubURLProtocol.requests.count == 2)
        #expect(StubURLProtocol.requests.allSatisfy { $0.url?.path == "/v1/nutrition/foods/barcode" && $0.url?.query == nil })
    }

    @MainActor
    @Test func wrongProductIdentifierFailsWithoutPoisoningTheNextScan() async throws {
        let hit = NutritionCatalogFixtures.barcodeMiss.replacingOccurrences(of: "[]", with: """
        [{"id":"a7e40c6e-bfb4-47eb-ad64-aea61136db03","name":"Example","brand":"","type":"branded","quality":"source_reported"}]
        """)
        let unrelated = hit.replacingOccurrences(of: "00012345678905", with: "04006381333931")
        StubURLProtocol.script([unrelated, hit, hit].map { .init(status: 200, body: Data($0.utf8)) })
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let diary = NutritionDiaryModel(env: env, api: client(), account: try #require(env.auth.accountID), timezone: "Europe/Berlin")
        let query = NutritionBarcodeQuery(barcode: "012345678905", market: "DE")
        await #expect(throws: NutritionInputError.invalidBarcode) { try await diary.barcode(.init(barcode: "12345678905")) }
        #expect(StubURLProtocol.requests.isEmpty)
        await #expect(throws: URLError.self) { try await diary.barcode(query) }
        let fresh = try await diary.barcode(query)
        #expect(fresh.gtin == "00012345678905")
        #expect(StubURLProtocol.requests.count == 2)
        let again = try await diary.barcode(.init(barcode: "0012345678905", market: "DE"))
        #expect(again == fresh)
        #expect(StubURLProtocol.requests.count == 2)
    }

    @MainActor
    @Test func shortEanNeverReusesAnAmbiguousOrTruncatedResult() async throws {
        let hit = NutritionCatalogFixtures.barcodeMiss.replacingOccurrences(of: "00012345678905", with: "00000096385074")
            .replacingOccurrences(of: "[]", with: """
            [{"id":"a7e40c6e-bfb4-47eb-ad64-aea61136db03","name":"Example","brand":"","type":"branded","quality":"source_reported"}]
            """)
        let conflict = hit.replacingOccurrences(of: #""conflicted":false"#, with: #""conflicted":true"#)
        let truncated = hit.replacingOccurrences(of: #""truncated":false"#, with: #""truncated":true"#)
        StubURLProtocol.script([conflict, truncated, hit, hit].map { .init(status: 200, body: Data($0.utf8)) })
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let diary = NutritionDiaryModel(env: env, api: client(), account: try #require(env.auth.accountID), timezone: "Europe/Berlin")
        let scan = NutritionBarcodeQuery(barcode: "96385074")
        let typed = NutritionBarcodeQuery(barcode: "00000096385074")
        #expect(try await diary.barcode(scan).conflicted)
        #expect(try await diary.barcode(typed).truncated)
        let verified = try await diary.barcode(scan)
        #expect(!verified.conflicted && !verified.truncated)
        #expect(try await diary.barcode(typed) == verified)
        #expect(StubURLProtocol.requests.count == 3)
    }

    @MainActor
    @Test func nutritionBarcodeCacheIsMarketScopedAndSkipsMisses() async throws {
        let miss = NutritionCatalogFixtures.barcodeMiss
        let hit = miss.replacingOccurrences(of: "[]", with: """
        [{"id":"a7e40c6e-bfb4-47eb-ad64-aea61136db03","name":"Skyr","brand":"","type":"branded","quality":"source_reported"}]
        """)
        StubURLProtocol.script([miss, hit, hit, hit, hit].map { .init(status: 200, body: Data($0.utf8)) })
        let clock = TestClock()
        let env = AppEnvironment.test(clock: clock, flags: [.nutritionDiaryEnabled: true])
        let account = try #require(env.auth.accountID)
        let model = NutritionDiaryModel(env: env, api: client(), account: account, timezone: "Europe/Berlin")
        let query = NutritionBarcodeQuery(barcode: "012345678905", market: "DE")
        let missing = try await model.barcode(query)
        #expect(missing.matches.isEmpty)
        let match = try await model.barcode(query)
        #expect(match.matches.first?.name == "Skyr")
        _ = try await model.barcode(query)
        #expect(StubURLProtocol.requests.count == 2)
        _ = try await model.barcode(.init(barcode: query.barcode, market: "AT"))
        #expect(StubURLProtocol.requests.count == 3)
        clock.advance(by: .seconds(121))
        _ = try await model.barcode(query)
        #expect(StubURLProtocol.requests.count == 4)
        model.catalogUsageChanged()
        _ = try await model.barcode(query)
        #expect(StubURLProtocol.requests.count == 5)
    }

    @MainActor
    @Test func nutritionReusesFreshReadsAndReloadsAfterInvalidation() async throws {
        let daily = NutritionDiaryFixtures.daily.trimmingCharacters(in: .whitespacesAndNewlines)
        let combined = daily.dropLast() + #","meals":[],"next_offset":null}"#
        let diaryReply = StubURLProtocol.Reply(status: 200, body: Data(combined.utf8))
        let searchReply = StubURLProtocol.Reply(status: 200, body: Data(NutritionCatalogFixtures.search.utf8))
        StubURLProtocol.script([diaryReply, diaryReply, diaryReply, diaryReply, searchReply, searchReply])
        let clock = TestClock()
        let env = AppEnvironment.test(clock: clock, flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let model = NutritionDiaryModel(env: env, api: client(), account: account, timezone: "UTC")
        await model.load()
        #expect(model.daily?.mealCount == 1)
        await model.load()
        #expect(StubURLProtocol.requests.count == 2)
        await model.reload()
        #expect(StubURLProtocol.requests.count == 4)

        let query = NutritionFoodSearch(query: "Hähnchenbrust", language: "de")
        _ = try await model.searchFoods(query)
        _ = try await model.searchFoods(query)
        #expect(StubURLProtocol.requests.count == 5)
        clock.advance(by: .seconds(121))
        _ = try await model.searchFoods(query)
        #expect(StubURLProtocol.requests.count == 6)
    }

    @Test func liveFoodSearchDoesNotAutomaticallyRetryRateLimits() async throws {
        StubURLProtocol.script([.init(status: 429, headers: ["Retry-After": "1"]), .init(status: 200)])
        do {
            _ = try await client().searchNutritionFoods(.init(query: "Apple"))
            Issue.record("Expected the rate limit response")
        } catch let error as APIError {
            #expect(error.status == 429)
        }
        #expect(StubURLProtocol.requests.count == 1)
        #expect(sleeps.waits.isEmpty)
    }

    /// The Train outbox's evidence that a custom exercise is on the platform: the list must carry archived ones
    /// (API.md, `GET /v1/exercises`: archived only with `include_archived=true`).
    @Test func theExerciseListAsksForArchivedOnes() async throws {
        StubURLProtocol.script([.init(status: 200, body: Data("[]".utf8))])
        _ = try await client().exercises()
        #expect(StubURLProtocol.requests.map { $0.url?.path } == ["/v1/exercises"])
        #expect(StubURLProtocol.requests.map { $0.url?.query } == ["include_archived=true"])
    }

    @Test func nutritionCatalogUsesAuthenticatedAPIRoutes() async throws {
        let id = try #require(UUID(uuidString: "a7e40c6e-bfb4-47eb-ad64-aea61136db01"))
        let fixtures = NutritionCatalogFixtures.self
        StubURLProtocol.script([
            .init(status: 200, body: Data(fixtures.search.utf8)),
            .init(status: 200, body: Data(fixtures.barcodeMiss.utf8)),
            .init(status: 200, body: Data(fixtures.detail.utf8)),
            .init(status: 200, body: Data("[\(fixtures.portion)]".utf8)),
        ])
        let api = client()
        let page = try await api.searchNutritionFoods(.init(query: "Hähnchenbrust", language: "de"))
        let barcode = try await api.lookupNutritionBarcode(.init(barcode: "012345678905"))
        let food = try await api.nutritionFood(id: id, language: "de-AT")
        let portions = try await api.nutritionFoodPortions(id: id, language: "en-GB")

        #expect(page.foods.first?.name == "Hähnchenbrust")
        #expect(barcode.gtin == "00012345678905")
        #expect(food.id == id && portions == food.portions)
        let requests = StubURLProtocol.requests
        #expect(requests.map { $0.url?.host } == Array(repeating: "api.test", count: 4))
        #expect(requests.map(\.httpMethod) == ["POST", "POST", "GET", "GET"])
        let foodPath = "/v1/nutrition/foods/\(id.uuidString.lowercased())"
        #expect(requests.map { $0.url?.path } == [
            "/v1/nutrition/foods/search", "/v1/nutrition/foods/barcode", foodPath, foodPath + "/portions",
        ])
        // Search and barcode carry the language in the body; detail and portions ask for theirs (`?language=`, D284),
        // reduced to the two catalog languages.
        #expect(requests.map { $0.url?.query } == [nil, nil, "language=de", "language=en"])
        #expect(requests.prefix(2).allSatisfy { $0.value(forHTTPHeaderField: "Content-Type") == "application/json" })
        #expect(bearers == Array(repeating: "Bearer token-1", count: 4))
    }

    @Test func plusUsesAuthenticatedRoutesAndDecodesTheServerAnswers() async throws {
        StubURLProtocol.script([
            .init(status: 200, body: try Fixture.data("plus_token")),
            .init(status: 200, body: try Fixture.data("plus_sandbox")),
        ])
        let api = client()
        let token = try await api.plusToken()
        let plus = try await api.postPlusTransaction(.init(signedTransaction: "signed"))
        let requests = StubURLProtocol.requests
        #expect(token == (try Fixture.decode(PlusToken.self, "plus_token")))
        #expect(plus == (try Fixture.decode(Plus.self, "plus_sandbox")))
        #expect(requests.map(\.httpMethod) == ["GET", "POST"])
        #expect(requests.map { $0.url?.path } == ["/v1/me/plus/token", "/v1/me/plus/transactions"])
        #expect(bearers == ["Bearer token-1", "Bearer token-1"])
    }

    @Test func unknown404CodeDoesNotHideThePlusSurface() async throws {
        let reply = Data(#"{"error":"test","code":"future_code","request_id":"request-404"}"#.utf8)
        StubURLProtocol.script([.init(status: 404, body: reply), .init(status: 404)])
        let api = client()

        do {
            _ = try await api.plusToken()
            Issue.record("Expected a coded 404")
        } catch {
            #expect(!PlusDelivery.routeUnavailable(error))
            #expect((error as? CodedPlusNotFound)?.requestID == "request-404")
        }

        do {
            _ = try await api.postPlusTransaction(.init(signedTransaction: "signed"))
            Issue.record("Expected a missing route")
        } catch {
            #expect(PlusDelivery.routeUnavailable(error))
        }
    }

    @Test func aPlus404WithAnOddCodeIsCodedAndRecordedAsOther() async throws {
        let status = await APIStatus()
        let reply = Data(#"{"error":"test","code":"Bad Code <x>","request_id":"request-404"}"#.utf8)
        StubURLProtocol.script([.init(status: 404, body: reply)])

        do {
            _ = try await gatedClient(status).plusToken()
            Issue.record("Expected a coded 404")
        } catch {
            #expect(!PlusDelivery.routeUnavailable(error))
            #expect((error as? CodedPlusNotFound)?.requestID == "request-404")
        }
        #expect(await status.failures.map(\.code) == ["other"])
    }

    @MainActor
    @Test(arguments: [false, true])
    func providerAuthorizationStopsBeforeRetryWhenSharingCloses(confirm: Bool) async throws {
        let model = DirectConnectionsModel(directionWear: true)
        model.setAccount("athlete")
        let offer = DirectConnectionOffer(provider: "garmin", provides: ["sleep"], history: "none", accepting: true)
        await model.refresh(DirectConnectionTestAPI(response: .init(connections: [], available: [offer], providers: [])))
        let browser = DirectConnectionTestBrowser()
        let ticket = String(repeating: "a1", count: 16)
        browser.callback = URL(string: "ryft://connect/garmin?status=ok&ticket=\(ticket)")
        let env = AppEnvironment.test()
        env.connectivityMonitor.update(true)
        let transport = client(sleep: { _ in await MainActor.run { env.connectivityMonitor.update(false) } }, status: APIStatus())
        let start = #"{"authorize_url":"https://partner.example/auth","expires_at":"2026-11-24T17:00:00Z"}"#
        var replies: [StubURLProtocol.Reply] = confirm ? [.init(status: 200, body: Data(start.utf8))] : []
        replies += [.init(status: 503), .init(status: 400)]
        StubURLProtocol.script(replies)
        await model.link("garmin", api: transport, browser: browser, now: { .distantPast },
                         isCurrent: { env.connectivity.isOnline })
        #expect(StubURLProtocol.requests.compactMap { $0.url?.lastPathComponent } == (confirm ? ["start", "confirm"] : ["start"]))
        #expect(model.activeProvider == nil && model.actionFailure == nil)
    }

    @MainActor
    @Test func providerStartCannotOutliveItsAccountWhileWaitingForCredentials() async throws {
        let model = DirectConnectionsModel(directionWear: true)
        model.setAccount("first")
        let offer = DirectConnectionOffer(provider: "garmin", provides: ["sleep"], history: "none", accepting: true)
        await model.refresh(DirectConnectionTestAPI(response: .init(connections: [], available: [offer], providers: [])))
        let credentials = HeldCredentials()
        defer { credentials.hold.release() }
        let api = client(credentials: credentials, status: APIStatus())
        StubURLProtocol.script([.init(status: 400)])
        let start = Task {
            await model.link("garmin", api: api, browser: DirectConnectionTestBrowser(), now: { .distantPast })
        }
        try #require(await eventually { credentials.hold.waiting == 1 })
        model.setAccount("second")
        model.setAccount("first")
        credentials.hold.release()
        await start.value
        #expect(StubURLProtocol.requests.isEmpty)
        #expect(model.current == nil && model.activeProvider == nil && model.actionFailure == nil)
    }

    @Test func directConnectionsUseAuthenticatedRoutesAndKeepDisconnectOpen() async throws {
        let catalog = #"{"connections":[],"available":[],"providers":[{"provider":"garmin","availability":"partner_onboarding"}]}"#
        let start = #"{"authorize_url":"https://partner.example/auth","expires_at":"2026-11-24T17:00:00Z"}"#
        let connected = """
        {"provider":"garmin","status":"connected","connected_at":"2026-11-24T15:30:00Z",
         "last_data_at":null,"provides":["sleep"],"history":"none","provider_user_id":null,"permissions":[]}
        """
        let deleted = #"{"status":"disconnected","deregistered":false,"data_deleted":true}"#
        StubURLProtocol.script([catalog, start, connected, deleted].map { .init(status: 200, body: Data($0.utf8)) })
        let api = client()
        #expect(try await api.directConnections().providers.first?.availability == "partner_onboarding")
        #expect(try await api.startDirectConnection("garmin").authorizeUrl.host == "partner.example")
        #expect(try await api.confirmDirectConnection("garmin", ticket: String(repeating: "a1", count: 16)).status == "connected")
        #expect(try await api.deleteDirectConnection("garmin").deregistered == false)

        let root = "/v1/me/connections"
        let provider = root + "/garmin"
        let requests = StubURLProtocol.requests
        #expect(requests.map { $0.url?.path } == [root, provider + "/start", provider + "/confirm", provider])
        #expect(requests.map(\.httpMethod) == ["GET", "POST", "POST", "DELETE"])
        #expect(bearers == Array(repeating: "Bearer token-1", count: 4))
        #expect(APIClient.isOpenBehindInviteGate("DELETE", provider))
        #expect(APIClient.isAppAttestExempt("DELETE", provider))
        #expect(!APIClient.isOpenBehindInviteGate("POST", provider + "/start"))
        #expect(!APIClient.isAppAttestExempt("DELETE", provider + "/other"))
    }

    @Test func unauthorizedRefreshesOnceAndRetries() async throws {
        StubURLProtocol.script([.init(status: 401, headers: ["WWW-Authenticate": #"Bearer realm="ryft", error="invalid_token""#]),
                                .init(status: 200)])
        _ = try await get(client())
        #expect(bearers == ["Bearer token-1", "Bearer token-2"])
        #expect(tokens.refreshes == 1)
        #expect(tokens.rejections == 0)
    }

    @Test func secondUnauthorizedSignsOut() async {
        StubURLProtocol.script([.init(status: 401), .init(status: 401)])
        await #expect {
            try await get(client())
        } throws: { ($0 as? APIError)?.status == 401 }
        #expect(StubURLProtocol.requests.count == 2)
        #expect(tokens.refreshes == 1)
        #expect(tokens.rejections == 1)
    }

    @Test func unavailableWaitsRetryAfterAndNeverSignsOut() async throws {
        StubURLProtocol.script([.init(status: 503, headers: ["Retry-After": "7"]), .init(status: 200)])
        _ = try await get(client())
        #expect(sleeps.waits == [7])
        #expect(tokens.refreshes == 0)
        #expect(tokens.rejections == 0)
        #expect(await APIStatus.shared.retryNotice == nil)
    }

    @MainActor
    @Test(arguments: [false, true])
    func endingAnEarlierWaitPreservesTheCurrentNotice(switchAccount: Bool) async throws {
        let status = APIStatus()
        let first = RequestHold()
        let second = RequestHold()
        defer { first.release(); second.release() }
        StubURLProtocol.script([.init(status: 503, headers: ["Retry-After": "3"]),
                                .init(status: 503, headers: ["Retry-After": "8"]), .init(status: 200), .init(status: 200)])
        let a = client(sleep: { _ in await first.wait() }, status: status)
        let b = client(sleep: { _ in await second.wait() }, status: status)
        let earlier = Task { try await get(a) }
        try #require(await eventually { first.waiting == 1 })
        if switchAccount { status.forgetRequests() }
        let current = Task { try await get(b) }
        try #require(await eventually { second.waiting == 1 })
        let notice = try #require(status.retryNotice)
        first.release()
        if switchAccount {
            await #expect(throws: CancellationError.self) { _ = try await earlier.value }
        } else {
            _ = try await earlier.value
        }
        #expect(status.retryNotice == notice)
        second.release()
        _ = try await current.value
        #expect(status.retryNotice == nil)
        #expect(StubURLProtocol.requests.count == (switchAccount ? 3 : 4))
    }

    @MainActor
    @Test func endingTheLatestWaitRestoresTheEarlierNotice() async throws {
        let status = APIStatus()
        let hold = RequestHold()
        defer { hold.release() }
        let earlier = Task {
            try await status.waitForRetry(seconds: 7, epoch: status.epoch) { _ in await hold.wait() }
        }
        try #require(await eventually { hold.waiting == 1 })
        let notice = try #require(status.retryNotice)
        try await status.waitForRetry(seconds: 2, epoch: status.epoch) { _ in
            #expect(await status.retryNotice != notice)
        }
        #expect(status.retryNotice == notice)
        hold.release()
        try await earlier.value
        #expect(status.retryNotice == nil)
    }

    @MainActor
    @Test func recoveryCancellationAfterBackoffDoesNotLeaveAFalseRetryNotice() async throws {
        let status = APIStatus()
        let hold = RequestHold()
        defer { hold.release() }
        let env = AppEnvironment.test()
        env.recoveryGate = { _ in nil }
        let api = client(sleep: { _ in await hold.wait() }, status: status)
        StubURLProtocol.script([.init(status: 503), .init(status: 200)])
        let save = Task {
            try await APIClient.$recoveryRequestAllowed.withValue({ env.recoveryGate(.data) == nil }) {
                try await api.putWorkoutRPE(id: UUID(), .init(sessionRpe: 5))
            }
        }
        try #require(await eventually { hold.waiting == 1 })
        #expect(status.retryNotice != nil)
        env.recoveryGate = { _ in .gate(.consentRequired) }
        hold.release()
        await #expect(throws: CancellationError.self) { _ = try await save.value }
        #expect(status.retryNotice == nil)
        #expect(StubURLProtocol.requests.count == 1)
    }

    @Test func unavailableGivesUpAfterThreeRetriesWithTheRequestID() async {
        StubURLProtocol.script(Array(repeating: .init(status: 503, headers: ["Retry-After": "120", "X-Request-ID": "rid-503"],
                                                      body: Self.errorBody("request timed out", requestID: "rid-503")),
                                     count: 4))
        await #expect {
            try await get(client())
        } throws: { error in
            let e = error as? APIError
            return e?.status == 503 && e?.requestID == "rid-503"
        }
        #expect(StubURLProtocol.requests.count == 1 + APIClient.maxUnavailableRetries)
        #expect(sleeps.waits == [30, 30, 30]) // Retry-After capped
        #expect(tokens.rejections == 0)
        let latest = await APIStatus.shared.failures.first
        #expect(latest?.status == 503)
        #expect(latest?.requestID == "rid-503")
        #expect(await APIStatus.shared.retryNotice == nil)
    }

    @Test func unavailableWithoutRetryAfterWaitsFiveSeconds() async throws {
        StubURLProtocol.script([.init(status: 503), .init(status: 200)])
        _ = try await get(client())
        #expect(sleeps.waits == [5])
    }

    @Test func rateLimitWaitsAndRetriesOnce() async {
        StubURLProtocol.script([.init(status: 429, headers: ["Retry-After": "2"]),
                                .init(status: 429, headers: ["Retry-After": "2"])])
        await #expect {
            try await get(client())
        } throws: { ($0 as? APIError)?.status == 429 }
        #expect(StubURLProtocol.requests.count == 2)
        #expect(sleeps.waits == [2])
        #expect(tokens.rejections == 0)
    }

    @Test func rateLimitThenSuccess() async throws {
        StubURLProtocol.script([.init(status: 429, headers: ["Retry-After": "1"]), .init(status: 200)])
        _ = try await get(client())
        #expect(sleeps.waits == [1])
    }

    @Test func plainTextRateLimitFromTheEdgeIsHandled() async throws {
        // The per-IP limit answers before any token check, with a text body.
        StubURLProtocol.script([.init(status: 429, headers: ["Retry-After": "3", "Content-Type": "text/plain"],
                                      body: Data("Too Many Requests".utf8)),
                                .init(status: 200)])
        _ = try await get(client())
        #expect(sleeps.waits == [3])
    }

    @Test func plainTextRateLimitTwiceSurfacesTheCalmMessage() async {
        StubURLProtocol.script(Array(repeating: .init(status: 429, headers: ["Retry-After": "1"],
                                                      body: Data("Too Many Requests".utf8)), count: 2))
        await #expect {
            try await get(client())
        } throws: { error in
            (error as? APIError)?.status == 429
                && error.localizedDescription == "Too many requests. Try again in a minute."
        }
    }

    @Test func conflictOnASessionPutReturnsTheServerCopy() async throws {
        let server = try Fixture.data("train_session")
        StubURLProtocol.script([.init(status: 409, headers: ["X-Request-ID": "req-409"], body: server)])
        let local = try Fixture.decode(TrainSession.self, "train_session")
        let result = try await client().putSession(local)
        guard case .conflict(let copy, let requestID) = result else {
            Issue.record("expected .conflict, got \(result)")
            return
        }
        #expect(copy.id == local.id)
        // Kept for Details when the merge rounds run out (O2).
        #expect(requestID == "req-409")
        #expect(StubURLProtocol.requests.first?.httpMethod == "PUT")
        #expect(tokens.rejections == 0)
    }

    @Test func requestsCarryAcceptLanguage() async throws {
        StubURLProtocol.script([.init(status: 200)])
        _ = try await get(client())
        #expect(StubURLProtocol.requests.first?.value(forHTTPHeaderField: "Accept-Language")?.isEmpty == false)
    }

    @Test func appleAuthorizationRetriesA503OnlyOnce() async {
        StubURLProtocol.script(Array(repeating: .init(status: 503, headers: ["Retry-After": "2"]), count: 3))
        await #expect {
            try await client().postAppleAuthorization(code: "c1b2")
        } throws: { ($0 as? APIError)?.status == 503 }
        #expect(StubURLProtocol.requests.count == 2)
        #expect(sleeps.waits == [2])
    }

    @Test func payloadTooLargeIsThrownForSyncToShrink() async {
        // No X-Request-ID header: the ID comes from the body.
        StubURLProtocol.script([.init(status: 413, body: Self.errorBody("request body too large", requestID: "rid-413"))])
        await #expect {
            try await get(client())
        } throws: { error in
            let e = error as? APIError
            return e?.status == 413 && e?.requestID == "rid-413"
        }
        #expect(StubURLProtocol.requests.count == 1)
        #expect(sleeps.waits.isEmpty)
    }

    @Test func detailsCarryStatusAndRequestID() {
        #expect(APIError.http(500, "internal error", requestID: "abc").diagnosticDetails == "HTTP 500 · Request ID abc")
        #expect(APIError.http(404, "").diagnosticDetails == "HTTP 404")
        #expect(APIError.signedOut.diagnosticDetails == nil)
    }

    @Test func errorBodyDecodesRequestID() throws {
        let body = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: Self.errorBody("x", requestID: "r1"))
        #expect(body.requestId == "r1")
        let bare = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: Data(#"{"error":"x"}"#.utf8))
        #expect(bare.requestId == nil)
    }
}

// MARK: - 422 / 409 / 404 / 204 (API.md → Errors)

extension APIClientStatusTests {
    private func put(_ c: APIClient, _ path: String) async throws -> Data {
        try await c.data("PUT", path: path, body: JournalPut(entries: []), base: base)
    }

    @Test func fieldErrorIsInlineNeverRetriedNeverASignOut() async {
        StubURLProtocol.script([.init(status: 422, headers: ["X-Request-ID": "rid-422"],
                                      body: Self.fieldBody("day 2026-09-01 is not editable", requestID: "rid-422"))])
        await #expect {
            try await put(client(), "/v1/journal/2026-09-01")
        } throws: { error in
            let e = error as? APIError
            return e?.isFieldError == true && e?.requestID == "rid-422"
                && e?.localizedDescription == "day 2026-09-01 is not editable"
                && error.diagnosticDetails?.contains("rid-422") == true
        }
        #expect(StubURLProtocol.requests.count == 1)
        #expect(tokens.refreshes == 0 && tokens.rejections == 0)
        #expect(sleeps.waits.isEmpty)
    }

    @Test func takenBehaviorIDIsItsOwnCase() async {
        StubURLProtocol.script([.init(status: 409, body: Self.fieldBody("id taken"))])
        await #expect {
            _ = try await client().createBehavior(BehaviorInput(id: UUID(), name: "Sauna", kind: .yesNo))
        } throws: { ($0 as? APIError)?.isIDTaken == true }
        #expect(StubURLProtocol.requests.count == 1)
    }

    @Test func aKnownRouteThatIsNotDeployedIsNotLive() async {
        StubURLProtocol.script([.init(status: 404, body: Self.fieldBody("not found"))])
        await #expect {
            _ = try await client().behaviors()
        } throws: { error in
            (error as? APIError)?.isNotLive == true && error.isEndpointMissing
        }
        #expect(StubURLProtocol.requests.count == 1 && tokens.rejections == 0)
    }

    @Test func noPlanTodayIsStillNoPlan() async throws {
        StubURLProtocol.script([.init(status: 204, body: Data())])
        #expect(try await client().planToday() == nil)
    }

    private static func fieldBody(_ message: String, requestID: String? = nil) -> Data {
        var json: [String: String] = ["error": message]
        json["request_id"] = requestID
        return (try? JSONSerialization.data(withJSONObject: json)) ?? Data()
    }
}

/// The Beta gates and the account headers (API.md → Errors, Conventions → Device).
extension APIClientStatusTests {
    private func gatedClient(_ status: APIStatus) -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let sleeps = self.sleeps
        return APIClient(session: URLSession(configuration: config), tokens: tokens,
                         sleep: { sleeps.record($0) }, baseURL: base, status: status)
    }

    private static func codeBody(_ code: String, requestID: String = "01a15a69-7142-7a8b-aba2-c099a5fcd1e4") -> Data {
        try! JSONSerialization.data(withJSONObject: ["error": code.replacingOccurrences(of: "_", with: " "),
                                                     "code": code, "request_id": requestID])
    }

    @Test func everyRequestCarriesTheDeviceID() async throws {
        StubURLProtocol.script([.init(status: 200), .init(status: 200)])
        let c = client()
        _ = try await get(c)
        _ = try await c.data("POST", path: "/v1/sync", body: ["a": 1], base: base)
        let ids = StubURLProtocol.requests.map { $0.value(forHTTPHeaderField: "X-RYFT-Device-ID") }
        #expect(ids == Array(repeating: Settings.shared.deviceId.uuidString.lowercased(), count: 2))
    }

    @Test func consentRequiredIsAGateNotASignInProblem() async {
        let status = await APIStatus()
        StubURLProtocol.script([.init(status: 403, body: Self.codeBody("consent_required"))])
        await #expect {
            try await gatedClient(status).data("POST", path: "/v1/sync", body: ["a": 1], base: base)
        } throws: { error in
            let e = error as? APIError
            return e?.gate == .consentRequired && e?.requestID == "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
                && e?.localizedDescription.contains("Log in") == false
        }
        #expect(tokens.refreshes == 0 && tokens.rejections == 0) // never a refresh, never a sign-out
        #expect(await status.gates == [.consentRequired])
        #expect(await !status.inviteBlocked) // reads keep working
        #expect(await status.failures.first?.code == "consent_required")
    }

    @MainActor
    @Test func hydrationConsentRefusalCanBeDeferredWithoutChangingTheError() async {
        let status = APIStatus()
        var refusals: [APIErrorCode] = []
        status.onGate = { code, refused in
            if refused { refusals.append(code) }
        }
        let reply = StubURLProtocol.Reply(status: 403, body: Self.codeBody("consent_required"))
        StubURLProtocol.script([reply, reply])
        let client = gatedClient(status)
        let path = "/v1/hydration/logs"
        let requestID = "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
        let isExpectedError: (Error) -> Bool = { error in
            let error = error as? APIError
            return error?.status == 403 && error?.gate == .consentRequired && error?.requestID == requestID
        }

        await #expect {
            try await APIClient.$deferredConsentGate.withValue(true) {
                try await client.data("POST", path: path, body: ["a": 1], base: base)
            }
        } throws: { isExpectedError($0) }
        #expect(status.gates.isEmpty)
        #expect(refusals.isEmpty)
        #expect(status.failures.map(\.code) == ["consent_required"])

        await #expect {
            try await client.data("POST", path: path, body: ["a": 1], base: base)
        } throws: { isExpectedError($0) }
        #expect(status.gates == [.consentRequired])
        #expect(refusals == [.consentRequired])
        #expect(status.failures.map(\.code) == ["consent_required", "consent_required"])
    }

    @Test func everyAnsweredRequestIsLoggedForSyncDetails() async throws {
        let status = await APIStatus()
        StubURLProtocol.script([.init(status: 200, headers: ["X-Request-ID": "rid-ok"]),
                                .init(status: 403, body: Self.codeBody("consent_required"))])
        _ = try await gatedClient(status).data("GET", path: "/v1/me", body: Optional<Int>.none, base: base)
        _ = try? await gatedClient(status).data("POST", path: "/v1/sync", body: ["a": 1], base: base)
        let requests = await status.requests
        #expect(requests.map(\.status) == [403, 200]) // newest first
        #expect(requests.last?.requestID == "rid-ok" && requests.last?.path == "/v1/me")
        #expect(requests.first?.code == "consent_required")
        #expect(await status.failures.count == 1) // the served one isn't a failure
    }

    @Test func theRequestLogKeepsTheNewestTwenty() async {
        let status = await APIStatus()
        for i in 0..<25 {
            await status.served(.init(date: .now, method: "GET", path: "/v1/days/\(i)", status: 200, requestID: nil))
        }
        let requests = await status.requests
        let limit = await APIStatus.maxFailures
        #expect(requests.count == limit)
        #expect(requests.first?.path == "/v1/days/24")
    }

    @MainActor
    @Test func maintenanceNeverRetriesInsideTheTransportOrAdvancesTheQueue() async throws {
        let status = APIStatus()
        let api = client(status: status)
        let json = Data(#"{"code":"maintenance","state":"paused","scope":"training","error":"test"}"#.utf8)
        StubURLProtocol.script([.init(status: 503, headers: ["Retry-After": "300"], body: json)])
        for id in ["one", "two"] {
            do {
                _ = try await api.data("PUT", path: "/v1/sessions/" + id, body: 1)
                Issue.record("Expected a suspended write")
            } catch is CancellationError {}
        }
        #expect(StubURLProtocol.requests.count == 1)
        #expect(status.failures.isEmpty && sleeps.waits.isEmpty)
        #expect(status.controls.record.waits[.training]?.paused == true)
    }

    @Test func inviteRequiredStopsEverythingButOnboarding() async throws {
        let status = await APIStatus()
        StubURLProtocol.script([.init(status: 403, body: Self.codeBody("invite_required")), .init(status: 200)])
        let c = gatedClient(status)
        await #expect { try await c.data("GET", path: "/v1/days/2026-10-21", body: Optional<Int>.none, base: base) }
            throws: { ($0 as? APIError)?.gate == .inviteRequired }
        #expect(await status.inviteBlocked)
        // Behind the gate the next read isn't sent at all…
        await #expect { try await c.data("GET", path: "/v1/insights", body: Optional<Int>.none, base: base) }
            throws: { ($0 as? APIError)?.gate == .inviteRequired }
        #expect(StubURLProtocol.requests.count == 1)
        // …but onboarding's calls are.
        _ = try await c.data("GET", path: "/v1/me/sync", body: Optional<Int>.none, base: base)
        #expect(StubURLProtocol.requests.count == 2)
        await status.resolved(.inviteRequired)
        #expect(await !status.inviteBlocked)
        #expect(await status.gates.isEmpty)
    }

    @Test func aWarnModeHeaderReportsTheGateOnAServedRequest() async throws {
        let status = await APIStatus()
        StubURLProtocol.script([.init(status: 200, headers: ["X-RYFT-Gate": "invite_required, consent_required"])])
        _ = try await gatedClient(status).data("POST", path: "/v1/sync", body: ["a": 1], base: base)
        #expect(await status.gates == [.inviteRequired, .consentRequired])
        #expect(await !status.inviteBlocked) // a warning blocks nothing
    }

    @Test func aForbiddenWithoutCodeIsAPermissionMessage() async {
        StubURLProtocol.script([.init(status: 403, body: Self.errorBody("built-in plan"))])
        await #expect {
            try await get(client())
        } throws: { error in
            let e = error as? APIError
            return e?.status == 403 && e?.gate == nil
                && e?.localizedDescription == String(localized: "This is built into RYFT and can't be changed.")
        }
        #expect(tokens.rejections == 0)
    }

    @Test func statusMatrixMessages() {
        func text(_ e: APIError) -> String { e.localizedDescription }
        let unauthorized = text(.http(401, ""))
        let invite = text(.http(403, "", code: .inviteRequired))
        let consent = text(.http(403, "", code: .consentRequired))
        let forbidden = text(.http(403, ""))
        // Each status says its own thing; only a 401 asks to log in again.
        #expect(Set([unauthorized, invite, consent, forbidden]).count == 4)
        #expect(unauthorized.contains("Log in"))
        #expect(![invite, consent, forbidden].contains { $0.contains("Log in") })
        #expect(text(.http(429, "")) != text(.http(503, "")))
        #expect(APIError.http(403, "", code: .consentRequired).gate == .consentRequired)
        #expect(APIError.http(409, "", code: .consentRequired).gate == nil) // only a 403 is a gate
    }

    @Test func detailsCarryStatusCodeAndTheRequestIDAsSent() {
        let id = "01a15a69-7142-7a8b-aba2-c099a5fcd1e4"
        let details = APIError.http(403, "", requestID: id, code: .consentRequired).diagnosticDetails
        #expect(details?.contains("HTTP 403") == true && details?.contains("consent_required") == true)
        #expect(details?.hasSuffix(id) == true) // exactly as received: support searches for it
        #expect(APIError.http(500, "").diagnosticDetails == "HTTP 500")
    }

    @Test func openRoutesBehindTheInviteGate() {
        #expect(APIClient.isOpenBehindInviteGate("GET", "/v1/me"))
        #expect(APIClient.isOpenBehindInviteGate("POST", "/v1/me/consent"))
        #expect(APIClient.isOpenBehindInviteGate("GET", "/v1/config?x=1"))
        #expect(!APIClient.isOpenBehindInviteGate("PATCH", "/v1/me"))
        #expect(!APIClient.isOpenBehindInviteGate("POST", "/v1/sync"))
    }
}

/// Never answers, so a test can cancel the task that waits for it.
final class HangingURLProtocol: URLProtocol {
    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {}
    override func stopLoading() {}
}

@Suite("T0: APIClient cancellation")
struct APIClientCancellationTests {
    /// What `.refreshable` does to the task awaiting a request: `URLSession` throws `URLError.cancelled`, and
    /// `APIClient.perform` rethrows it as `CancellationError`, so nothing downstream mistakes it for a failure.
    @Test func aCancelledTaskThrowsCancellationError() async {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [HangingURLProtocol.self]
        let client = APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                               baseURL: URL(string: "https://api.test")!, status: await APIStatus())
        let task = Task { () -> Error? in
            do {
                _ = try await client.data("GET", path: "/v1/me", body: Optional<Int>.none)
                return nil
            } catch { return error }
        }
        try? await Task.sleep(for: .milliseconds(200))
        task.cancel()
        let error = await task.value

        #expect(error is CancellationError, "got \(String(describing: error))")
        #expect(FailureKind.of(error ?? APIError.notConfigured) == .cancelled)
    }
}

/// One retry layer for reads (ADR 0001): a scheduled read makes one attempt.
extension APIClientStatusTests {
    @Test func aScheduledReadMakesOneAttemptAndKeepsRetryAfter() async {
        StubURLProtocol.script([.init(status: 429, headers: ["Retry-After": "7"], body: Data("slow down".utf8)),
                                .init(status: 200)])
        let c = client()
        do {
            _ = try await APIClient.$singleAttempt.withValue(true) { try await get(c) }
            Issue.record("expected a 429")
        } catch {
            #expect((error as? APIError)?.status == 429 && (error as? APIError)?.retryAfter == 7)
            #expect(FailureKind.of(error) == .transient)
        }
        #expect(StubURLProtocol.requests.count == 1 && sleeps.waits.isEmpty)
    }

    @Test func aScheduledReadDoesNotWaitOutA503() async {
        let status = await APIStatus()
        StubURLProtocol.script([.init(status: 503, headers: ["Retry-After": "2"],
                                      body: Self.errorBody("request timed out", requestID: "rid-503"))])
        let c = gatedClient(status)
        do {
            _ = try await APIClient.$singleAttempt.withValue(true) {
                try await c.data("GET", path: "/v1/me", body: Optional<Int>.none, base: base)
            }
            Issue.record("expected a 503")
        } catch {
            #expect((error as? APIError)?.requestID == "rid-503" && (error as? APIError)?.retryAfter == 2)
        }
        #expect(StubURLProtocol.requests.count == 1 && sleeps.waits.isEmpty)
        #expect(await status.retryNotice == nil)
        #expect(await status.requests.first?.durationMs != nil)
    }
}

/// Fails every request as a timeout would.
final class TimingOutURLProtocol: URLProtocol {
    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { client?.urlProtocol(self, didFailWithError: URLError(.timedOut)) }
    override func stopLoading() {}
}

@Suite("APIClient transport failures")
struct APIClientTransportTests {
    /// Criterion 12: a request without an answer is recorded, with its duration and the URLError's name.
    @Test func aRequestWithoutAnAnswerIsRecorded() async {
        let status = await APIStatus()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [TimingOutURLProtocol.self]
        let client = APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                               baseURL: URL(string: "https://api.test")!, status: status)
        do {
            _ = try await client.data("GET", path: "/v1/days?from=a&to=b", body: Optional<Int>.none)
            Issue.record("expected a timeout")
        } catch {
            #expect(FailureKind.of(error) == .transient)
        }
        let request = await status.requests.first
        #expect(request?.status == 0 && request?.transport == "timedOut" && request?.durationMs != nil)
        #expect(request?.path == "/v1/days?from=a&to=b")
        #expect(await status.failures.count == 1)
    }
}

@Suite("Read retry policy")
struct RetryPolicyTests {
    private let top: (ClosedRange<Double>) -> Double = { $0.upperBound }
    private let bottom: (ClosedRange<Double>) -> Double = { $0.lowerBound }

    @Test func classification() {
        let rows: [(Error, FailureKind)] = [
            (CancellationError(), .cancelled),
            (APIError.transport(URLError(.cancelled)), .cancelled),
            (URLError(.cancelled), .cancelled),
            (APIError.transport(URLError(.timedOut)), .transient),
            (APIError.transport(URLError(.notConnectedToInternet)), .transient),
            (URLError(.networkConnectionLost), .transient),
            (APIError.http(408, ""), .transient),
            (APIError.http(429, ""), .transient),
            (APIError.http(500, ""), .transient),
            (APIError.http(503, ""), .transient),
            (APIError.http(501, ""), .other),
            (APIError.http(401, ""), .signedOut),
            (APIError.signedOut, .signedOut),
            (APIError.http(403, "", code: .inviteRequired), .gate),
            (APIError.http(403, "", code: .consentRequired), .gate),
            (APIError.http(403, ""), .other),
            (APIError.http(404, ""), .other),
            (APIError.http(422, ""), .other),
            (APIError.notConfigured, .other),
            (DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "")), .other),
        ]
        for (error, kind) in rows { #expect(FailureKind.of(error) == kind, "\(error)") }
        #expect(FailureKind.signedOut.isActionable && FailureKind.gate.isActionable && !FailureKind.transient.isActionable)
    }

    @Test func backoffIsFullJitterWithinItsBounds() {
        let p = RetryPolicy.foreground
        let error = APIError.http(503, "")
        #expect(p.delay(before: 1, after: error, random: top) == .seconds(1))
        #expect(p.delay(before: 2, after: error, random: top) == .seconds(2))
        #expect(p.delay(before: 1, after: error, random: bottom) == .zero)
        #expect(p.delay(before: 3, after: error, random: top) == nil)   // two retries at most
        #expect(RetryPolicy.background.delay(before: 2, after: error, random: top) == nil)
    }

    @Test func retryAfterIsHonouredUpToTheCap() {
        let p = RetryPolicy.foreground
        #expect(p.delay(before: 1, after: APIError.http(429, "", retryAfter: 3), random: bottom) == .seconds(3))
        #expect(p.delay(before: 1, after: APIError.http(429, ""), random: bottom) == .seconds(1))   // 429 without: 1 s
        #expect(p.delay(before: 2, after: APIError.http(503, "", retryAfter: 1), random: top) == .seconds(2))
        #expect(p.delay(before: 1, after: APIError.http(503, "", retryAfter: 7), random: bottom) == nil)
        #expect(RetryPolicy.background.delay(before: 1, after: APIError.http(503, "", retryAfter: 3), random: bottom) == nil)
    }

    @Test func onlyTransientFailuresRetry() {
        let p = RetryPolicy.foreground
        for error: Error in [APIError.http(404, ""), APIError.http(401, ""), CancellationError(),
                             APIError.http(403, "", code: .consentRequired)] {
            #expect(p.delay(before: 1, after: error, random: top) == nil, "\(error)")
        }
    }
}

/// Ends every request as a cancelled task's does.
final class CancellingURLProtocol: URLProtocol {
    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { client?.urlProtocol(self, didFailWithError: URLError(.cancelled)) }
    override func stopLoading() {}
}

/// Answers 200 with a request ID and a body no model decodes from.
final class UnreadableAnswerURLProtocol: URLProtocol {
    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1",
                                       headerFields: ["X-Request-ID": "rid-200"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(#"{"unexpected":true}"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@Suite("APIClient: cancellation, unreadable answers, redaction")
struct APIClientReviewFixTests {
    private func client(_ protocolClass: URLProtocol.Type, _ status: APIStatus) -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [protocolClass]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test")!, status: status)
    }

    /// Nit 10: a cancelled request isn't a warning and takes none of the report's 20 slots.
    @Test func aCancelledRequestTakesNoSlot() async {
        let status = await APIStatus()
        await #expect(throws: CancellationError.self) {
            _ = try await client(CancellingURLProtocol.self, status).data("GET", path: "/v1/me", body: Optional<Int>.none)
        }
        #expect(await status.requests.isEmpty)
        #expect(await status.failures.isEmpty)
        #expect(await status.cancelledCount == 1)
    }

    /// Nit 9: a 200 this build can't decode keeps its status and request ID (not retried: `.other`).
    @Test func anUnreadableAnswerKeepsItsStatusAndRequestID() async {
        let status = await APIStatus()
        do {
            _ = try await client(UnreadableAnswerURLProtocol.self, status).me()
            Issue.record("expected a decoding failure")
        } catch {
            let api = error as? APIError
            #expect(api?.status == 200 && api?.requestID == "rid-200")
            #expect(FailureKind.of(error) == .other)
            let recorded = ResourceError(error, kind: FailureKind.of(error), attempts: 1, at: .now)
            #expect(recorded.status == 200 && recorded.requestID == "rid-200")
        }
    }

    /// Security should-fix 2: no query, no IDs; day segments stay.
    @Test func pathsAreRedacted() {
        #expect(redactedPath("/v1/sleep/plan?wake=06:30") == "/v1/sleep/plan")
        #expect(redactedPath("/v1/devices/3F2504E0-4F89-41D3-9A0C-0305E82C3301/push") == "/v1/devices/{id}/push")
        #expect(redactedPath("/v1/sessions/3f2504e0-4f89-41d3-9a0c-0305e82c3301/complete") == "/v1/sessions/{id}/complete")
        #expect(redactedPath("/v1/days/2026-10-21") == "/v1/days/2026-10-21")
        #expect(redactedPath("/v1/days?from=2026-07-24&to=2026-10-21") == "/v1/days")
        #expect(redactedPath("/v1/me#x") == "/v1/me")
    }

    /// Security review S-1 (consent agree lag design.md §6.5): the signposts' route is a template, no day either.
    @Test func signpostRoutesHaveNoDays() {
        #expect(signpostRoute("/v1/journal/2026-11-22") == "/v1/journal/{day}")
        #expect(signpostRoute("/v1/days/2026-10-21?tz=Europe/Berlin") == "/v1/days/{day}")
        #expect(signpostRoute("/v1/sessions/3f2504e0-4f89-41d3-9a0c-0305e82c3301/complete") == "/v1/sessions/{id}/complete")
        #expect(signpostRoute("/v1/days?from=2026-07-24&to=2026-10-21") == "/v1/days")
        #expect(signpostRoute("/v1/me/consent") == "/v1/me/consent")
        // Only a whole day: a version or a name that looks a little like one stays.
        #expect(signpostRoute("/v1/plans/2026-11") == "/v1/plans/2026-11")
        #expect(signpostRoute("/v1/x/2026-11-22a") == "/v1/x/2026-11-22a")
        // Sync details and Copy diagnostics still show the day.
        #expect(redactedPath("/v1/journal/2026-11-22") == "/v1/journal/2026-11-22")
    }
}
