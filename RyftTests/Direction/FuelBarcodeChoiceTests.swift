#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func onlyOneNewUnambiguousProductOpensDirectly() throws {
        let example = FuelBarcodeMatches.sample()
        let food = try #require(example.choice.result.matches.first)
        func single(_ foods: [NutritionFoodMatch], conflict: Bool = false, truncated: Bool = false,
                    selected: Set<UUID> = []) -> NutritionFoodMatch? {
            let result = NutritionBarcodeResult(gtin: "04000000001010", matches: foods, conflicted: conflict, truncated: truncated)
            return FuelBarcodeChoice(result: result, selected: selected).single
        }
        #expect(single([food]) == food)
        #expect(single([]) == nil)
        #expect(single([food], selected: [food.id]) == nil)
        #expect(single([food], conflict: true) == nil)
        #expect(single([food], truncated: true) == nil)
        #expect(single(example.choice.result.matches) == nil)
    }

    @Test func compareBarcodeProducts() async throws {
        let view = FuelEditorPage(title: Text("Barcode"), back: {}) { FuelBarcodeMatches.sample() }
        try await check(view, "barcode-choice", required: ["fuel.barcode.name", "fuel.barcode.rescan"])
        try await check(view.dynamicTypeSize(.accessibility1), "barcode-large", width: 320, height: 1300, language: "en_US")
    }
}
#endif
