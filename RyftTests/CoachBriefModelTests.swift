import Foundation
import Testing
@testable import Ryft

/// `today.recommendation` shown but switched off by the newest answer (a remote kill switch, pending until the next
/// screen): `isOn` true, `newest` false.
private final class KilledFlags: FeatureFlagProvider {
    var onNewest: (@MainActor () -> Void)?
    var newestAnalytics: AnalyticsConfig? { nil }
    func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation }
    func source(of flag: FeatureFlag) -> FlagSource { .override }
    func newest(_ flag: FeatureFlag) -> Bool { false }
    func known(_ flag: FeatureFlag) -> Bool? { false }
}

/// `today.recommendation` as the live `FlagStore` has it: observable, the shown answer and the newest one apart (a kill
/// switch arriving between screens).
@MainActor
@Observable
private final class SwitchableFlags: FeatureFlagProvider {
    var shown = true
    var newestOn = true
    @ObservationIgnored var onNewest: (@MainActor () -> Void)?
    var newestAnalytics: AnalyticsConfig? { nil }
    func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && shown }
    func source(of flag: FeatureFlag) -> FlagSource { .override }
    func newest(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && newestOn }
    func known(_ flag: FeatureFlag) -> Bool? { newest(flag) }
}

/// The model on a scripted platform (design note §5): the clock moves only when the test says, the flag is on unless
/// the test says otherwise, the store is in memory and the account's.
@MainActor
private struct Rig {
    let api = MockPlatformAPI()
    let clock = TestClock()
    let store = TrainStore(inMemory: true)
    let env: AppEnvironment
    let model: CoachBriefModel

    init(flags: [FeatureFlag: Bool] = [.todayRecommendation: true], online: Bool = true, demo: Bool = false,
         provider: FeatureFlagProvider? = nil) {
        if demo || provider != nil {
            let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
            api.now = { [clock] in clock.now() }
            env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                 demoAPI: api, auth: .preview(), persistence: store, clock: clock, notifier: MockNotifier(),
                                 flags: provider ?? StaticFlags(flags), connectivity: .preview(online: online),
                                 defaults: defaults, demoOverride: demo)
            env.reads.random = { $0.lowerBound }
            env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        } else {
            env = .test(api: api, clock: clock, flags: flags, online: online, persistence: store)
        }
        model = CoachBriefModel(env: env)
    }

    var flags: StaticFlags? { env.flags as? StaticFlags }
    var calls: Int { api.count("coachBrief") }

    /// The account's day `shift` days from today, as the model and the mock compute it.
    func day(_ shift: Int = 0) -> String { AccountClock(accountTimeZone: nil).day(at: clock.now(), shifting: shift) }

    /// What is on disk for the account.
    var document: CoachBriefModel.Cached? { store.document(CoachBriefModel.Cached.self, key: Repository.coachBriefKey) }

    /// A cached brief of `day` for `account` (the signed-in one unless given), as an earlier read left it.
    func seed(day: String, account: String?? = .none, withdrawnAt: Date? = nil) {
        let brief = MockCoach.brief(.mara, day: day, stale: false, now: clock.now())
        let owner = account ?? env.auth.accountID
        store.saveDocument(CoachBriefModel.Cached(account: owner, brief: brief, fetchedAt: clock.now(), withdrawnAt: withdrawnAt),
                           key: Repository.coachBriefKey, at: clock.now())
    }
}

@Suite("Coach brief model")
@MainActor
struct CoachBriefModelTests {
    // MARK: the gate

    @Test func flagOffSendsNothingAndShowsNothing() async {
        let rig = Rig(flags: [:])
        rig.seed(day: rig.day())
        await rig.model.load()
        #expect(rig.calls == 0)
        #expect(rig.model.brief == nil)
        #expect(rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale) == nil)
    }

