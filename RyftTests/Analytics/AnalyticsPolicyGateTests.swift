import Foundation
import Testing
@testable import Ryft

/// A policy-named event reaches the sink only when both the consent and the policy in force name it.
@Suite("Analytics: the privacy-version gate")
@MainActor
struct AnalyticsPolicyGateTests {
    nonisolated private static let named = PolicySwitch.naming
    nonisolated private static let older = "2026-11-26"
    nonisolated private static let current = "2026-12-01"
    nonisolated private static let december8 = "2026-12-08"
    nonisolated private static let december17 = "2026-12-17"
    nonisolated private static let december22 = "2026-12-22"
    nonisolated private static let december23 = "2026-12-23"

    private let earlier: [AnalyticsEvent] = [
        .syncTriggered(.homescreenTopRight, previousState: .stale),
        .syncCompleted(.profileButton, status: .success, duration: .under1000, connectedProviders: .none),
        .quickLogAction(.logMeal),
    ]

    private let foodLogging: [AnalyticsEvent] = [
        AnalyticsEventFixture.searchCompleted, AnalyticsEventFixture.foodOpened,
        AnalyticsEventFixture.foodLogged, AnalyticsEventFixture.diaryReopened,
    ]

    private let beta: [AnalyticsEvent] = [
        .notificationOpened(.sleep),
        .recoveryCheckin(.opened),
        .plus(.offerViewed),
        .onboardingStepResult(.notifications, .allowed),
    ]

    private let drinks = AnalyticsEvent.hydrationAction(.manualAdded, source: .card)
    private let unnamed: [AnalyticsEvent] = [
        .mealPhoto(.saved(.library, items: .twoToThree, edits: .one)),
        .coachAction(.statusSet),
    ]

    /// One of each gated event, including those named in no published version.
    private var gated: [AnalyticsEvent] { earlier + foodLogging + beta + [drinks] + unnamed }

    /// An event every version in force names.
    private let ungated = AnalyticsEvent.screenViewed(.coachBrief)

    @Test func thePolicyNamedEventsMatchTheCatalog() {
        #expect(AnalyticsCatalog.policyNamedEvents == Set(gated.map(\.name)))
        #expect(AnalyticsCatalog.policyNamedEvents.isSubset(of: AnalyticsCatalog.eventNames))
    }

