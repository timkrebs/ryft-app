import Foundation
import Testing
@testable import Ryft

/// Nothing queued outlives the rules it was captured under (Codex review r1 on #179): posthog-ios 3.98.2 runs
/// `beforeSend` only at capture and uploads a stored batch as it is, so whenever what may be sent shrinks, the gate
/// closes or the queue goes. The real SDK's side is in `PostHogFenceTests`; this is the decision, on a fake sink.
@Suite("Analytics: the queue goes when eligibility shrinks", .timeLimit(.minutes(1)))
@MainActor
struct AnalyticsQueueDropTests {
    private let gatedEvent = AnalyticsEvent.syncTriggered(.homescreenTopRight, previousState: .stale)
    private let plainEvent = AnalyticsEvent.screenViewed(.today)

    private func openRig() -> AnalyticsRig {
        let rig = AnalyticsRig()
        rig.optIn()
        #expect(rig.analytics.running != nil)
        return rig
    }

    // MARK: finding 2b: a standing that stops naming a queued event

    @Test(arguments: [
        Analytics.PolicyStanding(consented: nil, inForce: PolicySwitch.naming),          // withdrawn on this phone
        Analytics.PolicyStanding(consented: PolicySwitch.naming, inForce: "2026-11-26"), // rolled back
        Analytics.PolicyStanding(consented: "2026-11-26", inForce: PolicySwitch.naming), // consent to an older text
        Analytics.PolicyStanding.unknown,
    ])
    func aStandingThatStopsNamingAnEventDropsTheQueueAndKeepsRunning(after: Analytics.PolicyStanding) throws {
        let rig = openRig()
        let running = try #require(rig.analytics.running)
        rig.analytics.track(gatedEvent)
        rig.analytics.track(plainEvent)
        #expect(rig.sink.queued.count == 2)

        rig.policy.standing = after
        rig.analytics.reevaluate()

        #expect(rig.sink.queued.isEmpty, "everything queued goes, the plain event too: it shared the queue")
        #expect(rig.sink.calls.suffix(2) == [.stop, .start(.init(destination: running, newID: false))])
        #expect(rig.analytics.running == running)
        rig.analytics.track(plainEvent)
        rig.analytics.track(gatedEvent)
        #expect(rig.sink.queued.map(\.name) == [plainEvent.name])
    }

    /// The same at the next event, with nothing else calling `reevaluate` first.
    @Test func theNextEventDropsTheQueueBeforeItIsCaptured() {
        let rig = openRig()
        rig.analytics.track(gatedEvent)
        rig.policy.standing.consented = nil
        rig.analytics.track(plainEvent)
        #expect(rig.sink.queued.map(\.name) == [plainEvent.name])
    }

    @Test func aStandingThatNamesAsMuchOrMoreKeepsTheQueue() {
        let rig = AnalyticsRig()
        rig.policy.standing = .unknown
        rig.optIn()
        rig.analytics.track(plainEvent)
        rig.analytics.reevaluate()
        rig.policy.standing = .init(consented: PolicySwitch.naming, inForce: PolicySwitch.naming)
        rig.analytics.reevaluate()
        rig.analytics.track(gatedEvent)
        rig.policy.standing = .init(consented: "2026-12-01", inForce: "2026-12-01") // names the same events
        rig.analytics.reevaluate()
        #expect(rig.sink.stops == 0)
        #expect(rig.sink.queued.map(\.name) == [plainEvent.name, gatedEvent.name])
    }

    /// Named for a while, then not: what was queued while it was named goes, even after going back and forth.
    @Test func coverageThatGrewAndShrankBackDropsTheQueue() {
        let rig = AnalyticsRig()
        rig.policy.standing = .unknown
        rig.optIn()
        rig.policy.standing = .init(consented: PolicySwitch.naming, inForce: PolicySwitch.naming)
        rig.analytics.track(gatedEvent)
        rig.policy.standing = .unknown
        rig.analytics.reevaluate()
        #expect(rig.sink.queued.isEmpty)
    }

    // MARK: across launches (privacy review r2)

    /// What the queue may hold is kept in `defaults`: a later launch under narrower rules drops it before it starts.
    @Test func aLaterLaunchUnderNarrowerRulesDropsTheQueueBeforeItStarts() throws {
        let defaults = AnalyticsRig.freshDefaults()
        let earlier = AnalyticsRig(defaults: defaults)
        earlier.optIn()
        earlier.analytics.track(gatedEvent)
        #expect(defaults.array(forKey: Analytics.queueCoversKey) as? [String] != nil)

        let later = AnalyticsRig(defaults: defaults)
        later.policy.standing.consented = nil
        later.analytics.reevaluate()
        let destination = try #require(later.analytics.running)
        #expect(later.sink.calls == [.stop, .start(.init(destination: destination, newID: false))])
    }

