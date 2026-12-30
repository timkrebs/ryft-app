#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct BetaPilotTests {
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
