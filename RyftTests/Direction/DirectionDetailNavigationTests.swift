#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction detail navigation", .serialized)
struct DirectionDetailNavigationTests {
    @Test("Each card pushes its detail, which retains the dock and the system Back gesture")
    func cardRoutesAndBackSwipe() async throws {
        try await withShell { window in
            let cases: [(tab: String, cards: [String], heading: String.LocalizationValue, back: String.LocalizationValue)] = [
                ("today", ["today.briefing"], "recovery", "back"),
                ("today", ["today.recovery"], "recovery", "back"),
                ("today", ["today.strain"], "strain", "back"),
                ("today", ["today.sleep"], "sleep", "back"),
                ("health", ["health.timeline.sleep"], "sleep", "back"),
                ("health", ["health.trends"], "ryft_age", "back"),
                ("train", ["train.strain"], "training_load", "back"),
                ("fuel", ["fuel.balance"], "nutrition", "back"),
                ("fuel", ["fuel.balance", "nutrition.score"], "food_quality", "back"),
            ]
            for entry in cases {
                try await tap("tab." + entry.tab, in: window)
                for card in entry.cards { try await tap(card, in: window) }
                let heading = String(localized: entry.heading, table: "Direction")
                try await window.wait("detail heading, dock and edge-swipe") {
                    window.nodes().contains { $0.label == heading && $0.traits.contains(.header) }
                        && node("tab." + entry.tab, in: window)?.isSelected == true
                        && hasBackSwipe(in: window.host, depth: entry.cards.count + 1)
                }
                let back = String(localized: entry.back, table: "Direction")
                let button = try #require(window.nodes().first { $0.label == back && $0.traits.contains(.button) })
                #expect(button.activate())
                let origin = try #require(entry.cards.last)
                try await window.wait("Back restores the source card") { node(origin, in: window) != nil }
                if entry.cards.count > 1 { try await tap("tab." + entry.tab, in: window) }
            }
        }
    }

    @Test("Switching tabs preserves a pushed page, and reselecting its tab pops the entire path")
    func tabSelectionAndReselection() async throws {
        try await withShell { window in
            try await tap("tab.fuel", in: window)
            try await tap("fuel.balance", in: window)
            try await tap("nutrition.score", in: window)
            try await tap("tab.train", in: window)
            try await window.wait("Train is selected") {
                node("tab.train", in: window)?.isSelected == true && node("train.activity.strength", in: window) != nil
            }
            try await tap("tab.fuel", in: window)
            let heading = String(localized: "food_quality", table: "Direction")
            try await window.wait("Fuel retains its second detail") { window.nodes().contains { $0.label == heading && $0.traits.contains(.header) } }
            try await tap("quick-add", in: window)
            let close = String(localized: "close", table: "Direction")
            try await window.wait("Quick Add over detail") { window.presentedNodes()?.contains { $0.label == close } == true }
            let closeButton = try #require(window.presentedNodes()?.first { $0.label == close })
            #expect(closeButton.activate())
            try await window.wait("sheet dismissed") { window.presentedView == nil }
            try await tap("tab.fuel", in: window)
            try await window.wait("Fuel is back at its root") { node("fuel.balance", in: window) != nil }
        }
    }

    @Test func disclosureBelongsToOneStackUntilPop() async throws {
        try await withShell { window in
            let row = "sleep.biometrics"
            let open = String(localized: "disclosure_expanded", table: "Direction")
            let closed = String(localized: "disclosure_collapsed", table: "Direction")
            try await tap("today.sleep", in: window)
            try await tap(row, in: window)
            try await window.wait("Today expanded") { node(row, in: window)?.value == open }
            try await tap("tab.health", in: window)
            try await tap("health.timeline.sleep", in: window)
            try await window.wait("Health is independent") { node(row, in: window)?.value == closed }
            try await tap("tab.today", in: window)
            try await window.wait("Today still expanded") { node(row, in: window)?.value == open }
            try await tap("tab.today", in: window)
            try await tap("today.sleep", in: window)
            try await window.wait("new push starts collapsed") { node(row, in: window)?.value == closed }
        }
    }

