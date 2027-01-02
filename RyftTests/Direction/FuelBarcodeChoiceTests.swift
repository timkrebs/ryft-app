#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionFuelReviewTests {
    #if targetEnvironment(simulator)
    @Test(.timeLimit(.minutes(1)))
    func firstBarcodePresentationCanCloseAndReopenWithoutTheCamera() async throws {
        let env = AppEnvironment.test(flags: [.nutritionEnabled: true])
        let account = try #require(env.auth.accountID)
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://nutrition-review.test"))
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "UTC")
        let context = MealPhotoPickerPresentation.Context(diary: diary, mealType: nil, mealTypeDisabled: false,
                                                          locale: NutritionCatalogLocale(), saved: {})
        var cancelled = 0
        let entry = ScannerEntry(context: context, api: api) { cancelled += 1 }
            .environment(\.appEnvironment, env)
            .environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 393, height: 852, entry) { host in
            for number in 1 ... 2 {
                try await host.wait("scanner controls") {
                    host.presentedNodes()?.contains { $0.identifier == "nutrition.scan.retry" } == true
                }
                try await host.waitForTransitions()
                let close = try #require(host.presentedNodes()?.first { $0.identifier == "nutrition.scan.close" })
                #expect(close.isEnabled && close.frame.height >= 44)
                #expect(close.activate())
                try await host.wait("one cancellation") { cancelled == number }
                if number == 1 {
                    let reopen = try #require(host.nodes().first { $0.identifier == "test.reopen" })
                    #expect(reopen.activate())
                }
            }
        }
        #expect(cancelled == 2)
    }

    @Test(.timeLimit(.minutes(1)))
    func changingAccountsClosesTheScannerWithoutCallingThePreviousEditor() async throws {
        let rig = WipeHarness()
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.nutritionEnabled] = true
        let account = try #require(rig.env.auth.accountID)
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://nutrition-review.test"))
        let diary = NutritionDiaryModel(env: rig.env, api: api, account: account, timezone: "UTC")
        try #require(diary.hasCurrentAccount)
        let context = MealPhotoPickerPresentation.Context(diary: diary, mealType: nil, mealTypeDisabled: false,
                                                          locale: NutritionCatalogLocale(), saved: {})
        var cancelled = false
        let entry = ScannerEntry(context: context, api: api) { cancelled = true }
            .environment(\.appEnvironment, rig.env)
            .environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 393, height: 852, entry) { host in
            try await host.wait("scanner visible") {
                host.presentedNodes()?.contains { $0.identifier == "nutrition.scan.close" } == true
            }
            try await host.waitForTransitions()
            await rig.auth.signOut()
            await rig.signIn(WipeHarness.b)
            try await host.wait("stale scanner dismissed") { host.presentedNodes() == nil }
            try await host.waitForTransitions()
            #expect(!cancelled)
        }
    }

    private struct ScannerEntry: View {
        let context: MealPhotoPickerPresentation.Context
        let api: APIClient
        let cancel: () -> Void
        @State private var opened = true

        var body: some View {
            Button("Open") { opened = true }
                .accessibilityIdentifier("test.reopen")
                .modifier(DirectionNutritionScanner(isPresented: $opened, context: context, api: api,
                                                     startsWithBarcode: true, onBarcode: { _ in Issue.record("Unexpected barcode") },
                                                     manual: {}, search: {}, cancel: cancel))
        }
    }
    #endif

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