    @Test func aLaterLaunchUnderTheSameRulesKeepsTheQueue() throws {
        let defaults = AnalyticsRig.freshDefaults()
        AnalyticsRig(defaults: defaults).optIn()
        let later = AnalyticsRig(defaults: defaults)
        later.analytics.reevaluate()
        let destination = try #require(later.analytics.running)
        #expect(later.sink.calls == [.start(.init(destination: destination, newID: false))])
    }

    /// A later launch whose gate is closed (a withdrawal, demo data, signed out) drops what an earlier one left, once.
    @Test func aLaterLaunchWithTheGateClosedDropsTheQueueOnce() {
        let defaults = AnalyticsRig.freshDefaults()
        AnalyticsRig(defaults: defaults).optIn()
        let later = AnalyticsRig(defaults: defaults)
        later.policy.standing.consentWithdrawn = true
        later.analytics.reevaluate()
        later.analytics.reevaluate()
        #expect(later.sink.calls == [.stop])
        #expect(defaults.object(forKey: Analytics.queueCoversKey) == nil)
    }

    @Test func nothingIsDroppedWhenNothingWasEverQueued() {
        let rig = AnalyticsRig()
        rig.signedIn.on = false
        rig.analytics.reevaluate()
        #expect(rig.sink.calls.isEmpty)
    }

    // MARK: observation (code and privacy review r2)

    /// `observeInputs`: a change of the consent standing alone, with no event and no direct call, drops the queue.
    @Test func aChangeOfTheStandingAloneDropsTheQueue() async throws {
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                      analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        let binding = AccountBinding(env)
        func policy(_ version: String) {
            env.consent.received(RemoteConfig(flags: [:], evaluatedAt: env.clock.now(), ttlSec: 21_600,
                                              privacyPolicyVersion: version), at: env.clock.now(), binding: binding)
        }
        policy(PolicySwitch.naming)
        env.consentedPolicyVersion = { PolicySwitch.naming }
        env.analytics.setOptIn(true)
        env.analytics.observeInputs()
        env.analytics.observeInputs() // a second call adds nothing
        env.analytics.track(gatedEvent)
        #expect(sink.queued.count == 1)

        policy("2026-11-26") // a rollback: the sync events are no longer named
        for _ in 0..<100 where !sink.queued.isEmpty { await Task.yield() }
        #expect(sink.queued.isEmpty)
        #expect(sink.stops == 1, "one observation chain")
        #expect(env.analytics.running != nil)
    }

    /// A withdrawal's hold closes the gate at once, before its `DELETE` leaves, not a runloop later.
    @Test func aWithdrawalClosesTheGateSynchronously() throws {
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                      analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        env.analytics.setOptIn(true)
        env.analytics.track(plainEvent)
        env.consent.withdrawalUnresolved(since: env.clock.now())
        #expect(sink.queued.isEmpty && env.analytics.running == nil)
    }

    /// An answered withdrawal (`withdrawnAt`) closes every event too, not only the policy-named ones.
    @Test func anAnsweredWithdrawalClosesEveryEvent() throws {
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                      analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        env.analytics.setOptIn(true)
        env.consent.withdrew(at: env.clock.now())
        #expect(env.consent.withdrawnAt != nil && env.consent.withdrawalUnresolvedSince == nil)
        #expect(env.analyticsPolicy.consentWithdrawn)
        env.analytics.track(plainEvent)
        #expect(sink.captures.isEmpty && env.analytics.running == nil)
    }

    // MARK: finding 2b: the other ways eligibility shrinks

    @Test func anOptOutDropsTheQueue() {
        let rig = openRig()
        rig.analytics.track(plainEvent)
        rig.analytics.setOptIn(false)
        #expect(rig.sink.queued.isEmpty)
        #expect(rig.analytics.running == nil)
    }

    @Test func demoDataDropsTheQueue() {
        let rig = openRig()
        rig.analytics.track(plainEvent)
        rig.demo.on = true
        rig.analytics.reevaluate()
        #expect(rig.sink.queued.isEmpty)
        #expect(rig.analytics.running == nil)
    }

    @Test func aSignOutDropsTheQueue() {
        let rig = openRig()
        rig.analytics.track(plainEvent)
        rig.signedIn.on = false
        rig.analytics.reevaluate()
        #expect(rig.sink.queued.isEmpty)
        #expect(rig.analytics.running == nil)
    }

    // MARK: finding 3: an unresolved withdrawal

    @Test func anUnresolvedWithdrawalClosesTheGateForEveryEvent() {
        let rig = openRig()
        rig.analytics.track(plainEvent)
        rig.policy.standing.consentWithdrawn = true
        rig.analytics.track(plainEvent)
        rig.analytics.track(gatedEvent)
        #expect(rig.sink.captures.map(\.name) == [plainEvent.name])
        #expect(rig.sink.queued.isEmpty)
        #expect(rig.analytics.running == nil)
        #expect(rig.refusals.isEmpty)

        // Resolved (RYFT heard, the consent stands): it opens again, with nothing of before.
        rig.policy.standing.consentWithdrawn = false
        rig.analytics.track(plainEvent)
        #expect(rig.sink.queued.map(\.name) == [plainEvent.name])
    }

