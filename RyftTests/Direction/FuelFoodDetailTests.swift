#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func foodDetailUsesDirectionOutsideTheEditor() async throws {
        let page = NutritionFoodDetailView.specimen()
        let portions = try #require(page.sample?.portions)
        let locale = Locale(identifier: "de_DE")
        #expect(portions[0].detailLabel(language: "de", locale: locale).measure == "150 g")
        let cup = portions[1].detailLabel(language: "de", locale: locale)
        #expect(cup.title == "1 Becher" && cup.measure == "170 g")
        #expect(portions[2].detailLabel(language: "de", locale: locale).measure == "227 g")
        #expect(portions[1].replacing(portions[0], quantity: 0.5) == 0.5)
        #expect(portions[1].replacing(portions[0], quantity: 1) == 1)
        #expect(portions[1].replacing(portions[0], quantity: 0.25) == nil)
        try await check(page, "detail-yogurt", width: 402, height: 874,
                        required: ["direction.food.confirm", "nutrition.food.favorite", "nutrition.mealType",
                                   "nutrition.quantity.multiplier.0.5", "nutrition.measure.grams"])
        try await check(page.dynamicTypeSize(.accessibility2), "detail-large", width: 375, height: 1800,
                        required: ["direction.food.confirm", "nutrition.food.favorite"])
    }

    @Test func barcodeDetailOnlyOffersSupportedMeasure() async throws {
        let page = NutritionFoodDetailView.specimen(drink: true, editing: true).environment(\.directionDiary, true)
        try await check(page, "detail-drink", width: 375, height: 812, language: "en_US",
                        required: ["direction.food.confirm", "nutrition.measure.milliliters", "fuel.amount.250"])
    }
}
#endif