    @Test("The Train activity and both muscle cards present a dismissible cover over their source")
    func trainingCoversReturnToSource() async throws {
        try await withShell { window in
            try await tap("tab.train", in: window)
            let close = String(localized: "close", table: "Direction")
            for card in ["train.activity.strength", "train.activity.run", "load.muscular", "load.freshness"] {
                if card == "load.muscular" { try await tap("train.strain", in: window) }
                try await tap(card, in: window)
                try await window.wait("cover Close") { window.presentedNodes()?.contains { $0.label == close } == true }
                if card.hasPrefix("train.activity.") {
                    let rows = DirectionDeviceFixtures.device.trainData.activities
                    let row = try #require(rows.first { "train.activity." + $0.id == card })
                    guard case .preview(let effort) = row.destination else {
                        Issue.record("Missing activity fixture")
                        return
                    }
                    #expect(window.presentedNodes()?.contains { $0.label.contains(effort.workoutTitle) } == true)
                }
                let button = try #require(window.presentedNodes()?.first { $0.label == close })
                #expect(button.activate())
                try await window.wait("cover returned to source") { window.presentedView == nil && node(card, in: window) != nil }
            }
        }
    }

    @Test("The muscle filters and segments retain independent selections")
    func muscleSelections() async throws {
        try await withShell { window in
            try await DirectionShot.Screen.muscleGroups.open(in: window)
            let fresh = try await presentedButton("fresh", in: window)
            #expect(fresh.activate())
            let load = try await presentedButton("muscular_load", in: window)
            #expect(load.activate())
            try await window.wait("independent active filters") {
                presented("fresh", in: window)?.isSelected == true && presented("muscular_load", in: window)?.isSelected == true
                    && presented("muscle_freshness", in: window)?.isSelected == false && presented("all", in: window)?.isSelected == false
            }
        }
    }

    @Test("Either Quick Add workout tile replaces the sheet with Select activity and its filters keep the list")
    func quickAddActivityHandoff() async throws {
        try await withShell { window in
            for tile in ["quick.start", "quick.activity"] {
                try await openActivity(tile, in: window)
                let cycling = try await presentedButton("cycling", in: window)
                #expect(cycling.activate())
                try await window.wait("Cycling selected, Most frequent still visible") {
                    presented("cycling", in: window, button: true)?.isSelected == true && presented("strength_training", in: window) != nil
                }
                let close = try await presentedButton("close", in: window)
                #expect(close.activate())
                try await window.wait("returned from Select activity") { window.presentedView == nil && node("tab.today", in: window)?.isSelected == true }
            }
        }
    }

    @Test("The Effort ruler announces each change, bounds the value, and shows the drawn description at seven")
    func effortAdjustment() async throws {
        try await withShell { window in
            try await DirectionShot.Screen.effort.open(in: window)
            @MainActor func scale() -> HostedWindow.Node? { window.presentedNodes()?.first { $0.identifier == "direction.effort.scale" } }
            let maximum = String.localizedStringWithFormat(String(localized: "of_scale_maximum", table: "Direction"), 10)
            func announced(_ value: Int) -> String { value.formatted() + " " + maximum }
            try await window.wait("adjustable ruler at seven") { scale()?.isAdjustable == true && scale()?.value == announced(7) }
            let steps = [(true, [8, 9, 10, 10]), (false, [9, 8, 7, 6, 5, 4, 3, 2, 1, 1])]
            for (increasing, values) in steps {
                for value in values {
                    let ruler = try #require(scale())
                    if increasing { ruler.increment() } else { ruler.decrement() }
                    try await window.wait("value and description") {
                        scale()?.value == announced(value) && (presented("hard", in: window) != nil) == (value == 7)
                            && (presented("heavy_breathing_short_sentences_only", in: window) != nil) == (value == 7)
                    }
                }
            }
        }
    }

