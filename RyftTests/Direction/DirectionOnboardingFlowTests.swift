#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionOnboardingFlowTests {
    @Test("One adjustable page indicator stays in place and announces each bounded page")
    func welcomePageIndicator() async throws {
        let welcome = WelcomeHarness()
        try await HostedWindow.run(width: 393, height: 852, welcome.directionPresented()) { window in
            @MainActor func indicators() -> [HostedWindow.Node] { window.nodes().filter { $0.identifier == "direction.welcome.pages" } }
            try await window.wait("Welcome dots") { indicators().count == 1 }
            let initial = try #require(indicators().first).frame
            #expect(initial.width >= 44 && initial.height >= 44)
            for (forward, expected) in [(true, DirectionWelcomePage.sleep), (true, .strain), (true, .strain), (false, .sleep), (false, .recovery)] {
                let dots = try #require(indicators().first)
                #expect(dots.isAdjustable)
                if forward { dots.increment() } else { dots.decrement() }
                try await window.wait("Announced page") {
                    let matches = indicators()
                    return matches.count == 1 && matches.first?.value == expected.positionLabel(locale: .current)
                }
                #expect(indicators().first?.frame == initial)
            }
        }
    }

    private struct WelcomeHarness: View {
        @State private var page = DirectionWelcomePage.recovery
        var body: some View { DirectionOnboardingWelcome(page: $page) }
    }

    @Test("A cold root mounts loading Today and Quick Add before the launch finishes")
    func launchWhileLoading() async throws {
        let clock = DirectionTestClock()
        let store = DirectionScenarioStore(options: .init(scenario: .loading, start: .app), clock: clock.clock)
        let sequence = DirectionLaunchSequence()
        let root = DirectionRoot(store: store, launch: sequence, launchClock: clock.clock)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("Launch and loading Today are both mounted") { clock.registrations == 2 }
            #expect(sequence.phase == .appearance(1))
            clock.advance(by: .milliseconds(1450))
            try await window.wait("Handoff before the loading deadline") { sequence.phase == .finished }
            #expect(store.timing.isLoading(.today))
            try await window.wait("Loading Today and Quick Add are accessible after handoff") {
                let nodes = window.nodes()
                return nodes.contains { $0.identifier == "direction.loading.today" } && nodes.contains { $0.identifier == "direction.quick-add" }
            }
        }
    }

    private struct TouchTarget: UIViewRepresentable {
        let button: UIButton

        func makeUIView(context: Context) -> UIButton { button }
        func updateUIView(_ view: UIButton, context: Context) {}
    }

    @Test("Launch intercepts touches until the full handoff ends")
    func launchHitTesting() async throws {
        let button = UIButton()
        let launch = DirectionLaunchSequence()
        let clock = DirectionTestClock()
        let view = TouchTarget(button: button).frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay { DirectionLaunchOverlay(sequence: launch, clock: clock.clock, target: nil) }
        try await HostedWindow.run(width: 393, height: 852, view) { window in
            @MainActor func hitsButton() -> Bool {
                let center = button.convert(CGPoint(x: button.bounds.midX, y: button.bounds.midY), to: window.window)
                return window.window.hitTest(center, with: nil)?.isDescendant(of: button) == true
            }
            try await window.wait("touch target mounted under launch") { clock.registrations == 1 && button.window != nil && !button.bounds.isEmpty }
            #expect(!hitsButton())
            clock.advance(by: DirectionLaunchPhase.holdEnd)
            try await window.wait("handoff in progress") { launch.phase == .handoff(1) }
            #expect(!hitsButton())
            clock.advance(by: DirectionLaunchPhase.end - DirectionLaunchPhase.holdEnd)
            try await window.wait("touch reaches the underlying button") { launch.phase == .finished && hitsButton() }
        }
    }
}
#endif