    @Test func eachEventHasItsOwnNamingVersions() {
        #expect(AnalyticsCatalog.namingPolicyVersions == [
            "sync_triggered": [Self.named, Self.current, Self.december8, Self.december17, Self.december23],
            "sync_completed": [Self.named, Self.current, Self.december8, Self.december17, Self.december23],
            "quick_log_action": [Self.named, Self.current, Self.december8, Self.december17],
            "nutrition_search_completed": [Self.older, Self.named, Self.current, Self.december8],
            "nutrition_food_opened": [Self.older, Self.named, Self.current, Self.december8],
            "nutrition_food_logged": [Self.older, Self.named, Self.current, Self.december8],
            "nutrition_diary_reopened": [Self.older, Self.named, Self.current, Self.december8],
            "meal_photo": [],
            "hydration_action": [Self.december22],
            "coach_action": [],
            "notification_opened": [Self.december17],
            "recovery_checkin": [Self.december17],
            "plus": [Self.december17],
            "onboarding_step_result": [Self.december17],
        ])
    }

    private func expectDelivery(under standing: Analytics.PolicyStanding, only expected: [AnalyticsEvent]) {
        let rig = AnalyticsRig()
        rig.policy.standing = standing
        rig.optIn()
        for event in gated + [ungated] { rig.analytics.track(event) }
        #expect(rig.sink.captures.map(\.name) == (expected + [ungated]).map(\.name))
        #expect(rig.refusals.isEmpty)
        #expect(rig.analytics.running != nil)
    }

    @Test func december17KeepsSyncQuickLogAndTheFourBetaEvents() {
        expectDelivery(under: .init(consented: Self.december17, inForce: Self.december17), only: earlier + beta)
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: december17, inForce: december23),
        Analytics.PolicyStanding(consented: december23, inForce: december17),
        Analytics.PolicyStanding(consented: december23, inForce: december23),
    ])
    func december23KeepsSyncAcrossCutoverAndReconsent(standing: Analytics.PolicyStanding) {
        expectDelivery(under: standing, only: Array(earlier.prefix(2)))
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: nil, inForce: december23),
        Analytics.PolicyStanding(consented: december23, inForce: nil),
        Analytics.PolicyStanding(consented: "2027-01-01", inForce: december23),
        Analytics.PolicyStanding(consented: december23, inForce: "2027-01-01"),
        Analytics.PolicyStanding(consented: december22, inForce: december23),
        Analytics.PolicyStanding(consented: december23, inForce: december22),
    ])
    func december23StillDropsSyncForMissingOrUnnamedPolicy(standing: Analytics.PolicyStanding) {
        expectDelivery(under: standing, only: [])
    }

    @Test func december23DoesNotReplaceAnalyticsOptIn() {
        let rig = AnalyticsRig()
        rig.policy.standing = .init(consented: Self.december23, inForce: Self.december23)
        for event in earlier.prefix(2) { rig.analytics.track(event) }
        #expect(rig.sink.captures.isEmpty)
        rig.optIn()
        for event in earlier.prefix(2) { rig.analytics.track(event) }
        #expect(rig.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
        rig.analytics.setOptIn(false)
        for event in earlier.prefix(2) { rig.analytics.track(event) }
        #expect(rig.sink.captures.map(\.name) == ["sync_triggered", "sync_completed"])
        #expect(rig.sink.queued.isEmpty)
    }

    @Test func december22AllowsOnlyDrinksAmongGatedEvents() {
        expectDelivery(under: .init(consented: Self.december22, inForce: Self.december22), only: [drinks])
    }

    @Test func december8AllowsFoodLoggingAlongsideSyncAndQuickLog() {
        expectDelivery(under: .init(consented: Self.december8, inForce: Self.december8), only: earlier + foodLogging)
    }

    @Test func rollingBackFromDecember22DropsQueuedAndDeferredDrinks() throws {
        let rig = AnalyticsRig()
        rig.policy.standing = .init(consented: Self.december22, inForce: Self.december22)
        rig.optIn()
        let period = try #require(rig.analytics.deferredPeriod(for: drinks))
        rig.analytics.track(drinks)
        #expect(rig.sink.queued.map(\.name) == [drinks.name])

        rig.policy.standing.inForce = Self.december17
        rig.analytics.reevaluate()
        #expect(rig.sink.queued.isEmpty)
        #expect(rig.analytics.deferredPeriod(for: drinks) == nil)
        rig.policy.standing.inForce = Self.december22
        rig.analytics.track(drinks, deferredFrom: period)
        #expect(rig.sink.captures.map(\.name) == [drinks.name])
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: december17, inForce: december17),
        Analytics.PolicyStanding(consented: december8, inForce: december8),
        Analytics.PolicyStanding(consented: december8, inForce: december17),
        Analytics.PolicyStanding(consented: december17, inForce: december8),
        Analytics.PolicyStanding(consented: "2027-01-01", inForce: "2027-01-01"),
        Analytics.PolicyStanding.unknown,
    ])
    func betaEventsRequireConsentAndPolicyInForceOnDecember17(standing: Analytics.PolicyStanding) {
        let rig = AnalyticsRig()
        rig.policy.standing = standing
        rig.optIn()
        for event in beta + [ungated] { rig.analytics.track(event) }
        let version = Self.december17
        let expected = standing == .init(consented: version, inForce: version) ? beta + [ungated] : [ungated]
        #expect(rig.sink.captures == expected.map { .init(name: $0.name, properties: $0.properties) })
        #expect(rig.refusals.isEmpty)
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: current, inForce: current),
        Analytics.PolicyStanding(consented: named, inForce: current),   // consented to 2026-11-28, 2026-12-01 in force
        Analytics.PolicyStanding(consented: current, inForce: named),
    ])
    func bothVersionsNameFoodLoggingSyncAndQuickLog(standing: Analytics.PolicyStanding) {
        expectDelivery(under: standing, only: earlier + foodLogging)
    }

    @Test(arguments: [named, current, december8, december17])
    func theSyncAndQuickLogEventsGoUnderEachNamingVersion(version: String) {
        for name in ["sync_triggered", "sync_completed", "quick_log_action"] {
            #expect(Analytics.policyCovers(name, .init(consented: version, inForce: version)), "\(name)")
        }
    }

    @Test func theDecember17CutoverAndRollbackKeepQuickLogAndSync() {
        let rig = AnalyticsRig()
        rig.policy.standing = .init(consented: Self.december8, inForce: Self.december8)
        rig.optIn()
        for event in gated { rig.analytics.track(event) }

        rig.policy.standing = .init(consented: Self.december17, inForce: Self.december17)
        for event in gated { rig.analytics.track(event) }
        #expect(rig.sink.queued.map(\.name) == (earlier + beta).map(\.name))

        // The rollback also works before the user's consent version changes.
        rig.policy.standing.inForce = Self.december8
        for event in gated { rig.analytics.track(event) }
        rig.policy.standing.consented = Self.december8
        for event in gated { rig.analytics.track(event) }

        let december8Events = earlier + foodLogging
        let december17Events = earlier + beta
        let expected = december8Events + december17Events + earlier + december8Events
        #expect(rig.sink.captures.map(\.name) == expected.map(\.name))
        #expect(rig.sink.queued.map(\.name) == (earlier + december8Events).map(\.name))
    }

    @Test func aConsentToTheNamingVersionSendsThem() {
        let rig = AnalyticsRig()
        rig.optIn()
        for event in gated { rig.analytics.track(event) }
        rig.analytics.track(ungated)
        #expect(rig.sink.captures.map(\.name) == (earlier + foodLogging).map(\.name) + [ungated.name])
        #expect(rig.refusals.isEmpty)
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: older, inForce: named),   // the account's consent is older
        Analytics.PolicyStanding(consented: named, inForce: older),   // the server rolled back to an older text
        Analytics.PolicyStanding(consented: older, inForce: older),
        Analytics.PolicyStanding(consented: older, inForce: current),
    ])
    func november26SharesOnlyFoodLoggingWithTheNextVersions(standing: Analytics.PolicyStanding) {
        expectDelivery(under: standing, only: foodLogging)
    }

    @Test(arguments: [
        Analytics.PolicyStanding(consented: december17, inForce: december22),
        Analytics.PolicyStanding(consented: december22, inForce: december17),
        Analytics.PolicyStanding(consented: nil, inForce: named),     // no consent, or withdrawn on this phone
        Analytics.PolicyStanding(consented: named, inForce: nil),     // no config heard yet
        Analytics.PolicyStanding.unknown,
        Analytics.PolicyStanding(consented: "2026-12-15", inForce: "2026-12-15"),  // a later text: exact match only
        Analytics.PolicyStanding(consented: " 2026-11-28", inForce: named),
    ])
    func anythingElseDropsThemBeforeTheSinkButKeepsTheRest(standing: Analytics.PolicyStanding) {
        expectDelivery(under: standing, only: [])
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
        #expect(Analytics.policyCovers(name, .init(consented: Self.december17, inForce: Self.december17)))
    }

    // MARK: the live graph's inputs

    @Test func expiredCachedPolicyDropsTheQueueBeforeStartEvenWhenRefreshFails() async throws {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let disk = TrainStore(inMemory: true)
        let defaults = AnalyticsRig.freshDefaults()
        let auth = AuthService.preview(signedIn: true)
        let account = try #require(auth.accountID)
        let now = clock.now()
        let config = RemoteConfig(flags: [FeatureFlag.analyticsEnabled.rawValue: true], evaluatedAt: now, ttlSec: 60,
                                  privacyPolicyVersion: Self.december17, analytics: AnalyticsFixture.config)
        disk.saveDocument(FlagStore.Cached(config: config, fetchedAt: now), key: FlagStore.cacheKey(account), at: now)
        clock.advance(by: .seconds(60))
        // A consent POST just answered. Only the config document dates the policy for analytics.
        let policy = ConsentState.Record(policyVersion: Self.december17, answeredAt: clock.now(), ttl: 60)
        disk.saveDocument(policy, key: ConsentState.key(account), at: now)
        defaults.set(Analytics.OptIn.optedIn.rawValue, forKey: Analytics.answerKey(account))
        defaults.set((earlier + beta).map(\.name), forKey: Analytics.queueCoversKey)
        let sink = FakeAnalyticsSink()
        let event = try #require(beta.first)
        sink.capture(event.name, properties: event.properties)

        let flags = FlagStore(store: disk, defaults: defaults, account: account)
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api, demoAPI: api,
                                 auth: auth, persistence: disk, clock: clock, notifier: MockNotifier(), flags: flags,
                                 connectivity: .preview(online: true), defaults: defaults, demoOverride: false, analyticsSink: sink)
        let state = AppState(env: env)
        defer { withExtendedLifetime(state) {} }
        var user = try Fixture.decode(User.self, "me")
        user.consent = Consent(policyVersion: Self.december17, grantedAt: now)
        state.repository.store(fetchedUser: user, askedAt: now)
        #expect(env.analyticsPolicy.consented == Self.december17)
        #expect(env.analyticsPolicy.inForce == nil)
        env.analytics.reevaluate()
        let destination = try #require(AnalyticsDestination(config.analytics))
        #expect(sink.calls == [.capture(event.name), .stop, .start(.init(destination: destination, newID: false))])
        #expect(sink.queued.isEmpty)

        api.failure = APIError.http(400, "")
        let refresh = FeatureFlags(flags: flags, clock: clock) {
            guard let answer = try await env.consent.fetchConfig() else { throw ReadScheduler.NotSent() }
            return answer
        }
        #expect(await !refresh.refresh(force: true))
        #expect(api.count("config") == 1)
        for event in gated + [ungated] { env.analytics.track(event) }
        #expect(sink.queued.map(\.name) == [ungated.name])
        #expect(sink.captures.map(\.name) == [event.name, ungated.name])
    }

    @Test(arguments: [0, 3, 25])
    func aRunningQueueLosesCoverageAtExpiryEvenAfterAnotherConsentAnswer(rollback: Int) async throws {
        let clock = TestClock()
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(clock: clock, auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                      analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        env.consentedPolicyVersion = { Self.december17 }
        let now = clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: Self.december17)
        env.consent.received(config, at: now, binding: AccountBinding(env))
        env.analytics.setOptIn(true)
        let event = try #require(beta.first)
        env.analytics.track(event)
        #expect(sink.queued.map(\.name) == [event.name])
        try #require(await eventually { clock.pendingUptimeDeadlines == [.seconds(60)] })
        clock.advance(by: .seconds(30))
        env.consent.consented(to: Self.december17, at: clock.now())
        clock.set(clock.now().addingTimeInterval(-TimeInterval(rollback)))
        clock.advance(by: .seconds(29))
        #expect(env.analyticsPolicy.inForce == (rollback == 25 ? nil : Self.december17))
        clock.advance(by: .seconds(1))
        #expect(await eventually { sink.queued.isEmpty })
        #expect(env.analyticsPolicy.inForce == nil)
        env.analytics.track(event)
        env.analytics.track(ungated)
        #expect(sink.queued.map(\.name) == [ungated.name])
    }

    @Test func aLegacyConsentPostWithoutCachedConfigEvidenceDoesNotOpenThePolicyGate() throws {
        let clock = TestClock()
        let sink = FakeAnalyticsSink()
        let env = AppEnvironment.test(clock: clock, auth: .preview(signedIn: true), flags: [.analyticsEnabled: true],
                                      analyticsSink: sink)
        try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
        let account = try #require(env.auth.accountID)
        let record = ConsentState.Record(policyVersion: Self.current, answeredAt: clock.now())
        env.persistence.saveDocument(record, key: ConsentState.key(account), at: clock.now())
        env.consentedPolicyVersion = { Self.current }

        env.analytics.setOptIn(true)
        for event in earlier + [ungated] { env.analytics.track(event) }

        #expect(env.analyticsPolicy.inForce == nil)
        #expect(sink.queued.map(\.name) == [ungated.name])
    }

    @Test func aFreshLegacyConfigKeepsOnlyTheRemainderOfItsOriginalTTL() throws {
        let clock = TestClock()
        let env = AppEnvironment.test(clock: clock, auth: .preview(signedIn: true))
        let account = try #require(env.auth.accountID)
        let fetchedAt = clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: fetchedAt, ttlSec: 60, privacyPolicyVersion: Self.current)
        env.persistence.saveDocument(FlagStore.Cached(config: config, fetchedAt: fetchedAt),
                                     key: FlagStore.cacheKey(account), at: fetchedAt)
        clock.advance(by: .seconds(59))
        let record = ConsentState.Record(policyVersion: Self.older, answeredAt: clock.now())
        env.persistence.saveDocument(record, key: ConsentState.key(account), at: clock.now())

        #expect(env.analyticsPolicy.inForce == Self.current)
        clock.set(clock.now().addingTimeInterval(-3))
        clock.advance(by: .seconds(1))
        env.consent.reload()
        #expect(env.analyticsPolicy.inForce == nil)
    }

    @Test(arguments: [false, true])
    func aRelaunchKeepsThePolicyWindowOnlyOnTheSameBoot(reboot: Bool) async throws {
        let clock = TestClock()
        let boot = clock.now()
        let disk = TrainStore(inMemory: true)
        let defaults = AnalyticsRig.freshDefaults()
        let auth = AuthService.preview(signedIn: true)
        let sink = FakeAnalyticsSink()
        func launch(clock: TestClock) throws -> AppEnvironment {
            let env = AppEnvironment.test(clock: clock, auth: auth, flags: [.analyticsEnabled: true],
                                          analyticsSink: sink, persistence: disk, defaults: defaults)
            try #require(env.flags as? StaticFlags).analytics = AnalyticsFixture.config
            env.consentedPolicyVersion = { Self.december17 }
            return env
        }

        clock.advance(by: .seconds(10))
        let now = clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 60, privacyPolicyVersion: Self.december17)
        let event = try #require(beta.first)
        do {
            let first = try launch(clock: clock)
            first.consent.received(config, at: now, binding: AccountBinding(first))
            first.analytics.setOptIn(true)
            first.analytics.track(event)
            #expect(sink.queued.map(\.name) == [event.name])
        }

        clock.advance(by: .seconds(5))
        // A separate clock models a new process. Its uptime starts over only if the device rebooted.
        let restartClock = TestClock(now: reboot ? clock.now() : boot)
        if !reboot { restartClock.advance(by: clock.uptime()) }
        let restarted = try launch(clock: restartClock)
        if !reboot {
            #expect(restarted.analyticsPolicy.inForce == Self.december17)
            restarted.analytics.track(event)
            #expect(sink.queued.map(\.name) == [event.name, event.name])
            restartClock.advance(by: .seconds(54))
            #expect(restarted.analyticsPolicy.inForce == Self.december17)
            restartClock.advance(by: .seconds(1))
            #expect(await eventually { sink.queued.isEmpty })
            restarted.analytics.track(event)
            #expect(sink.queued.isEmpty)
            return
        }
        #expect(restarted.analyticsPolicy.inForce == nil)
        restarted.analytics.track(event)
        #expect(sink.queued.isEmpty)
        restarted.consent.received(config, at: restarted.clock.now(), binding: AccountBinding(restarted))
        restarted.analytics.track(event)
        #expect(sink.queued.map(\.name) == [event.name])
    }

    @Test(arguments: [-3_600, 3_600])
    func policyExpiryUsesThePhoneClockEvenWhenTheServerClockDiffers(serverOffset: Int) {
        let clock = TestClock()
        let env = AppEnvironment.test(clock: clock, auth: .preview(signedIn: true))
        let now = clock.now()
        let config = RemoteConfig(flags: [:], evaluatedAt: now.addingTimeInterval(TimeInterval(serverOffset)), ttlSec: 60,
                                  privacyPolicyVersion: Self.december17)
        env.consent.received(config, at: now, binding: AccountBinding(env))
        #expect(env.analyticsPolicy.inForce == Self.december17)
        clock.advance(by: .seconds(59))
        #expect(env.analyticsPolicy.inForce == Self.december17)
        clock.advance(by: .seconds(1))
        #expect(env.analyticsPolicy.inForce == nil)
    }

    @Test(arguments: [false, true])
    func aStaleConfigNeverReopensBetaAfterRollback(newestArrivesFirst: Bool) {
        let env = AppEnvironment.test(auth: .preview(signedIn: true))
        let binding = AccountBinding(env)
        let oldAt = env.clock.now().addingTimeInterval(-1)
        let newAt = env.clock.now()
        let beta = RemoteConfig(flags: [:], evaluatedAt: oldAt, ttlSec: 60, privacyPolicyVersion: Self.december17)
        let rollback = RemoteConfig(flags: [:], evaluatedAt: newAt, ttlSec: 60, privacyPolicyVersion: Self.december8)
        let arrivals = [(beta, oldAt), (rollback, newAt)]
        for (answer, at) in newestArrivesFirst ? Array(arrivals.reversed()) : arrivals {
            env.consent.received(answer, at: at, binding: binding)
        }
        #expect(env.analyticsPolicy.inForce == Self.december8)
    }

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
