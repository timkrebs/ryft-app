#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction Profile", .serialized)
struct DirectionProfileNavigationTests {
    @Test func avatarReturnsToEachTab() async throws {
        try await withShell { window, _ in
            for tab in DirectionTab.allCases {
                let id = "direction.tab." + tab.rawValue
                try await tap(id, in: window)
                try await window.wait("selected tab") { node(id, in: window)?.isSelected == true }
                try await openProfile(in: window)
                try await window.wait("Profile fills the window") { fillsWindow(window.host.presentedViewController, in: window) }
                try await button("close", in: window)
                try await window.wait("originating tab") { window.presentedView == nil && node(id, in: window)?.isSelected == true }
            }
        }
    }

    @Test func rowsPushAndPop() async throws {
        let sections = [
            ["body_and_baselines", "goal", "account", "notifications", "units_and_display", "training", "journal_tile", "bedtime_and_wake"],
            ["devices_and_sync", "apple_health", "privacy_and_data", "what_s_new", "how_ryft_scores", "help_and_feedback",
             "privacy_policy", "terms", "licences"],
        ]
        let details: [String: String.LocalizationValue] = [
            "devices_and_sync": "sources", "apple_health": "ryft_reads", "privacy_and_data": "consent", "what_s_new": "in_this_version",
            "how_ryft_scores": "every_number_is_calculated_on_the_platform_f", "help_and_feedback": "diagnostics",
            "privacy_policy": "1_what_ryft_processes",
        ]
        try await withShell { window, _ in
            try await openProfile(in: window)
            let banner = "direction.profile.plus"
            try await waitForProfileTop(in: window)
            let bannerAtTop = try #require(node(banner, in: window)).frame.midY
            for (index, rows) in sections.enumerated() {
                if index == 1 {
                    try await button("general", in: window)
                    try await waitForData(in: window)
                }
                for row in rows {
                    let id = "direction.profile.row." + row
                    try await tap(id, in: window)
                    let key = ["terms", "licences"].contains(row) ? "privacy_policy" : row
                    let detail = details[key].map { String(localized: $0, table: "Direction") }
                    let title = String(localized: String.LocalizationValue(key), table: "Direction")
                    try await window.wait("destination and system back swipe for " + row) {
                        let visible = window.nodes(in: window.presentedView)
                        return visible.contains { $0.label == title && $0.traits.contains(.header) }
                            && (detail.map { text in visible.contains { $0.label == text } } ?? true)
                            && navigationReady(atDepth: 1, in: window.host.presentedViewController)
                    }
                    try await button("back", in: window)
                    try await window.wait("return to row") {
                        node(id, in: window) != nil && navigationReady(atDepth: 0, in: window.host.presentedViewController)
                    }
                }
            }
            try await button("data", in: window)
            try await window.wait("Data returns to the original scroll position") {
                guard let frame = node(banner, in: window)?.frame else { return false }
                return abs(frame.midY - bannerAtTop) <= 1
            }
            // AX can report the target frame while the scroll view is still animating back to the top.
            try await waitForProfileTop(in: window)
            let settledBanner = try #require(node(banner, in: window))
            try #require(abs(settledBanner.frame.midY - bannerAtTop) <= 1)
            try await button("general", in: window)
            try await waitForData(in: window)
        }
    }

    @Test func plusExitsAndPlan() async throws {
        try await withShell { window, store in
            try await openProfile(in: window)
            let profile = try #require(window.host.presentedViewController)
            for exit: String.LocalizationValue in ["close", "continue", "restore_purchases"] {
                try await tap("direction.profile.plus", in: window)
                try await window.wait("nested Plus cover") { fillsWindow(profile.presentedViewController, in: window) }
                let selected = store.settings.yearly ? "direction.plus.yearly" : "direction.plus.monthly"
                try await window.wait("remembered plan") { node(selected, in: window)?.isSelected == true }
                try await tap("direction.plus.monthly", in: window)
                try await window.wait("monthly selected") { !store.settings.yearly && node("direction.plus.monthly", in: window)?.isSelected == true }
                try await button(exit, in: window)
                try await window.wait("returned to same Profile") {
                    window.host.presentedViewController === profile && profile.presentedViewController == nil
                        && node("direction.profile.plus", in: window) != nil
                }
            }
            try await button("close", in: window)
            try await openProfile(in: window)
            try await tap("direction.profile.plus", in: window)
            try await window.wait("monthly after reopening Profile") { node("direction.plus.monthly", in: window)?.isSelected == true }
        }
    }

