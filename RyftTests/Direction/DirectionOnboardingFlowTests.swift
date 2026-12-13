#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite("Direction onboarding", .serialized)
struct DirectionOnboardingFlowTests {
    private struct SuiteDefaults {
        let name: String
        let suite: UserDefaults
        var defaults: DirectionDefaults { DirectionDefaults(store: suite) }
        var values: [String: Any] { suite.persistentDomain(forName: name) ?? [:] }

        init() throws {
            let name = "ryft.test.direction.onboarding." + UUID().uuidString
            self.name = name
            suite = try #require(UserDefaults(suiteName: name))
        }

        func remove() { suite.removePersistentDomain(forName: name) }
    }

    @Test("Each forward button follows its frame and Back restores the source")
    func forwardAndBack() {
        let steps: [(DirectionOnboardingRoute, Bool, DirectionOnboardingRoute)] = [
            (.welcome, false, .account), (.welcome, true, .account), (.account, false, .consent), (.account, true, .consent),
            (.consent, false, .goal), (.goal, false, .aboutYou), (.goal, true, .aboutYou), (.aboutYou, false, .wear),
            (.wear, false, .direct), (.wear, true, .noDevice), (.direct, false, .appleHealth), (.direct, true, .appleHealth),
            (.noDevice, false, .notifications), (.appleHealth, false, .connected), (.connected, false, .notifications),
            (.notifications, false, .allSet), (.notifications, true, .allSet),
        ]
        for (from, alternate, to) in steps {
            let state = DirectionOnboardingState(path: from.initialPath)
            state.advance(from: from, alternate: alternate)
            #expect(state.path == from.initialPath + [to])
            state.back()
            #expect(state.path == from.initialPath)
        }
        let state = DirectionOnboardingState(path: DirectionOnboardingRoute.connected.initialPath)
        state.advance(from: .connected, alternate: true)
        #expect(state.path == DirectionOnboardingRoute.wear.initialPath)
        state.back()
        #expect(state.path.last == .aboutYou)
    }

    @Test("Repeated taps belong to the screen that supplied the button")
    func doubleTap() {
        let wear = DirectionOnboardingState(path: DirectionOnboardingRoute.wear.initialPath)
        wear.advance(from: .wear)
        wear.advance(from: .wear)
        #expect(wear.path == DirectionOnboardingRoute.direct.initialPath)

        let connected = DirectionOnboardingState(path: DirectionOnboardingRoute.connected.initialPath)
        connected.advance(from: .connected, alternate: true)
        connected.advance(from: .connected, alternate: true)
        #expect(connected.path == DirectionOnboardingRoute.wear.initialPath)
    }

    @Test("The primary and alternate buttons match each frame")
    func buttonRoles() {
        let buttons: [(DirectionOnboardingRoute, LocalizedStringKey, LocalizedStringKey?)] = [
            (.welcome, "get_started", "i_have_an_account"),
            (.account, "sign_in_with_apple", "continue_with_google"),
            (.consent, "agree_and_continue", nil),
            (.goal, "continue", "decide_later"),
            (.aboutYou, "continue", nil),
            (.wear, "continue", "i_don_t_have_a_device"),
            (.direct, "continue_to_garmin_connect", "use_apple_health_instead"),
            (.noDevice, "continue", nil),
            (.appleHealth, "continue", nil),
            (.connected, "continue", "connect_another_device"),
            (.notifications, "turn_on_notifications", "not_now"),
            (.allSet, "open_today", nil),
        ]
        #expect(buttons.map { $0.0 } == DirectionOnboardingRoute.allCases)
        for (route, primary, alternate) in buttons {
            #expect(route.primary == primary)
            #expect(route.alternate == alternate)
        }
    }

    @Test("The branch taken selects Today and only Open Today writes the onboarded key", arguments: [false, true])
    func finish(noDevice: Bool) throws {
        let domain = try SuiteDefaults()
        defer { domain.remove() }
        domain.suite.set("retained", forKey: "planted.other")
        let before = domain.values
        let store = DirectionScenarioStore(options: .parse([]), defaults: domain.defaults, onboardingPath: DirectionOnboardingRoute.wear.initialPath)
        let state = store.onboarding
        state.advance(from: .wear, alternate: noDevice)
        if noDevice {
            state.advance(from: .noDevice)
        } else {
            state.advance(from: .direct)
            state.advance(from: .appleHealth)
            state.advance(from: .connected)
        }
        state.advance(from: .notifications)
        #expect(state.path.last == .allSet)
        #expect(NSDictionary(dictionary: domain.values).isEqual(to: before))
        store.finishOnboarding()
        #expect(store.start == .app)
        #expect(store.scenario == (noDevice ? .noDevice : .device))
        var expected = before
        expected[DirectionDefaults.onboardedKey] = true
        #expect(NSDictionary(dictionary: domain.values).isEqual(to: expected))
        #expect(DirectionScenarioStore.firstStart(domain.defaults) == .app)
    }

