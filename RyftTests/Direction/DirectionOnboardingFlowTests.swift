#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionOnboardingFlowTests {
    @Test(arguments: ["en_GB", "de_DE"], [false, true])
    func welcomeCopyFitsNarrowScreen(language: String, ax3: Bool) async throws {
        let locale = Locale(identifier: language)
        let page = DirectionOnboardingRoute.welcome
        let welcome = DirectionOnboardingWelcome().directionPresented().environment(\.locale, locale)
        let heading = DirectionUnwiredNotice.localized(page.heading, locale: locale)
        let subtitle = DirectionUnwiredNotice.localized(page.subtitle, locale: locale)
        try await HostedWindow.run(width: 375, height: 2400, typeSize: ax3 ? .accessibility3 : .large,
                                   category: ax3 ? .accessibilityExtraLarge : .large, welcome) { window in
            try await window.wait("Welcome copy") { window.node(subtitle, exactly: true) != nil }
            let title = try #require(window.nodes().first { $0.identifier == "direction.onboarding.welcome" })
            let detail = try #require(window.node(subtitle, exactly: true))
            #expect(title.label.split(whereSeparator: \.isWhitespace) == heading.split(whereSeparator: \.isWhitespace))
            for frame in [title.frame, detail.frame] {
                #expect(!frame.isEmpty && frame.minX >= -0.5 && frame.maxX <= 375.5)
            }
            #expect(title.frame.maxY <= detail.frame.minY + 1)
            #expect(title.traits.contains(.header))
            #expect(window.nodes().first?.identifier == "direction.onboarding.welcome")
            #expect(!window.nodes().contains { $0.isAdjustable || $0.identifier == "direction.welcome.pages" })
        }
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