    @Test func settingsSurvivePopAndReopen() async throws {
        try await withShell { window, store in
            try await openProfile(in: window)
            try await tap("direction.profile.row.goal", in: window)
            try await tap("direction.profile.goal.build_strength", in: window)
            try await window.wait("goal changed") { store.settings.goal == .strength }
            try await button("back", in: window)
            try await tap("direction.profile.row.notifications", in: window)
            try await button("wind_down_reminder", in: window)
            try await window.wait("reminder changed") { !store.settings.windDown }
            try await button("back", in: window)
            try await tap("direction.profile.row.bedtime_and_wake", in: window)
            let wake = String(localized: "wake", table: "Direction")
            try await window.wait("adjustable wake handle") { window.nodes(in: window.presentedView).contains { $0.label == wake && $0.isAdjustable } }
            try #require(window.nodes(in: window.presentedView).first { $0.label == wake && $0.isAdjustable }).increment()
            try await window.wait("wake time advanced") { store.settings.wake == 435 }
            try await button("back", in: window)
            try await button("close", in: window)
            try await openProfile(in: window)
            try await window.wait("edited clock range on Profile") {
                node("direction.profile.row.bedtime_and_wake", in: window)?.label.contains("07:15") == true
            }
            try await tap("direction.profile.row.goal", in: window)
            try await window.wait("remembered goal") { node("direction.profile.goal.build_strength", in: window)?.isSelected == true }
            try await button("back", in: window)
            try await tap("direction.profile.row.bedtime_and_wake", in: window)
            try await button("wind_down_reminder", in: window)
            try await window.wait("Bedtime enables the reminder") { store.settings.windDown }
        }
    }

    @Test func notificationsSummaryFollowsEveryToggle() async throws {
        try await withShell { window, store in
            let toggles = [\DirectionProfilePreferences.morning, \.windDown, \.workout, \.newData]
            for toggle in toggles { store.settings[keyPath: toggle] = false }
            try await openProfile(in: window)
            let on = String(localized: "on", table: "Direction")
            let off = String(localized: "off", table: "Direction")
            @MainActor func shows(_ value: String) -> Bool {
                node("direction.profile.row.notifications", in: window)?.label.hasSuffix(value) == true
            }
            try await window.wait("all notifications off") { shows(off) }
            for toggle in toggles {
                store.settings[keyPath: toggle] = true
                try await window.wait("one notification on") { shows(on) }
                store.settings[keyPath: toggle] = false
                try await window.wait("last notification off") { shows(off) }
            }
        }
    }

    @Test func dataSwitchesSurvivePop() async throws {
        try await withShell { window, store in
            try await openProfile(in: window)
            try await tap("direction.profile.more", in: window)
            try await waitForData(in: window)
            try await tap("direction.profile.row.devices_and_sync", in: window)

            try await waitForPage(.devices, depth: 1, in: window)
            try await checkSwitch("demo_data", path: [.devices, .advanced], row: "direction.devices.advanced", key: \.demoData, store: store, in: window)
            try await checkSwitch("strength_workouts", path: [.devices, .appleHealth], row: "direction.devices.appleHealth",
                                  key: \.saveWorkouts, store: store, in: window)
            try await button("back", in: window)
            try await checkSwitch("anonymous_usage_data", path: [.privacy], row: "direction.profile.row.privacy_and_data",
                                  key: \.anonymousUsage, store: store, in: window)
        }
    }

