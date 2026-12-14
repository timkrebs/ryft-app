#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction Today announcements", .serialized)
struct DirectionAnnouncementFlowTests {
    @Test("Only the two announcement scenarios request their respective surfaces", arguments: DirectionScenario.allCases)
    func scenarioVisibility(_ scenario: DirectionScenario) {
        let store = DirectionScenarioStore(options: .init(scenario: scenario, start: .app), defaults: .standard)
        #expect(store.showsAnnouncement == (scenario == .announcement))
        #expect(store.showsWhatsNew == (scenario == .whatsNew))
    }

    @Test("The card pushes Bedtime and wake. Close restores score positions for this run and writes no defaults")
    func announcementJourney() async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let defaults = suite.defaults
        let options = DirectionLaunchOptions(scenario: .announcement, start: .app)
        for run in 1...2 {
            // The flow switches to Fuel and back: no Coming soon markers (DirectionComingSoonTests covers them).
            let store = DirectionScenarioStore(options: options, defaults: defaults, comingSoon: [])
            let root = DirectionRoot(defaults: defaults, arguments: [], store: store)
            try await HostedWindow.run(width: 393, height: 852, root) { window in
                @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == "direction." + id } }
                try await window.wait("card between briefing and scores") { node("announcement.open") != nil && node("today.recovery") != nil }
                let today = try #require(node("tab.today"))
                try #require(today.isSelected && today.activate())
                try #require(store.showsAnnouncement)
                try #require(node("tab.fuel")?.activate() == true)
                try await window.wait("Fuel selected") { node("tab.fuel")?.isSelected == true }
                try #require(node("tab.today")?.activate() == true)
                try await window.wait("return to Today keeps the announcement") {
                    node("tab.today")?.isSelected == true && node("announcement.open") != nil
                }
                let cards = window.nodes().filter { $0.identifier == "direction.announcement.open" }
                try #require(cards.count == 1, "Only the live Today card is available to VoiceOver")
                let card = try #require(cards.first)
                let briefing = try #require(node("today.briefing"))
                let scores = try #require(node("today.recovery"))
                #expect(abs(card.frame.minY - briefing.frame.maxY - 10) <= 1)
                #expect(abs(scores.frame.minY - card.frame.maxY - 10) <= 1)
                guard run == 1 else { return }
                try #require(card.activate())
                let heading = String(localized: "bedtime_and_wake", table: "Direction")
                try await window.wait("Bedtime and wake pushed") {
                    window.presentedView == nil && window.nodes().contains { $0.label == heading && $0.traits.contains(.header) }
                }
                let back = String(localized: "back", table: "Direction")
                try #require(window.nodes().first { $0.label == back && $0.traits.contains(.button) }?.activate() == true)
                try await window.wait("returned to card") { node("announcement.close") != nil }
                try await window.waitForTransitions()
                let close = try #require(node("announcement.close"))
                #expect(close.frame.width >= 44 && close.frame.height >= 44)
                try #require(close.activate())
                try await window.wait("Close restores ordinary Today") {
                    guard let moved = node("today.recovery"), node("announcement.open") == nil else { return false }
                    return abs(scores.frame.minY - moved.frame.minY - 140) <= 1
                }
                store.selectScenario(.announcement)
                #expect(!store.showsAnnouncement)
            }
        }
        #expect(suite.keys.isEmpty)
    }

    @Test("Cold-start sheet requests wait through the handoff", arguments: [DirectionShellSheet.whatsNew, .quickAdd])
    func coldStartSheet(_ sheet: DirectionShellSheet) async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let clock = DirectionTestClock()
        let launch = DirectionLaunchSequence()
        let options = DirectionLaunchOptions(scenario: sheet == .whatsNew ? .whatsNew : .device, start: .app)
        let store = DirectionScenarioStore(options: options, defaults: suite.defaults)
        let root = DirectionRoot(defaults: suite.defaults, arguments: [], store: store, showsQuickAdd: sheet == .quickAdd,
                                 launch: launch, launchClock: clock.clock)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("launch appeared") { clock.registrations == 1 }
            #expect(window.host.presentedViewController == nil)
            clock.advance(by: DirectionLaunchPhase.holdEnd)
            try await window.wait("handoff started") { launch.phase == .handoff(1) }
            #expect(window.host.presentedViewController == nil)
            clock.advance(by: DirectionLaunchPhase.end - DirectionLaunchPhase.holdEnd)
            let id = sheet == .whatsNew ? "direction.whatsNew.continue" : "direction.quick.activity"
            try await window.wait("requested sheet appeared after launch") {
                launch.phase == .finished && window.presentedNodes()?.contains { $0.identifier == id } == true
            }
        }
    }

    enum Exit: CaseIterable { case close, next, ground }

    @Test("Close, Continue and the dimmed ground each dismiss the sheet to Today", arguments: Exit.allCases)
    func whatsNewExit(_ exit: Exit) async throws {
        let suite = try DirectionTestDefaults()
        defer { suite.remove() }
        let defaults = suite.defaults
        let initial: DirectionScenario = exit == .ground ? .device : .whatsNew
        let store = DirectionScenarioStore(options: .init(scenario: initial, start: .app), defaults: defaults, comingSoon: [])
        let root = DirectionRoot(defaults: defaults, arguments: [], store: store)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            if exit == .ground {
                try await window.wait("Fuel tab on ordinary Today") { window.nodes().contains { $0.identifier == "direction.tab.fuel" } }
                try #require(window.nodes().first { $0.identifier == "direction.tab.fuel" }?.activate() == true)
                try await window.wait("Fuel selected") { window.nodes().contains { $0.identifier == "direction.tab.fuel" && $0.isSelected } }
                store.selectScenario(.whatsNew)
            }
            let heading = String(localized: "what_s_new", table: "Direction")
            try await window.wait("What's new is presented") {
                window.presentedNodes()?.contains { $0.label == heading && $0.traits.contains(.header) } == true
                    && window.host.presentedViewController?.isBeingPresented == false
            }
            let target: HostedWindow.Node? = switch exit {
            case .close: window.presentedNodes()?.first { $0.label == String(localized: "close", table: "Direction") && $0.traits.contains(.button) }
            case .next: window.presentedNodes()?.first { $0.identifier == "direction.whatsNew.continue" }
            case .ground: window.nodes().first { $0.identifier == "direction.whatsNew.ground" }
            }
            let button = try #require(target)
            #expect(button.frame.width >= 44 && button.frame.height >= 44)
            try #require(button.activate())
            try await window.wait("only Today remains") {
                window.presentedView == nil && store.scenario == .device
                    && window.nodes().contains { $0.identifier == "direction.tab.today" && $0.isSelected }
                    && window.nodes().allSatisfy { $0.identifier != "direction.announcement.open" && $0.identifier != "direction.whatsNew.ground" }
            }
        }
        #expect(suite.keys.isEmpty)
    }
}
#endif
