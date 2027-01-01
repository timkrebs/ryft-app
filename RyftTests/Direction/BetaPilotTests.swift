#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct BetaPilotTests {

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func waterDraftPreview(language: String, needsConsent: Bool) async throws {
        var data = FuelHomeData.orchardPreview
        data.waterDraft = "250 ml · 30.12.2026, 08:35"
        data.waterReadOnly = needsConsent
        data.waterConsent = needsConsent
        data.canSaveWaterDraft = !needsConsent
        let actions = FuelHomeActions(reviewConsent: {}, saveWaterDraft: {}, discardWaterDraft: {})
        let view = ScrollView {
            DirectionFuelHome(data: data, actions: actions).padding(.horizontal, 14)
        }.background(DirectionColor.cloud).directionPresented()
            .environment(\.locale, Locale(identifier: language)).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 402, height: 874, view) { host in
            try await host.wait("water draft") { host.nodes().contains { $0.identifier == "fuel.waterDraft.discard" } }
            let ids = Set(host.nodes().map(\.identifier))
            #expect(ids.contains("fuel.waterDraft.save") == !needsConsent)
            try await capture(host, name: "water-draft-\(language)-\(needsConsent)")
        }
    }

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func pendingMealOffersToKeepTheDraft(language: String, readOnly: Bool) async throws {
        let view = DirectionFuelPending(needsSave: true, discardFailed: false, readOnly: readOnly, needsConsent: !readOnly,
                                        locked: false, busy: false, failure: "Stale retry error", retry: {}, discard: {}, close: {})
            .directionPresented().environment(\.locale, Locale(identifier: language))
        try await HostedWindow.run(width: 402, height: 874, view) { host in
            try await host.wait("draft") { host.nodes().contains { $0.identifier == "nutrition.pending.keep" } }
            #expect(!host.nodes().contains { $0.identifier == "nutrition.pending.retry" })
            #expect(host.node("Stale retry error", exactly: true) == nil)
            let mode = readOnly ? "pilot" : "consent"
            try await capture(host, name: "meal-draft-\(mode)-\(language)")
        }
    }

    @Test func heldMealShowsReceiptInsteadOfRetry() async throws {
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        env.nutritionDiaryGate = { .gate(.consentRequired) }
        let account = try #require(env.auth.accountID)
        let api = APIClient(tokens: FakeTokens(), baseURL: URL(string: "https://meal-receipt.test"))
        let diary = NutritionDiaryModel(env: env, api: api, account: account, timezone: "Europe/Berlin")
        let item = NutritionDraftItem(name: "Müsli", inputMethod: "manual_search",
                                      selection: .init(foodId: UUID(), quantity: 100, unit: "g"))
        let meal = NutritionMealEditor.mealWrite(consumedAt: env.clock.now(), timezone: diary.timezone, mealType: .breakfast,
                                                 name: "", notes: "", items: [item])
        await #expect(throws: NutritionInputError.mealConsent) { try await diary.create(meal) }
        let view = NavigationStack {
            NutritionMealEditor(previewing: meal, items: [item], model: diary, api: api)
        }
        .environment(\.appEnvironment, env).environment(\.directionDiary, true)
        .environment(\.locale, Locale(identifier: "de_DE")).directionPresented()
        try await HostedWindow.run(width: 402, height: 874, view) { host in
            try await host.wait("receipt") { host.nodes().contains { $0.identifier == "nutrition.meal.keep" } }
            #expect(!host.nodes().contains { $0.identifier == "nutrition.meal.save" })
            try await capture(host, name: "meal-receipt")
        }
    }

    @Test func localActivityForm() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .activitiesManual: true, .todayMyDay: true])
        rig.api.activitySource.publishesActivities = false
        let draft = AddActivityModel(env: rig.env, day: rig.clock.now().addingTimeInterval(-86_400))
        let live = DirectionLiveActivity(model: draft, env: rig.env) {}
        let locale = Locale(identifier: "de_DE")
        let form = try #require(live.form(locale: locale))
        #expect(form.footer?.contains("nur auf diesem iPhone") == true)
        let view = DirectionAddActivity { live.form(locale: locale) }.directionPresented().environment(\.locale, locale)
        try await HostedWindow.run(width: 402, height: 1280, view) { host in
            try await host.wait("activity") { host.nodes().contains { $0.identifier == "addActivity.save" } }
            try await capture(host, name: "local-activity")
        }
    }

    @Test(arguments: ["de_DE", "en_US"], [DynamicTypeSize.large, .accessibility2, .accessibility5])
    func refusedWorkoutFinish(language: String, size: DynamicTypeSize) async throws {
        let locale = Locale(identifier: language)
        let view = DirectionWorkoutFixtures.screen(finishFailed: true, sheet: .finish, locale: locale)
            .environment(\.locale, locale)
            .environment(\.dynamicTypeSize, size)
            .environment(\.directionQuietMotion, true)
        let height: CGFloat = size == .accessibility5 ? 667 : 812
        try await HostedWindow.run(width: 375, height: height, view) { host in
            try await host.wait("finish error") { host.nodes().contains { $0.identifier == "direction.workout.finishError" } }
            let nodes = host.nodes()
            let error = try #require(nodes.first { $0.identifier == "direction.workout.finishError" })
            let retry = try #require(nodes.first { $0.identifier == "direction.workout.confirmFinish" })
            #expect(error.label == DirectionWorkoutFormat.text("workout_finish_failed", locale: locale))
            let keepGoing = try #require(nodes.first { $0.identifier == "direction.workout.keepGoing" })
            #expect(error.frame.maxY <= keepGoing.frame.minY)
            #expect(keepGoing.frame.maxY <= retry.frame.minY)
            #expect(keepGoing.frame.height >= 44)
            #expect(error.frame.minY >= 0)
            #expect(retry.frame.maxY <= height)
            try await capture(host, name: "workout-finish-\(language)-\(size)")
        }
    }

    private func capture(_ host: HostedWindow, name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/FuelReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }

    @Test(arguments: ["de_DE", "en_US"], [false, true])
    func readOnlyPreview(language: String, empty: Bool) async throws {
        let actions = FuelHomeActions(day: { _ in }, search: { _ in }, barcode: {}, meal: { _ in }, water: {})
        var data = FuelHomeData.readOnlyPreview
        if empty { data.meals = [:] }
        let view = ScrollView {
            DirectionFuelHome(data: data, actions: actions).padding(.horizontal, 14)
        }
        .background(DirectionColor.cloud)
        .environment(\.locale, Locale(identifier: language))
        .environment(\.companionSample, .constant(CompanionSample(kind: .pli, mode: .illustrated, motion: false)))
        .environment(\.directionQuietMotion, true)
        .directionPresented()
        try await HostedWindow.run(width: 402, height: 1000, view) { host in
            try await host.wait("pilot") { host.nodes().contains { $0.identifier == "fuel.readOnly" } }
            let ids = Set(host.nodes().compactMap(\.identifier))
            #expect(ids.contains("fuel.add.search") && ids.contains("fuel.add.barcode"))
            #expect(!ids.contains("fuel.add.manual") && !ids.contains("fuel.add.photo"))
            #expect(!ids.contains("fuel.meal.first"))
            #expect(!ids.contains { $0.hasPrefix("fuel.meal.add.") })
            let suffix = empty ? "-empty" : ""
            try await capture(host, name: "pilot-\(language)\(suffix)")
        }
    }

    @Test(arguments: Array(0...7), [false, true])
    func accessCombination(_ mask: Int, readOnly: Bool) async throws {
        let meals = mask & 1 != 0
        let water = mask & 2 != 0
        let manual = mask & 4 != 0
        let access: DirectionFuelAccess? = meals || water
            ? DirectionFuelAccess(meals: meals, water: water, readOnly: readOnly) { _, _ in AnyView(EmptyView()) } : nil
        var unavailable: Set<DirectionComingSoonArea> = []
        if access == nil { unavailable.insert(.fuel) }
        if !manual { unavailable.insert(.activities) }
        let view = DirectionQuickAdd(data: nil, startWorkout: {}, addActivity: {}, fuel: access == nil ? nil : { _ in }, logMeal: {})
            .background(DirectionColor.cloud)
            .environment(\.directionFuelAccess, access)
            .environment(\.directionComingSoon, unavailable)
            .directionPresented().environment(\.locale, Locale(identifier: "de")).environment(\.timeZone, .gmt)
        try await HostedWindow.run(width: 402, height: 874, view) { window in
            try await window.settle()
            let ids = Set(window.nodes().map(\.identifier))
            if readOnly && mask == 7 { try await capture(window, name: "quick-add") }
            if readOnly && meals { #expect(window.node("Lebensmittel suchen", exactly: true) != nil) }
            if readOnly && water { #expect(window.node("Wasser", exactly: true) != nil) }
            for (key, enabled) in [("start", true), ("journal", true), ("activity", manual), ("barcode", meals), ("meal", meals), ("water", water)] {
                #expect(ids.contains("direction.quick." + key) == enabled, "mask \(mask) key \(key)")
            }
        }
    }
}
#endif