    private func checkSwitch(_ key: String.LocalizationValue, path: [DirectionProfileRoute], row: String,
                             key setting: KeyPath<DirectionProfilePreferences, Bool>, store: DirectionProfileStore, in window: HostedWindow) async throws {
        let page = try #require(path.last)
        let label = String(localized: key, table: "Direction")
        func control() -> HostedWindow.Node? { window.nodes(in: window.presentedView).first { $0.label == label } }
        func waitForParent() async throws {
            try await window.wait("returned to " + row) {
                node(row, in: window) != nil && navigationReady(atDepth: path.count - 1, in: window.host.presentedViewController)
            }
        }
        try await waitForParent()
        try await tap(row, in: window)
        try await waitForPage(page, depth: path.count, in: window)
        try await window.wait("switch labelled " + label) { control()?.value != nil }
        let initialValue = try #require(control()?.value)
        let initialSetting = store.settings[keyPath: setting]
        try await button(key, in: window)
        try await window.wait("switch changed") { store.settings[keyPath: setting] != initialSetting && control()?.value != initialValue }
        let editedValue = try #require(control()?.value)
        try await button("back", in: window)
        try await waitForParent()
        try await tap(row, in: window)
        try await waitForPage(page, depth: path.count, in: window)
        try await window.wait("switch survived pop") { control()?.value == editedValue }
        try await button("back", in: window)
        try await waitForParent()
    }

