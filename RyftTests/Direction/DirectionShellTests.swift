#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction shell", .serialized)
struct DirectionShellTests {
    private struct FuelProbe: View {
        let mounted: (UUID) -> Void
        @State private var identity = UUID()
        @Environment(\.directionDetailBackdrop) private var backdrop

        var body: some View {
            Text("Fuel").accessibilityIdentifier("test.mountedFuel")
                .onAppear { if !backdrop { mounted(identity) } }
        }
    }

    private struct TabProbe: View {
        let mounted: (UUID) -> Void
        @State private var selected = DirectionTab.today

        var body: some View {
            let read = DirectionUnwiredContent(day: .now, calendar: .current, staleSince: nil, requestID: nil)
            let state = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0,
                                            showsAnnouncement: false, showsWhatsNew: false, generation: 0, comingSoon: [])
            let fuel = DirectionFuelAccess(meals: true, water: true) { _, _ in AnyView(FuelProbe(mounted: mounted)) }
            DirectionAppShell(unwired: read, state: state, sheet: .constant(nil), selection: $selected,
                              profile: .constant(false), actions: DirectionShellActions())
                .environment(\.directionFuelAccess, fuel)
                .directionPresented()
        }
    }

    @Test("Fuel mounts on first selection and retains its state on return")
    func retainVisitedTabs() async throws {
        var identities = Set<UUID>()
        let root = TabProbe { identities.insert($0) }
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            @MainActor func tab(_ name: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.tab." + name }
            }
            try await window.wait("Today") { tab("today")?.isSelected == true }
            #expect(identities.isEmpty)
            for name in ["fuel", "today", "fuel"] {
                let button = try #require(tab(name))
                #expect(button.activate())
                try await window.wait(name) {
                    tab(name)?.isSelected == true && (name != "fuel" || window.nodes().contains { $0.identifier == "test.mountedFuel" })
                }
                #expect(identities.count == 1)
            }
        }
    }

    @Test("The default root opens Today, and Quick Add presents and dismisses over each of the four tabs")
    func quickAddOnEveryTab() async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        let root = DirectionRoot(store: store)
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

            @MainActor func restingTile() -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.health.rhr" && $0.traits.contains(.button) }
            }
            let target = try #require(restingTile())
            #expect(target.frame.width >= 44 && target.frame.height >= 44)
            #expect(target.activate())
            try await window.wait("resting heart rate selected") { restingTile()?.isSelected == true }
            let fuel = try #require(tab("fuel"))
            #expect(fuel.activate())
            try await window.wait("Fuel selected") { tab("fuel")?.isSelected == true }
            let health = try #require(tab("health"))
            #expect(health.activate())
            try await window.wait("Health remembers the selected tile") { tab("health")?.isSelected == true && restingTile()?.isSelected == true }
        }
    }

    @Test("Log meal dismisses Quick Add and selects Fuel")
    func logMealOpensFuel() async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        let root = DirectionRoot(store: store)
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
        try await withKeyRoot { window, _ in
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

    private func withKeyRoot(_ body: (HostedWindow, DirectionScenarioStore) async throws -> Void) async throws {
        let arguments = ["RYFT", "-DirectionStart", "app"]
        let store = DirectionScenarioStore(options: .parse(arguments), comingSoon: [])
        let root = DirectionRoot(store: store)
        try await withKeyWindow(root) { window in try await body(window, store) }
    }

    private func withKeyWindow(_ content: some View, _ body: (HostedWindow) async throws -> Void) async throws {
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, Color.clear) { window in
            let previousKey = window.window.windowScene?.keyWindow
            window.window.makeKey()
            defer { previousKey?.makeKey() }
            try #require(window.window.isKeyWindow)
            window.host.rootView = AnyView(content)
            try await body(window)
        }
    }

    private func responder(in controller: UIViewController?) -> DirectionShakeViewController? {
        if let shake = controller as? DirectionShakeViewController { return shake }
        for child in controller?.children ?? [] {
            if let shake = responder(in: child) { return shake }
        }
        return nil
    }

    @Test("Shake presents controls over the visible cover and returns focus to it",
          arguments: [DirectionShot.Screen.goal, .effort, .ryftPlus])
    func controlsFromCover(_ screen: DirectionShot.Screen) async throws {
        try await withKeyRoot { window, _ in
            try await screen.open(in: window)
            let profileOrEffort = try #require(window.host.presentedViewController)
            let cover = profileOrEffort.presentedViewController ?? profileOrEffort
            try await window.wait("visible cover owns shake focus") { responder(in: cover)?.isFirstResponder == true }
            let shake = try #require(responder(in: cover))
            shake.motionEnded(.motionShake, with: nil)
            try await window.wait("controls over the original cover") {
                cover.presentedViewController != nil && window.nodes(in: window.presentedView).contains { $0.label == "Reset the prototype" }
            }
            let done = try #require(window.nodes(in: window.presentedView).first { $0.label == "Done" })
            try #require(done.activate())
            try await window.wait("same cover regains focus") {
                cover.presentedViewController == nil && window.presentedView === cover.view && shake.isFirstResponder
            }
        }
    }

    @Test("Reset restores Today, the tab paths and Health's fixture selection in a mounted shell")
    func resetMountedShell() async throws {
        try await checkMountedReset { store, _ in store.reset() }
    }

    // The app removes its shell at Welcome. Keeping it mounted makes stale tab state observable after Reset.
    private struct MountedShell: View {
        let store: DirectionScenarioStore

        var body: some View {
            DirectionScenarioShell(store: store).directionPresented()
        }
    }

    @Test("Selecting No device in the presented controls dismisses the sheet and replaces the old destination")
    func scenarioFromControls() async throws {
        let store = DirectionScenarioStore(options: .init(scenario: .device, start: .app))
        try await withKeyWindow(MountedShell(store: store)) { window in
            try await DirectionShot.Screen.sleepDetail.open(in: window)
            try await window.wait("the shell owns shake focus") { responder(in: window.host)?.isFirstResponder == true }
            let shake = try #require(responder(in: window.host))
            shake.motionEnded(.motionShake, with: nil)
            try await window.wait("controls finished presenting") {
                guard let controls = window.host.presentedViewController else { return false }
                return !controls.isBeingPresented && controls.transitionCoordinator == nil
                    && window.presentedNodes()?.contains { $0.label == "Done" } == true
            }
            let done = try #require(window.presentedNodes()?.first { $0.label == "Done" })
            let generation = store.resetGeneration
            var generationAtDismissal: Int?
            // HostedWindow cannot select a native menu item. Drive the picker's binding and dismiss through the sheet's Done action.
            let selection = DirectionControlsSheet.scenarioSelection(for: store) {
                generationAtDismissal = store.resetGeneration
                #expect(store.scenario == .device)
                #expect(done.activate())
            }
            selection.wrappedValue = .noDevice
            #expect(generationAtDismissal == generation)
            #expect(store.resetGeneration == generation + 1)
            try await window.wait("controls dismissed and morning Today visible") {
                store.scenario == .noDevice && window.presentedView == nil
                    && window.nodes().contains { $0.identifier == "direction.noDevice.banner" }
            }
        }
    }

    private func metric(_ key: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == "direction.health." + key && $0.traits.contains(.button) }
    }

    private func selectRestingHeartRate(in window: HostedWindow) async throws {
        try await DirectionShot.Screen.health.open(in: window)
        try await window.wait("Resting heart rate chip on Health") { metric("rhr", in: window)?.isSelected == false }
        let chip = try #require(metric("rhr", in: window))
        try #require(chip.activate())
        try await window.wait("Resting heart rate selected") { metric("rhr", in: window)?.isSelected == true }
    }

    private func checkFreshHealth(in window: HostedWindow) async throws {
        try await DirectionShot.Screen.health.open(in: window)
        try await window.wait("Health at its root with HRV selected") {
            metric("hrv", in: window)?.isSelected == true && metric("rhr", in: window)?.isSelected == false
        }
    }

    private func checkMountedReset(_ reset: (DirectionScenarioStore, HostedWindow) async throws -> Void) async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        try await withKeyWindow(MountedShell(store: store)) { window in
            try await selectRestingHeartRate(in: window)
            try await DirectionShot.Screen.ryftAge.open(in: window)
            try await reset(store, window)
            try await window.wait("Today at its fixture root") {
                let nodes = window.nodes()
                return window.presentedView == nil && nodes.contains { $0.identifier == "direction.tab.today" && $0.isSelected }
                    && nodes.contains { $0.identifier == "direction.today.recovery" }
            }
            try await checkFreshHealth(in: window)
        }
    }

    private func pressReset(in window: HostedWindow) async throws {
        try await window.wait("hosted shell owns shake focus") {
            window.window.isKeyWindow && responder(in: window.host)?.isFirstResponder == true
        }
        let shake = try #require(responder(in: window.host))
        shake.motionEnded(.motionShake, with: nil)
        @MainActor func reset() -> HostedWindow.Node? { window.presentedNodes()?.first { $0.label == "Reset the prototype" } }
        try await window.wait("Reset in the presented controls") {
            guard let controls = window.host.presentedViewController else { return false }
            return !controls.isBeingPresented && controls.transitionCoordinator == nil && reset() != nil
        }
        let resetButton = try #require(reset())
        try #require(resetButton.activate())
    }

    enum ResetHost: CaseIterable { case shell, app }

    @Test("Reset in controls restores the mounted shell and Today", arguments: ResetHost.allCases)
    func resetFromControls(_ host: ResetHost) async throws {
        if host == .shell {
            try await checkMountedReset { _, window in try await pressReset(in: window) }
            return
        }
        try await withKeyRoot { window, _ in
            try await selectRestingHeartRate(in: window)
            try await pressReset(in: window)
            try await window.wait("Today selected with the fixture briefing") {
                window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected }
                    && window.nodes().contains { $0.identifier == "direction.today.briefing" }
            }
            try await checkFreshHealth(in: window)
        }
    }

    @Test("Train uses the input's comparison period in both languages")
    func trainComparisonCaption() {
        let train = DirectionDeviceFixtures(comparisonDays: 14).trainData
        #expect(train.comparisonDays == 14)
        #expect(DirectionTrain.performanceCaption(train.performanceDelta, days: train.comparisonDays, locale: Locale(identifier: "en_US"))
            == "+12% vs. prior 14d")
        #expect(DirectionTrain.performanceCaption(train.performanceDelta, days: train.comparisonDays, locale: Locale(identifier: "de_DE"))
            == "+12\u{00A0}% ggü. 14 T. davor")
    }

    @Test("Device dates follow the tab language across regions and compact values keep their frame notation")
    func deviceReadoutFormats() {
        let today = DirectionDeviceFixtures.device.today
        let format = DirectionDetailFormat.self
        #expect(format.dayLabel(today.day, locale: Locale(identifier: "en_DE")) == "Sat, Dec 12")
        #expect(format.dayLabel(today.day, locale: Locale(identifier: "de_US")) == "Sa., 12. Dez.")
        let english = Locale(identifier: "en_US")
        let german = Locale(identifier: "de_DE")
        #expect(today.hrvDelta.map { format.percentChange($0, locale: english) } == "+9%")
        #expect(today.night.score == 91)
        #expect(today.night.coverage.map { format.percent($0, locale: english) } == "90%")
        #expect(today.night.duration.map { format.duration($0, locale: english) } == "7h 32m")
        #expect(format.decimal(DirectionDeviceFixtures.device.ageData.age, locale: english) == "28.4")
        #expect(format.decimal(DirectionDeviceFixtures.device.ageData.age, locale: german) == "28,4")
        let recovery = DirectionDeviceFixtures.device.recoveryData
        let respiration = DirectionDetailMetric.respiration(recovery.respiratoryRate, locale: german)
        #expect(respiration.value == "14,2" && respiration.delta.isEmpty && respiration.state == nil)
        #expect(DirectionDetailMetric.respiration(nil, locale: german).value == "—")
        #expect(!DirectionFocusMetric.allCases.map(\.rawValue).contains("temp"))
    }

    @Test("A clock time is 24-hour with two digits, whatever the host's time zone")
    func clockTimes() {
        #expect(DirectionDetailFormat.clock(DateComponents(hour: 7, minute: 12)) == "07:12")
        #expect(DirectionDetailFormat.clock(DateComponents(hour: 23, minute: 38)) == "23:38")
        #expect(DirectionDetailFormat.clock(minutes: 22 * 60 + 50) == "22:50")
        #expect(DirectionDetailFormat.clock(minutes: 0) == "00:00")
    }

    @Test("Specimen opens from the Debug controls")
    func specimenInControls() async throws {
        let store = DirectionScenarioStore(options: DirectionLaunchOptions())
        try await HostedWindow.run(width: 393, height: 852, DirectionControlsSheet(store: store).directionPresented()) { window in
            try await window.wait("Specimen row") { window.node("Specimen", exactly: true) != nil }
            let row = try #require(window.node("Specimen", exactly: true))
            #expect(row.activate())
            try await window.wait("specimen heading") { window.node("Specimen ·") != nil }
        }
    }
}
#endif