    @Test func shownFlagWithANewerOffSendsNothing() async {
        let api = MockPlatformAPI()
        let clock = TestClock()
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        api.now = { clock.now() }
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api,
                                 demoAPI: api, auth: .preview(), persistence: TrainStore(inMemory: true), clock: clock,
                                 notifier: MockNotifier(), flags: KilledFlags(), connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: false)
        let model = CoachBriefModel(env: env)
        #expect(!model.enabled)
        await model.load()
        #expect(api.count("coachBrief") == 0)
        #expect(model.brief == nil)
    }

    // MARK: 200

    @Test func successShowsTheCardAndCachesItForTheAccount() async throws {
        let rig = Rig()
        await rig.model.load()
        #expect(rig.calls == 1)
        #expect(rig.api.coachBriefDays == [nil], "Today never sends a day")
        #expect(rig.model.availability == .live)
        let brief = try #require(rig.model.brief)
        #expect(brief.day == rig.day())
        #expect(!rig.model.isDated)
        #expect(rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale)?.card.stance == "Build")
        let document = try #require(rig.document)
        #expect(document.brief == brief)
        #expect(document.account == rig.env.auth.accountID)
    }

    @Test func demoDataWritesNoDocument() async {
        let rig = Rig(demo: true)
        await rig.model.load()
        #expect(rig.calls == 1)
        #expect(rig.model.brief != nil)
        #expect(rig.document == nil)
    }

    // MARK: 404 without a code

    @Test func notServedHidesDropsNothingAndAsksAgainOnlyAfterAChange() async throws {
        let rig = Rig()
        await rig.model.load()
        #expect(rig.document != nil)

        rig.api.coachBriefLive = false
        await rig.model.load()
        #expect(rig.calls == 2)
        #expect(rig.model.availability == .notLive)
        #expect(rig.model.brief == nil)
        #expect(rig.document != nil, "nothing local is dropped")
        let record = rig.env.reads.states[.coachBrief]
        #expect(record?.lastError == nil && record?.consecutiveFailures == 0, "a missing route is not a failure")

        // The same binding: nothing is asked again.
        await rig.model.load()
        await rig.model.load(userInitiated: true)
        #expect(rig.calls == 2)

        // The flag off and on again: asked once more.
        rig.flags?.overrides[.todayRecommendation] = false
        await rig.model.load()
        #expect(rig.calls == 2)
        rig.flags?.overrides[.todayRecommendation] = true
        rig.api.coachBriefLive = true
        await rig.model.load()
        #expect(rig.calls == 3)
        #expect(rig.model.brief != nil)

        // Another account (or Demo data): asked again too.
        rig.api.coachBriefLive = false
        await rig.model.load()
        #expect(rig.model.availability == .notLive)
        rig.model.forget()
        rig.api.coachBriefLive = true
        await rig.model.load()
        #expect(rig.calls == 5)
        #expect(rig.model.availability == .live)
    }

    @Test func notFoundWithACodeIsNotNotLive() async {
        let rig = Rig()
        await rig.model.load()
        rig.api.failure = APIError.http(404, "", code: .consentRequired)
        await rig.model.load(userInitiated: true)
        #expect(rig.model.availability != .notLive)
    }

    // MARK: 503 and Retry-After

    @Test func busyKeepsTheBriefAndHoldsAutomaticReadsBack() async throws {
        let rig = Rig()
        await rig.model.load()
        let shown = try #require(rig.model.brief)

        rig.api.failure = APIError.http(503, "", requestID: "req-1", retryAfter: 60)
        await rig.model.load()
        #expect(rig.calls == 2)
        #expect(rig.model.brief == shown, "the brief shown before stays")

        // Within the Retry-After: an automatic read sends nothing, the user's own does.
        rig.clock.advance(by: .seconds(5))
        await rig.model.load()
        #expect(rig.calls == 2)
        rig.api.failure = nil
        await rig.model.load(userInitiated: true)
        #expect(rig.calls == 3)
        #expect(rig.model.brief != nil)
    }

    // MARK: offline

    struct OfflineCase: Sendable, CustomTestStringConvertible {
        let shift: Int
        let shown: Bool
        let dated: Bool
        var testDescription: String { "cached \(-shift) days ago" }
    }

    @Test(arguments: [OfflineCase(shift: 0, shown: true, dated: false), OfflineCase(shift: -1, shown: true, dated: true),
                      OfflineCase(shift: -2, shown: false, dated: false)])
    func offlineShowsTheCacheDatedOrNot(_ c: OfflineCase) async {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(c.shift))
        await rig.model.load()
        #expect(rig.calls == 0, "offline sends nothing")
        #expect((rig.model.brief != nil) == c.shown)
        #expect(rig.model.isDated == c.dated)
        if c.dated {
            let card = rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale)?.card
            #expect(card?.kicker.hasPrefix("From yesterday") == true, "\(card?.kicker ?? "-")")
        }
    }

    @Test func anotherAccountsDocumentIsNeverShown() async {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(), account: "someone-else")
        await rig.model.load()
        #expect(rig.model.brief == nil)
    }

    // MARK: stale

    @Test func staleIsDatedUntilTheMorningsBrief() async throws {
        let rig = Rig()
        rig.api.coachBriefScenario = .stale
        await rig.model.load()
        #expect(rig.model.brief?.day == rig.day(-1))
        #expect(rig.model.isDated)

        // The morning input lands: Today's day is rewritten (`lastUpdated`), the next read is today's.
        rig.api.coachBriefScenario = .mara
        await rig.model.load()
        #expect(rig.model.brief?.day == rig.day())
        #expect(!rig.model.isDated)
    }

    @Test func aDatedBriefGetsNoStrainSoFar() async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(-1))
        await rig.model.load()
        let dated = try #require(rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale))
        #expect(dated.strainSoFar == nil)
        #expect(dated.brief.stale, "shown as yesterday's")
        #expect(dated.trainRow.ruler?.needle == nil)

        let today = Rig(online: false)
        today.seed(day: today.day())
        await today.model.load()
        #expect(today.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale)?.strainSoFar == 12.4)
    }

    // MARK: whose brief

    @Test func forgettingClearsMemoryAndDropsALateAnswer() async throws {
        let rig = Rig()
        await rig.model.load()
        #expect(rig.model.brief != nil)
        rig.model.forget()
        #expect(rig.model.cached == nil)
        #expect(rig.model.brief == nil)

        // A read that was out when the account changed: the first try fails, its retry waits on the clock.
        rig.store.removeDocument(key: Repository.coachBriefKey)
        rig.api.failNext = APIError.http(503, "", retryAfter: 1)
        let model = rig.model
        let loading = Task { await model.load() }
        #expect(await eventually { rig.clock.pendingSleeps > 0 })
        rig.model.forget()
        rig.clock.advance(by: .seconds(2))
        await loading.value
        #expect(rig.calls == 2, "the retry for the old owner never leaves")
        #expect(rig.model.cached == nil, "nothing landed for the new owner")
        #expect(rig.document == nil, "and not written")
    }

    @Test func aWithdrawalHidesTheCachedBriefUntilANewRead() async throws {
        let rig = Rig()
        await rig.model.load()
        #expect(rig.model.brief != nil)
        let account = try #require(rig.env.auth.accountID)
        rig.env.defaults.set(rig.clock.now(), forKey: ConsentState.withdrawalKey(account))
        #expect(rig.env.consent.withdrawnAt != nil)
        #expect(rig.model.brief == nil, "read under another consent standing")

        await rig.model.load()
        #expect(rig.model.brief != nil, "a read under the current standing shows")
    }

    // MARK: late answers (review round 1, 1)

    /// The answer is out when the account changes: it lands for nobody.
    @Test(.timeLimit(.minutes(1)))
    func anAnswerLandingAfterForgetIsDropped() async throws {
        let rig = Rig()
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let model = rig.model
        let loading = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")
        rig.model.forget()
        hold.release()
        await loading.value
        #expect(rig.calls == 1)
        #expect(rig.model.cached == nil, "nothing landed")
        #expect(rig.document == nil, "and nothing saved")
    }

    /// The answer is out when the kill switch arrives (the newest answer off, the shown one still on): dropped unsaved.
    @Test(.timeLimit(.minutes(1)))
    func anAnswerLandingAfterTheKillSwitchIsDropped() async throws {
        let flags = SwitchableFlags()
        let rig = Rig(provider: flags)
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let model = rig.model
        let loading = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")
        flags.newestOn = false
        hold.release()
        await loading.value
        #expect(rig.calls == 1)
        #expect(rig.model.cached == nil && rig.model.brief == nil, "nothing shown")
        #expect(rig.document == nil, "nothing saved")
    }

    // MARK: the consent window (review round 1, 2 and 3)

    /// A withdrawal on its way (`withdrawalInFlight`) or without an answer (`withdrawalUnresolvedSince`): hidden, asked
    /// nothing; shown again once it is over (no hook wired here: the deletion is the next test's).
    @Test func aWithdrawalOnItsWayHidesTheBriefAndAsksNothing() async throws {
        let rig = Rig()
        await rig.model.load()
        try #require(rig.model.brief != nil)

        rig.env.consent.withdrawalRequestStarted()
        #expect(rig.model.brief == nil, "the DELETE is out")
        await rig.model.load(userInitiated: true)
        #expect(rig.calls == 1, "nothing asked meanwhile")
        rig.env.consent.withdrawalRequestEnded()
        #expect(rig.model.brief != nil)

        let account = try #require(rig.env.auth.accountID)
        rig.env.consent.withdrawalUnresolved(since: rig.clock.now())
        #expect(rig.model.brief == nil, "no answer to the withdrawal yet")
        await rig.model.load(userInitiated: true)
        #expect(rig.calls == 1)
        rig.env.defaults.removeObject(forKey: ConsentState.unresolvedWithdrawalKey(account))
        rig.env.consent.reload()
        #expect(rig.model.brief != nil)
    }

    /// The app's graph: a withdrawal deletes the account's brief in its own step, so an agreement again the same day
    /// (the old copy's standing would match once more) shows nothing until a new read.
    @Test(.timeLimit(.minutes(1)))
    func aWithdrawalDeletesTheBriefSoAnAgreementAgainShowsNoOldCopy() async throws {
        let api = MockPlatformAPI()
        let date = Date(timeIntervalSince1970: 1_795_737_600)
        let clock = TestClock(now: Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date)
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.todayRecommendation: true, .recoveryCheckin: true])
        env.consent.isProtectedDataAvailable = { true }
        let state = AppState(env: env)
        let sync = SyncService.ungated(env: env)
        let screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock),
                                   store: TrainPreview.store, library: TrainPreview.library, apiStatus: APIStatus())
        var onDisk: CoachBriefModel.Cached? { env.persistence.document(CoachBriefModel.Cached.self, key: Repository.coachBriefKey) }
        await screens.onboarding.check(force: true)
        await screens.coachBrief.load()
        try #require(screens.coachBrief.brief != nil && onDisk != nil)

        #expect(await screens.onboarding.withdrawConsent())
        #expect(screens.coachBrief.cached == nil && onDisk == nil, "gone from memory and disk")
        #expect(await screens.onboarding.agree())
        #expect(screens.coachBrief.brief == nil && onDisk == nil, "no old copy after agreeing again")
    }

    // MARK: notLive and the gate (review round 1, 4)

    /// The gate going off and on with no load in between still lets an old `404` go.
    @Test(.timeLimit(.minutes(1)))
    func aGateChangeNoLoadSawStillAsksAgain() async throws {
        let flags = SwitchableFlags()
        let rig = Rig(provider: flags)
        rig.api.coachBriefLive = false
        await rig.model.load()
        try #require(rig.model.availability == .notLive)

        flags.shown = false
        flags.newestOn = false
        #expect(await eventually { rig.model.availability == .unknown }, "the watch saw the gate close")
        flags.shown = true
        flags.newestOn = true
        rig.api.coachBriefLive = true
        await rig.model.load()
        #expect(rig.calls == 2)
        #expect(rig.model.brief != nil)
    }

    // MARK: the mapping (review round 1, 5)

    @Test func theMappingFollowsTheStrainSoFar() async throws {
        let rig = Rig()
        await rig.model.load()
        let first = try #require(rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale))
        #expect(rig.model.presentation(strainSoFar: 12.4, locale: MockCoach.locale)?.strainSoFar == first.strainSoFar)
        #expect(rig.model.presentation(strainSoFar: 8.0, locale: MockCoach.locale)?.strainSoFar == 8.0, "mapped again")
        #expect(rig.model.presentation(strainSoFar: 8.0, locale: Locale(identifier: "de_DE"))?.locale.identifier == "de_DE")
    }

    @Test func aGateHidesTheBriefWithoutWritingOverTheCache() async throws {
        let rig = Rig()
        await rig.model.load()
        let cached = try #require(rig.document)
        rig.api.failure = APIError.http(403, "", code: .inviteRequired)
        await rig.model.load(userInitiated: true)
        #expect(rig.model.availability == .gated)
        #expect(rig.model.brief == nil)
        #expect(rig.document == cached)
        rig.api.failure = nil
        await rig.model.load(userInitiated: true)
        #expect(rig.model.brief != nil)
    }
}
