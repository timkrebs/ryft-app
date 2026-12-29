#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func validatedCodesAreNotNumbers() {
        for code in ["96385074", "036000291452", "4006381333931", "04006381333931"] {
            #expect(FuelBarcodeCheck.valid(code))
        }
        for code in ["", "00000000", "4006381333930", "03600029145", "01234ABC", " 96385074"] {
            #expect(!FuelBarcodeCheck.valid(code))
        }
    }

    @Test func copiesNeverPatchTheOriginalOrSilentlyDropRows() throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let item = try #require(meal.items.first)
        let pair = [item, item]
        let copy = try #require(FuelMealCopy.draft(pair, room: 2))
        #expect(copy.count == 2)
        #expect(copy[0].id != copy[1].id)
        #expect(copy[0].request.itemId == nil)
        #expect(copy[0].request.quantity == 150)
        #expect(copy[0].request.foodId == item.foodId)
        #expect(FuelMealCopy.draft(pair, room: 1) == nil)
        let unlinked = NutritionMealItem(id: UUID(), foodId: nil, foodName: "Archived", brand: "", quantity: 1,
                                         unit: "g", portionId: nil, weightG: nil, nutrients: [:], qualityProfile: nil)
        #expect(FuelMealCopy.draft([item, unlinked], room: 2) == nil)
        #expect(FuelMealCopy.draft([], room: 2) == nil)
    }

    @Test func estimatesFollowQuantityAndNeverShowAPartialTotal() throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let original = try #require(meal.items.first)
        var item = NutritionDraftItem(original)
        #expect(NutritionDraftItem.estimatedTotal([item, item]) == 156)
        try item.applyQuantity("75", locale: Locale(identifier: "de_DE"))
        #expect(item.estimatedEnergy == 39)
        let missing = NutritionDraftItem(name: "Unknown", inputMethod: "manual_entry", selection: .init())
        #expect(NutritionDraftItem.estimatedTotal([item, missing]) == nil)
    }

    @Test func copyAndScanLayouts() async throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let card = FuelEditorPage(title: Text("Copy from diary"), back: {}) {
            FuelCopyCard(meal: meal, room: 10, selected: { _ in })
        }
        try await check(card, "copy", required: ["fuel.copy.all"])
        try await check(card.dynamicTypeSize(.accessibility2), "copy-large", width: 320, language: "en_US")
        let env = AppEnvironment.test(flags: [.nutritionEnabled: true])
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://food-copy.test"))
        let model = NutritionDiaryModel(env: env, api: api, account: try #require(env.auth.accountID), timezone: meal.timezone)
        let editor = DirectionLiveFuelEditor(diary: model, api: api, slot: .dinner, meal: meal,
                                             scan: false, barcode: false, saved: {}, close: {}).environment(\.appEnvironment, env)
        try await check(editor, "scan-next", height: 980, required: ["fuel.scan.next", "nutrition.meal.save"])
    }
}
#endif
