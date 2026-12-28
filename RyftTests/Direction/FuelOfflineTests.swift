#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func offlineFoodAndAmounts() async throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let rows = meal.items.compactMap(FuelOfflineFood.init)
        let entry = try #require(rows.first)
        let locale = Locale(identifier: "de_DE")
        #expect(FuelOfflineFood.filtered(rows + rows, query: "APPLE", locale: locale) == rows)
        #expect(FuelOfflineFood.filtered(rows, query: "wrong", locale: locale).isEmpty)
        let flow = FuelEditorPage(title: Text("Search foods"), back: {}) { FuelOfflineFoods(foods: [entry], add: { _ in }) }
        try await check(flow, "offline", required: ["fuel.offline.add"])
        try await check(flow.dynamicTypeSize(.accessibility2), "offline-large", width: 320, language: "en_US")
    }

    @Test func offlineReviewCanAddAfterRemovalWithoutUnlockingSavedMeals() async throws {
        for (count, allowed, enabled) in [(0, true, true), (2, true, true), (1, false, false), (50, true, false)] {
            let items = (0..<count).map { _ in
                NutritionDraftItem(name: "Apple", inputMethod: "manual_search",
                                   selection: .init(foodId: UUID(), quantity: 150, unit: "g"))
            }
            let view = ScrollView {
                FuelMealFields(items: .constant(items), name: .constant(""), consumedAt: .constant(.now),
                               type: .constant(.lunch), notes: .constant(""), canReuseOffline: allowed,
                               zone: .current, online: false, quantity: { _ in Text("150 g") }, add: {})
            }.directionPresented()
            try await HostedWindow.run(width: 393, height: 852, view) { host in
                try await host.settle()
                try await host.wait("Offline add food availability") {
                    host.nodes().first { $0.identifier == "nutrition.addFood" }?.isEnabled == enabled
                }
            }
        }
    }

    @Test func drinkAtSixtyPerHundredAndUnknownProtein() throws {
        let value = NutritionFoodNutrient(code: "energy_kcal", amount: 60, unit: "kcal", referenceAmount: 100,
                                          referenceUnit: "ml", sourceId: UUID(), method: "label", quality: "source_reported")
        let detail = NutritionFoodDetail(id: UUID(), name: "Haferdrink", brand: "", type: "branded", quality: "source_reported",
                                         densityGMl: nil, qualityProfile: nil, names: [], sources: [], portions: [], nutrients: [value])
        let preview = try #require(NutritionServingPreview(food: detail, quantity: 250, unit: "ml", portion: nil))
        #expect(preview.amounts[.energy] == 150)
        #expect(preview.amounts[.protein] == nil)
    }

    @Test func offlineCacheRejectsExpiredAndOtherMarkets() {
        var cache = NutritionReadCache<String, Int>(lifetime: 120, capacity: 2)
        let start = Date()
        cache.insert(10, for: "DE", at: start)
        cache.insert(20, for: "AT", at: start.addingTimeInterval(1))
        #expect(cache.freshValues(at: start.addingTimeInterval(5)) { $0 == "DE" } == [10])
        #expect(cache.freshValues(at: start.addingTimeInterval(120)) { $0 == "DE" }.isEmpty)
        #expect(cache.freshValues(at: start.addingTimeInterval(-1)) { _ in true }.isEmpty)
    }
}
#endif
