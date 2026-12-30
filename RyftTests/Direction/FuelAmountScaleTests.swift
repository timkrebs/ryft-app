#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func scaleRejectsInvalidQuantitiesAndRecoversInitialAmount() {
        #expect(FuelScale.half.target(current: 125, original: 250) == 62.5)
        #expect(FuelScale.double.target(current: 125, original: nil) == 250)
        #expect(FuelScale.original.target(current: nil, original: 150) == 150)
        #expect(FuelScale.half.target(current: 1.000001, original: nil) == nil)
        #expect(FuelScale.double.target(current: .infinity, original: nil) == nil)
        #expect(FuelScale.double.target(current: 0, original: nil) == nil)
    }

    @Test func previewUsesLocaleWithoutChangingSnapshot() async throws {
        let locale = Locale(identifier: "de_DE")
        let selection = NutritionMealSelection(itemId: UUID(), foodId: UUID(), quantity: 100, unit: "ml")
        var item = NutritionDraftItem(name: "Haferdrink", inputMethod: "manual_entry", selection: selection)
        #expect(item.previewChangingQuantity("250", locale: locale)?.estimatedEnergy == nil)
        item.previewEnergy(60)
        let updated = try #require(item.previewChangingQuantity("250,0", locale: locale))
        #expect(updated.estimatedEnergy == 150 && updated.request.itemId == nil)
        #expect(item.request.itemId == selection.itemId && item.estimatedEnergy == 60)
        #expect(item.previewChangingQuantity("-2", locale: locale) == nil)
        #expect(item.previewChangingQuantity("0", locale: locale) == nil)
        try await check(FuelMealQuantity(item: .constant(updated)), "scale", required: ["fuel.quantity.energy", "fuel.scale.double"])
    }
}
#endif