    @Test("Close, Save and Skip return to Train from both Effort entry paths")
    func effortExits() async throws {
        try await withShell { window in
            let exits: [(exit: String.LocalizationValue, activity: String.LocalizationValue)] = [
                ("close", "strength_training"), ("save", "outdoor_run"), ("skip", "outdoor_walk"),
            ]
            for entry in exits {
                for pushed in [false, true] {
                    if pushed {
                        try await tap("tab.fuel", in: window)
                        try await openActivity("quick.start", in: window)
                        let row = try await presentedButton(entry.activity, in: window)
                        #expect(row.activate())
                    } else {
                        try await DirectionShot.Screen.effort.open(in: window)
                    }
                    try await window.wait("Effort owns the exit buttons") {
                        window.presentedNodes()?.contains { $0.identifier == "direction.effort.scale" } == true
                    }
                    let exit = try await presentedButton(entry.exit, in: window)
                    #expect(exit.activate())
                    try await window.wait("Train after exit") {
                        window.presentedView == nil && node("tab.train", in: window)?.isSelected == true && node("train.activity.strength", in: window) != nil
                    }
                }
            }
        }
    }

    @Test("Saving Quick Add Effort clears the Train Load path")
    func saveFromLoadReturnsToTrainRoot() async throws {
        try await withShell { window in
            try await tap("tab.train", in: window)
            try await tap("train.strain", in: window)
            try await window.wait("Load is pushed") { node("load.muscular", in: window) != nil }
            try await openActivity("quick.start", in: window)
            let activity = try await presentedButton("strength_training", in: window)
            #expect(activity.activate())
            let save = try await presentedButton("save", in: window)
            #expect(save.activate())
            try await window.wait("Save returns to the Train root") {
                window.presentedView == nil && node("tab.train", in: window)?.isSelected == true
                    && node("train.strain", in: window) != nil && node("load.muscular", in: window) == nil
            }
        }
    }

    private func openActivity(_ tile: String, in window: HostedWindow) async throws {
        try await tap("quick-add", in: window)
        let id = "direction." + tile
        try await window.wait(tile) { window.presentedNodes()?.contains { $0.identifier == id } == true }
        let sheet = try #require(window.host.presentedViewController)
        let target = try #require(window.presentedNodes()?.first { $0.identifier == id })
        #expect(target.activate())
        try await window.wait("Select activity replaces Quick Add") {
            window.host.presentedViewController !== sheet && sheet.viewIfLoaded?.window == nil && presented("select_activity", in: window) != nil
        }
    }

    private func presented(_ key: String.LocalizationValue, in window: HostedWindow, button: Bool = false) -> HostedWindow.Node? {
        let label = String(localized: key, table: "Direction")
        return window.presentedNodes()?.first { $0.label == label && (!button || $0.traits.contains(.button)) }
    }

    private func presentedButton(_ key: String.LocalizationValue, in window: HostedWindow) async throws -> HostedWindow.Node {
        try await window.wait("cover button") { presented(key, in: window, button: true) != nil }
        return try #require(presented(key, in: window, button: true))
    }

    private func hasBackSwipe(in controller: UIViewController, depth: Int) -> Bool {
        if let navigation = controller as? UINavigationController, navigation.viewControllers.count == depth,
           let gesture = navigation.interactivePopGestureRecognizer, gesture.isEnabled,
           gesture.delegate?.gestureRecognizerShouldBegin?(gesture) == true { return true }
        return controller.children.contains { hasBackSwipe(in: $0, depth: depth) }
    }

    private func node(_ identifier: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == "direction." + identifier }
    }

    private func tap(_ identifier: String, in window: HostedWindow) async throws {
        try await window.wait(identifier) { node(identifier, in: window) != nil }
        let button = try #require(node(identifier, in: window))
        #expect(button.activate())
    }

    private func withShell(_ body: (HostedWindow) async throws -> Void) async throws {
        let store = DirectionScenarioStore(options: .init(start: .app), comingSoon: [])
        let root = DirectionRoot(store: store)
        try await HostedWindow.run(width: 393, height: 852, root, body: body)
    }
}
#endif
