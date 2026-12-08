import Foundation
import Testing
@testable import Ryft

@Suite("Meal recognition wire shapes")
struct MealRecognitionDecodingTests {
    private func object(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func json(_ fixture: String) throws -> [String: Any] {
        try object(Fixture.data(fixture))
    }

    private func uuid(_ string: String) throws -> UUID {
        try #require(UUID(uuidString: string))
    }

    private func date(_ string: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: string))
    }

    @Test func recognitionMemorySettingIsOptionalOnUser() throws {
        let setting = try Fixture.decode(RecognitionMemorySetting.self, "recognition_memory_setting")
        #expect(setting == RecognitionMemorySetting(enabled: true, applies: false))

        let older = try Fixture.decode(User.self, "me")
        #expect(older.recognitionMemory == nil)
        var served = try json("me")
        served["recognition_memory"] = try json("recognition_memory_setting")
        let current = try APIClient.jsonDecoder.decode(User.self, from: JSONSerialization.data(withJSONObject: served))
        #expect(current.recognitionMemory == setting)
    }

    @Test func recognitionMemoryPatchEncodesOnlyTheDocumentedBody() throws {
        let patch = try Fixture.decode(UserPatch.self, "recognition_memory_patch")
        #expect(patch.recognitionMemory?.enabled == false)
        #expect(!patch.isEmpty)
        let sent = UserPatch(recognitionMemory: RecognitionMemoryPatch(enabled: false))
        let expected = try json("recognition_memory_patch")
        #expect(NSDictionary(dictionary: try object(APIClient.jsonEncoder.encode(sent))).isEqual(to: expected))
        #expect(try object(APIClient.jsonEncoder.encode(UserPatch()))["recognition_memory"] == nil)
    }

    @Test func personalMatchDecodesWithItsRememberedPortion() throws {
        let documented = try Fixture.decode(NutritionRecognitionCandidate.self, "recognition_memory_candidate")
        #expect(documented.matchBasis == [.personal, .name])
        #expect(documented.matchConfidence == .high)
        #expect(documented.proposedPortion?.quantity == 140)
        #expect(documented.proposedPortion?.unit == "g")
        #expect(documented.proposedPortion?.gramWeight == 140)

        var fields = try json("recognition_memory_candidate")
        fields["match_basis"] = ["personal"]
        let personalOnly = try APIClient.jsonDecoder.decode(NutritionRecognitionCandidate.self,
                                                             from: JSONSerialization.data(withJSONObject: fields))
        #expect(personalOnly.matchBasis == [.personal])

        fields["match_basis"] = ["personal", "future_basis"]
        let future = try APIClient.jsonDecoder.decode(NutritionRecognitionCandidate.self,
                                                       from: JSONSerialization.data(withJSONObject: fields))
        #expect(future.matchBasis.map(\.rawValue) == ["personal", "future_basis"])
        #expect(future.matchBasis.contains(.personal))
    }

    @Test func nutritionExportDecodesMemoryRowsAndCorrectionContributions() throws {
        let page = try Fixture.decode(NutritionMealExportPage.self, "recognition_memory_export")
        #expect(page.meals.isEmpty && page.nextAfter == nil)
        #expect(page.recognitionMemory?.count == 1)
        let row = try #require(page.recognitionMemory?.first)
        #expect(row.label == "apfel" && row.language == "de-DE")
        #expect(row.foodId == (try uuid("0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c01")))
        #expect(row.quantity == 140 && row.unit == "g" && row.portionId == nil)
        #expect(row.timesChosen == 2)
        #expect(row.lastChosenAt == (try date("2026-12-08T18:44:00Z")))
        #expect(row.createdAt == (try date("2026-12-08T08:13:00Z")))

        #expect(page.recognitionCorrectionContributions?.count == 1)
        let contribution = try #require(page.recognitionCorrectionContributions?.first)
        #expect(contribution.weekStart == "2026-12-07" && contribution.language == "de-DE")
        #expect(contribution.label == row.foodId.uuidString.lowercased() && contribution.outcome == "food_changed")
    }

    @Test func olderNutritionExportHasNoRecognitionFields() throws {
        let json = #"{"meals": [], "next_after": null}"#
        let page = try APIClient.jsonDecoder.decode(NutritionMealExportPage.self, from: Data(json.utf8))
        #expect(page.recognitionMemory == nil)
        #expect(page.recognitionCorrectionContributions == nil)
    }

    @Test func readyDraftKeepsItemsAndCatalogPortions() throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
        #expect(draft.state == .ready)
        #expect(draft.failureReason == nil)
        #expect(draft.inputMethod == "photo_capture")
        #expect(draft.consumedAt == (try date("2026-12-07T18:30:00Z")))
        #expect(draft.timezone == "Europe/Berlin")
        #expect(draft.mealType == "dinner")
        #expect(draft.language == "de-DE")
        #expect(draft.generatedBy == .ai)
        #expect(draft.generatedAt == (try date("2026-12-07T18:41:19Z")))
        #expect(draft.expiresAt.timeIntervalSince(draft.createdAt) == 86_400)
        #expect(draft.mealId == nil)
        #expect(draft.clarifications == ["Teilen Sie den Tisch? Dann nur das eigene Essen übernehmen."])
        try #require(draft.items.count == 3)
        #expect(draft.items.map(\.kind) == [.food, .drink, .food])

        let apple = draft.items[0]
        #expect(apple.label == "Apfel")
        #expect(apple.unit == .piece)
        #expect(apple.recognitionConfidence == .high)
        #expect(apple.portionConfidence == .medium)
        try #require(apple.candidates.count == 2)
        #expect(apple.candidates[0].matchConfidence == .high)
        #expect(apple.candidates[0].matchBasis == [.name, .language])
        let portion = try #require(apple.candidates[0].proposedPortion)
        #expect(portion.portionId == (try uuid("a7e40c6e-bfb4-47eb-ad64-aea61136db04")))
        #expect(portion.quantity == 1)
        #expect(portion.unit == "portion")
        #expect(portion.label == "1 mittelgroßer Apfel")
        #expect(portion.shortLabel == "Mittel")
        #expect(portion.gramWeight == 182)
        #expect(portion.volumeMl == nil)
        #expect(portion.kcal == 94.64)
        #expect(portion.proteinG == 0.4732)
        #expect(portion.carbsG == 25.1342)
        #expect(portion.fatG == 0.3094)
        #expect(apple.candidates[1].proposedPortion == nil)

        let wine = draft.items[1]
        #expect(wine.unit == .glass)
        #expect(wine.quantity == 1)
        #expect(wine.assumptions == ["ein Glas, etwa 150 ml"])
        #expect(wine.alternatives == ["Traubensaft"])
        let winePortion = try #require(wine.candidates.first?.proposedPortion)
        #expect(winePortion.portionId == nil)
        #expect(winePortion.quantity == 150)
        #expect(winePortion.unit == "ml")
        #expect(winePortion.volumeMl == 150)
        #expect(winePortion.gramWeight == nil)
        #expect(winePortion.kcal == 124.5)
        #expect(winePortion.proteinG == 0.15)
        #expect(winePortion.carbsG == 3.9)
        #expect(winePortion.fatG == nil)
        #expect(draft.items[2].candidates == [])
    }

    @Test func noFoodDraftKeepsModelProvenance() throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_no_food")
        #expect(draft.state == .noFood)
        #expect(draft.inputMethod == "photo_import")
        #expect(draft.items.isEmpty)
        #expect(draft.clarifications.isEmpty)
        #expect(draft.failureReason == nil)
        #expect(draft.generatedBy == .ai)
        #expect(draft.model == "claude-haiku-5-5")
        #expect(draft.generatedAt == (try date("2026-12-07T11:12:05Z")))
        #expect(draft.mealId == nil)
    }

    @Test func timeoutDraftHasNoModelProvenance() throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_failed_timeout")
        #expect(draft.state == .failed)
        #expect(draft.failureReason == .timeout)
        #expect(draft.items.isEmpty)
        #expect(draft.generatedBy == nil)
        #expect(draft.model == nil)
        #expect(draft.generatedAt == nil)
        #expect(draft.inputMethod == "photo_capture")
        #expect(draft.mealId == nil)
    }

    @Test(arguments: [
        ("meal_recognition_draft_expired", NutritionRecognitionState.expired),
        ("meal_recognition_draft_confirmed", .confirmed),
    ])
    func tombstonesEraseDraftDetails(_ fixture: String, _ state: NutritionRecognitionState) throws {
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, fixture)
        #expect(draft.state == state)
        #expect(draft.inputMethod == nil)
        #expect(draft.consumedAt == nil)
        #expect(draft.timezone == nil)
        #expect(draft.mealType == nil)
        #expect(draft.language == nil)
        #expect(draft.items == [])
        #expect(draft.clarifications == [])
        #expect(draft.failureReason == nil)
        #expect(draft.generatedBy == nil)
        #expect(draft.model == nil)
        #expect(draft.generatedAt == nil)
        let mealID = state == .confirmed ? try uuid("d4f6a8b0-2c3e-4f50-9a1b-2c3d4e5f6a70") : nil
        #expect(draft.mealId == mealID)
    }

    @Test func unknownResponseCodesKeepTheirRawValues() throws {
        var body = try json("meal_recognition_draft_ready")
        body["state"] = "future_state"
        body["failure_reason"] = "future_reason"
        body["generated_by"] = "future_generator"
        var items = try #require(body["items"] as? [[String: Any]])
        items[0]["kind"] = "future_kind"
        items[0]["unit"] = "future_unit"
        items[0]["recognition_confidence"] = "future_recognition"
        items[0]["portion_confidence"] = "future_portion"
        var candidates = try #require(items[0]["candidates"] as? [[String: Any]])
        candidates[0]["match_confidence"] = "future_match"
        candidates[0]["match_basis"] = ["name", "future_basis"]
        items[0]["candidates"] = candidates
        body["items"] = items

        let data = try JSONSerialization.data(withJSONObject: body)
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self, from: data)
        let item = try #require(draft.items.first)
        let candidate = try #require(item.candidates.first)
        #expect(draft.state.rawValue == "future_state")
        #expect(draft.failureReason?.rawValue == "future_reason")
        #expect(draft.generatedBy?.rawValue == "future_generator")
        #expect(item.kind.rawValue == "future_kind")
        #expect(item.unit?.rawValue == "future_unit")
        #expect(item.recognitionConfidence.rawValue == "future_recognition")
        #expect(item.portionConfidence.rawValue == "future_portion")
        #expect(candidate.matchConfidence.rawValue == "future_match")
        #expect(candidate.matchBasis.map(\.rawValue) == ["name", "future_basis"])
    }

    @Test func confirmedMealKeepsTheDraftIDAndPhotoProvenance() throws {
        let meal = try Fixture.decode(NutritionMeal.self, "meal_recognition_meal")
        let draft = try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_confirmed")
        #expect(meal.id == draft.mealId)
        #expect(meal.clientRequestId == draft.id)
        #expect(meal.inputMethod == "photo_capture")
        #expect(meal.items.map(\.unit) == ["portion", "g"])
    }

    @Test func consentStateDecodesGrantedAndNeverAsked() throws {
        let granted = try Fixture.decode(AIConsentPurposeState.self, "ai_consent_purpose_granted")
        #expect(granted.choice == .granted)
        #expect(granted.policyVersion == "2027-01-15")
        #expect(granted.decidedAt == (try date("2027-01-18T07:30:02Z")))
        #expect(granted.revision == "Rm5xH8cL1vB6")

        let neverAsked = try Fixture.decode(AIConsentPurposeState.self, "ai_consent_purpose_never_asked")
        #expect(neverAsked.choice == nil)
        #expect(neverAsked.policyVersion == nil)
        #expect(neverAsked.decidedAt == nil)
        #expect(neverAsked.revision == "Kd82nQp4WxT7")
    }

    private func user(with consents: Any?) throws -> User {
        var body = try json("me")
        body["ai_consents"] = consents
        let data = try JSONSerialization.data(withJSONObject: body)
        return try APIClient.jsonDecoder.decode(User.self, from: data)
    }

    @Test func userKeepsOpenPurposeKeysThroughTheCache() throws {
        let coach: [String: Any] = [
            "choice": "granted", "policy_version": "2027-01-15",
            "decided_at": "2027-01-18T07:12:30Z", "revision": "Yq3v9TzKmP2w",
        ]
        let purposes = [
            "coach": coach,
            "meal_photo": try json("ai_consent_purpose_never_asked"),
        ]
        let example = try user(with: purposes)
        #expect(example.aiConsents?["coach"]?.choice == .granted)
        #expect(example.aiConsents?["coach"]?.revision == "Yq3v9TzKmP2w")
        #expect(example.mealPhotoConsent == example.aiConsents?["meal_photo"])
        let photo = try #require(example.mealPhotoConsent)
        #expect(photo.choice == nil)
        #expect(photo.revision == "Kd82nQp4WxT7")

        var extended = purposes
        extended["future_purpose"] = ["choice": "future_choice", "revision": "future_revision"]
        let original = try user(with: extended)
        #expect(original.aiConsents?["future_purpose"]?.choice?.rawValue == "future_choice")

        let data = try APIClient.jsonEncoder.encode(original)
        let encoded = try object(data)
        let encodedPurposes = try #require(encoded["ai_consents"] as? [String: Any])
        #expect(Set(encodedPurposes.keys) == ["coach", "meal_photo", "future_purpose"])
        let cached = try APIClient.jsonDecoder.decode(User.self, from: data)
        let cachedConsents = try #require(cached.aiConsents)
        let originalConsents = try #require(original.aiConsents)
        #expect(Set(cachedConsents.keys) == Set(originalConsents.keys))
        for (purpose, originalConsent) in originalConsents {
            let cachedConsent = try #require(cachedConsents[purpose])
            #expect(cachedConsent.choice == originalConsent.choice)
            #expect(cachedConsent.policyVersion == originalConsent.policyVersion)
            #expect(cachedConsent.decidedAt == originalConsent.decidedAt)
            #expect(cachedConsent.revision == "")
        }
    }

    @Test func aMalformedConsentEntryDoesNotHideTheOtherPurposes() throws {
        let coach = try json("ai_consent_purpose_granted")
        let photo = try json("ai_consent_purpose_never_asked")
        let decoded = try user(with: [
            "coach": coach, "meal_photo": photo, "future_purpose": ["revision": 42], "null_purpose": NSNull()
        ])
        #expect(decoded.aiConsents?["coach"]?.choice == .granted)
        #expect(decoded.mealPhotoConsent?.revision == "Kd82nQp4WxT7")
        #expect(decoded.aiConsents?["future_purpose"] == nil)
        #expect(decoded.aiConsents?["null_purpose"] == nil)
        #expect(try user(with: [coach]).aiConsents == nil)
    }

    @Test func absentAndNullConsentMapsDecodeAsNilAndAreOmittedOnEncode() throws {
        let absent = try user(with: nil)
        let null = try user(with: NSNull())
        #expect(absent.aiConsents == nil)
        #expect(null.aiConsents == nil)
        let encoded = try object(APIClient.jsonEncoder.encode(null))
        #expect(encoded["ai_consents"] == nil)
    }

    @Test func imagePostEncodesTheContractKeysAndPaddedBase64() throws {
        var post = NutritionRecognitionImagePost(
            clientRequestId: try uuid("2f9c1b7e-6a43-4d58-9e0b-7c1a5d3e8f12"), inputMethod: .photoCapture,
            consumedAt: try date("2026-12-07T19:30:00+01:00"), timezone: "Europe/Berlin", mealType: "dinner",
            language: "de-DE", market: "DE", aiConsentRevision: "Rm5xH8cL1vB6", image: Data("not a real photo".utf8)
        )
        let actual = try object(APIClient.encodeMealRecognitionImage(post))
        var expected = try json("meal_recognition_image_post")
        // Swift emits UUIDs in uppercase and RFC3339 timestamps in UTC.
        let fixtureID = try #require(expected["client_request_id"] as? String)
        expected["client_request_id"] = try uuid(fixtureID).uuidString
        let fixtureInstant = try #require(expected["consumed_at"] as? String)
        let encodedInstant = try #require(actual["consumed_at"] as? String)
        #expect(try date(encodedInstant) == date(fixtureInstant))
        expected["consumed_at"] = encodedInstant
        #expect(actual as NSDictionary == expected as NSDictionary)
        #expect(actual["image"] as? String == "bm90IGEgcmVhbCBwaG90bw==")

        post.market = nil
        expected["market"] = nil
        #expect(try object(APIClient.encodeMealRecognitionImage(post)) as NSDictionary == expected as NSDictionary)
    }

    @Test func confirmEncodesTheEditedListAndOmitsMissingFields() throws {
        let confirm = NutritionRecognitionConfirm(items: [
            .init(draftItemId: try uuid("b1c2d3e4-f5a6-4b7c-8d9e-0f1a2b3c4d51"),
                  foodId: try uuid("0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c01"), quantity: 1, unit: "portion",
                  portionId: try uuid("5d0b8c1e-2f47-4a6b-8e13-91c2d4e5f602"), language: "de-DE"),
            .init(foodId: try uuid("9d4e6f80-1b2c-4d3e-8f50-7a8b9c0d1e09"), quantity: 30, unit: "g", language: "de-DE"),
        ], name: "Abendessen")
        let actual = try object(APIClient.jsonEncoder.encode(confirm))
        var expected = try json("meal_recognition_confirm")
        var items = try #require(expected["items"] as? [[String: Any]])
        // The example uses explicit null for the added item. The app omits the key.
        items[1]["draft_item_id"] = nil
        for index in items.indices {
            for key in ["draft_item_id", "food_id", "portion_id"] {
                if let id = items[index][key] as? String { items[index][key] = try uuid(id).uuidString }
            }
        }
        expected["items"] = items
        #expect(actual as NSDictionary == expected as NSDictionary)
    }

    @Test(arguments: [
        (AIConsentChoice.granted, "Kd82nQp4WxT7" as String?, "ai_consent_post_meal_photo_granted"),
        (.declined, nil, "ai_consent_post_meal_photo_declined"),
    ])
    func consentPostsEncodeTheContract(_ choice: AIConsentChoice, _ revision: String?, _ fixture: String) throws {
        var post = AIConsentPost(choice: choice, policyVersion: "2027-01-15", appVersion: "1.3.0 (58)",
                                 revision: revision, purpose: .mealPhoto)
        var expected = try json(fixture)
        #expect(try object(APIClient.jsonEncoder.encode(post)) as NSDictionary == expected as NSDictionary)
        post.purpose = nil
        expected["purpose"] = nil
        #expect(try object(APIClient.jsonEncoder.encode(post)) as NSDictionary == expected as NSDictionary)
    }

    @Test(arguments: [
        (APIErrorCode.aiConsentRequired, "ai_consent_required", "00000000-0000-7000-8000-000000000412"),
        (.recognitionQuota, "recognition_quota", "00000000-0000-7000-8000-000000000413"),
        (.imageUnsupported, "image_unsupported", "00000000-0000-7000-8000-000000000414"),
        (.recognitionNotOpen, "recognition_not_open", "00000000-0000-7000-8000-000000000415"),
    ])
    func recognitionErrorsKeepTheirCodesAndRequestIDs(_ code: APIErrorCode, _ rawCode: String, _ id: String) throws {
        let body = try Fixture.decode(APIErrorBody.self, "meal_recognition_error_\(rawCode)")
        #expect(body.code == code)
        #expect(body.rawCode == rawCode)
        #expect(body.requestId == id)
        #expect(!code.isGate)
    }

    @Test func consentChangedIsKnownAndFutureErrorsKeepTheirRawCode() throws {
        let changed = Data(#"{"error":"conflict","code":"consent_changed"}"#.utf8)
        let known = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: changed)
        #expect(known.code == .consentChanged)
        #expect(known.rawCode == "consent_changed")
        #expect(!APIErrorCode.consentChanged.isGate)

        let future = Data(#"{"error":"synthetic","code":"future_recognition_code"}"#.utf8)
        let unknown = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: future)
        #expect(unknown.code == nil)
        #expect(unknown.rawCode == "future_recognition_code")
    }
}
