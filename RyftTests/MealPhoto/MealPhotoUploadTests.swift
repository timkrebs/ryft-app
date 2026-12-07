import Foundation
import Synchronization
import Testing
@testable import Ryft

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MealPhotoUploadTests {
    nonisolated private static let requestID = "00000000-0000-7000-8000-000000000412"
    private static let revision = "synthetic-revision"

    @Test(arguments: ["ready", "no_food", "failed_timeout", "expired"])
    func returnsTheDraftWithoutRetrying(fixture: String) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_\(fixture)")
        let rig = Rig([.draft(draft)])
        assertOutcome(await rig.run(), .draft(draft))
        await rig.expectSends(at: [.zero])
    }

    @Test(arguments: [5, nil] as [Int?])
    func retriesAfterFiveSecondsWithTheSameBytes(retryAfter: Int?) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let rig = Rig([.http(503, retryAfter: retryAfter), .draft(draft)])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(5, 45)
        rig.clock.advance(by: .seconds(5))
        assertOutcome(await task.value, .draft(draft))
        await rig.expectSends(at: [.zero, .seconds(5)])
    }

    @Test(arguments: [0, -3])
    func shortRetryAfterStillWaitsOneSecond(retryAfter: Int) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let rig = Rig([.http(503, retryAfter: retryAfter), .draft(draft)])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        let waitsBeforeRetry = await eventually { rig.uploadClock.requestedSleeps.contains(.seconds(1)) }
        try #require(waitsBeforeRetry)
        try await rig.waitForSleeps(1, 45)
        await rig.expectSends(at: [.zero])
        rig.clock.advance(by: .seconds(1))
        assertOutcome(await task.value, .draft(draft))
        await rig.expectSends(at: [.zero, .seconds(1)])
    }

    @Test func repeated503sStopBeforeTheWindowCloses() async throws {
        let rig = Rig(Array(repeating: .http(503, retryAfter: 10), count: 5))
        let task = Task { await rig.run() }
        defer { task.cancel() }
        for due in [10, 20, 30, 40] {
            try await rig.waitForSleeps(Double(due), 45)
            rig.clock.advance(by: .seconds(10))
        }
        assertOutcome(await task.value, .unavailable(.windowClosed, requestID: Self.requestID))
        await rig.expectSends(at: [0, 10, 20, 30, 40].map { .seconds($0) })
    }

    @Test(arguments: [60, 120])
    func longRetryAfterClosesTheSwitchWithoutWaiting(delay: Int) async {
        let rig = Rig([.http(503, retryAfter: delay)])
        assertOutcome(await rig.run(), .unavailable(.switchClosed, requestID: Self.requestID))
        #expect(!rig.uploadClock.requestedSleeps.contains(.seconds(delay)))
        await rig.expectSends(at: [.zero])
    }

    @Test func retryAfterThatReachesTheDeadlineDoesNotSend() async throws {
        let rig = Rig([.http(503, retryAfter: 1, after: .seconds(44))])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(44, 45)
        rig.clock.advance(by: .seconds(44))
        assertOutcome(await task.value, .unavailable(.windowClosed, requestID: Self.requestID))
        await rig.expectSends(at: [.zero])
    }

    @Test func openConnectionIsAbandonedAndCancelledAt45Seconds() async throws {
        let rig = Rig([.hang])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(45, 600)
        rig.clock.advance(by: .seconds(45))
        assertOutcome(await task.value, .unavailable(.abandoned, requestID: nil))
        #expect(await rig.transport.cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test(arguments: [false, true])
    func anAbandonedUploadDiscardsItsLateDraft(deadlineWins: Bool) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let rig = Rig([.lateDraft(draft)], holdDeadline: !deadlineWins)
        let task = Task { await rig.run() }
        defer { task.cancel() }
        if deadlineWins {
            try await rig.waitForSleeps(45, 600)
            rig.clock.advance(by: .seconds(45))
        } else {
            try await rig.waitForSleeps(600)
            rig.clock.advance(by: .seconds(600))
        }

        assertOutcome(await task.value, .unavailable(.abandoned, requestID: nil))
        let discarded = await eventually { rig.transport.discardedOnly(draft.id) }
        #expect(discarded)
        await rig.expectSends(at: [.zero])
    }

    @Test(arguments: [URLError.Code.networkConnectionLost, .timedOut, .notConnectedToInternet,
                      .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed])
    func droppedConnectionResendsAfterOneSecond(code: URLError.Code) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let rig = Rig([.failure(.transport(URLError(code)), after: .seconds(3)), .draft(draft)])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(3, 45)
        rig.clock.advance(by: .seconds(3))
        try await rig.waitForSleeps(4, 45)
        rig.clock.advance(by: .seconds(1))
        assertOutcome(await task.value, .draft(draft))
        await rig.expectSends(at: [.zero, .seconds(4)])
    }

    @Test func dropTooCloseToTheDeadlineCannotResend() async throws {
        let rig = Rig([.failure(.transport(URLError(.networkConnectionLost)), after: .milliseconds(44500))])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(44.5, 45)
        rig.clock.advance(by: .milliseconds(44500))
        assertOutcome(await task.value, .unavailable(.windowClosed, requestID: nil))
        await rig.expectSends(at: [.zero])
    }

    @Test(arguments: [URLError.Code.dataNotAllowed, .internationalRoamingOff])
    func offlineErrorsDoNotResend(code: URLError.Code) async {
        let rig = Rig([.failure(.transport(URLError(code)))])
        assertOutcome(await rig.run(), .offline)
        await rig.expectSends(at: [.zero])
    }

    @Test func tlsErrorDoesNotResend() async {
        let rig = Rig([.failure(.transport(URLError(.serverCertificateUntrusted)))])
        assertOutcome(await rig.run(), .unavailable(.serverError, requestID: nil))
        await rig.expectSends(at: [.zero])
    }

    @Test func tokenWaitDoesNotStartTheWindow() async throws {
        let rig = Rig([.hang], tokenWait: .seconds(6))
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(6)
        await rig.expectSends(at: [])
        rig.clock.advance(by: .seconds(6))
        try await rig.waitForSleeps(51, 606)
        rig.clock.advance(by: .seconds(45))
        assertOutcome(await task.value, .unavailable(.abandoned, requestID: nil))
        #expect(await rig.transport.cancelled)
        await rig.expectSends(at: [.seconds(6)])
    }

    @Test func appAttestCanResendWithTheSameBodyBeforeTheOriginalDeadline() async throws {
        let rig = Rig([.renewAppAttest(after: .seconds(44), then: .hang)], tokenWait: .seconds(6))
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(6)
        rig.clock.advance(by: .seconds(6))
        try await rig.waitForSleeps(50, 51)
        rig.clock.advance(by: .seconds(44))
        try await rig.waitForSleeps(51, 650)
        rig.clock.advance(by: .seconds(1))
        assertOutcome(await task.value, .unavailable(.abandoned, requestID: nil))
        await rig.expectSends(at: [.seconds(6), .seconds(50)])
    }

    @Test(arguments: [45, 46])
    func beforeAttemptRefusesAppAttestResendsAtOrAfterTheDeadline(renewal: Int) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        // Give the renewal hook the first chance to close the window. The race itself is covered by the hang test.
        let rig = Rig([.renewAppAttest(after: .seconds(renewal), then: .draft(draft))], holdDeadline: true)
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(Double(renewal))
        rig.clock.advance(by: .seconds(renewal))
        assertOutcome(await task.value, .unavailable(.windowClosed, requestID: nil))
        await rig.expectSends(at: [.zero])
    }

    struct HTTPCase: CustomTestStringConvertible {
        let testDescription: String
        let error: APIError
        let expected: MealPhotoUploadOutcome

        init(_ status: Int, _ code: APIErrorCode? = nil, retryAfter: Int? = nil,
             outcome: (String) -> MealPhotoUploadOutcome) {
            let id = MealPhotoUploadTests.requestID
            testDescription = "\(status) \(code?.rawValue ?? "without code")"
            error = .http(status, "", requestID: id, code: code, retryAfter: retryAfter)
            expected = outcome(id)
        }

        init(failure status: Int, _ code: APIErrorCode? = nil) {
            self.init(status, code) { .failed(.http(status, "", requestID: $0, code: code)) }
        }
    }

    @Test(arguments: [
        HTTPCase(403, .appAttestRequired) { .unavailable(.appAttest, requestID: $0) },
        HTTPCase(403, .aiConsentRequired) { .gate(.aiConsent, requestID: $0) },
        HTTPCase(403, .consentRequired) { .gate(.healthConsent, requestID: $0) },
        HTTPCase(403, .plusRequired) { .gate(.plus, requestID: $0) },
        HTTPCase(403, .inviteRequired) { .gate(.invite, requestID: $0) },
        HTTPCase(failure: 403),
        HTTPCase(failure: 403, .imageUnsupported),
        HTTPCase(409, .consentChanged) { .gate(.consentChanged, requestID: $0) },
        HTTPCase(failure: 409),
        HTTPCase(failure: 409, .recognitionNotOpen),
        HTTPCase(422, .imageUnsupported) { .imageUnsupported(requestID: $0) },
        HTTPCase(failure: 422),
        HTTPCase(failure: 422, .appAttestInvalid),
        HTTPCase(429, .recognitionQuota, retryAfter: 120) { .quotaUsedUp(retryAfter: 120, requestID: $0) },
        HTTPCase(429, retryAfter: 10) { .unavailable(.rateLimited, requestID: $0) },
        HTTPCase(404) { _ in .featureOff },
        HTTPCase(failure: 404, .plusRequired),
        HTTPCase(405) { _ in .featureOff },
        HTTPCase(501) { _ in .featureOff },
        HTTPCase(500) { .unavailable(.serverError, requestID: $0) },
        HTTPCase(502) { .unavailable(.serverError, requestID: $0) },
        HTTPCase(504) { .unavailable(.serverError, requestID: $0) },
        HTTPCase(401) { _ in .signedOut },
        HTTPCase(failure: 400),
        HTTPCase(failure: 413),
        HTTPCase(failure: 201)
    ])
    func terminalHTTPAnswersNeverResend(_ row: HTTPCase) async {
        let rig = Rig([.failure(row.error)])
        assertOutcome(await rig.run(), row.expected)
        await rig.expectSends(at: [.zero])
    }

    @Test func signedOutBeforeTheFirstSendDoesNotStartAWindow() async {
        let rig = Rig([.failureBeforeSend(.signedOut)])
        assertOutcome(await rig.run(), .signedOut)
        #expect(rig.uploadClock.requestedSleeps.isEmpty)
        await rig.expectSends(at: [])
    }

    @Test func liveTransportReturnsCancelledWhenTheFinal401WipesTheEpoch() async {
        let body = Data("synthetic-body".utf8)
        let host = "unauthorized.test"
        MealPhotoReplyProtocol.reset(host)
        let status = APIStatus()
        let tokens = WipingMealPhotoTokens(status: status)
        let client = liveClient(host: host, status: status, tokens: tokens)
        let transport = LiveMealPhotoTransport(api: client, epochSource: { @MainActor in status.epoch })
        let upload = MealPhotoUpload(transport: transport, clock: TestClock())
        assertOutcome(await upload.run(body: body), .cancelled)
        #expect(status.epoch == 1)
        #expect(MealPhotoReplyProtocol.bodies(host) == [body, body])
    }

    @Test func healthConsentWithdrawalStopsTheNextPhotoAttempt() async throws {
        let account = try PlusRig(kit: MockStoreKitClient())
        let env = account.env
        let flags = try #require(env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        flags.overrides[.nutritionRecognition] = true
        flags.plus = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["nutrition.photo": false])
        var user = account.user(plus: nil)
        user.birthYear = 1990
        user.aiConsents = MealPhotoConsentModelTests.user(.granted, revision: "granted").aiConsents
        account.state.repository.store(user: user)
        let allowsCapture: MealPhotoFlowModel.SendGate = { [user] in
            MealPhotoAvailability.allowsCapture(env: env, user: user)
        }

        #expect(!allowsCapture())
        let onboarding = OnboardingCoordinator(state: account.state, apiStatus: APIStatus()) {}
        env.mealPhotoGate = { onboarding.uploadGate(for: .mealPhoto) }
        #expect(!allowsCapture())
        let now = env.clock.now()
        let policyVersion = try #require(user.consent?.policyVersion)
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: policyVersion)
        env.consent.isProtectedDataAvailable = { true }
        env.consent.received(config, at: now, binding: AccountBinding(env))
        #expect(allowsCapture())

        let rig = Rig([.http(503, retryAfter: 5), .draft(MockMealPhoto.ready)])
        let task = Task { await rig.upload.run(body: rig.body, canSend: allowsCapture) }
        defer { task.cancel() }
        try await rig.waitForSleeps(5, 45)
        env.mealPhotoGate = { nil }
        env.consent.withdrawalRequestStarted()
        defer { env.consent.withdrawalRequestEnded() }
        rig.clock.advance(by: .seconds(5))

        assertOutcome(await task.value, .cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test func imagePostFailsFastAndRechecksTheGateBeforeResending() async throws {
        let host = "offline-photo.test"
        MealPhotoReplyProtocol.reset(host)
        OfflineMealPhotoProtocol.reset()
        let foreground = try #require(APIClient.defaultConfiguration.copy() as? URLSessionConfiguration)
        foreground.protocolClasses = [MealPhotoReplyProtocol.self]
        let foregroundSession = URLSession(configuration: foreground)
        let image = APIClient.mealRecognitionImageConfiguration
        image.protocolClasses = [OfflineMealPhotoProtocol.self]
        let imageSession = URLSession(configuration: image)
        defer {
            foregroundSession.invalidateAndCancel()
            imageSession.invalidateAndCancel()
        }
        #expect(!imageSession.configuration.waitsForConnectivity)
        #expect(imageSession.configuration.urlCache == nil)
        #expect(imageSession.configuration.timeoutIntervalForRequest == 45)

        let status = APIStatus()
        let client = APIClient(session: foregroundSession, mealRecognitionImageSession: imageSession,
                               tokens: FakeTokens(), baseURL: URL(string: "https://\(host)")!, status: status)
        let transport = LiveMealPhotoTransport(api: client, epochSource: { @MainActor in status.epoch })
        let clock = TestClock()
        let upload = MealPhotoUpload(transport: transport, clock: clock)
        let body = try Fixture.data("meal_recognition_image_post")
        var gateOpen = true
        var gateChecks = 0
        let task = Task {
            await upload.run(body: body) {
                gateChecks += 1
                return gateOpen
            }
        }
        defer { task.cancel() }
        let retry = clock.now().addingTimeInterval(1)
        let waiting = await eventually(timeout: .seconds(5)) { clock.pendingDeadlines.contains(retry) }
        #expect(waiting)
        gateOpen = false
        if waiting { clock.advance(by: .seconds(1)) } else { task.cancel() }

        assertOutcome(await task.value, .cancelled)
        #expect(gateChecks == 2)
        #expect(MealPhotoReplyProtocol.bodies(host).isEmpty)
        #expect(OfflineMealPhotoProtocol.requests == ["POST /v1/nutrition/recognition/image"])
    }

    @Test(arguments: ["not-found.test", "coded-not-found.test"])
    func liveTransportTreatsA404AsFeatureOff(host: String) async {
        let body = Data("synthetic-body".utf8)
        MealPhotoReplyProtocol.reset(host)
        let status = APIStatus()
        let client = liveClient(host: host, status: status, tokens: WipingMealPhotoTokens(status: status))
        let transport = LiveMealPhotoTransport(api: client, epochSource: { @MainActor in status.epoch })
        let upload = MealPhotoUpload(transport: transport, clock: TestClock())
        assertOutcome(await upload.run(body: body), .featureOff)
        #expect(MealPhotoReplyProtocol.bodies(host) == [body])
    }

    private func liveClient(host: String, status: APIStatus, tokens: AccessTokenProvider) -> APIClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MealPhotoReplyProtocol.self]
        return APIClient(session: URLSession(configuration: configuration), tokens: tokens,
                         baseURL: URL(string: "https://\(host)")!, status: status)
    }

    @Test func cancelDuringAnOpenConnectionStopsTheTransport() async throws {
        let rig = Rig([.hang])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(45, 600)
        task.cancel()
        assertOutcome(await task.value, .cancelled)
        #expect(await rig.transport.cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test func cancelDuringRetryAfterPreventsTheResend() async throws {
        let rig = Rig([.http(503, retryAfter: 5)])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(5, 45)
        task.cancel()
        assertOutcome(await task.value, .cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test func accountChangeDuringRetryAfterPreventsTheResend() async throws {
        let rig = Rig([.http(503, retryAfter: 5)])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(5, 45)
        await rig.transport.changeAccount()
        rig.clock.advance(by: .seconds(5))
        assertOutcome(await task.value, .cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test func accountChangeBeforeTheReplyDropsTheDraft() async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let rig = Rig([.draft(draft, after: .seconds(3))])
        let task = Task { await rig.run() }
        defer { task.cancel() }
        try await rig.waitForSleeps(3, 45)
        await rig.transport.changeAccount()
        rig.clock.advance(by: .seconds(3))
        assertOutcome(await task.value, .cancelled)
        await rig.expectSends(at: [.zero])
    }

    @Test func distinctPhotosHaveDistinctNonzeroRequestIDsAndKeepTheirCapturedRevision() async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        let first = Data([0xFF, 0xD8, 0xFF, 0xD9])
        let second = Data([0xFF, 0xD8, 0xFF, 0x01, 0xD9])
        let context = MealPhotoLogContext(inputMethod: .photoCapture,
                                         consumedAt: Date(timeIntervalSince1970: 1_796_669_400),
                                         timezone: "Europe/Berlin", mealType: "dinner", language: "de-DE")
        var ids: [UUID] = []
        for image in [first, second] {
            let prepared = PreparedMealPhoto(jpeg: image, pixelWidth: 800, pixelHeight: 600)
            let body = try await encodeMealPhotoBody(prepared, revision: Self.revision, context: context)
            let rig = Rig([.http(503, retryAfter: 5), .draft(draft)], body: body)
            let task = Task { await rig.run() }
            defer { task.cancel() }
            try await rig.waitForSleeps(5, 45)
            rig.clock.advance(by: .seconds(5))
            assertOutcome(await task.value, .draft(draft))
            await rig.expectSends(at: [.zero, .seconds(5)])
            let fields = try #require(JSONSerialization.jsonObject(with: body) as? [String: String])
            let id = try #require(fields["client_request_id"].flatMap(UUID.init(uuidString:)))
            #expect(id.uuidString != "00000000-0000-0000-0000-000000000000")
            #expect(fields["image"] == image.base64EncodedString())
            #expect(fields["ai_consent_revision"] == Self.revision)
            #expect(fields["input_method"] == "photo_capture")
            #expect(fields["consumed_at"] == context.consumedAt.ISO8601Format())
            #expect(fields["timezone"] == "Europe/Berlin")
            #expect(fields["meal_type"] == "dinner")
            #expect(fields["language"] == "de-DE")
            #expect(fields["market"] == nil)
            ids.append(id)
        }
        #expect(Set(ids).count == 2)
    }

    @Test func demoTransportReturnsTheReadyFixtureWithoutNetworking() async throws {
        let rig = Rig([])
        let mock = MockPlatformAPI()
        let outcome = await MealPhotoUpload(transport: mock, clock: rig.clock).run(body: rig.body)
        let ready = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        assertOutcome(outcome, .draft(ready))
    }

    private func assertOutcome(_ result: MealPhotoUploadOutcome, _ expected: MealPhotoUploadOutcome) {
        switch (result, expected) {
        case (.draft(let value), .draft(let wanted)):
            #expect(value == wanted)
        case (.unavailable(let reason, let id), .unavailable(let wantedReason, let wantedID)):
            #expect(reason == wantedReason)
            #expect(id == wantedID)
        case (.quotaUsedUp(let wait, let id), .quotaUsedUp(let wantedWait, let wantedID)):
            #expect(wait == wantedWait)
            #expect(id == wantedID)
        case (.gate(let gate, let id), .gate(let wantedGate, let wantedID)):
            #expect(gate == wantedGate)
            #expect(id == wantedID)
        case (.imageUnsupported(let id), .imageUnsupported(let wantedID)):
            #expect(id == wantedID)
        case (.failed(let error), .failed(let wanted)):
            #expect(error.status == wanted.status)
            #expect(error.code == wanted.code)
            #expect(error.requestID == wanted.requestID)
        case (.featureOff, .featureOff), (.offline, .offline), (.signedOut, .signedOut), (.cancelled, .cancelled):
            break
        default:
            Issue.record("Unexpected upload outcome")
        }
    }

    private struct Rig {
        let body: Data
        let clock: TestClock
        let uploadClock: UploadClock
        let transport: FakeMealPhotoTransport
        let upload: MealPhotoUpload
        private let start: Date

        init(_ steps: [FakeMealPhotoTransport.Step], body: Data = Data("synthetic-body".utf8),
             tokenWait: Duration = .zero, holdDeadline: Bool = false) {
            let clock = TestClock()
            self.body = body
            self.clock = clock
            self.start = clock.now()
            uploadClock = UploadClock(clock, holdDeadline: holdDeadline)
            transport = FakeMealPhotoTransport(clock: clock, steps: steps, tokenWait: tokenWait)
            upload = MealPhotoUpload(transport: transport, clock: uploadClock)
        }

        func run() async -> MealPhotoUploadOutcome {
            await upload.run(body: body)
        }

        @MainActor
        func waitForSleeps(_ seconds: TimeInterval...) async throws {
            let deadlines = seconds.map { start.addingTimeInterval($0) }.sorted()
            try #require(await eventually { clock.pendingDeadlines.sorted() == deadlines })
        }

        func expectSends(at uptimes: [Duration]) async {
            let sends = await transport.sends
            #expect(sends.map(\.uptime) == uptimes)
            #expect(sends.map(\.body) == Array(repeating: body, count: uptimes.count))
        }
    }
}

private final class UploadClock: AppClock, @unchecked Sendable {
    private let clock: TestClock
    private let holdDeadline: Bool
    private let lock = NSLock()
    private var sleeps: [Duration] = []

    init(_ clock: TestClock, holdDeadline: Bool) {
        self.clock = clock
        self.holdDeadline = holdDeadline
    }

    var requestedSleeps: [Duration] { lock.withLock { sleeps } }
    func now() -> Date { clock.now() }
    func uptime() -> Duration { clock.uptime() }

    func sleep(for duration: Duration) async throws {
        lock.withLock { sleeps.append(duration) }
        if holdDeadline {
            try await Task.sleep(for: .seconds(600))
        } else {
            try await clock.sleep(for: duration)
        }
    }
}

actor FakeMealPhotoTransport: MealPhotoTransport {
    indirect enum Step: Sendable {
        case draft(NutritionRecognitionDraft, after: Duration = .zero)
        case lateDraft(NutritionRecognitionDraft)
        case failure(APIError, after: Duration = .zero)
        case failureBeforeSend(APIError)
        case renewAppAttest(after: Duration, then: Step)
        case hang

        static func http(_ status: Int, retryAfter: Int?, after delay: Duration = .zero) -> Step {
            .failure(.http(status, "", requestID: "00000000-0000-7000-8000-000000000412",
                           retryAfter: retryAfter), after: delay)
        }
    }

    struct Send {
        let body: Data
        let uptime: Duration
    }

    private let clock: TestClock
    private let tokenWait: Duration
    private var steps: [Step]
    private var accountEpoch = 0
    nonisolated private let discards = Mutex<[UUID]>([])
    private(set) var sends: [Send] = []
    private(set) var cancelled = false

    init(clock: TestClock, steps: [Step], tokenWait: Duration) {
        self.clock = clock
        self.steps = steps
        self.tokenWait = tokenWait
    }

    func epoch() async -> Int { accountEpoch }
    func changeAccount() { accountEpoch += 1 }

    nonisolated func discardedOnly(_ id: UUID) -> Bool {
        discards.withLock { $0 == [id] }
    }

    func discard(id: UUID) async throws {
        discards.withLock { $0.append(id) }
        throw APIError.transport(URLError(.networkConnectionLost))
    }

    func post(encodedBody: Data, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws
        -> NutritionRecognitionDraft {
        let step = steps.isEmpty ? Step.failure(.notConfigured) : steps.removeFirst()
        if case .failureBeforeSend(let error) = step { throw error }
        try await wait(tokenWait)
        do {
            try await beforeAttempt()
            sends.append(.init(body: encodedBody, uptime: clock.uptime()))
            return try await answer(step, body: encodedBody, beforeAttempt: beforeAttempt)
        } catch is CancellationError {
            cancelled = true
            throw CancellationError()
        }
    }

    private func answer(_ step: Step, body: Data, beforeAttempt: @Sendable () async throws -> Void) async throws
        -> NutritionRecognitionDraft {
        switch step {
        case .draft(let draft, let delay):
            try await wait(delay)
            return draft
        case .lateDraft(let draft):
            // A response can arrive as cancellation reaches the transport.
            try? await wait(.seconds(600))
            return draft
        case .failure(let error, let delay):
            try await wait(delay)
            throw error
        case .failureBeforeSend(let error):
            throw error
        case .renewAppAttest(let delay, let reply):
            try await wait(delay)
            try await beforeAttempt()
            sends.append(.init(body: body, uptime: clock.uptime()))
            return try await answer(reply, body: body, beforeAttempt: beforeAttempt)
        case .hang:
            try await wait(.seconds(600))
            throw APIError.notConfigured
        }
    }

    private func wait(_ delay: Duration) async throws {
        if delay > .zero { try await clock.sleep(for: delay) }
    }
}

private final class MealPhotoReplyProtocol: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var received: [String: [Data]] = [:]

    static func bodies(_ host: String) -> [Data] { lock.withLock { received[host, default: []] } }
    static func reset(_ host: String) { lock.withLock { received[host] = [] } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        var body = request.httpBody ?? Data()
        if let stream = request.httpBodyStream, request.httpBody == nil {
            stream.open()
            defer { stream.close() }
            var bytes = [UInt8](repeating: 0, count: 4096)
            while true {
                let count = stream.read(&bytes, maxLength: bytes.count)
                guard count > 0 else { break }
                body.append(contentsOf: bytes.prefix(count))
            }
        }
        let url = request.url!
        let host = url.host()!
        Self.lock.withLock { Self.received[host, default: []].append(body) }
        let unauthorized = host == "unauthorized.test"
        let headers = ["X-Request-ID": "00000000-0000-7000-8000-000000000412"]
        let response = HTTPURLResponse(url: url, statusCode: unauthorized ? 401 : 404, httpVersion: nil,
                                       headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        if host == "coded-not-found.test" {
            client?.urlProtocol(self, didLoad: Data(#"{"error":"Synthetic response","code":"future_recognition_code"}"#.utf8))
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class OfflineMealPhotoProtocol: URLProtocol {
    private static let received = Mutex<[String]>([])

    static var requests: [String] { received.withLock { $0 } }
    static func reset() { received.withLock { $0.removeAll() } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let url = request.url!
        let first = Self.received.withLock { requests in
            requests.append("\(request.httpMethod ?? "") \(url.path)")
            return requests.count == 1
        }
        if first {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let response = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class WipingMealPhotoTokens: AccessTokenProvider {
    private let status: APIStatus
    init(status: APIStatus) { self.status = status }
    func accessToken() async throws -> String { "synthetic-bearer" }
    func refreshedAccessToken() async throws -> String { "synthetic-renewed-bearer" }
    func rejectedAfterRefresh() async { await status.forgetRequests() }
}
