import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Ryft

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct MealPhotoFlowModelTests {
    typealias Message = MealPhotoFlowModel.Message
    typealias Route = MealPhotoFlowModel.Route

    @Test(arguments: ["no_food", "failed_timeout", "expired"])
    func draftFixturesOfferTheContractActions(fixture: String) async throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_\(fixture)")
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()
        switch fixture {
        case "no_food": rig.expectMessage(.noFood, [.tryAnotherPhoto, .searchInstead])
        case "failed_timeout": rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])
        default: rig.expectMessage(.expired, [.tryAnotherPhoto, .searchInstead])
        }
    }

    @Test(arguments: ["unclear", "invalid_answer", "provider_error", "future_reason"])
    func failedDraftsDistinguishAnotherPhotoFromRetry(reason: String) async throws {
        var json = try #require(JSONSerialization.jsonObject(with: Fixture.data("meal_recognition_draft_failed_timeout"))
            as? [String: Any])
        json["failure_reason"] = reason
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                     from: JSONSerialization.data(withJSONObject: json))
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()
        if reason == "unclear" || reason == "invalid_answer" {
            rig.expectMessage(.failed, [.tryAnotherPhoto, .searchInstead])
        } else {
            rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])
        }
    }

    @Test(arguments: ["future_state", "confirmed", "discarded"])
    func unknownOrClosedDraftsOnlyOfferSearch(state: String) async throws {
        var json = try #require(JSONSerialization.jsonObject(with: Fixture.data("meal_recognition_draft_ready"))
            as? [String: Any])
        json["state"] = state
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                     from: JSONSerialization.data(withJSONObject: json))
        let rig = Rig()
        rig.outcomes = [.draft(draft)]
        try await rig.takePhoto()

        rig.expectMessage(.unknownDraft, [.searchInstead])
        await rig.model.tryAgain()
        #expect(rig.bodies.count == 1)
    }

    @Test(arguments: [MealPhotoUploadOutcome.Unavailable.busy, .switchClosed, .windowClosed, .abandoned, .appAttest,
                      .rateLimited, .serverError])
    func unavailableOutcomesKeepThePreparedPhoto(reason: MealPhotoUploadOutcome.Unavailable) async throws {
        let rig = Rig()
        rig.outcomes = [.unavailable(reason, requestID: "sample-id")]
        try await rig.takePhoto()

        rig.expectMessage(.unavailable, [.tryAgain, .searchInstead], requestID: "sample-id")
        #expect(rig.model.photo != nil)
    }

    @Test func terminalMessagesExposeOnlyTheirActionsAndRequestID() async throws {
        let rig = Rig()
        rig.api.users += Array(repeating: .success(MealPhotoConsentModelTests.user(.granted, revision: "fresh")), count: 2)
        rig.outcomes = [.quotaUsedUp(retryAfter: 60, requestID: "quota"), .imageUnsupported(requestID: "image"),
                        .failed(.http(400, "synthetic", requestID: "failed"))]

        try await rig.takePhoto()
        rig.expectMessage(.quotaUsedUp, [.searchInstead], requestID: "quota")
        rig.model.cancel()
        try await rig.takePhoto()
        rig.expectMessage(.imageUnsupported, [.tryAnotherPhoto, .searchInstead], requestID: "image")
        rig.model.tryAnotherPhoto()
        rig.expectRoute(.sourceChoice)
        #expect(rig.model.photo == nil)
        try await rig.takePhoto()
        rig.expectMessage(.failed, [.searchInstead], requestID: "failed")
    }

    @Test func aRefusedImportNeverReadsConsentOrSends() async {
        let rig = Rig()
        await rig.model.photoChosen(Data("synthetic invalid image".utf8))
        rig.expectMessage(.imageUnsupported, [.tryAnotherPhoto, .searchInstead])
        #expect(rig.api.calls.isEmpty)
        #expect(rig.bodies.isEmpty)
    }

    @Test(arguments: [false, true])
    func offlineCanRetryTheSamePhotoAndThePrecheckSendsNothing(preflight: Bool) async throws {
        let rig = Rig(online: !preflight)
        rig.api.users.append(.success(MealPhotoConsentModelTests.user(.granted, revision: "next")))
        rig.outcomes = preflight ? [.signedOut] : [.offline, .signedOut]
        try await rig.takePhoto()
        rig.expectMessage(.offline, [.tryAgain, .searchInstead])
        #expect(rig.bodies.count == (preflight ? 0 : 1))
        if preflight { #expect(rig.api.calls.isEmpty) }
        let photo = try #require(rig.model.photo)

        rig.connectivity.update(true)
        await rig.model.tryAgain()
        #expect(rig.bodies.count == (preflight ? 1 : 2))
        let body = try Self.body(try #require(rig.bodies.last))
        #expect(body["image"] as? String == photo.jpeg.base64EncodedString())
    }

    @Test(arguments: [MealPhotoUploadOutcome.Gate.healthConsent, .plus, .invite])
    func routesPlatformGates(gate: MealPhotoUploadOutcome.Gate) async throws {
        let rig = Rig()
        rig.outcomes = [.gate(gate, requestID: "sample-gate")]
        try await rig.takePhoto()

        switch gate {
        case .healthConsent: rig.expectRoute(.healthConsent)
        case .plus: rig.expectRoute(.plus)
        default: rig.expectIdle()
        }
        #expect(rig.model.photo == nil)
    }

    @Test(arguments: [nil, .declined, .granted] as [AIConsentChoice?])
    func consentGatesReadTheChoiceAgain(choice: AIConsentChoice?) async throws {
        for gate in [MealPhotoUploadOutcome.Gate.aiConsent, .consentChanged] {
            let rig = Rig()
            rig.api.users.append(.success(MealPhotoConsentModelTests.user(choice, revision: "fresh")))
            rig.outcomes = [.gate(gate, requestID: "sample-gate")]
            try await rig.takePhoto()

            #expect(rig.api.calls == ["me", "me"])
            #expect(rig.bodies.count == 1)
            #expect(rig.model.photo == nil)
            if choice == .declined {
                rig.expectMessage(.declined, [.searchInstead], requestID: "sample-gate")
            } else {
                rig.expectRoute(gate == .consentChanged && choice == .granted ? .sourceChoiceAfterConsentChange : .aiConsent)
            }
        }
    }

    @Test(arguments: [nil, .declined] as [AIConsentChoice?])
    func freshConsentStopsThePhotoBeforeSending(choice: AIConsentChoice?) async throws {
        let rig = Rig()
        rig.api.users = [.success(MealPhotoConsentModelTests.user(choice, revision: "fresh"))]
        try await rig.takePhoto()

        #expect(rig.bodies.isEmpty)
        #expect(rig.model.photo == nil)
        if choice == .declined { rig.expectMessage(.declined, [.searchInstead]) }
        else { rig.expectRoute(.aiConsent) }
    }

    @Test func featureOffHidesEntryAndSignedOutOrCancelledCloseSilently() async throws {
        for outcome in [MealPhotoUploadOutcome.featureOff, .signedOut, .cancelled] {
            let rig = Rig()
            rig.outcomes = [outcome]
            try await rig.takePhoto()

            if case .featureOff = outcome {
                rig.expectRoute(.featureOff)
                #expect(rig.model.hidesEntry)
            } else {
                rig.expectIdle()
                #expect(!rig.model.hidesEntry)
            }
            #expect(rig.model.photo == nil)
        }
    }

    @Test func sendReadsAfterPhotoAndRetryUsesNewIDAndTheSameRevision() async throws {
        let rig = Rig()
        rig.api.users.append(.success(MealPhotoConsentModelTests.user(.granted, revision: "after-retry")))
        rig.outcomes = [.draft(MockMealPhoto.failed), .draft(MockMealPhoto.ready)]
        #expect(rig.api.calls.isEmpty)
        try await rig.takePhoto()
        rig.expectMessage(.failedRetryable, [.tryAgain, .searchInstead])

        await rig.model.tryAgain()

        let bodies = try rig.bodies.map(Self.body)
        try #require(bodies.count == 2)
        #expect(rig.api.calls == ["me"])
        #expect(bodies[0]["ai_consent_revision"] as? String == "after-photo")
        #expect(bodies[1]["ai_consent_revision"] as? String == "after-photo")
        let first = try #require(bodies[0]["client_request_id"] as? String)
        let second = try #require(bodies[1]["client_request_id"] as? String)
        #expect(UUID(uuidString: first) != nil)
        #expect(UUID(uuidString: second) != nil)
        #expect(first != second)
        #expect(bodies[0]["image"] as? String == bodies[1]["image"] as? String)
        #expect(bodies[0]["input_method"] as? String == "photo_capture")
        #expect(bodies[0]["language"] as? String == "de")
        #expect(bodies[0]["timezone"] as? String == "Europe/Berlin")
        #expect(bodies[0]["meal_type"] as? String == "dinner")
        #expect(bodies[0]["consumed_at"] as? String == "2026-12-07T18:30:00Z")
        #expect(bodies[0]["market"] == nil)
        guard case .review(let review) = rig.model.state else {
            Issue.record("Expected a review")
            return
        }
        #expect(review.rows.count == 3)
    }

    @Test func consentChangingDuringRetryRequiresAnotherPhoto() async throws {
        let rig = Rig()
        rig.api.users += Array(repeating: .success(MealPhotoConsentModelTests.user(.granted, revision: "after-change")),
                               count: 2)
        rig.outcomes = [.draft(MockMealPhoto.failed), .gate(.consentChanged, requestID: "changed"), .signedOut]
        try await rig.takePhoto()
        await rig.model.tryAgain()

        rig.expectRoute(.sourceChoiceAfterConsentChange)
        #expect(rig.model.photo == nil)
        await rig.model.tryAgain()
        #expect(rig.bodies.count == 2)
        #expect(rig.api.calls == ["me", "me"])
        try await rig.takePhoto()

        let bodies = try rig.bodies.map(Self.body)
        #expect(bodies.compactMap { $0["ai_consent_revision"] as? String } ==
            ["after-photo", "after-photo", "after-change"])
        #expect(rig.api.calls == ["me", "me", "me"])
    }

    @Test func importUsesItsProvenance() async throws {
        let rig = Rig()
        rig.outcomes = [.signedOut]
        let jpeg = try MealPhotoPreparer.prepare(Self.solidImage(), orientation: .up).jpeg
        await rig.model.photoChosen(jpeg)

        let body = try Self.body(try #require(rig.bodies.first))
        #expect(body["input_method"] as? String == "photo_import")
    }

    @Test func cancelStopsTheInFlightUploadAndDropsThePhoto() async throws {
        let rig = Rig()
        let started = AsyncStream<Void>.makeStream()
        rig.onUpload = {
            started.continuation.yield(())
            try? await rig.clock.sleep(for: .seconds(45))
            return .draft(MockMealPhoto.ready)
        }
        let image = try Self.solidImage()
        let task = Task { await rig.model.photoTaken(image) }
        var events = started.stream.makeAsyncIterator()
        _ = await events.next()
        started.continuation.finish()
        rig.model.cancel()
        await task.value
        await rig.model.tryAgain()

        rig.expectIdle()
        #expect(rig.model.photo == nil)
        #expect(rig.bodies.count == 1)
        #expect(rig.clock.pendingSleeps == 0)
    }

    private static func body(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private static func solidImage() throws -> CGImage {
        let context = try #require(CGContext(data: nil, width: 256, height: 256, bitsPerComponent: 8, bytesPerRow: 0,
                                            space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        return try #require(context.makeImage())
    }

    @MainActor
    private final class Rig {
        let api = MealPhotoModelAPI()
        let clock = TestClock()
        let connectivity: ConnectivityMonitor
        var outcomes: [MealPhotoUploadOutcome] = []
        var onUpload: (() async -> MealPhotoUploadOutcome)?
        var bodies: [Data] = []
        lazy var model = MealPhotoFlowModel(
            session: MealPhotoSession(api: api), connectivity: connectivity,
            consumedAt: Date(timeIntervalSince1970: 1_796_668_200), timezone: "Europe/Berlin", mealType: "dinner",
            catalogLocale: NutritionCatalogLocale(locale: Locale(identifier: "en_US"), appLanguage: "de-DE"),
            upload: { [unowned self] body in
                bodies.append(body)
                if let onUpload { return await onUpload() }
                return outcomes.isEmpty ? .cancelled : outcomes.removeFirst()
            })

        init(online: Bool = true) {
            connectivity = .preview(online: online)
            api.users = [.success(MealPhotoConsentModelTests.user(.granted, revision: "after-photo"))]
        }

        func takePhoto() async throws {
            await model.photoTaken(try MealPhotoFlowModelTests.solidImage())
        }

        func expectMessage(_ kind: Message.Kind, _ actions: [Message.Action], requestID: String? = nil) {
            guard case .message(let message) = model.state else {
                Issue.record("Expected a photo message")
                return
            }
            #expect(message.kind == kind)
            #expect(message.actions == actions)
            #expect(message.requestID == requestID)
        }

        func expectRoute(_ route: Route) {
            guard case .route(let actual) = model.state else {
                Issue.record("Expected a photo route")
                return
            }
            #expect(actual == route)
        }

        func expectIdle() {
            if case .idle = model.state { return }
            Issue.record("Expected the photo flow to close")
        }
    }
}
