#if DEBUG
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite("Plus preview · nutrition", .serialized)
struct SummitFoodTests {
    private func scan(_ food: SummitFood) throws {
        let token = try #require(food.beginScan())
        try #require(food.finish(token))
    }

    @Test func scanLineRunsOutAndBackOnce() {
        #expect(abs(SummitFoodCamera.position(0) - 0.1) < 0.0001)
        #expect(abs(SummitFoodCamera.position(0.8) - 0.89) < 0.0001)
        #expect(abs(SummitFoodCamera.position(1.6) - 0.1) < 0.0001)
        #expect(abs(SummitFoodCamera.position(2) - 0.1) < 0.0001)
    }

    @Test func fixedPhotoIsLocalAndDecodable() throws {
        let bytes = try #require(SummitFoodPhoto.data)
        let image = try #require(UIImage(data: bytes))
        #expect(image.size.width > 320 && image.size.height > 200)
    }

    @Test func allMealIdeasAreIndependentOfSavedPortions() throws {
        let food = SummitFood()
        try scan(food)
        try #require(food.save())
        let before = food.saved
        var names = Set<String>()
        for time in SummitFood.Window.allCases {
            food.window = time
            for plant in [false, true] {
                food.plant = plant
                let title = summit(food.ideaKey)
                #expect(title != food.ideaKey)
                names.insert(title)
                #expect(food.saved == before && !food.dirty)
            }
        }
        #expect(names.count == 6)
    }

    @Test func demoTotalsAndIsolatedEdits() throws {
        let food = SummitFood()
        try scan(food)
        #expect(food.calories == nil && !food.dirty)
        #expect(food.draft?.totals == SummitFood.Totals(kcal: 542, protein: 39, carbs: 52, fat: 20))
        food.adjust(.rice, by: 10)
        #expect(food.draft?.totals == SummitFood.Totals(kcal: 555, protein: 39, carbs: 55, fat: 20))
        #expect(food.calories == nil && food.dirty)
        #expect(food.beginScan() == nil)
        try #require(food.save())
        #expect(!food.save() && !food.dirty && food.calories == 555)
        let original = food.saved
        food.edit()
        food.adjust(.rice, by: -10)
        food.setMeal(.dinner)
        food.setTime(.distantPast)
        #expect(food.saved == original && food.dirty)
        food.discard()
        #expect(food.saved == original && !food.dirty)
        food.edit()
        food.adjust(.rice, by: -10)
        try #require(food.save())
        #expect(food.calories == 542)
        #expect(SummitFood().calories == nil)
    }

    @Test func coachContextContainsOnlySavedTotals() throws {
        let food = SummitFood()
        try scan(food)
        #expect(food.savedContext == nil)
        try #require(food.save())
        let summary = summit("summit_food_context", 542, 39, 52)
        #expect(food.savedContext == summary)
        food.edit()
        food.adjust(.rice, by: 10)
        #expect(food.savedContext == summary)
        try #require(food.save())
        #expect(food.savedContext == summit("summit_food_context", 555, 39, 55))
    }

    @Test func cancelledOrDuplicateResponsesCannotResurrectADraft() throws {
        let food = SummitFood()
        let old = try #require(food.beginScan())
        #expect(food.beginScan() == nil)
        food.cancel(old)
        let next = try #require(food.beginScan())
        food.cancel(old)
        #expect(!food.finish(old) && food.draft == nil)
        try #require(food.finish(next))
        #expect(!food.finish(next))
        try #require(food.save())
        let cancelled = try #require(food.beginScan())
        food.discard()
        #expect(!food.finish(cancelled) && food.draft == nil && food.calories == 542)
    }

    @Test func zeroRemovesIngredientsAndAnEmptyPlateCannotBeSaved() throws {
        let food = SummitFood()
        try scan(food)
        for _ in 0..<90 { food.adjust(.rice, by: 10) }
        #expect(food.draft?.grams[.rice] == 800)
        for _ in 0..<81 { food.adjust(.rice, by: -10) }
        #expect(food.draft?.grams[.rice] == nil)
        food.remove(.salmon)
        food.remove(.broccoli)
        #expect(!food.canSave && !food.save() && food.calories == nil)
        food.add(.rice)
        food.add(.rice)
        #expect(food.canSave && food.draft?.totals.kcal == 208)
    }
}
#endif
