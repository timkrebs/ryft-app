import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionWelcomeAutoAdvanceTests {
    private let locale = Locale(identifier: "en")

    @Test func advancesAfterFourSeconds() async throws {
        try await withWelcome { clock, window in
            try await waitForPage(.recovery, deadline: .seconds(4), clock: clock, in: window)
            clock.advance(by: .milliseconds(3999))
            #expect(isShowing(.recovery, in: window))
            #expect(clock.pendingUptimeDeadlines == [.seconds(4)])
            clock.advance(by: .milliseconds(1))
            try await waitForPage(.sleep, deadline: .seconds(8), clock: clock, in: window)
        }
    }

    @Test func loopsFromThirdPageToFirst() async throws {
        try await withWelcome(startingAt: .strain) { clock, window in
            try await waitForPage(.strain, deadline: .seconds(4), clock: clock, in: window)
            clock.advance(by: .seconds(4))
            try await waitForPage(.recovery, deadline: .seconds(8), clock: clock, in: window)
        }
    }

    @Test func manualPageTurnRestartsTheFourSeconds() async throws {
        try await withWelcome { clock, window in
            try await waitForPage(.recovery, deadline: .seconds(4), clock: clock, in: window)
            clock.advance(by: .seconds(3))
            // The accessibility adjustment uses the same manual page-turn path as a swipe.
            let dots = try #require(indicator(in: window))
            try #require(dots.isAdjustable)
            dots.increment()
            try await waitForPage(.sleep, deadline: .seconds(7), clock: clock, in: window)
            clock.advance(by: .milliseconds(3999))
            #expect(isShowing(.sleep, in: window))
            #expect(clock.pendingUptimeDeadlines == [.seconds(7)])
            clock.advance(by: .milliseconds(1))
            try await waitForPage(.strain, deadline: .seconds(11), clock: clock, in: window)
        }
    }

    @Test func staysOnThePageWithReduceMotion() {
        #expect(!DirectionWelcomeAutoAdvance.enabled(reduceMotion: true, voiceOver: false))
    }

    @Test func staysOnThePageWithVoiceOver() {
        #expect(!DirectionWelcomeAutoAdvance.enabled(reduceMotion: false, voiceOver: true))
    }

    private func withWelcome(startingAt page: DirectionWelcomePage = .recovery,
                             body: (TestClock, HostedWindow) async throws -> Void) async throws {
        let clock = TestClock()
        let auth = AuthService.preview(signedIn: false)
        let env = AppEnvironment.test(clock: clock, auth: auth)
        let root = DirectionLiveSignIn(initialPage: page)
            .environment(auth)
            .environment(\.appEnvironment, env)
            .environment(\.locale, locale)
            .directionPresented()
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await body(clock, window)
        }
    }

    private func waitForPage(_ page: DirectionWelcomePage, deadline: Duration, clock: TestClock, in window: HostedWindow) async throws {
        try await window.wait("Welcome shows page \(page) with its next deadline at \(deadline)") {
            isShowing(page, in: window) && clock.pendingUptimeDeadlines == [deadline]
        }
    }

    private func isShowing(_ page: DirectionWelcomePage, in window: HostedWindow) -> Bool {
        indicator(in: window)?.value == page.positionLabel(locale: locale)
    }

    private func indicator(in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == "direction.welcome.pages" }
    }
}