    @Test("Units and display hides App icon without OS support and otherwise pushes the live picker", arguments: [false, true])
    func appIconRow(supported: Bool) async throws {
        let client = DirectionTestAppIconClient(supported: supported, activeName: "AppIconDark")
        let profile = DirectionProfileStore(iconClient: client)
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let scenario = DirectionScenarioStore(options: .init(start: .app), defaults: suite.defaults, profile: profile)
        let root = DirectionRoot(defaults: suite.defaults, arguments: [], store: scenario)
            .environment(\.directionProfileEntry, .path([.units]))
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await tap("direction.profile.avatar", in: window)
            try await waitForPage(.units, depth: 1, in: window)
            let row = "direction.profile.row.app_icon"
            #expect((node(row, in: window) != nil) == supported)
            guard supported else { return }
            let dark = String(localized: "app_icon_dark", table: "Direction")
            #expect(try #require(node(row, in: window)).label.contains(dark))
            try await tap(row, in: window)
            try await waitForPage(.appIcon, depth: 2, in: window)
            let darkRow = try #require(node("direction.profile.icon.AppIconDark", in: window))
            #expect(darkRow.isSelected && darkRow.frame.height >= 44)
            try await tap("direction.profile.icon.AppIconTinted", in: window)
            try await window.wait("Tinted selected") { node("direction.profile.icon.AppIconTinted", in: window)?.isSelected == true }
            #expect(client.requests == ["AppIconTinted"])
            try await button("back", in: window)
            try await waitForPage(.units, depth: 1, in: window)
            let tinted = String(localized: "app_icon_tinted", table: "Direction")
            #expect(try #require(node(row, in: window)).label.contains(tinted))
        }
    }

    @Test func resetRestoresFrameValues() throws {
        let suite = "direction.profile.reset." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let scenario = DirectionScenarioStore(options: .parse([]), defaults: DirectionDefaults(store: defaults), comingSoon: [])
        let profile = scenario.profile
        for key in [\DirectionProfilePreferences.yearly, \.morning, \.windDown, \.workout, \.newData, \.largeNumbers,
                    \.autoAdvance, \.saveWorkouts, \.caffeine, \.alcohol, \.lateMeal, \.stress, \.screen, \.demoData, \.anonymousUsage] {
            profile.settings[keyPath: key].toggle()
        }
        profile.settings.goal = .sleep
        profile.settings.bedtime = 60
        profile.settings.wake = 420
        scenario.reset()
        #expect(profile.settings == DirectionProfileFixtures.preferences)
        #expect(profile.settings.goal == .event && profile.settings.yearly && profile.settings.windDown)
        #expect(!profile.settings.demoData && !profile.settings.anonymousUsage && profile.settings.saveWorkouts)
        #expect(profile.settings.bedtime == 1370 && profile.settings.wake == 430)
    }

    private func openProfile(in window: HostedWindow) async throws {
        try await window.wait("tab visible") { window.presentedView == nil }
        try await tap("direction.profile.avatar", in: window)
        try await window.wait("Profile") {
            guard let profile = window.host.presentedViewController else { return false }
            return !profile.isBeingPresented && profile.transitionCoordinator == nil && node("direction.profile.plus", in: window) != nil
        }
    }

    private func fillsWindow(_ controller: UIViewController?, in window: HostedWindow) -> Bool {
        guard let view = controller?.viewIfLoaded, view.window === window.window else { return false }
        let bounds = view.convert(view.bounds, to: window.window)
        return bounds.equalTo(window.window.bounds.integral)
    }

    private func waitForData(in window: HostedWindow) async throws {
        try await window.wait("Data aligned below the pinned Profile header") {
            guard let y = window.profileDataHeadingY, let top = window.presentedView?.safeAreaInsets.top else { return false }
            return abs(y - (top + 104 - 59)) <= 1 // Frame 134:1384 at the host's safe area.
        }
    }

    private func waitForProfileTop(in window: HostedWindow) async throws {
        let cover = try #require(window.presentedView)
        try #require(cover.window === window.window)
        @MainActor func scrollView(in view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView, scroll.contentSize.height > scroll.bounds.height { return scroll }
            for child in view.subviews {
                if let scroll = scrollView(in: child) { return scroll }
            }
            return nil
        }
        try await window.wait("Profile scroll view laid out") { scrollView(in: cover) != nil }
        let scroll = try #require(scrollView(in: cover))
        try await window.wait("Profile scroll back at rest at the top") {
            let top = -scroll.adjustedContentInset.top
            let displayedY = scroll.layer.presentation()?.bounds.minY ?? scroll.bounds.minY
            return !scroll.isScrollAnimating && abs(scroll.contentOffset.y - top) <= 1 && abs(displayedY - top) <= 1
        }
        try await HostedSettling.untilQuiet(movingSamples: 120) {
            [HostedSettling.Entry(label: "Profile scroll", frame: "\(scroll.contentOffset)"),
             HostedSettling.Entry(label: "Profile presentation", frame: "\(scroll.layer.presentation()?.bounds ?? scroll.bounds)")]
        }
    }

    private func waitForPage(_ route: DirectionProfileRoute, depth: Int, in window: HostedWindow) async throws {
        let title = String(localized: String.LocalizationValue(route.rawValue), table: "Direction")
        try await window.wait(title + " push and back swipe") {
            navigationReady(atDepth: depth, in: window.host.presentedViewController)
                && window.nodes(in: window.presentedView).contains { $0.label == title && $0.traits.contains(.header) }
        }
    }

    private func navigationReady(atDepth depth: Int, in controller: UIViewController?) -> Bool {
        guard let controller else { return false }
        if let navigation = controller as? UINavigationController {
            guard navigation.viewControllers.count == depth + 1, navigation.transitionCoordinator == nil else { return false }
            if depth == 0 { return true }
            guard let gesture = navigation.interactivePopGestureRecognizer else { return false }
            return gesture.isEnabled && gesture.delegate?.gestureRecognizerShouldBegin?(gesture) == true
        }
        return controller.children.contains { navigationReady(atDepth: depth, in: $0) }
    }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes(in: window.presentedView).first { $0.identifier == id }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window) != nil }
        #expect(try #require(node(id, in: window)).activate())
    }

    private func button(_ key: String.LocalizationValue, in window: HostedWindow) async throws {
        let label = String(localized: key, table: "Direction")
        func find() -> HostedWindow.Node? { window.nodes(in: window.presentedView).first { $0.label == label } }
        try await window.wait(label) { find() != nil }
        #expect(try #require(find()).activate())
    }

    private func withShell(_ body: (HostedWindow, DirectionProfileStore) async throws -> Void) async throws {
        let suite = "direction.profile." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        // Navigation through every tab and into Plus: no Coming soon markers (DirectionComingSoonTests covers them).
        let scenario = DirectionScenarioStore(options: .parse([]), defaults: DirectionDefaults(store: defaults), comingSoon: [])
        let shell = DirectionScenarioShell(store: scenario).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, shell) { try await body($0, scenario.profile) }
    }
}
#endif
