#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction shell", .serialized)
struct DirectionShellTests {
    @Test("The default root opens Today, and Quick Add presents and dismisses over each of the four tabs")
    func quickAddOnEveryTab() async throws {
        let suite = "direction.shell.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let root = DirectionRoot(defaults: DirectionDefaults(store: defaults), arguments: ["RYFT", "-DirectionStart", "app"])
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            @MainActor func tab(_ name: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.tab.\(name)" }
            }
            try await window.wait("Today selected on launch") { tab("today")?.isSelected == true }
            #expect(window.nodes().filter { $0.identifier?.hasPrefix("direction.tab.") == true }.count == 4)
            for name in ["today", "train", "fuel", "health"] {
                let button = try #require(tab(name))
                #expect(button.activate())
                try await window.wait("selected \(name)") { tab(name)?.isSelected == true }
                let heading = String(localized: String.LocalizationValue(name), table: "Direction")
                try await window.wait("visible \(name) heading") {
                    window.nodes().contains { $0.label == heading && $0.traits.contains(.header) }
                }
                let quickAdd = try #require(window.nodes().first { $0.identifier == "direction.quick-add" })
                #expect(quickAdd.activate())
                let close = String(localized: "close", table: "Direction")
                @MainActor func closeButton() -> HostedWindow.Node? {
                    guard let view = window.presentedView else { return nil }
                    return window.nodes(in: view).first { $0.label == close }
                }
                try await window.wait("sheet close button over \(name)") { closeButton() != nil }
                let dismiss = try #require(closeButton())
                #expect(dismiss.activate())
                try await window.wait("dismiss back to \(name)") { window.presentedView == nil && tab(name)?.isSelected == true }
            }

            let temperature = String(localized: "temp", table: "Direction")
            @MainActor func chip() -> HostedWindow.Node? {
                window.nodes().first { $0.label == temperature && $0.traits.contains(.button) }
            }
            let target = try #require(chip())
            #expect(target.frame.width >= 44 && target.frame.height >= 44)
            #expect(target.activate())
            try await window.wait("temperature selected") { chip()?.isSelected == true }
            let fuel = try #require(tab("fuel"))
            #expect(fuel.activate())
            try await window.wait("Fuel selected") { tab("fuel")?.isSelected == true }
            let health = try #require(tab("health"))
            #expect(health.activate())
            try await window.wait("Health remembers the selected chip") { tab("health")?.isSelected == true && chip()?.isSelected == true }
        }
    }

    @Test("Log meal dismisses Quick Add and selects Fuel")
    func logMealOpensFuel() async throws {
        let suite = "direction.shell.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let root = DirectionRoot(defaults: DirectionDefaults(store: defaults), arguments: ["RYFT", "-DirectionStart", "app"])
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("Today selected") {
                window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected }
            }
            let quickAdd = try #require(window.nodes().first { $0.identifier == "direction.quick-add" })
            #expect(quickAdd.activate())
            let label = String(localized: "log_meal_tile", table: "Direction")
            @MainActor func mealButton() -> HostedWindow.Node? {
                window.presentedNodes()?.first { $0.label == label && $0.traits.contains(.button) }
            }
            try await window.wait("Log meal button") { mealButton() != nil }
            let meal = try #require(mealButton())
            #expect(meal.activate())
            try await window.wait("Fuel selected after dismissal") {
                window.presentedView == nil && window.nodes().contains { $0.identifier == "direction.tab.fuel" && $0.isSelected }
            }
        }
    }

    @Test("Quick Add returns shake focus to the root and a shake in Quick Add opens the controls")
    func quickAddShakeResponder() async throws {
        let suite = "direction.shell.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let root = DirectionRoot(defaults: DirectionDefaults(store: defaults), arguments: ["RYFT", "-DirectionStart", "app"])
        try await HostedWindow.run(width: 393, height: 852, Color.clear) { window in
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            window.host.rootView = AnyView(root)

            @MainActor func responder(in controller: UIViewController?) -> DirectionShakeViewController? {
                if let shake = controller as? DirectionShakeViewController { return shake }
                for child in controller?.children ?? [] {
                    if let shake = responder(in: child) { return shake }
                }
                return nil
            }

            @MainActor func openQuickAdd() async throws -> DirectionShakeViewController {
                let button = try #require(window.nodes().first { $0.identifier == "direction.quick-add" })
                #expect(button.activate())
                try await window.wait("Quick Add owns shake focus") {
                    responder(in: window.host.presentedViewController)?.isFirstResponder == true
                }
                return try #require(responder(in: window.host.presentedViewController))
            }

            try await window.wait("root owns shake focus") { responder(in: window.host)?.isFirstResponder == true }
            let shellResponder = try #require(responder(in: window.host))
            _ = try await openQuickAdd()
            let close = String(localized: "close", table: "Direction")
            let button = try #require(window.presentedNodes()?.first { $0.label == close })
            #expect(button.activate())
            try await window.wait("root regains shake focus after Close") { window.presentedView == nil && shellResponder.isFirstResponder }

            let sheetResponder = try await openQuickAdd()
            sheetResponder.motionEnded(.motionShake, with: nil)
            try await window.wait("controls replace Quick Add") {
                window.presentedNodes()?.contains { $0.label == "Reset the prototype" } == true
            }
            #expect(window.host.presentedViewController?.presentedViewController == nil)
        }
    }

    @Test("Device dates follow the tab language across regions and compact values keep their frame notation")
    func deviceReadoutFormats() {
        let fixture = DirectionDeviceFixtures.device
        #expect(fixture.dateLabel(locale: Locale(identifier: "en_DE")) == "Sat, Dec 12")
        #expect(fixture.dateLabel(locale: Locale(identifier: "de_US")) == "Sa., 12. Dez.")
        let english = Locale(identifier: "en_US")
        let german = Locale(identifier: "de_DE")
        #expect(fixture.signedDelta(locale: english) == "+9%")
        #expect(DirectionDeviceFixtures.percent(fixture.sleepScore, locale: english) == "91%")
        #expect(fixture.durationLabel(locale: english) == "7h 32m")
        #expect(DirectionDetailFormat.decimal(DirectionAgeFixture().age, locale: english) == "28.4")
        #expect(DirectionDetailFormat.decimal(DirectionAgeFixture().age, locale: german) == "28,4")
        #expect(DirectionRecoveryFixture(locale: german).respiration.value == "14,2")
        #expect(DirectionRecoveryFixture(locale: german).skinTempTile.value == "−0,2")
    }

    @Test("Specimen opens from the Debug controls")
    func specimenInControls() async throws {
        let suite = "direction.shell.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = DirectionScenarioStore(options: DirectionLaunchOptions(), defaults: DirectionDefaults(store: defaults))
        try await HostedWindow.run(width: 393, height: 852, DirectionControlsSheet(store: store).directionPresented()) { window in
            try await window.wait("Specimen row") { window.node("Specimen", exactly: true) != nil }
            let row = try #require(window.node("Specimen", exactly: true))
            #expect(row.activate())
            try await window.wait("specimen heading") { window.node("Specimen ·") != nil }
        }
    }
}
#endif
