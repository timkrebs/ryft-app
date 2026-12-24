#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction Wear provider page", .serialized)
struct DirectionWearConnectionTests {
    @Test("Garmin denial stays visible, retry confirms, and Continue finishes without another authorization")
    func deniedThenConnected() async throws {
        let rig = DirectionProfileTestRig(flags: [.connectGarmin: true])
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.ready()
        let owner = AccountBinding(rig.env)
        try #require(owner.account != nil && rig.env.reads.ownsRecord)
        rig.env.settings.healthIntroDeclined = true
        rig.screens.devices.setDirectionWear("garmin")
        let api = DirectionLiveDirectConnectionTests.Connections(now: rig.clock.now())
        let browser = DirectionLiveDirectConnectionTests.Browser()
        defer { browser.cancel() }
        let connections = rig.screens.onboarding.directionWearConnections
        var continued = false
        let page = DirectionLiveDirectTracker(choice: .garmin, connections: connections, api: api,
                                              browser: { browser }, isCurrent: { owner.isCurrent(in: rig.env) },
                                              canShare: { true }, back: {}, proceed: { continued = true })
        let view = rig.hosting(page.directionPresented())
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, view) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == id }
            }
            @MainActor func tap(_ id: String, label: String) async throws {
                try await window.wait(label) {
                    if let button = node(id), button.isEnabled, button.label == label { return true }
                    if let scroll = window.pageScrollView() {
                        let bottom = scroll.contentSize.height - scroll.bounds.height + scroll.adjustedContentInset.bottom
                        scroll.contentOffset.y = max(-scroll.adjustedContentInset.top, bottom)
                    }
                    return false
                }
                try #require(node(id)?.activate() == true)
            }
            try await tap("wear.connect.garmin", label: "Continue to Garmin Connect")
            try await window.wait("Garmin authorization") { browser.isOpen }
            browser.answer(try #require(URL(string: "ryft://connect/garmin?status=denied")))
            try await window.wait("Reason for the failed connection") {
                node("wear.connect.failure")?.label == DirectConnectionFailure.denied.message
            }
            #expect(!continued && api.confirmations.isEmpty)
            #expect(!DirectionLiveInputs.hasDataSource(state: rig.state, screens: rig.screens))

            try await tap("wear.connect.garmin", label: "Try again")
            try await window.wait("A new authorization") { browser.isOpen }
            browser.answer(try #require(URL(string: "ryft://connect/garmin?status=ok&ticket=0123456789abcdef0123456789abcdef")))
            try await window.wait("Confirmed, waiting for data") {
                connections.current?.connections.first?.status == "connected" && !connections.loading
            }
            #expect(DirectionLiveInputs.hasDataSource(state: rig.state, screens: rig.screens))
            #expect(!continued)
            try await tap("wear.connect.continue", label: "Continue")
            #expect(continued && api.starts == 2 && api.confirmations.count == 1)
            #expect(node("wear.connect.garmin") == nil && node("wear.connect.failure") == nil)
            connections.setAccount("another-account")
            #expect(!DirectionLiveInputs.hasDataSource(state: rig.state, screens: rig.screens))
        }
    }
}
#endif