    /// The live graph: the hold is kept per account in `defaults`, so a relaunch (a new graph on the same defaults,
    /// the opt-in stored) reads it and captures nothing, not even the events no policy version gates.
    @Test func aLostWithdrawalAnswerBlocksEveryCaptureAcrossARelaunch() throws {
        let defaults = AnalyticsRig.freshDefaults()
        func launch() throws -> (AppEnvironment, FakeAnalyticsSink) {
            let sink = FakeAnalyticsSink()
            let env = AppEnvironment.test(auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                          analyticsSink: sink, defaults: defaults)
            try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
            env.consentedPolicyVersion = { PolicySwitch.naming }
            return (env, sink)
        }

        let (first, firstSink) = try launch()
        first.analytics.setOptIn(true)
        first.analytics.track(plainEvent)
        #expect(firstSink.queued.map(\.name) == [plainEvent.name])
        // The withdrawal's `DELETE` leaves; its answer is lost (the hold is written before it goes).
        first.consent.withdrawalUnresolved(since: first.clock.now())
        #expect(first.analyticsPolicy.consentWithdrawn)
        #expect(first.analyticsPolicy.consented == nil)
        first.analytics.track(plainEvent)
        #expect(firstSink.queued.isEmpty, "the queue went")
        #expect(first.analytics.running == nil)

        let (second, secondSink) = try launch()
        #expect(second.consent.withdrawalUnresolvedSince != nil, "kept across the relaunch")
        #expect(second.analytics.optIn == .optedIn)
        second.analytics.reevaluate()
        second.analytics.track(plainEvent)
        second.analytics.track(gatedEvent)
        #expect(secondSink.captures.isEmpty)
        #expect(secondSink.starts.isEmpty, "the sink is never set up")
    }

    // MARK: finding 4: the sign-out window

    /// Through the real `AppState` wiring (`bindAccountHooks`): the gate closes and the queue goes as the sign-out
    /// starts, before the push deregistration is awaited, and stays closed while it stalls.
    @Test func aStalledSignOutClosesTheGateAtItsStart() async throws {
        let sink = FakeAnalyticsSink()
        let auth = AnalyticsRig.signedInAuth()
        let env = AppEnvironment.test(auth: auth, flags: [.analyticsEnabled: true], analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        let state = AppState(env: env)
        state.bindAccountHooks(auth, apiStatus: APIStatus())
        env.analytics.setOptIn(true)
        env.analytics.track(plainEvent)
        #expect(sink.queued.count == 1)

        var deregistering: CheckedContinuation<Void, Never>?
        var askedBeforeDeregistration: (running: Bool, queued: Int)?
        auth.beforeSignOut = {
            askedBeforeDeregistration = (env.analytics.running != nil, sink.queued.count)
            await withCheckedContinuation { deregistering = $0 }
        }
        let signOut = Task { await auth.signOut() }
        for _ in 0..<1_000 where deregistering == nil { await Task.yield() }
        try #require(deregistering != nil, "the sign-out never reached the push deregistration")

        #expect(askedBeforeDeregistration?.running == false, "closed before the deregistration was awaited")
        #expect(askedBeforeDeregistration?.queued == 0, "and the queue gone")
        #expect(auth.isLeaving && auth.isSignedIn)
        env.analytics.track(plainEvent)
        env.analytics.reevaluate()
        #expect(sink.queued.isEmpty && sink.captures.count == 1, "nothing captured while it stalls")
        #expect(env.analytics.running == nil)

        deregistering?.resume()
        await signOut.value
        #expect(!auth.isLeaving && !auth.isSignedIn)
        env.analytics.track(plainEvent)
        #expect(sink.captures.count == 1)
    }

    /// An in-app deletion opens the same window, before its `beforeSignOut`, and ends it when it is done.
    @Test func anAccountDeletionClosesTheGateAtItsStartToo() async {
        let auth = AnalyticsRig.signedInAuth()
        var leavingWhenStarted: Bool?
        var leavingBeforeDeregistration: Bool?
        auth.onLeaveStart = { leavingWhenStarted = auth.isLeaving }
        auth.beforeSignOut = { leavingBeforeDeregistration = auth.isLeaving }
        #expect(await auth.deleteAccount())
        #expect(leavingWhenStarted == true && leavingBeforeDeregistration == true)
        #expect(!auth.isLeaving)
    }

    /// An expiry or another forced sign-out awaits nothing, so it opens no window; the wipe closes the gate.
    @Test func aSessionExpiryOpensNoWindow() async {
        let auth = AnalyticsRig.signedInAuth()
        var started = 0
        auth.onLeaveStart = { started += 1 }
        await auth.signOut(reason: .sessionExpired)
        #expect(started == 0 && !auth.isLeaving && !auth.isSignedIn)
    }
}
