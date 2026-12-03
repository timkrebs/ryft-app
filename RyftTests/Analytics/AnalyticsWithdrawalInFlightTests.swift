import Foundation
import Testing
@testable import Ryft

/// While the withdrawal's `DELETE` is out, analytics stays closed whatever `GET /v1/me` says (Codex review r3 on
/// #179). The unresolved-withdrawal marker ends on a `/v1/me` asked for after the attempt began that shows consent to
/// the latest policy: a read that was out beside the `DELETE`, or a check the app ran meanwhile, shows the consent
/// the `DELETE` is about to remove, so the marker ended and analytics opened while the withdrawal was still going out.
/// The request in flight is its own fact (`ConsentState.withdrawalInFlight`), which only the attempt's end clears.
@Suite("Analytics: a withdrawal in flight", .timeLimit(.minutes(1)))
@MainActor
struct AnalyticsWithdrawalInFlightTests {
    private let plainEvent = AnalyticsEvent.screenViewed(.today)

    /// A signed-in account with the consent given and the policy heard, analytics opted in and running on a recording
    /// sink, and the coordinator whose `withdrawConsent` the app calls.
    @MainActor
    private struct Graph {
        let clock = TestClock()
        let api = MockPlatformAPI()
        let sink = FakeAnalyticsSink()
        let env: AppEnvironment
        let state: AppState
        let onboarding: OnboardingCoordinator

        init() {
            let auth = AnalyticsRig.signedInAuth()
            env = .test(api: api, clock: clock, auth: auth, flags: [.analyticsEnabled: true], analyticsSink: sink)
            if let flags = env.flags as? StaticFlags { flags.analytics = AnalyticsFixture.config }
            state = AppState(env: env)
            state.bindAccountHooks(auth, apiStatus: APIStatus())
            onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        }

        /// The first check done (consent and policy known), then the opt-in: the gate is open and one event passed.
        func opened(_ event: AnalyticsEvent) async throws {
            await onboarding.check()
            try #require(state.user?.consent != nil && env.consent.latestPolicyVersion != nil, "the account has consented")
            env.analytics.setOptIn(true)
            try #require(env.analytics.running != nil, "open before the withdrawal")
            env.analytics.track(event)
            try #require(sink.captures.count == 1)
        }

        /// A `GET /v1/me` asked now, showing the consent to the latest policy (the `DELETE` hasn't been applied).
        func hearTheConsentStill() throws {
            var user = try #require(state.user)
            user.consent = Consent(policyVersion: try #require(env.consent.latestPolicyVersion), grantedAt: clock.now())
            env.consent.heard(user, askedAt: clock.now())
        }
    }

    /// The marker ends on that read on 54bb182: analytics opens again with the `DELETE` still out. Then the `DELETE`
    /// is answered, and the withdrawal stands.
    @Test func aMeReadThatStillShowsTheConsentDoesNotOpenAnalyticsWhileTheDeleteIsOut() async throws {
        let g = Graph()
        try await g.opened(plainEvent)
        let revoke = Gate()
        g.api.beforeRevokeConsent = { await revoke.wait() }

        let withdrawing = Task { await g.onboarding.withdrawConsent() }
        #expect(await eventually { g.onboarding.isWithdrawing && g.env.consent.withdrawalUnresolvedSince != nil },
                "the DELETE is out, its hold written")
        #expect(g.env.analytics.running == nil, "closed as it left")
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 1)

        try g.hearTheConsentStill()

        #expect(g.env.analyticsPolicy.consentWithdrawn, "the DELETE hasn't been answered: still a withdrawal")
        #expect(g.env.analyticsPolicy.consented == nil)
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 1, "nothing captured while the withdrawal is out")
        #expect(g.env.analytics.running == nil, "the sink isn't running")
        #expect(g.sink.queued.isEmpty)

        await revoke.open()
        let recorded = await withdrawing.value
        #expect(recorded, "the platform answered 204")
        g.env.analytics.track(plainEvent)
        g.env.analytics.reevaluate()
        #expect(g.sink.captures.count == 1, "and after the answer: the withdrawal stands")
        #expect(g.env.analytics.running == nil)
        #expect(g.env.consent.withdrawnAt != nil)
    }

    /// The same read, with the `DELETE` refused: once the attempt ended and its outcome is recorded the request is no
    /// longer in flight, so analytics opens again (the consent stands).
    @Test func aRefusedDeleteEndsTheHoldAndAnalyticsOpensAgain() async throws {
        let g = Graph()
        try await g.opened(plainEvent)
        let revoke = Gate()
        g.api.beforeRevokeConsent = { await revoke.wait() }
        g.api.faults["revokeConsent"] = .init(.status(500, retryAfter: nil))

        let withdrawing = Task { await g.onboarding.withdrawConsent() }
        #expect(await eventually { g.onboarding.isWithdrawing && g.env.consent.withdrawalUnresolvedSince != nil })
        try g.hearTheConsentStill()
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 1, "still out: closed")
        #expect(g.env.analytics.running == nil)

        await revoke.open()
        let recorded = await withdrawing.value
        #expect(!recorded, "the platform refused")
        #expect(!g.env.analyticsPolicy.consentWithdrawn, "the consent stands: nothing holds analytics any more")
        g.env.analytics.track(plainEvent)
        #expect(g.env.analytics.running != nil)
        // Profile's refusal message is tracked too (`error_shown`), once the gate is open again.
        #expect(g.sink.captures.filter { $0.name == plainEvent.name }.count == 2, "captured again: \(g.sink.captures.map(\.name))")
    }

    /// The flag on its own, with no marker and nothing stored: the policy the gate reads counts it as a withdrawal.
    @Test func theRequestInFlightAloneClosesTheGateUntilItEnds() async throws {
        let g = Graph()
        try await g.opened(plainEvent)
        #expect(!g.env.consent.withdrawalInFlight)
        #expect(!g.env.analyticsPolicy.consentWithdrawn)

        g.env.consent.withdrawalRequestStarted()
        #expect(g.env.consent.withdrawalInFlight)
        #expect(g.env.analyticsPolicy.consentWithdrawn)
        #expect(g.env.analyticsPolicy.consented == nil, "a withdrawal voids the consent for every event")
        #expect(g.env.consent.withdrawalUnresolvedSince == nil && g.env.consent.withdrawnAt == nil, "that is all there is")
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 1)
        #expect(g.env.analytics.running == nil)

        // A second attempt out beside it (an earlier account's, ending late): the first end doesn't end both.
        g.env.consent.withdrawalRequestStarted()
        g.env.consent.withdrawalRequestEnded()
        #expect(g.env.consent.withdrawalInFlight, "the other attempt is still out")
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 1)

        g.env.consent.withdrawalRequestEnded()
        #expect(!g.env.consent.withdrawalInFlight)
        #expect(!g.env.analyticsPolicy.consentWithdrawn)
        g.env.analytics.track(plainEvent)
        #expect(g.sink.captures.count == 2)
        g.env.consent.withdrawalRequestEnded()
        #expect(!g.env.consent.withdrawalInFlight, "an end with none out changes nothing")
    }
}
