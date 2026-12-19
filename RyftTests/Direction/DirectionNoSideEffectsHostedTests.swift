#if DEBUG
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Blocks requests observed during the smoke check and records only their hosts.
final class DirectionRequestRecorder: URLProtocol {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var recorded: [String] = []

    static func reset() {
        lock.withLock { recorded = [] }
    }

    /// Hosts observed since the start of this check, in order.
    static var hosts: [String] {
        lock.withLock { recorded }
    }

    struct UnexpectedRequests: Error, Equatable {
        let hosts: [String]
    }

    static func checkNoRequests() throws {
        let observed = hosts
        if !observed.isEmpty { throw UnexpectedRequests(hosts: observed) }
    }

    override static func canInit(with request: URLRequest) -> Bool {
        lock.withLock { recorded.append(request.url?.host ?? "<no host>") }
        return true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
    }
    override func stopLoading() {}
}

/// Hosted smoke check for fixtures and previews. The source isolation tests cover calls that bypass URLProtocol.
@MainActor
@Suite("Direction fixtures make no requests", .serialized)
struct DirectionNoSideEffectsHostedTests {
    private static func withQuietWindow(_ body: (HostedWindow) async throws -> Void) async throws {
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, Color.clear) { window in
            DirectionRequestRecorder.reset()
            try #require(URLProtocol.registerClass(DirectionRequestRecorder.self))
            defer { URLProtocol.unregisterClass(DirectionRequestRecorder.self) }
            try await body(window)
            try DirectionRequestRecorder.checkNoRequests()
        }
    }

    private static func show(_ view: some View, in window: HostedWindow) async throws {
        var appeared = false
        window.host.rootView = AnyView(view.onAppear { appeared = true }.id(UUID()))
        try await window.wait("the new root appears and draws content") { appeared && !window.nodes().isEmpty }
    }

    @Test("Each scenario renders quietly from both starts", arguments: DirectionScenario.allCases)
    func everyScenarioRendersQuietly(_ scenario: DirectionScenario) async throws {
        let index = try #require(DirectionScenario.allCases.firstIndex(of: scenario))
        let starts: [DirectionStart] = index.isMultiple(of: 2) ? [.onboarding, .app] : [.app, .onboarding]
        var rendered: [DirectionStart] = []
        try await Self.withQuietWindow { window in
            for start in starts {
                let arguments = ["RYFT", "-DirectionScenario", scenario.rawValue, "-DirectionStart", start.rawValue]
                let root = DirectionStateClock.$launch.withValue(.held) {
                    DirectionRoot(arguments: arguments)
                }
                try await Self.show(root, in: window)
                try await window.wait("the requested scenario and start") {
                    switch scenario {
                    case .signedOut: window.node(DirectionDetailFormat.text("please_sign_in_again")) != nil
                    case .signInError: window.nodes().contains { $0.label.contains(DirectionDetailFormat.text("sign_in_didn_t_complete")) }
                    case .whatsNew where start == .app:
                        window.presentedNodes()?.contains { $0.identifier == "direction.whatsNew.continue" } == true
                    default: window.nodes().contains { $0.identifier == (start == .onboarding ? "direction.onboarding.welcome" : "direction.tab.today") }
                    }
                }
                rendered.append(start)
            }
        }

        #expect(Set(rendered) == Set(DirectionStart.allCases))
    }

    @Test("The standalone component preview renders without requests")
    func componentPreviewRendersQuietly() async throws {
        try await Self.withQuietWindow { window in
            try await Self.show(DirectionSpecimen().directionPresented(), in: window)
        }
    }
}
#endif
