import Foundation
import Testing
@testable import Ryft

@MainActor
struct MealPhotoReviewModelTests {
    @Test func personalBadgeAndPortionFollowTheCandidateWithoutChangingPreselection() async throws {
        let original = try Rig.json(Fixture.data("meal_recognition_draft_ready"))
        var fields = original
        let items = try #require(fields["items"] as? [[String: Any]])
        var apple = try #require(items.first)
        let candidates = try #require(apple["candidates"] as? [[String: Any]])
        let ordinary = try #require(candidates.last)
        var personal = try Rig.json(Fixture.data("recognition_memory_candidate"))
        personal["match_basis"] = ["personal", "future_basis"]
        apple["candidates"] = [ordinary, personal]
        fields["items"] = [apple]
        let draft = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                     from: JSONSerialization.data(withJSONObject: fields))
        let rig = try Rig(draft: draft)
        let row = try #require(rig.model.rows.first)
        let first = try #require(row.candidates.first)
        let remembered = try #require(row.candidates.last)
        #expect(!first.isPersonal && remembered.isPersonal)
        #expect(row.chosenCandidate?.id == first.id)

        rig.model.chooseCandidate(remembered.id, for: row.id)
        let chosen = try #require(rig.model.rows.first)
        #expect(chosen.chosenCandidate?.id == remembered.id)
        #expect(chosen.amount == NutritionMealSelection(foodId: remembered.id, quantity: 140, unit: "g", portionId: nil))
        await rig.model.save()
        let posted = try #require(Rig.items(rig.api).first)
        #expect(posted["food_id"] as? String == remembered.id.uuidString)
        #expect(posted["quantity"] as? Double == 140 && posted["unit"] as? String == "g")
    }

    @Test func d2_readyReviewPreselectsServerRankedCandidatesWithoutSaving() async throws {
        let rig = try Rig(draft: MockMealPhoto.saveReady)
        let ranked = rig.draft.items.compactMap { $0.candidates.first?.foodId }
        try #require(ranked.count == rig.draft.items.count && ranked.count > 1)
        #expect(rig.model.rows.map(\.chosenCandidate?.foodID) == ranked.map(Optional.some))
        #expect(rig.model.canSave)
        #expect(rig.api.confirmedIDs.isEmpty)
        #expect(rig.saved.isEmpty)

        await rig.model.save()

        let items = try Rig.items(rig.api)
        #expect(items.compactMap { $0["food_id"] as? String } == ranked.map(\.uuidString))
        #expect(rig.api.confirmedIDs == [rig.draft.id])
        #expect(rig.saved.map(\.id) == [rig.meal.id])
    }

    @Test func editedAppleAndAddedWalnutsConfirmTheContractList() async throws {
        let rig = try Rig()
        let apple = rig.model.rows[0]
        rig.model.removeRow(rig.model.rows[2].id)
        rig.model.removeRow(rig.model.rows[1].id)
        let smallApple = UUID(uuidString: "5d0b8c1e-2f47-4a6b-8e13-91c2d4e5f602")
        rig.model.setAmount(.init(foodId: apple.foodID, quantity: 1, unit: "portion", portionId: smallApple), for: apple.id)
        let walnuts = try Rig.walnuts()
        let walnutID = try #require(rig.model.addFood(walnuts))
        rig.model.setAmount(.init(foodId: walnuts.id, quantity: 30, unit: "g"), for: walnutID)
        #expect(rig.api.calls.isEmpty)
        #expect(rig.model.canSave)

        await rig.model.save()

        let posted = try Rig.json(try #require(rig.api.confirms.first))
        let example = try Rig.json(Fixture.data("meal_recognition_confirm"))
        let actual = try #require(posted["items"] as? NSArray)
        let expected = try #require(example["items"] as? [[String: Any]])
        #expect(actual == expected.map { item in
            var fields = item
            if fields["draft_item_id"] is NSNull { fields.removeValue(forKey: "draft_item_id") }
            for key in ["draft_item_id", "food_id", "portion_id"] {
                if let value = fields[key] as? String { fields[key] = value.uppercased() }
            }
            return fields
        } as NSArray)
        #expect(posted["consumed_at"] == nil)
        #expect(posted["timezone"] == nil)
        #expect(posted["meal_type"] == nil)
        #expect(rig.api.confirmedIDs == [rig.draft.id])
        #expect(rig.saved.map(\.id) == [rig.meal.id])
    }

    @Test func drinkEstimateInGlassConfirmsInMilliliters() async throws {
        let rig = try Rig()
        let wine = rig.model.rows[1]
        #expect(wine.kind == .drink)
        #expect(wine.estimate?.unit == .glass)
        #expect(wine.amount?.unit == "ml")
        rig.model.removeRow(rig.model.rows[2].id)
        rig.model.removeRow(rig.model.rows[0].id)

        await rig.model.save()
        let item = try #require(Rig.items(rig.api).first)
        #expect(item["unit"] as? String == "ml")
        #expect(item["quantity"] as? Double == 150)
        #expect(item["portion_id"] == nil)
    }

    @Test(arguments: [false, true])
    func unmatchedRowsBlockSaveUntilReplacedOrRemoved(replace: Bool) async throws {
        let rig = try Rig()
        let quark = rig.model.rows[2]
        #expect(!rig.model.canSave)
        await rig.model.save()
        #expect(rig.api.calls.isEmpty)

        if replace {
            let food = try Rig.walnuts()
            rig.model.replaceFood(for: quark.id, with: food)
            #expect(!rig.model.canSave)
            #expect(rig.model.rows[2].needsAmount)
            rig.model.setAmount(.init(foodId: food.id, quantity: 30, unit: "g"), for: quark.id)
            #expect(rig.model.rows[2].draftItemID == quark.draftItemID)
        } else {
            rig.model.removeRow(quark.id)
        }

        #expect(rig.model.canSave)
        await rig.model.save()
        let items = try Rig.items(rig.api)
        #expect(items.count == (replace ? 3 : 2))
        if replace {
            #expect(items.last?["draft_item_id"] as? String == quark.draftItemID?.uuidString)
        }
    }

    @Test func alternativeCandidateClearsAmountAndLoadsCatalogUnitsLazily() async throws {
        let rig = try Rig()
        let apple = rig.model.rows[0]
        let juice = apple.candidates[1]
        #expect(juice.needsCheck)
        #expect(apple.candidates[0].kcal == 94.64)
        rig.model.chooseCandidate(juice.foodID, for: apple.id)
        #expect(rig.api.calls.isEmpty)
        #expect(rig.model.rows[0].foodID == juice.foodID)
        #expect(rig.model.rows[0].amount == nil)
        #expect(rig.model.rows[0].needsAmount)

        rig.api.foodDetail = NutritionFoodDetail(
            id: juice.foodID, name: "Sample juice", brand: "", type: "generic", quality: "generic",
            densityGMl: 1, qualityProfile: nil, names: [], sources: [], portions: [], nutrients: [])
        let portion = NutritionFoodPortion(id: UUID(), sourceId: UUID(), label: "Sample bottle", labels: nil,
                                          quantity: 1, unit: "portion", weightG: nil, volumeMl: 250, estimated: false)
        rig.api.portions = [portion]
        let choices = try await rig.model.loadUnitChoices(for: apple.id)
        #expect(choices?.metricUnits == ["g", "ml"])
        #expect(choices?.portions == [portion])
        _ = try await rig.model.loadUnitChoices(for: apple.id)
        #expect(rig.api.portionFoodIDs == [juice.foodID])

        rig.model.chooseCandidate(apple.candidates[0].foodID, for: apple.id)
        #expect(rig.model.rows[0].amount == apple.amount)
    }

    @Test func separatesEachConfidenceAndKeepsUnknownAmountsOutOfTheEstimate() throws {
        let json = try #require(JSONSerialization.jsonObject(with: Fixture.data("meal_recognition_draft_ready"))
            as? [String: Any])
        var draft = json
        var items = try #require(draft["items"] as? [[String: Any]])
        var candidates = try #require(items[0]["candidates"] as? [[String: Any]])
        candidates[0]["match_confidence"] = "future"
        items[0]["candidates"] = candidates
        items[0]["recognition_confidence"] = "future"
        items[0]["portion_confidence"] = "high"
        items[0]["kind"] = "future"
        items[0]["unit"] = "future"
        items[0]["assumptions"] = ["One synthetic hint", "Another synthetic hint"]
        draft["items"] = items
        let altered = try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                       from: JSONSerialization.data(withJSONObject: draft))
        let rig = try Rig(draft: altered)
        let apple = rig.model.rows[0]
        #expect(apple.label == "Apfel")
        #expect(apple.kind == .food)
        #expect(apple.estimate == nil)
        #expect(apple.recognitionConfidence == .low)
        #expect(apple.portionConfidence == .high)
        #expect(apple.needsCheck)
        #expect(apple.candidates[0].matchConfidence == .low)
        #expect(apple.candidates[0].needsCheck)
        #expect(apple.assumptions == "One synthetic hint · Another synthetic hint")
        #expect(rig.model.clarifications == altered.clarifications)
    }

    @Test func confirmOnlySendsChangedContextAndRejectsUnsupportedAmounts() async throws {
        let rig = try Rig()
        let wine = rig.model.rows[1]
        rig.model.removeRow(rig.model.rows[2].id)
        rig.model.removeRow(rig.model.rows[0].id)
        for selection in [NutritionMealSelection(foodId: wine.foodID, quantity: 1, unit: "glass"),
                          .init(foodId: wine.foodID, quantity: 1, unit: "serving"),
                          .init(foodId: wine.foodID, quantity: 0, unit: "ml"),
                          .init(foodId: wine.foodID, quantity: 1, unit: "g", portionId: UUID())] {
            rig.model.setAmount(selection, for: wine.id)
            #expect(!rig.model.canSave)
        }
        rig.model.setAmount(.init(foodId: wine.foodID, quantity: 1, unit: "serving", portionId: UUID()), for: wine.id)
        #expect(rig.model.canSave)
        rig.model.updateLogContext(timezone: "Europe/London", mealType: "snack")

        await rig.model.save()

        let posted = try Rig.json(try #require(rig.api.confirms.first))
        #expect(posted["consumed_at"] == nil)
        #expect(posted["timezone"] as? String == "Europe/London")
        #expect(posted["meal_type"] as? String == "snack")
    }

    @Test func saveRequiresOneToFiftyCompleteRows() throws {
        let rig = try Rig()
        for row in rig.model.rows { rig.model.removeRow(row.id) }
        #expect(!rig.model.canSave)

        let walnuts = try Rig.walnuts()
        for _ in 1...50 {
            let id = try #require(rig.model.addFood(walnuts))
            rig.model.setAmount(.init(foodId: walnuts.id, quantity: 30, unit: "g"), for: id)
        }
        #expect(rig.model.canSave)
        #expect(rig.model.addFood(walnuts) == nil)
        #expect(rig.model.rows.count == 50)
    }

    @Test(arguments: ["expired", "discarded", "failed", "gone"])
    func notOpenReadsOnceAndOffersSearch(state: String) async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.http(409, "", requestID: "sample-conflict", code: .recognitionNotOpen))]
        if state == "gone" {
            rig.api.draftResult = .failure(.http(404, ""))
        } else {
            var json = try Rig.json(Fixture.data("meal_recognition_draft_expired"))
            json["state"] = state
            rig.api.draftResult = .success(try APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self,
                                                        from: JSONSerialization.data(withJSONObject: json)))
        }

        await rig.model.save()
        await rig.model.save()

        #expect(rig.api.calls == ["confirm", "draft"])
        let expected: MealPhotoReviewModel.ClosureReason = switch state {
        case "expired": .expired
        case "discarded": .discarded
        case "gone": .gone
        default: .noLongerOpen
        }
        #expect(rig.model.state == .closed(expected, requestID: "sample-conflict"))
        #expect(rig.model.offersSearchInstead)
    }

    @Test func confirm404ClosesWithoutReadingTheDraft() async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.http(404, "", requestID: "sample-missing"))]
        await rig.model.save()

        #expect(rig.api.calls == ["confirm"])
        #expect(rig.model.state == .closed(.gone, requestID: "sample-missing"))
    }

    @Test func discardAndLeaveDeleteOnlyOnceEvenAfterFailure() async throws {
        let rig = try Rig()
        rig.api.discardError = .transport(URLError(.networkConnectionLost))
        await rig.model.discard()
        await rig.model.leave()
        await rig.model.discard()

        #expect(rig.api.calls == ["discard"])
        #expect(rig.api.discardedIDs == [rig.draft.id])
        // F4 (owner-approved behaviour change): a failed DELETE is pending, not discarded.
        #expect(rig.model.state == .discardPending)
        #expect(rig.model.rows.isEmpty)
    }

    @Test func leavingAfterSaveDoesNotDeleteAndConcurrentSaveIsIgnored() async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.onConfirm = { await rig.model.save() }
        await rig.model.save()
        await rig.model.leave()

        #expect(rig.api.calls == ["confirm"])
        #expect(rig.saved.map(\.id) == [rig.meal.id])
    }

    @Test func droppedConfirmConnectionReplaysTheIdenticalBodyOnlyOnSave() async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost))), .success(rig.meal)]
        await rig.model.save()
        #expect(rig.api.calls == ["confirm"])
        #expect(rig.model.canSave)

        await rig.model.save()
        #expect(rig.api.calls == ["confirm", "confirm"])
        #expect(rig.api.confirms.first == rig.api.confirms.last)
        #expect(rig.saved.map(\.id) == [rig.meal.id])
    }

    @Test(arguments: [408, 503])
    func anAmbiguousHTTPAnswerKeepsTheReviewEditableAndReconcilesOnLeave(status: Int) async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.http(status, ""))]
        rig.api.draftResult = .success(try Fixture.decode(NutritionRecognitionDraft.self,
                                                          "meal_recognition_draft_confirmed"))
        rig.api.mealResult = .success(rig.meal)

        await rig.model.save()
        #expect(rig.api.calls == ["confirm"])
        #expect(rig.model.canEdit)

        await rig.model.leave()
        #expect(rig.api.calls == ["confirm", "draft", "meal"])
        #expect(rig.saved.map(\.id) == [rig.meal.id])
        #expect(rig.model.state == .saved)
    }

    @Test func aDefiniteRefusalClearsReplayButStillReconcilesTheOriginalSubmission() async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost))), .failure(.http(422, ""))]
        rig.api.draftResult = .success(rig.draft)
        let discarded = MealPhotoModelAPI.discardedDraft(from: rig.draft)
        rig.api.onDiscard = { [api = rig.api] in api.draftResult = .success(discarded) }

        await rig.model.save()
        #expect(!rig.model.canEdit)
        await rig.model.save()
        #expect(rig.model.canEdit)
        #expect(rig.api.calls == ["confirm", "confirm"])
        #expect(rig.api.confirms.first == rig.api.confirms.last)

        await rig.model.leave()
        #expect(rig.api.calls == ["confirm", "confirm", "draft", "discard", "draft"])
        #expect(rig.saved.isEmpty)
        #expect(rig.model.state == .discarded)
    }

    @Test(arguments: [false, true])
    func leavingAfterAnUnansweredConfirmRecoversTheMeal(whileSaving: Bool) async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(whileSaving ? .http(503, "") : .transport(URLError(.networkConnectionLost)))]
        rig.api.draftResult = .success(try Fixture.decode(NutritionRecognitionDraft.self,
                                                          "meal_recognition_draft_confirmed"))
        rig.api.mealResult = .success(rig.meal)
        if whileSaving { rig.api.onConfirm = { await rig.model.leave() } }

        await rig.model.save()
        await rig.model.leave()
        await rig.model.leave()

        #expect(rig.api.calls == ["confirm", "draft", "meal"])
        #expect(rig.api.readMealIDs == [rig.meal.id])
        #expect(rig.api.discardedIDs.isEmpty)
        #expect(rig.saved.map(\.id) == [rig.meal.id])
        #expect(rig.model.state == .saved)
    }

    @Test(arguments: [false, true])
    func leavingAfterAnUnansweredConfirmRequiresATerminalDraftRead(readFails: Bool) async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost)))]
        rig.api.draftResult = readFails ? .failure(.transport(URLError(.networkConnectionLost))) : .success(rig.draft)
        if !readFails {
            let discarded = MealPhotoModelAPI.discardedDraft(from: rig.draft)
            rig.api.onDiscard = { [api = rig.api] in api.draftResult = .success(discarded) }
        }

        await rig.model.save()
        await rig.model.leave()

        #expect(rig.api.calls == (readFails ? ["confirm", "draft", "discard"] : ["confirm", "draft", "discard", "draft"]))
        #expect(rig.api.discardedIDs == [rig.draft.id])
        #expect(rig.saved.isEmpty)
        #expect(rig.model.state == (readFails ? .discardPending : .discarded))
    }

    @Test(arguments: [false, true])
    func leavingAfterAnUnansweredConfirmDeletesAnExpiredOrMissingDraft(missing: Bool) async throws {
        let rig = try Rig()
        rig.model.removeRow(rig.model.rows[2].id)
        rig.api.confirmResults = [.failure(.transport(URLError(.networkConnectionLost)))]
        rig.api.draftResult = if missing {
            .failure(.http(404, ""))
        } else {
            .success(try Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_expired"))
        }

        await rig.model.save()
        await rig.model.leave()

        #expect(rig.api.calls == ["confirm", "draft", "discard"])
        #expect(rig.api.discardedIDs == [rig.draft.id])
        #expect(rig.model.state == .discarded)
    }

    @MainActor
    private final class Rig {
        let api = MealPhotoModelAPI()
        let draft: NutritionRecognitionDraft
        let meal: NutritionMeal
        let connectivity = ConnectivityMonitor.preview(online: true)
        var saved: [NutritionMeal] = []
        lazy var model = MealPhotoReviewModel(draft: draft, session: MealPhotoSession(api: api), connectivity: connectivity,
                                             onSaved: { [unowned self] in saved.append($0) })

        init(draft: NutritionRecognitionDraft? = nil) throws {
            self.draft = try draft ?? Fixture.decode(NutritionRecognitionDraft.self, "meal_recognition_draft_ready")
            meal = try Fixture.decode(NutritionMeal.self, "meal_recognition_meal")
            api.confirmResults = [.success(meal)]
        }

        static func walnuts() throws -> NutritionFoodMatch {
            let id = try #require(UUID(uuidString: "9d4e6f80-1b2c-4d3e-8f50-7a8b9c0d1e09"))
            return NutritionFoodMatch(id: id, name: "Walnüsse", brand: "", type: "generic", quality: "generic")
        }

        static func json(_ data: Data) throws -> [String: Any] {
            try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        }

        static func items(_ api: MealPhotoModelAPI) throws -> [[String: Any]] {
            let posted = try json(try #require(api.confirms.first))
            return try #require(posted["items"] as? [[String: Any]])
        }
    }
}
