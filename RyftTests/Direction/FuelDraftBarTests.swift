#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func changingQueryClearsOnlyThisEditorsAnchor() {
        let memory = FuelSearchMemory()
        memory.update("Milch")
        memory.anchor = UUID()
        memory.update("Milch")
        #expect(memory.anchor != nil)
        #expect(FuelSearchMemory().query.isEmpty)
        memory.update("Hafer")
        #expect(memory.anchor == nil)
    }

    @Test func selectionBarLayouts() async throws {
        try await check(FuelDraftBar.sample, "selection", required: ["nutrition.reviewMeal", "fuel.selection.energy"])
        try await check(FuelDraftBar.sample.dynamicTypeSize(.accessibility1), "selection-large",
                        width: 320, height: 1250, language: "en_US")
    }

    @Test func draftTotalRequiresEveryRowAndFollowsUndo() throws {
        let rows = FuelShelfView.sample.recent
        var items = rows.compactMap { $0.quickSelection?.draft(food: $0, inputMethod: "manual_search", language: "de") }
        #expect(NutritionDraftItem.estimatedTotal(items) == 561)
        items.removeLast()
        #expect(NutritionDraftItem.estimatedTotal(items) == 454)
        items.append(NutritionDraftItem(name: "Unknown", inputMethod: "manual_entry", selection: .init(foodId: UUID())))
        #expect(NutritionDraftItem.estimatedTotal(items) == nil)
    }
}
#endif