    @Test("Selections survive navigation and both restart actions restore Welcome")
    func choicesAndRestart() throws {
        let domain = try SuiteDefaults()
        defer { domain.remove() }
        let store = DirectionScenarioStore(options: .parse([]), defaults: domain.defaults)
        for reset in [false, true] {
            let state = store.onboarding
            state.processHealth = false
            state.anonymousUsage = true
            state.goal = .healthy
            state.wearables = [.oura]
            state.path = DirectionOnboardingRoute.wear.initialPath
            state.advance(from: .wear)
            state.back()
            #expect(!state.processHealth && state.anonymousUsage && state.goal == .healthy && state.wearables == [.oura])
            if reset {
                store.reset()
            } else {
                store.selectStart(.onboarding)
            }
            #expect(store.start == .onboarding && store.onboarding.path.isEmpty)
            #expect(store.onboarding.processHealth && !store.onboarding.anonymousUsage && store.onboarding.goal == .event)
            #expect(store.onboarding.wearables == [.appleWatch, .garmin])
            #expect(domain.values.isEmpty)
        }
    }

    private func backSwipeEnabled(in controller: UIViewController) -> Bool {
        if let stack = controller as? UINavigationController, stack.viewControllers.count == 2,
           let gesture = stack.interactivePopGestureRecognizer, gesture.isEnabled,
           gesture.delegate?.gestureRecognizerShouldBegin?(gesture) == true { return true }
        return controller.children.contains { backSwipeEnabled(in: $0) }
    }

    private func logOut(in window: HostedWindow) async throws {
        @MainActor func avatarButton() -> HostedWindow.Node? {
            window.nodes().first { $0.identifier == "direction.profile.avatar" && $0.traits.contains(.button) }
        }
        try await window.wait("Today and its Profile button") {
            window.host.viewIfLoaded?.window === window.window
                && window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected }
                && avatarButton() != nil
        }
        let avatar = try #require(avatarButton())
        #expect(avatar.activate())
        try await window.wait("Profile") {
            guard let cover = window.host.presentedViewController else { return false }
            return cover.viewIfLoaded?.window === window.window && !cover.isBeingPresented && cover.transitionCoordinator == nil
                && window.presentedNodes()?.contains { $0.identifier == "direction.profile.more" } == true
        }
        let more = try #require(window.presentedNodes()?.first { $0.identifier == "direction.profile.more" })
        #expect(more.activate())
        let label = String(localized: "log_out", table: "Direction")
        try await window.wait("Log out") { window.presentedNodes()?.contains { $0.label == label } == true }
        let logout = try #require(window.presentedNodes()?.first { $0.label == label })
        #expect(logout.activate())
    }

    @Test("Open Today selects Today, then Profile Log out returns to an empty Welcome stack")
    func openTodayAndLogOut() async throws {
        let domain = try SuiteDefaults()
        defer { domain.remove() }
        let root = DirectionRoot(defaults: domain.defaults, arguments: ["RYFT", "-DirectionStart", "onboarding"],
                                 onboardingPath: DirectionOnboardingRoute.allSet.initialPath)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            let open = String(localized: "open_today", table: "Direction")
            try await window.wait("All set") { window.nodes().contains { $0.label == open && $0.traits.contains(.button) } }
            let button = try #require(window.nodes().first { $0.label == open && $0.traits.contains(.button) })
            #expect(button.activate())
            try await logOut(in: window)
            let welcome = String(localized: "get_started", table: "Direction")
            try await window.wait("Welcome is the only page on the stack") {
                window.presentedView == nil && window.nodes().contains { $0.label == welcome } && hasRootStack(in: window.host)
            }
        }
        #expect(domain.defaults.bool(forKey: DirectionDefaults.onboardedKey) == true)
    }

    private func hasRootStack(in controller: UIViewController) -> Bool {
        if let stack = controller as? UINavigationController { return stack.viewControllers.count == 1 }
        return controller.children.contains { hasRootStack(in: $0) }
    }

    @Test("Launch arguments choose Welcome or Today. Profile Log out returns to Welcome without changing the suite")
    func startsAndLogOut() async throws {
        let domain = try SuiteDefaults()
        defer { domain.remove() }
        domain.defaults.set(true, forKey: DirectionDefaults.onboardedKey)
        let before = domain.values
        let welcome = String(localized: "get_started", table: "Direction")
        for start in DirectionStart.allCases {
            let root = DirectionRoot(defaults: domain.defaults, arguments: ["RYFT", "-DirectionStart", start.rawValue])
            try await HostedWindow.run(width: 393, height: 852, root) { window in
                if start == .app {
                    try await logOut(in: window)
                }
                try await window.wait("Welcome") { window.presentedView == nil && window.nodes().contains { $0.label == welcome } }
                if start == .onboarding {
                    let begin = try #require(window.nodes().first { $0.label == welcome })
                    #expect(begin.activate())
                    try await window.wait("Account enables the back swipe") {
                        window.nodes().contains { $0.identifier == "direction.onboarding.account" } && backSwipeEnabled(in: window.host)
                    }
                    let back = String(localized: "back", table: "Direction")
                    let button = try #require(window.nodes().first { $0.label == back })
                    #expect(button.activate())
                    try await window.wait("Back returns to Welcome") { window.nodes().contains { $0.label == welcome } }
                }
            }
        }
        #expect(NSDictionary(dictionary: domain.values).isEqual(to: before))
    }
}
#endif
