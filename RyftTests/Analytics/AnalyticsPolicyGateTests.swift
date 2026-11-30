import Foundation
import Testing
@testable import Ryft

/// The privacy-version gate (platform D322): the sync events, the Quick log action and the check-in go only while the account's current
/// consent and the policy in force are a version that names them (privacy 2026-11-28 §7), on top of the flag, the config
/// and the opt-in. Anything older or unknown drops them before the sink; every other event is untouched.
@Suite("Analytics: the privacy-version gate")
@MainActor
struct AnalyticsPolicyGateTests {
    nonisolated private static let named = PolicySwitch.naming
    nonisolated private static let older = "2026-11-26"

    /// One of each policy-named event.
    private let gated: [AnalyticsEvent] = [
        .syncTriggered(.homescreenTopRight, previousState: .stale),
        .syncCompleted(.profileButton, status: .success, duration: .under1000, connectedProviders: .none),
        .quickLogAction(.logMeal),
        .recoveryCheckin(.opened),
    ]

    /// An event every version in force names.
    private let ungated = AnalyticsEvent.screenViewed(.today)

    @Test func thePolicyNamedEventsAreTheSyncQuickLogAndCheckinEvents() {
        #expect(AnalyticsCatalog.policyNamedEvents == Set(gated.map(\.name)))
        #expect(AnalyticsCatalog.policyNamedEvents.isSubset(of: AnalyticsCatalog.eventNames))
        #expect(AnalyticsCatalog.namingPolicyVersions == [Self.named])
    }

    @Test func aConsentToTheNamingVersionSendsThem() {
        let rig = AnalyticsRig()
        rig.optIn()
        for event in gated { rig.analytics.track(event) }
        rig.analytics.track(ungated)
        #expect(rig.sink.captures.map(\.name) == gated.map(\.name) + [ungated.name])
        #expect(rig.refusals.isEmpty)
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: older, inForce: named),   // the account's consent is older
        Analytics.PolicyStanding(consented: named, inForce: older),   // the server rolled back to an older text
        Analytics.PolicyStanding(consented: older, inForce: older),
        Analytics.PolicyStanding(consented: nil, inForce: named),     // no consent, or withdrawn on this phone
        Analytics.PolicyStanding(consented: named, inForce: nil),     // no config heard yet
        Analytics.PolicyStanding.unknown,
        Analytics.PolicyStanding(consented: "2026-12-01", inForce: "2026-12-01"),  // a later text: exact match only
        Analytics.PolicyStanding(consented: " 2026-11-28", inForce: named),
    ])
    func anythingElseDropsThemBeforeTheSinkButKeepsTheRest(standing: Analytics.PolicyStanding) {
        let rig = AnalyticsRig()
        rig.policy.standing = standing
        rig.optIn()
        for event in gated { rig.analytics.track(event) }
        rig.analytics.track(ungated)
        #expect(rig.sink.captures.map(\.name) == [ungated.name])
        // Dropped, not refused: a call site sending them is no bug, and the sink keeps running.
        #expect(rig.refusals.isEmpty)
        #expect(rig.analytics.running != nil)
    }

    @Test func itAddsToTheOptInNeverReplacesIt() {
        let rig = AnalyticsRig()
        for event in gated { rig.analytics.track(event) }
        rig.analytics.setOptIn(false)
        for event in gated { rig.analytics.track(event) }
        #expect(rig.sink.captures.isEmpty)
    }

    @Test func itAddsToTheFlagNeverReplacesIt() {
        let rig = AnalyticsRig(flag: false)
        rig.optIn()
        for event in gated { rig.analytics.track(event) }
        #expect(rig.sink.captures.isEmpty)
    }

    @Test func aRollbackStopsThemAtTheNextEventAndAReconsentStartsThemAgain() {
        let rig = AnalyticsRig()
        rig.optIn()
        rig.analytics.track(gated[0])
        rig.policy.standing.inForce = Self.older
        rig.analytics.track(gated[0])
        rig.policy.standing = .init(consented: Self.named, inForce: Self.named)
        rig.analytics.track(gated[2])
        #expect(rig.sink.captures.map(\.name) == ["sync_triggered", "quick_log_action"])
    }

    @Test(arguments: AnalyticsCatalog.eventNames.subtracting(AnalyticsCatalog.policyNamedEvents).sorted())
    func everyOtherEventPassesWhateverThePolicy(name: String) {
        #expect(Analytics.policyCovers(name, .unknown))
        #expect(Analytics.policyCovers(name, .init(consented: Self.older, inForce: Self.older)))
    }

    // MARK: the live graph's inputs

    /// `AppEnvironment.analyticsPolicy`: the stored user's consent (wired by `AppState`) and the policy last heard; a
    /// withdrawal on this phone voids the consent until it ends.
    @Test func theEnvironmentReadsTheStoredConsentAndThePolicyInForce() throws {
        let env = AppEnvironment.test(auth: .preview(signedIn: true))
        let state = AppState(env: env)
        let binding = AccountBinding(env)
        let config = RemoteConfig(flags: [:], evaluatedAt: env.clock.now(), ttlSec: 21_600,
                                  privacyPolicyVersion: Self.named)
        env.consent.received(config, at: env.clock.now(), binding: binding)
        #expect(env.consent.latestPolicyVersion == Self.named)

        var user = try Fixture.decode(User.self, "me")
        user.consent = Consent(policyVersion: Self.older, grantedAt: env.clock.now())
        state.repository.store(fetchedUser: user, askedAt: env.clock.now())
        #expect(env.consentedPolicyVersion() == Self.older)

        user.consent = Consent(policyVersion: Self.named, grantedAt: env.clock.now())
        state.repository.store(fetchedUser: user, askedAt: env.clock.now())
        #expect(env.consentedPolicyVersion() == Self.named)
    }
}
