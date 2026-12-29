#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func removeAndUndoStayInOneDraft() {
        let row = NutritionDraftItem(name: "Apfel", inputMethod: "manual_search", selection: .init(foodId: UUID()))
        let other = NutritionDraftItem(name: "Milch", inputMethod: "barcode", selection: .init(foodId: UUID()))
        let removed = FuelRemoval(item: row, index: 1, remaining: [other.id])
        #expect(removed.canRestore(in: [other]))
        #expect(!removed.canRestore(in: [row]))
        #expect(!removed.canRestore(in: [other, row]))
        #expect(!removed.canRestore(in: []))
        #expect(FuelRemoval.reveal(.init(width: 8, height: 100)) == nil)
        #expect(FuelRemoval.reveal(.init(width: -65, height: 6)) == true)
        #expect(FuelRemoval.reveal(.init(width: 72, height: -8)) == false)
    }

    @Test func addToPopulatedSlotAndFirstDay() async throws {
        let actions = FuelHomeActions(day: { _ in }, search: { _ in }, manual: {}, barcode: {}, scan: {},
                                      meal: { _ in }, water: {}, glass: {})
        func day(_ data: FuelHomeData) -> some View {
            ScrollView {
                DirectionFuelHome(data: data, actions: actions).padding(.horizontal, 14)
            }
            .background(DirectionColor.cloud)
            .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated, motion: false)))
        }
        try await check(day(.orchardPreview), "filled-day", height: 1060, required: ["fuel.meal.add.breakfast"])
        var empty = FuelHomeData.orchardPreview
        empty.meals = [:]
        empty.energy = FuelAmount(value: 0, target: 2200)
        empty.water = nil
        try await check(day(empty), "first-day", required: ["fuel.meal.first"])
    }
}
#endif
