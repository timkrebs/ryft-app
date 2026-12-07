import Foundation
import Testing
@testable import Ryft

/// Records the request and its body, using a script private to this suite.
private final class MealRecognitionURLProtocol: URLProtocol {
    struct Seen {
        let request: URLRequest
        let body: Data
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var reply = StubURLProtocol.Reply(status: 500)
    nonisolated(unsafe) private static var seen: [Seen] = []

    static func script(status: Int, body: Data = Data(), headers: [String: String] = [:]) {
        lock.withLock {
            reply = .init(status: status, headers: headers, body: body)
            seen = []
        }
    }

    static var requests: [Seen] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read) ?? Data()
        let reply = Self.lock.withLock {
            Self.seen.append(Seen(request: request, body: body))
            return Self.reply
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: "HTTP/1.1",
                                       headerFields: reply.headers)!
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
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

@Suite("APIClient: meal recognition and AI consent", .serialized)
struct APIClientMealRecognitionTests {
    private let draftID = UUID(uuidString: "3E8F1C2A-5B7D-4A90-8C1E-6D2F4B9A7E10")!
    private let draftPath = "/v1/nutrition/recognition/3e8f1c2a-5b7d-4a90-8c1e-6d2f4b9a7e10"
    private let sleeps = SleepLog()

