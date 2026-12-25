#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Dawn provider page", .serialized)
struct DawnAccountTests {
    @Test(arguments: [true, false])
    func companionPreviewIsOnlyForSignUp(existing: Bool) async throws {
        var switched = false
        let view = DawnAccount(existing: existing, kind: .pli, busy: false, notice: "Notice", error: nil, back: {}, switchEntry: { switched = true }) {
            Text("Actions").accessibilityIdentifier("injected.actions")
        }
        .directionPresented().environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 812, view) { window in
            try await window.wait("account rendered") { window.nodes().contains { $0.identifier == "direction.onboarding.account" } }
            let nodes = window.nodes()
            let heading = try #require(nodes.first { $0.identifier == "direction.onboarding.account" })
            #expect(heading.traits.contains(.header))
            #expect(heading.label.contains("Pli") == !existing)
            #expect(nodes.contains { $0.label.contains("XP") } == !existing)
            #expect(nodes.contains { $0.identifier == "injected.actions" })
            #expect(nodes.contains { $0.identifier == "welcome.notice" })
            #expect(nodes.contains { $0.identifier == "firstRun.back" })
            let toggle = try #require(nodes.first { $0.identifier == "direction.dawn.switch" })
            try #require(toggle.activate())
            #expect(switched)
        }
    }

    @Test func busyProviderFreezesBackAndEntrySwitch() async throws {
        let view = DawnAccount(existing: false, kind: nil, busy: true, notice: nil, error: "Try again", back: {}, switchEntry: {}) {
            EmptyView()
        }
        .directionPresented().environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 320, height: 640, view) { window in
            try await window.wait("entry rendered") { window.nodes().contains { $0.identifier == "direction.dawn.switch" } }
            let nodes = window.nodes()
            for id in ["firstRun.back", "direction.dawn.switch"] {
                #expect(nodes.first { $0.identifier == id }?.isEnabled == false)
            }
            #expect(!nodes.contains { $0.label.contains("XP") })
            #expect(nodes.contains { $0.label.contains("Try again") })
        }
    }
}
#endif
