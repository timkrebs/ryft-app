#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct DirectionFuelReviewTests {
    @Test func codePreservesLeadingZerosAndRejectsPartialOrMixedInput() {
        for code in ["01234567", "012345678901", "0123456789012", "01234567890123"] {
            #expect(FuelMeasure.isCode(code))
        }
        for code in ["", "1234567", "012345678", "12345ABC", "01234567 ", "012345678901234"] {
            #expect(!FuelMeasure.isCode(code))
        }
    }

    @Test func editedQuantityPreservesSnapshotsUntilARealChange() throws {
        let locale = Locale(identifier: "de_DE")
        let selection = NutritionMealSelection(itemId: UUID(), foodId: UUID(), quantity: 1.5, unit: "portion", portionId: UUID())
        var item = NutritionDraftItem(name: "Apple", inputMethod: "manual_entry", selection: selection, portionLabel: "Apfel", weightG: 225)
        try item.applyQuantity("1,5", locale: locale)
        #expect(item.request == NutritionMealSelection(itemId: selection.itemId))
        #expect(throws: NutritionInputError.self) { try item.applyQuantity("", locale: locale) }
        #expect(item.selection == selection)
        try item.applyQuantity("2,5", locale: locale)
        #expect(item.request.itemId == nil && item.request.quantity == 2.5)
        #expect(item.request.foodId == selection.foodId && item.request.portionId == selection.portionId)
        #expect(item.request.language == NutritionCatalogLocale(locale: locale).language)
        #expect(item.gramsPerUnit == 150)
    }

    @Test func liveMealReviewAndQuantity() async throws {
        let meal = try APIClient.jsonDecoder.decode(NutritionMeal.self, from: Data(NutritionDiaryFixtures.meal.utf8))
        let env = AppEnvironment.test(flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://nutrition-review.test"))
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: meal.timezone)
        let manual = DirectionLiveFuelEditor(diary: diary, api: api, slot: .snack, meal: nil,
                                             manual: true, scan: false, barcode: false, saved: {}, close: {})
            .environment(\.appEnvironment, env)
        try await check(manual, "manual-start", required: ["fuel.label.name", "fuel.label.save"])
        let review = DirectionLiveFuelEditor(diary: diary, api: api, slot: .dinner, meal: meal,
                                             scan: false, barcode: false, saved: {}, close: {})
            .environment(\.appEnvironment, env)
        try await check(review, "meal-review", width: 375, height: 900,
                        required: ["nutrition.meal.quantity", "nutrition.meal.remove", "nutrition.addFood", "nutrition.meal.save"])
        let item = try #require(meal.items.first)
        let quantity = FuelMealQuantity(item: .constant(NutritionDraftItem(item)))
        try await check(quantity, "meal-quantity", width: 375, required: ["nutrition.quantity.apply"])
        try await check(quantity.dynamicTypeSize(.accessibility2), "meal-quantity-accessible", width: 320, language: "en_US")
    }

    @Test func previewSurfaces() async throws {
        let home = ScrollView {
            DirectionFuelHome(data: .orchardPreview,
                              actions: FuelHomeActions(day: { _ in }, search: { _ in }, manual: {}, barcode: {}, scan: {},
                                                       meal: { _ in }, water: {}, glass: {}))
                .padding(.horizontal, 14)
        }
        .background(DirectionColor.cloud)
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated)))
        try await check(home, "home", height: 960, required: ["fuel.add.search", "fuel.add.manual", "fuel.add.barcode", "fuel.add.photo"])
        let label = FuelLabelForm(entry: .constant(.init(name: "Skyr", energy: "63", amount: "150")),
                                  busy: false, failure: nil, close: {}, save: {})
        try await check(label, "manual", required: ["fuel.label.name", "fuel.label.kcal", "fuel.label.amount", "fuel.label.total", "fuel.label.save"])
        try await check(label.dynamicTypeSize(.accessibility2), "manual-large", width: 320, height: 1400, language: "en_US")
        try await check(home.dynamicTypeSize(.accessibility5), "large", width: 375)
        try await check(home, "english", width: 375, language: "en_US")
        try await check(DirectionScanBoard.controls(barcode: false), "photo")
        try await check(DirectionScanBoard.controls(barcode: true), "barcode")
        try await check(DirectionScanBoard.review(), "review")
        try await check(FuelBalanceSheet(data: .orchardPreview, actions: FuelHomeActions(), macrosFirst: false, finish: { _ in }), "balance")
        try await check(FuelCalendar(data: .orchardPreview, choose: { _ in }), "calendar")
    }

    private func hasField(_ id: String, in view: UIView) -> Bool {
        if let field = view as? UITextField, field.accessibilityIdentifier == id { return true }
        return view.subviews.contains { hasField(id, in: $0) }
    }

    private func check<V: View>(_ view: V, _ name: String, width: CGFloat = 393, height: CGFloat = 852,
                                language: String = "de_DE", required: [String] = []) async throws {
        let page = view.directionPresented().environment(\.locale, Locale(identifier: language))
        try await HostedWindow.run(width: width, height: height, page) { host in
            try await host.settle()
            #expect(!host.window.subviews.isEmpty)
            for id in required {
                try await host.wait(id) {
                    if ["fuel.label.name", "fuel.label.kcal", "fuel.label.amount"].contains(id) { return hasField(id, in: host.window) }
                    return host.nodes().contains { $0.identifier == id }
                }
            }
            let folder = DirectionSources.repo.appendingPathComponent("build/FuelReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.waitForTransitions()
            try await Task.sleep(for: .milliseconds(1500))
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
        }
    }
}
#endif
