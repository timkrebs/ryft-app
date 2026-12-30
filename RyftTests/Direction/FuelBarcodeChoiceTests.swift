#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    @Test func previewAndRetryWithNoCamera() async throws {
        try await check(DirectionScanBoard.controls(barcode: true), "scanner-code")
        try await check(DirectionScanBoard.controls(barcode: false), "scanner-photo", language: "en_US")
        #if targetEnvironment(simulator)
        let unavailable = DirectionScanControls(barcode: true, offersPhoto: false, active: true, close: {},
                                               selectPhoto: {}, selectBarcode: {}, manual: {}, search: {},
                                               pick: {}, snap: { _ in }, lookup: { _ in })
            .environment(\.scenePhase, .active)
        try await check(unavailable, "scanner-retry", required: ["nutrition.scan.retry"])
        try await check(unavailable.dynamicTypeSize(.accessibility1), "scanner-retry-large",
                        width: 320, height: 760, language: "en_US", required: ["nutrition.scan.retry"])
        #endif
    }

    @Test func cachedProductIsReadOnly() async throws {
        let match = NutritionFoodMatch(id: UUID(), name: "Haferdrink", brand: "Natur", type: "branded", quality: "source_reported")
        let page = FuelEditorPage(title: Text("Barcode"), back: {}) { FuelCachedBarcode(match: match) }
        try await check(page, "barcode-cached", required: ["fuel.barcode.cached"])
    }

    @Test func missingBarcodeHasNameSearchAndRescanInReadOnlyMode() async throws {
        let result = try APIClient.jsonDecoder.decode(NutritionBarcodeResult.self, from: Data(NutritionCatalogFixtures.barcodeMiss.utf8))
        let page = FuelEditorPage(title: Text("Barcode"), back: {}) {
            FuelBarcodeMatches(choice: .init(result: result, selected: []), open: { _ in }, search: {}, rescan: {}, canAdd: false)
        }
        let required = ["fuel.barcode.noMatch", "fuel.barcode.name", "fuel.barcode.rescan"]
        try await check(page, "barcode-empty", required: required)
        try await check(page.dynamicTypeSize(.accessibility1), "barcode-empty-large",
                        width: 320, height: 1100, language: "en_US", required: required)
    }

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
