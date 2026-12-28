#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func recentFoodUsesNewSelection() throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let foods = FuelFoodShelf.recent([meal, meal])
        #expect(foods.count == 1)
        let food = try #require(foods.first)
        let choice = try #require(food.quickSelection)
        #expect(choice.kcal == 78)
        let item = choice.draft(food: food, inputMethod: "manual_search", language: "de")
        #expect(item.request.foodId == NutritionDiaryFixtures.foodID)
        #expect(item.request.quantity == 150)
        #expect(item.request.itemId == nil)
    }

    @Test func shelfKeepsOnlyPrivateOrFavoriteMatches() throws {
        var shelf = FuelFoodShelf()
        var food = try #require(FuelShelfView.sample.recent.first)
        shelf.record(food)
        #expect(shelf.known.isEmpty)
        food.favorited = true
        shelf.record(food)
        food.favorited = nil
        shelf.record(food)
        #expect(shelf.known.count == 1)
        #expect(shelf.known.first?.favorited == true)
        food.favorited = false
        shelf.record(food)
        #expect(shelf.known.isEmpty)
        for _ in 0..<72 {
            shelf.record(.init(id: UUID(), name: "Test", brand: "", type: "custom", quality: "user_reported"))
        }
        #expect(shelf.known.count == 60)
    }

    @Test func entryLayouts() async throws {
        let entry = FuelEditorPage(title: Text("Search foods"), back: {}) { FuelShelfView.sample }
        try await check(entry, "food-shelf", required: ["fuel.shelf.recent", "fuel.shelf.favorites", "fuel.shelf.own"])
        try await check(entry.dynamicTypeSize(.accessibility2), "food-shelf-large", width: 320, height: 1300, language: "en_US")
        let portions = FuelEditorPage(title: Text("Amount"), back: {}) {
            FuelServingTotals(values: [.energy: 150])
            FuelAmountChoices(unit: "ml", quantity: 250, choose: { _ in })
        }
        try await check(portions, "food-amounts", required: ["fuel.amount.250"])
        let env = AppEnvironment.test(flags: [.nutritionEnabled: true])
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://food-entry.test"))
        let model = NutritionDiaryModel(env: env, api: api, account: try #require(env.auth.accountID), timezone: "Europe/Berlin")
        let editor = DirectionLiveFuelEditor(diary: model, api: api, slot: .breakfast, meal: nil,
                                             scan: false, barcode: false, saved: {}, close: {}).environment(\.appEnvironment, env)
        try await check(editor, "food-start", required: ["direction.food.scan", "fuel.shelf.recent"])
    }
}
#endif