    @MainActor
    private func client(status: APIStatus? = nil) -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MealRecognitionURLProtocol.self]
        let sleeps = self.sleeps
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(),
                         sleep: { sleeps.record($0) }, baseURL: URL(string: "https://api.test")!,
                         status: status ?? APIStatus())
    }

    private func request(_ method: String, _ path: String) throws -> MealRecognitionURLProtocol.Seen {
        let requests = MealRecognitionURLProtocol.requests
        try #require(requests.count == 1)
        let seen = try #require(requests.first)
        #expect(seen.request.httpMethod == method)
        #expect(seen.request.url?.absoluteString == "https://api.test" + path)
        return seen
    }

    private var confirm: NutritionRecognitionConfirm {
        .init(items: [.init(foodId: UUID(uuidString: "9d4e6f80-1b2c-4d3e-8f50-7a8b9c0d1e09")!,
                            quantity: 30, unit: "g", language: "de-DE")], name: "Abendessen")
    }

    private var grant: AIConsentPost {
        .init(choice: .granted, policyVersion: "2027-01-15", appVersion: "1.3.0 (58)",
              revision: "Kd82nQp4WxT7", purpose: .mealPhoto)
    }

    @Test(arguments: [200, 201])
    func imagePostsTheExactBytesAndDecodesBothSuccessStatuses(_ status: Int) async throws {
        let body = try Fixture.data("meal_recognition_image_post")
        let fixture = try Fixture.data("meal_recognition_draft_ready")
        MealRecognitionURLProtocol.script(status: status, body: fixture)
        let api = await client()
        let draft = try await confirmation("Checks consent before sending the photo") { checked in
            try await api.postMealRecognitionImage(encodedBody: body) {
                #expect(MealRecognitionURLProtocol.requests.isEmpty)
                checked()
            }
        }
        #expect(draft == (try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")))
        let seen = try request("POST", "/v1/nutrition/recognition/image")
        let sameBytes = seen.body == body
        #expect(sameBytes)
        #expect(seen.request.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test(arguments: [503, 429])
    func imageReturnsRetryAfterWithoutResending(_ status: Int) async throws {
        let expectedCode: APIErrorCode? = status == 429 ? .recognitionQuota : nil
        let body = status == 429 ? try Fixture.data("meal_recognition_error_recognition_quota")
            : Data(#"{"error":"busy"}"#.utf8)
        let delay = status == 429 ? 60 : 5
        MealRecognitionURLProtocol.script(status: status, body: body, headers: ["Retry-After": String(delay)])
        let encoded = try Fixture.data("meal_recognition_image_post")
        do {
            _ = try await client().postMealRecognitionImage(encodedBody: encoded, beforeAttempt: {})
            Issue.record("Expected an HTTP error")
        } catch let error as APIError {
            #expect(error.status == status)
            #expect(error.code == expectedCode)
            #expect(error.retryAfter == delay)
        }
        #expect(MealRecognitionURLProtocol.requests.count == 1)
        #expect(sleeps.waits.isEmpty)
    }

    private enum Refusal: Error { case changed }

    @Test @MainActor func imageConsentRequiredDoesNotCloseTheGlobalGate() async throws {
        let status = APIStatus()
        let refusal = Data(#"{"error":"Synthetic refusal","code":"consent_required"}"#.utf8)
        MealRecognitionURLProtocol.script(status: 403, body: refusal)
        let encoded = try Fixture.data("meal_recognition_image_post")
        do {
            _ = try await client(status: status).postMealRecognitionImage(encodedBody: encoded, beforeAttempt: {})
            Issue.record("Expected the photo route to report the refusal")
        } catch let error as APIError {
            #expect(error.status == 403)
            #expect(error.code == .consentRequired)
        }
        #expect(status.gates.isEmpty)
        _ = try request("POST", "/v1/nutrition/recognition/image")
    }

    @Test func aThrowFromBeforeAttemptLeavesTheRequestUnsent() async throws {
        MealRecognitionURLProtocol.script(status: 201)
        let body = try Fixture.data("meal_recognition_image_post")
        do {
            _ = try await client().postMealRecognitionImage(encodedBody: body) { throw Refusal.changed }
            Issue.record("Expected the caller's refusal")
        } catch Refusal.changed {}
        #expect(MealRecognitionURLProtocol.requests.isEmpty)
    }

    @Test func getReadsTheDraftAndSendsNoBody() async throws {
        let fixture = try Fixture.data("meal_recognition_draft_expired")
        MealRecognitionURLProtocol.script(status: 200, body: fixture)
        let draft = try await client().mealRecognitionDraft(id: draftID)
        #expect(draft.id == draftID)
        #expect(draft.state == .expired)
        let seen = try request("GET", draftPath)
        #expect(seen.body.isEmpty)
    }

    @Test(arguments: [200, 201])
    func confirmPostsTheListAndDecodesBothSuccessStatuses(_ status: Int) async throws {
        MealRecognitionURLProtocol.script(status: status, body: try Fixture.data("meal_recognition_meal"))
        let meal = try await client().confirmMealRecognition(id: draftID, confirm)
        #expect(meal.clientRequestId == draftID)
        #expect(meal.inputMethod == "photo_capture")
        #expect(meal.items.count == 2)
        let seen = try request("POST", draftPath + "/confirm")
        let actual = try JSONSerialization.jsonObject(with: seen.body) as? NSDictionary
        let expected = try JSONSerialization.jsonObject(with: APIClient.jsonEncoder.encode(confirm)) as? NSDictionary
        #expect(actual == expected)
    }

    @Test(arguments: [429, 503])
    func confirmDoesNotRetryRateLimitsOrUnavailability(_ status: Int) async throws {
        MealRecognitionURLProtocol.script(status: status, headers: ["Retry-After": "5"])
        do {
            _ = try await client().confirmMealRecognition(id: draftID, confirm)
            Issue.record("Expected an HTTP error")
        } catch let error as APIError {
            #expect(error.status == status)
            #expect(error.retryAfter == 5)
        }
        #expect(MealRecognitionURLProtocol.requests.count == 1)
        #expect(sleeps.waits.isEmpty)
    }

    @Test func discardAccepts204EvenBehindTheInviteGate() async throws {
        MealRecognitionURLProtocol.script(status: 204)
        let status = await APIStatus()
        await status.observe([.inviteRequired], enforced: true)
        try await client(status: status).discardMealRecognition(id: draftID)
        let seen = try request("DELETE", draftPath)
        #expect(seen.body.isEmpty)
    }

    @Test func consentPostsTheBodyAndAccepts204() async throws {
        MealRecognitionURLProtocol.script(status: 204)
        try await client().postAIConsent(grant)
        let seen = try request("POST", "/v1/me/ai-consent")
        let actual = try JSONSerialization.jsonObject(with: seen.body) as? NSDictionary
        let fixture = try Fixture.data("ai_consent_post_meal_photo_granted")
        let expected = try JSONSerialization.jsonObject(with: fixture) as? NSDictionary
        #expect(actual == expected)
    }

    @Test func declineStaysOpenBehindTheInviteGate() async throws {
        MealRecognitionURLProtocol.script(status: 204)
        let status = await APIStatus()
        await status.observe([.inviteRequired], enforced: true)
        let api = await client(status: status)
        do {
            try await api.postAIConsent(grant)
            Issue.record("Expected the invite gate to block the grant")
        } catch let error as APIError {
            #expect(error.code == .inviteRequired)
        }
        try await api.postAIConsent(.init(choice: .declined, policyVersion: "2027-01-15", appVersion: "1.3.0 (58)",
                                          purpose: .mealPhoto))
        let seen = try request("POST", "/v1/me/ai-consent")
        let actual = try JSONSerialization.jsonObject(with: seen.body) as? NSDictionary
        let fixture = try Fixture.data("ai_consent_post_meal_photo_declined")
        let expected = try JSONSerialization.jsonObject(with: fixture) as? NSDictionary
        #expect(actual == expected)
    }

    @Test(arguments: [429, 503])
    func consentDoesNotRetryRateLimitsOrUnavailability(_ status: Int) async throws {
        MealRecognitionURLProtocol.script(status: status, headers: ["Retry-After": "5"])
        do {
            try await client().postAIConsent(grant)
            Issue.record("Expected an HTTP error")
        } catch let error as APIError {
            #expect(error.status == status)
            #expect(error.retryAfter == 5)
        }
        #expect(MealRecognitionURLProtocol.requests.count == 1)
        #expect(sleeps.waits.isEmpty)
    }
}
