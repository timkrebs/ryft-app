import Foundation
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionWelcomeCardTests {
    @Test func dismissalPersistsPerAccountAcrossRelaunchAndSignIn() throws {
        let suite = "ryft.test.direction.welcome.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let settings = Settings(defaults: defaults)

        let first = DirectionWelcomeCardStore(accountID: "account-a", isDemo: false, settings: settings)
        #expect(first.isVisible)
        first.close()
        let relaunched = try #require(UserDefaults(suiteName: suite))
        #expect(!DirectionWelcomeCardStore(accountID: "account-a", isDemo: false, settings: Settings(defaults: relaunched)).isVisible)
        #expect(relaunched.bool(forKey: "direction.welcome.closed.account-a"))

        let second = DirectionWelcomeCardStore(accountID: "account-b", isDemo: false, settings: settings)
        #expect(second.isVisible)
        second.close()
        #expect(!second.isVisible)
        #expect(!DirectionWelcomeCardStore(accountID: nil, isDemo: false, settings: settings).isVisible)
        #expect(!first.isVisible)

        let demo = DirectionWelcomeCardStore(accountID: "account-a", isDemo: true, settings: settings)
        #expect(demo.isVisible)
        demo.close()
        #expect(!DirectionWelcomeCardStore(accountID: nil, isDemo: true, settings: settings).isVisible)
        #expect(defaults.bool(forKey: "direction.welcome.closed.demo"))
    }

    @Test func cardOpensHelpAndHasSeparateCloseTarget() async throws {
        var route: DirectionRoute?
        var closed = false
        let card = DirectionWelcomeCard { closed = true }
            .environment(\.directionOpen) { route = $0 }
        try await HostedWindow.run(width: 393, height: 300, card) { window in
            try await window.wait("Welcome has two actions") { window.nodes().contains { $0.identifier == "direction.today.welcome.close" } }
            let open = try #require(window.nodes().first { $0.identifier == "direction.today.welcome" })
            let close = try #require(window.nodes().first { $0.identifier == "direction.today.welcome.close" })
            #expect(close.frame.width >= 44 && close.frame.height >= 44)
            try #require(open.activate())
            #expect(route?.profilePage == .help)
            #expect(!closed)
            try #require(close.activate())
            #expect(closed)
        }
    }
}
