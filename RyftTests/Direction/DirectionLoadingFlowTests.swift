#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

extension DirectionStateFlowTests {
    @Test("Every loading destination renders content at its deadline and on the next visit",
          arguments: DirectionLoadingScreen.allCases)
    func loadingVisits(_ screen: DirectionLoadingScreen) async throws {
        let shot = try #require(DirectionShot.Screen.allCases.first { $0.loadingScreen == screen })
        let base = try #require(shot.baseScreen)
        let clock = DirectionTestClock()
        try await withState(.loading, clock: clock.clock, loadingOnly: screen) { _, window in
            try await shot.open(in: window)
            let skeleton = "direction.loading." + screen.rawValue
            try await window.wait("visible skeleton with a deadline") {
                clock.deadline != nil && window.nodes(in: window.presentedView).contains { $0.identifier == skeleton && !$0.frame.isEmpty }
            }
            clock.advance(by: .milliseconds(1600))
            try await waitForContent(screen, in: window)
            let registrations = clock.registrations
            try await leave(screen, in: window)
            try await window.wait("left " + screen.rawValue) { !showsContent(screen, in: window) }
            if screen == .today { try await selectTab(.today, in: window) }
            try await base.open(in: window)
            try await waitForContent(screen, in: window)
            #expect(clock.registrations == registrations)
            #expect(clock.deadline == nil)
        }
    }

    @Test("Replacing the timing on a visible tab, pushed page or nested cover starts a fresh deadline",
          arguments: [DirectionLoadingScreen.today, .recoveryDetail, .ryftPlus])
    func replacesVisibleDeadline(_ screen: DirectionLoadingScreen) async throws {
        let shot = try #require(DirectionShot.Screen.allCases.first { $0.loadingScreen == screen })
        let clock = DirectionTestClock()
        try await withState(.loading, clock: clock.clock, loadingOnly: screen) { store, window in
            try await shot.open(in: window)
            try await window.wait("first deadline") { clock.deadline != nil }
            let first = store.timing
            let registrations = clock.registrations
            clock.advance(by: .milliseconds(800))
            store.retryLoading(screen)
            try await window.wait("replacement task registers") { clock.registrations > registrations }
            clock.advance(by: .milliseconds(800))
            #expect(store.timing.isLoading(screen))
            clock.advance(by: .milliseconds(800))
            try await waitForContent(screen, in: window)
            #expect(first.isLoading(screen))
        }
    }

    private func waitForContent(_ screen: DirectionLoadingScreen, in window: HostedWindow) async throws {
        try await window.wait("populated " + screen.rawValue) { showsContent(screen, in: window) }
    }

    private func showsContent(_ screen: DirectionLoadingScreen, in window: HostedWindow) -> Bool {
        let skeleton = "direction.loading." + screen.rawValue
        let nodes = window.nodes(in: window.presentedView)
        guard !nodes.contains(where: { $0.identifier == skeleton }) else { return false }
        // The shell retains its tab stacks. A root control also needs its selected dock tab to establish visibility.
        if let tab = DirectionTab(rawValue: screen.rawValue),
           !nodes.contains(where: { $0.identifier == "direction.tab." + tab.rawValue && $0.isSelected }) { return false }
        switch screen {
        case .today: return nodes.contains { $0.identifier == "direction.today.briefing" }
        case .train: return nodes.contains { $0.identifier == "direction.train.strain" }
        case .fuel: return nodes.contains { $0.identifier == "direction.fuel.balance" }
        case .health: return nodes.contains { $0.identifier == "direction.health.sleep" }
        case .trainLoad: return nodes.contains { $0.identifier == "direction.load.muscular" }
        case .nutritionScore: return nodes.contains { $0.identifier == "direction.nutrition.score" }
        case .profile: return nodes.contains { $0.identifier == "direction.profile.plus" }
        case .ryftPlus: return nodes.contains { $0.identifier == "direction.plus.yearly" }
        case .recoveryDetail:
            let drivers = DirectionDetailFormat.text("live_baseline_comparison")
            return nodes.contains { $0.label == drivers && $0.traits.contains(.header) }
        case .sleepDetail: return nodes.contains { $0.label.contains(DirectionDetailFormat.text("stages")) }
        case .selectActivity: return nodes.contains { $0.label.contains(DirectionDetailFormat.text("outdoor_run")) }
        case .muscleGroups: return nodes.contains { $0.label.contains(DirectionDetailFormat.text("quads")) }
        case .ryftAge: return nodes.contains { $0.label.contains(DirectionDetailFormat.text("years")) }
        }
    }

    private func leave(_ screen: DirectionLoadingScreen, in window: HostedWindow) async throws {
        switch screen {
        case .ryftPlus, .profile, .muscleGroups, .selectActivity:
            while let cover = window.presentedView {
                let close = try #require(window.nodes(in: cover).first { $0.label == DirectionDetailFormat.text("close") && $0.traits.contains(.button) })
                try #require(close.activate())
                try await window.wait("cover dismissed") { window.presentedView !== cover }
            }
            if screen == .muscleGroups { try await selectTab(.train, in: window) }
        case .recoveryDetail, .sleepDetail, .train, .health, .fuel:
            try await selectTab(.today, in: window)
            try await waitForContent(.today, in: window)
        case .today, .trainLoad:
            try await selectTab(.train, in: window)
            try await waitForContent(.train, in: window)
        case .nutritionScore: try await selectTab(.fuel, in: window)
        case .ryftAge: try await selectTab(.health, in: window)
        }
    }
}
#endif
