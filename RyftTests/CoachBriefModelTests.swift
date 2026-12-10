import Foundation
import Observation
import Testing
@testable import Ryft

/// `today.recommendation` shown but switched off by the newest answer (a remote kill switch, pending until the next
/// screen): `isOn` true, `newest` false.
private final class KilledFlags: FeatureFlagProvider {
    var onNewest: (@MainActor () -> Void)?
    var newestAnalytics: AnalyticsConfig? { nil }
    var plusConfig: PlusConfig? { nil }
    var newestPlus: PlusConfig? { nil }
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
    var plusConfig: PlusConfig? { nil }
    var newestPlus: PlusConfig? { nil }
    func isOn(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && shown }
    func source(of flag: FeatureFlag) -> FlagSource { .override }
    func newest(_ flag: FeatureFlag) -> Bool { flag == .todayRecommendation && newestOn }
    func known(_ flag: FeatureFlag) -> Bool? { newest(flag) }
}

/// The model on a scripted platform (design note §5): the clock moves only when the test says, the flag is on unless
/// the test says otherwise, the store is in memory and the account's.
@MainActor
private struct Rig {
    let api = MockPlatformAPI(flags: ["today.recommendation": true])
    let clock: TestClock
    let store = TrainStore(inMemory: true)
    let env: AppEnvironment
    let model: CoachBriefModel
    private let accountClock: AccountClock

    init(flags: [FeatureFlag: Bool] = [.todayRecommendation: true], online: Bool = true, demo: Bool = false,
         provider: FeatureFlagProvider? = nil, clock: TestClock = TestClock(), accountTimeZone: String? = nil) {
        self.clock = clock
        let accountClock = AccountClock(accountTimeZone: accountTimeZone)
        self.accountClock = accountClock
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
        // The account's confirmed consent, as a stored `GET /v1/me` would have it (`AppState` wires the real one; the
        // tests about the stored user use it through `appState()`).
        env.confirmedConsent = { Rig.grant }
        model = CoachBriefModel(env: env, accountClock: { accountClock })
    }

    /// The account's consent to the policy in force: what every read is asked under unless a test says otherwise.
    nonisolated static let grant = Consent(policyVersion: "2026-12-01", grantedAt: Date(timeIntervalSince1970: 1_796_000_000))

    var flags: StaticFlags? { env.flags as? StaticFlags }
    var calls: Int { api.count("coachBrief") }
    var hasBriefJoiner: Bool {
        env.reads.inFlight.contains { $0.resource == .coachBrief && env.reads.joiners(for: $0) == 1 }
    }

    /// The account's day `shift` days from today, as the model and the mock compute it.
    func day(_ shift: Int = 0) -> String { accountClock.day(at: clock.now(), shifting: shift) }

    /// Today's tiles' strain so far, of the account's day `shift` days from today (`TodayContent.strainSoFar`).
    func strain(_ value: Double, shift: Int = 0) -> CoachBriefModel.DayStrain {
        CoachBriefModel.DayStrain(day: day(shift), value: value)
    }

    /// What is on disk for the account.
    var document: CoachBriefModel.Cached? { store.document(CoachBriefModel.Cached.self, key: Repository.coachBriefKey) }

    /// A cached brief of `day` for `account` (the signed-in one unless given), read under `grant`, as an earlier read
    /// left it.
    func seed(day: String, account: String?? = .none, grant: Consent? = Rig.grant) {
        let brief = MockCoach.brief(.mara, day: day, stale: false, now: clock.now())
        let owner = account ?? env.auth.accountID
        store.saveDocument(CoachBriefModel.Cached(account: owner, brief: brief, fetchedAt: clock.now(), grant: grant),
                           key: Repository.coachBriefKey, at: clock.now())
    }

    /// The app's own wiring of the stored user: `AppState` owns the `Repository` (on this store) and points
    /// `env.confirmedConsent` at it (replacing the Rig's), weakly, so the test keeps the state alive.
    func appState() -> AppState { AppState(env: env) }

    /// A `GET /v1/me` answer for the signed-in account with `consent`, asked for now and stored as the read pipeline
    /// stores one (`ConsentState.heard` included).
    func storeMe(_ state: AppState, consent: Consent?) async throws {
        var user = try Fixture.decode(User.self, "me")
        user.consent = consent
        _ = await state.repository.store(fetchedUser: user, askedAt: clock.now()).committed()
    }

    /// Consent to the policy in force (`grant`).
    var consentA: Consent { Self.grant }
}

/// A task reached its first suspension: `load()` reaches the read scheduler without an await, so a load started in a
/// main-actor task has joined (or queued behind) the flight in flight once this is set and the test sees it.
@MainActor
private final class Started {
    var value = false
}

@Suite("Coach brief model")
@MainActor
struct CoachBriefModelTests {
    // MARK: the gate

    @Test func flagOffSendsNothingAndShowsNothing() async {
        let rig = Rig(flags: [.todayRecommendation: false])
        rig.seed(day: rig.day())
        await rig.model.load()
        #expect(rig.calls == 0)
        #expect(rig.model.brief == nil)
        #expect(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale) == nil)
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
        #expect(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale)?.card.stance == "Build")
        let document = try #require(rig.document)
        #expect(document.brief == brief)
        #expect(document.account == rig.env.auth.accountID)
        #expect(document.grant == Rig.grant, "kept with the grant it was read under")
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

        // Pull to refresh (an automatic trigger with nothing newer is answered by the brief read: B2).
        rig.api.coachBriefLive = false
        await rig.model.load(userInitiated: true)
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
        await rig.model.load(userInitiated: true)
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

        // Automatic reads with something newer (a score written since): they would ask.
        rig.api.failure = APIError.http(503, "", requestID: "req-1", retryAfter: 60)
        rig.clock.advance(by: .seconds(1))
        await rig.model.load(scoresUpdatedAt: rig.clock.now())
        #expect(rig.calls == 2)
        #expect(rig.model.brief == shown, "the brief shown before stays")

        // Within the Retry-After: an automatic read sends nothing, the user's own does.
        rig.clock.advance(by: .seconds(5))
        await rig.model.load(scoresUpdatedAt: rig.clock.now())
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
            let card = rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale)?.card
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
        rig.clock.advance(by: .seconds(60))
        await rig.model.load(scoresUpdatedAt: rig.clock.now())
        #expect(rig.model.brief?.day == rig.day())
        #expect(!rig.model.isDated)
    }

    @Test(.timeLimit(.minutes(1)))
    func relaunch_194_3_keepsThePostStatusBriefForTheAccountDay() async throws {
        let rig = Rig()
        let today = rig.day()
        let yesterday = MockCoach.brief(.mara, day: rig.day(-1), stale: true, now: rig.clock.now())
        let api = rig.api
        api.beforeCoachBrief = { [api] in
            // Until morning input arrives, the undated request falls back despite the active status.
            api.coachBriefOverride = api.coachBriefDays.last == .some(nil) ? yesterday : nil
        }
        await rig.model.load()
        #expect(rig.model.brief?.day == yesterday.day)

        _ = try await api.putStatus(StatusPut(status: .sick, from: today))
        rig.model.refreshAfterStatusChange(at: rig.clock.now())
        try #require(await eventually { rig.document?.brief.day == today && rig.document?.brief.stance.resolved == .paused })

        let relaunched = CoachBriefModel(env: rig.env)
        await relaunched.load()
        #expect(api.coachBriefDays == [nil, today, today])
        #expect(relaunched.brief?.day == today && relaunched.brief?.stance.resolved == .paused)
        #expect(rig.document?.brief.day == today && rig.document?.brief.stance.resolved == .paused)

        rig.clock.advance(by: .seconds(86_400))
        api.beforeCoachBrief = nil
        await CoachBriefModel(env: rig.env).load()
        #expect(api.coachBriefDays == [nil, today, today, nil], "the dated requirement expires at account midnight")
    }

    @Test func aDatedBriefGetsNoStrainSoFar() async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(-1))
        await rig.model.load()
        let dated = try #require(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale))
        #expect(dated.strainSoFar == nil)
        #expect(dated.brief.stale, "shown as yesterday's")
        #expect(dated.trainRow.ruler?.needle == nil)
        // Not even yesterday's own strain: a dated brief draws the range alone.
        #expect(rig.model.presentation(strainSoFar: rig.strain(9.0, shift: -1), locale: MockCoach.locale)?.strainSoFar == nil)

        let today = Rig(online: false)
        today.seed(day: today.day())
        await today.model.load()
        #expect(today.model.presentation(strainSoFar: today.strain(12.4), locale: MockCoach.locale)?.strainSoFar == 12.4)
    }

    // MARK: the needle's day (review round 2, 2)

    /// The tiles' strain is another day's than the brief (Today already on the next day's score, or still on an earlier
    /// one): no needle, the range-only caption. The same day's strain draws it.
    @Test(arguments: [1, -1])
    func aScoreFromAnotherDayDrawsNoNeedle(_ shift: Int) async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day())
        await rig.model.load()
        let other = try #require(rig.model.presentation(strainSoFar: rig.strain(12.4, shift: shift), locale: MockCoach.locale))
        #expect(other.strainSoFar == nil)
        #expect(other.trainRow.ruler?.needle == nil, "another day's strain against this brief's range")
        let brief = try #require(rig.model.brief)
        let rangeOnly = CoachBriefPresentation(brief, strainSoFar: nil, now: rig.clock.now(), calendar: rig.model.calendar,
                                               locale: MockCoach.locale, scoreIsOtherDay: true).trainRow.captions
        #expect(other.trainRow.captions == rangeOnly, "the mapper's range-only caption")
        #expect(other.trainRow.captions == ["Suggested range"])
    }

    @Test func theBriefsOwnDaysStrainDrawsTheNeedle() async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day())
        await rig.model.load()
        let same = try #require(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale))
        #expect(same.strainSoFar == 12.4)
        #expect(same.trainRow.ruler?.needle == 12.4)
        #expect(same.trainRow.captions != ["Suggested range"])
        // The memo follows the day: the same value of another day maps again, without the needle.
        #expect(rig.model.presentation(strainSoFar: rig.strain(12.4, shift: 1), locale: MockCoach.locale)?
            .trainRow.ruler?.needle == nil)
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

    /// This phone's withdrawal (`withdrawnAt`) hides the brief at once, and while it stands nothing is shown or kept: the
    /// next load deletes the copy and drops its answer (review round 2, 1: it used to show a read made after it).
    @Test func aWithdrawalHidesTheBriefAndANewReadKeepsNone() async throws {
        let rig = Rig()
        await rig.model.load()
        #expect(rig.model.brief != nil)
        let account = try #require(rig.env.auth.accountID)
        rig.env.defaults.set(rig.clock.now(), forKey: ConsentState.withdrawalKey(account))
        #expect(rig.env.consent.withdrawnAt != nil)
        #expect(rig.model.brief == nil, "read under a consent that's withdrawn")

        await rig.model.load()
        #expect(rig.model.brief == nil, "nothing is shown while the withdrawal stands")
        #expect(rig.model.cached == nil && rig.document == nil, "nor kept")
    }

    /// A copy read under an earlier grant (a withdrawal and a new agreement elsewhere: the same version, another
    /// `granted_at`) isn't restored: it's deleted.
    @Test func aCopyFromAnotherGrantIsDeletedNotShown() async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(), grant: Consent(policyVersion: Rig.grant.policyVersion,
                                                grantedAt: Rig.grant.grantedAt.addingTimeInterval(-86_400)))
        await rig.model.load()
        #expect(rig.model.brief == nil)
        #expect(rig.document == nil)

        // 400 ms apart: another grant too (no tolerance, Codex r2, 3).
        let near = Rig(online: false)
        near.seed(day: near.day(), grant: Consent(policyVersion: Rig.grant.policyVersion,
                                                  grantedAt: Rig.grant.grantedAt.addingTimeInterval(0.4)))
        await near.model.load()
        #expect(near.model.brief == nil)
        #expect(near.document == nil)

        // The very grant, through the store: shown.
        let same = Rig(online: false)
        same.seed(day: same.day(), grant: Rig.grant)
        await same.model.load()
        #expect(same.model.brief != nil)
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
        let first = try #require(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale))
        #expect(rig.model.presentation(strainSoFar: rig.strain(12.4), locale: MockCoach.locale)?.strainSoFar
            == first.strainSoFar)
        #expect(rig.model.presentation(strainSoFar: rig.strain(8.0), locale: MockCoach.locale)?.strainSoFar == 8.0,
                "mapped again")
        #expect(rig.model.presentation(strainSoFar: rig.strain(8.0), locale: Locale(identifier: "de_DE"))?.locale.identifier
            == "de_DE")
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

    // MARK: the account's consent as RYFT has it (review round 2, 1)

    /// A withdrawal on another device: this phone's own marker (`withdrawnAt`) stays nil, and `GET /v1/me` answers
    /// `consent: null`. The brief read under the old consent goes from the screen and the disk, even when the next read
    /// fails (a `500`, no retry: the cached brief would otherwise stay).
    @Test(.timeLimit(.minutes(1)))
    func aRemoteWithdrawalHidesAndDeletesTheBrief() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        rig.api.coachBriefScenario = .jonas
        await rig.model.load()
        try #require(rig.model.brief != nil, "read and shown under consent A")
        try #require(rig.document != nil)

        // Withdrawn elsewhere: RYFT's word is the only sign of it on this phone.
        rig.clock.advance(by: .seconds(60))
        try await rig.storeMe(state, consent: nil)

        rig.api.failNext = APIError.http(500, "", requestID: "req-500")
        await ReadScheduler.$automaticRetries.withValue(false) { await rig.model.load() }
        #expect(rig.model.brief == nil, "the account has no consent: its brief isn't shown")
        #expect(rig.model.presentation(strainSoFar: nil, locale: Locale(identifier: "en")) == nil)
        #expect(rig.document == nil, "and isn't kept")
        withExtendedLifetime(state) {}
    }

    /// A read before the first `GET /v1/me` was stored keeps nothing; the grant arriving moves the owner, so Today asks again.
    @Test(.timeLimit(.minutes(1)))
    func aGrantStoredAfterAReadAsksAgain() async throws {
        let rig = Rig()
        let state = rig.appState()
        // Built after `AppState`, as `ScreenModels` builds it (`CoachBriefModel(state:)`): its watch sees the account's grant.
        let model = CoachBriefModel(env: rig.env)
        rig.api.coachBriefScenario = .jonas
        await model.load()
        #expect(model.brief == nil, "no confirmed grant yet: nothing shown")
        #expect(rig.document == nil, "and nothing kept")
        let before = model.owner

        try await rig.storeMe(state, consent: rig.consentA)
        #expect(await eventually { model.owner != before }, "the grant moves the owner, Today's load key with it")
        await model.load()
        #expect(model.brief != nil, "asked again under the grant: shown")
        withExtendedLifetime(state) {}
    }

    /// No load since launch (or the gate off), a copy on disk only: a withdrawal on another device deletes it all the same.
    @Test(.timeLimit(.minutes(1)))
    func aRemoteWithdrawalDeletesACopyNeverLoaded() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        let model = CoachBriefModel(env: rig.env)
        rig.seed(day: model.accountToday, grant: rig.consentA)
        try #require(rig.document != nil)

        rig.clock.advance(by: .seconds(60))
        try await rig.storeMe(state, consent: nil)
        #expect(await eventually { rig.document == nil }, "read under a consent that's gone: not kept")
        #expect(model.brief == nil)
        withExtendedLifetime(state) {}
    }

    /// The read is out when RYFT's word that the consent is gone is stored: its answer lands for nobody.
    @Test(.timeLimit(.minutes(1)))
    func aBriefInFlightAcrossARemoteWithdrawalIsDropped() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        rig.api.coachBriefScenario = .jonas
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let model = rig.model
        let loading = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")

        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: nil)
        hold.release()
        await loading.value
        #expect(rig.calls == 1)
        #expect(rig.model.brief == nil, "asked under a consent that's gone: not shown")
        #expect(rig.document == nil, "and not saved")
        withExtendedLifetime(state) {}
    }

    // MARK: a trigger during a flight (review round 2, 3)

    /// Yesterday's brief is out when the morning's scores land and Today asks again: that trigger doesn't take the answer
    /// asked for before it, it gets a read of its own after it.
    @Test(.timeLimit(.minutes(1)))
    func aTriggerDuringAFlightGetsAFollowUp() async throws {
        let rig = Rig()
        let api = rig.api
        let hold = RequestHold()
        // The platform answers as it is when a request arrives (the mock reads its scenario only once a hold lets go):
        // the first request, held, is answered with yesterday's brief; every later one with today's.
        rig.api.coachBriefScenario = .stale
        rig.api.beforeCoachBrief = { [api] in
            let call = api.count("coachBrief")
            if call == 1 { await hold.wait() }
            api.coachBriefScenario = call == 1 ? .stale : .jonas
        }
        let model = rig.model
        let first = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "yesterday's brief is out")

        // The morning input lands a minute later (Today's `lastUpdated`), and the next trigger asks.
        rig.clock.advance(by: .seconds(60))
        let updatedAt = rig.clock.now()
        let started = Started()
        let second = Task {
            started.value = true
            await model.load(scoresUpdatedAt: updatedAt)
        }
        #expect(await eventually { started.value }, "the second load reached the scheduler")

        hold.release()
        await first.value
        await second.value
        #expect(rig.calls == 2, "the trigger asked after the flight it found")
        #expect(rig.model.brief?.day == rig.model.accountToday)
        #expect(rig.model.brief?.stale == false)
    }

    /// The new day's read starts while yesterday's is still out, and yesterday's late answer leaves today's brief in place.
    @Test(.timeLimit(.minutes(1)))
    func aFlightAcrossTheAccountsMidnightDoesNotBlockOrReplaceTheNewDay() async throws {
        let rig = Rig()
        let api = rig.api
        let hold = RequestHold()
        defer { hold.release() }
        rig.api.beforeCoachBrief = { [api] in
            let call = api.count("coachBrief")
            if call == 1 { await hold.wait() }
            api.coachBriefScenario = call == 1 ? .stale : .jonas
        }
        let model = rig.model
        let first = Task { await model.load() }
        try #require(await eventually { hold.waiting == 1 }, "asked on the old day")

        rig.clock.advance(by: .seconds(24 * 60 * 60))
        let second = Task { await model.load() }
        #expect(await eventually(timeout: .seconds(5)) { model.brief?.day == model.accountToday },
                "the new day's read finishes while yesterday's is still out")
        hold.release()
        await first.value
        await second.value
        #expect(rig.calls == 2)
        #expect(rig.model.brief?.day == rig.model.accountToday)
    }

    /// Today's `.task(id:)` cancels the first load when its key changes. If the follow-up then fails, nothing from the
    /// pre-update read is kept. (Here the cancelled caller is released with a cancellation, so this pins the outcome; the
    /// `!Task.isCancelled` check after the await guards the rarer release with the old value.)
    @Test(.timeLimit(.minutes(1)))
    func aCancelledCallerKeepsNoPreUpdateAnswer() async throws {
        let rig = Rig()
        let api = rig.api
        let hold = RequestHold()
        rig.api.coachBriefScenario = .stale
        rig.api.beforeCoachBrief = { [api] in
            if api.count("coachBrief") == 1 { await hold.wait() }
        }
        let model = rig.model
        let first = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "the pre-update read is out")

        first.cancel()
        rig.clock.advance(by: .seconds(60))
        let updatedAt = rig.clock.now()
        rig.api.failNext = APIError.http(500, "", requestID: "req-500")
        let started = Started()
        let second = Task {
            started.value = true
            await ReadScheduler.$automaticRetries.withValue(false) { await model.load(scoresUpdatedAt: updatedAt) }
        }
        #expect(await eventually { started.value })
        hold.release()
        await first.value
        await second.value
        #expect(rig.model.brief == nil, "the follow-up failed and the cancelled caller kept nothing")
        #expect(rig.document == nil)
    }

    /// A trigger with nothing newer than the flight in flight (Today's data last changed before it was asked) joins it.
    @Test(.timeLimit(.minutes(1)))
    func aTriggerWithNothingNewerJoinsTheFlight() async throws {
        let rig = Rig()
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let model = rig.model
        let updatedAt = rig.clock.now()
        let first = Task { await model.load(scoresUpdatedAt: updatedAt) }
        #expect(await eventually { hold.waiting == 1 }, "the read is out")

        rig.clock.advance(by: .seconds(60))
        let second = Task { await model.load(scoresUpdatedAt: updatedAt) }
        #expect(await eventually { rig.hasBriefJoiner }, "joined")
        hold.release()
        await first.value
        await second.value
        #expect(rig.calls == 1)
        #expect(rig.model.brief?.day == rig.day())
    }

    // MARK: Codex r2

    /// r2-1: a `PATCH /v1/me` under grant A is out when `GET /v1/me` stores `consent: null` (a withdrawal elsewhere). Its
    /// late answer, read by the platform before the withdrawal, writes the profile, never the coach's consent.
    @Test(.timeLimit(.minutes(1)))
    func aLatePatchAnswerNeverRestoresAWithdrawnGrant() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        let model = CoachBriefModel(env: rig.env)
        let patch = state.repository.userChange()
        var patched = try Fixture.decode(User.self, "me")
        patched.consent = rig.consentA

        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: nil)
        rig.clock.advance(by: .seconds(1))
        _ = await state.repository.store(user: patched, asOf: patch).committed()

        await model.load()
        #expect(rig.calls == 0, "the latest GET says no consent: nothing is asked")
        #expect(model.brief == nil && rig.document == nil, "and nothing kept")
        withExtendedLifetime(state) {}
    }

    /// r2-2: the first read (nothing cached) gets a `503`; the consent is withdrawn (elsewhere: `consent: null`; here: the
    /// `DELETE` is out) during the backoff. Exactly one HTTP attempt: the retry never leaves.
    @Test(.timeLimit(.minutes(1)), arguments: [true, false])
    func aWithdrawalDuringA503BackoffSendsNoRetry(_ remote: Bool) async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        let model = CoachBriefModel(env: rig.env)
        rig.api.failNext = APIError.http(503, "", retryAfter: 1)
        let loading = Task { await model.load() }
        #expect(await eventually { rig.clock.pendingSleeps > 0 }, "the first attempt failed; its retry waits")
        try #require(rig.calls == 1)

        if remote {
            try await rig.storeMe(state, consent: nil)
        } else {
            rig.env.consent.withdrawalRequestStarted()
        }
        rig.clock.advance(by: .seconds(2))
        await loading.value
        #expect(rig.calls == 1, "no attempt after the withdrawal")
        #expect(model.brief == nil && rig.document == nil)
        withExtendedLifetime(state) {}
    }

    /// Grant A and a same-version grant B 550 ms later (a withdrawal and a new agreement, no `consent: null` read between).
    private static let grantA = Consent(policyVersion: Rig.grant.policyVersion, grantedAt: Rig.grant.grantedAt.addingTimeInterval(0.100))
    private static let grantB = Consent(policyVersion: Rig.grant.policyVersion, grantedAt: Rig.grant.grantedAt.addingTimeInterval(0.650))

    /// r2-3: B replaces A directly: A's brief goes from memory and disk.
    @Test(.timeLimit(.minutes(1)))
    func aSameVersionRegrantWithinASecondDiscardsTheOldBrief() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: Self.grantA)
        let model = CoachBriefModel(env: rig.env)
        await model.load()
        try #require(model.brief != nil && rig.document != nil, "read and kept under A")

        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: Self.grantB)
        #expect(await eventually { rig.document == nil }, "A's copy isn't kept under B")
        #expect(model.brief == nil)
        withExtendedLifetime(state) {}
    }

    /// r2-3: a read asked under A is out when B is stored: its answer is dropped.
    @Test(.timeLimit(.minutes(1)))
    func aResponseHeldAcrossASameVersionRegrantIsDropped() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: Self.grantA)
        let model = CoachBriefModel(env: rig.env)
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let loading = Task { await model.load() }
        #expect(await eventually { hold.waiting == 1 }, "the read under A is out")

        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: Self.grantB)
        hold.release()
        await loading.value
        #expect(model.cached == nil && rig.document == nil, "asked under A: not kept under B")
        withExtendedLifetime(state) {}
    }

    /// r2-3: the grant's identity is its `granted_at` as served, microseconds included, through the store as well.
    @Test func theGrantsIdentityIsItsServedTimeExactly() throws {
        func consent(_ at: String) throws -> Consent {
            try APIClient.jsonDecoder.decode(Consent.self, from: Data(#"{"policy_version":"2026-12-01","granted_at":"\#(at)"}"#.utf8))
        }
        let a = try consent("2026-12-01T09:00:00.100123Z")
        let b = try consent("2026-12-01T09:00:00.100456Z")
        let stored = try #require(WireCoding.decode(Consent.self, WireCoding.encode(a)))
        #expect(CoachBriefModel.sameGrant(a, a))
        #expect(CoachBriefModel.sameGrant(stored, a), "the store keeps it losslessly")
        #expect(!CoachBriefModel.sameGrant(a, b), "333 µs apart: another grant")
        #expect(!CoachBriefModel.sameGrant(stored, b))
    }

    /// r2-4: a bare `404` under A, then `consent: null`, then a same-version grant B while the route now answers `200`:
    /// the next load asks and shows the brief.
    @Test(.timeLimit(.minutes(1)))
    func aNewGrantClearsAnOld404Verdict() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: Self.grantA)
        let model = CoachBriefModel(env: rig.env)
        rig.api.coachBriefLive = false
        await model.load()
        try #require(model.availability == .notLive)

        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: nil)
        rig.clock.advance(by: .seconds(1))
        try await rig.storeMe(state, consent: Self.grantB)
        rig.api.coachBriefLive = true
        _ = await eventually { model.availability != .notLive }
        await model.load()
        #expect(rig.calls == 2, "asked again under B")
        #expect(model.brief != nil)
        withExtendedLifetime(state) {}
    }

    /// r2-5: the coach read is out before the morning's score; `GET /v1/days` then writes today's newer score (no detail
    /// write). Today's coach trigger (`AppState.scoresUpdatedAt`) moves, and its load gets a follow-up after the flight.
    @Test(.timeLimit(.minutes(1)))
    func aHistoryScoreWriteQueuesAFollowUp() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        let model = CoachBriefModel(env: rig.env)
        let api = rig.api
        let hold = RequestHold()
        rig.api.coachBriefScenario = .stale
        rig.api.beforeCoachBrief = { [api] in
            let call = api.count("coachBrief")
            if call == 1 { await hold.wait() }
            api.coachBriefScenario = call == 1 ? .stale : .jonas
        }
        let before = state.scoresUpdatedAt
        let first = Task { await model.load(scoresUpdatedAt: before) }
        #expect(await eventually { hold.waiting == 1 }, "asked before the morning's score")

        rig.clock.advance(by: .seconds(60))
        await state.repository.store(scores: [DailyScore(day: DayFormat.string(from: rig.clock.now()), strain: 4)]).committed()
        let after = state.scoresUpdatedAt
        #expect(after != before, "a history write moves Today's coach trigger")
        let started = Started()
        let second = Task {
            started.value = true
            await model.load(scoresUpdatedAt: after)
        }
        #expect(await eventually { started.value })
        hold.release()
        await first.value
        await second.value
        #expect(rig.calls == 2, "the trigger asked after the flight it found")
        #expect(model.brief?.stale == false)
        withExtendedLifetime(state) {}
    }

    // MARK: the coach rows (steps 3–5 design note §5, §8.2 PR B)

    /// Today and a tab with a coach row (Fitness opened first by a deep link) trigger the read at once through the shared
    /// `coachBriefLoad`: one request, and the three rows read that brief with no read of their own.
    @Test(.timeLimit(.minutes(1)))
    func rowsAndTodayShareOneFlight() async throws {
        let rig = Rig()
        let hold = RequestHold()
        rig.api.beforeCoachBrief = { await hold.wait() }
        let model = rig.model
        let updatedAt = rig.clock.now()
        let today = Task { await model.load(scoresUpdatedAt: updatedAt) }
        #expect(await eventually { hold.waiting == 1 }, "Today's read is out")
        let fitness = Task { await model.load(scoresUpdatedAt: updatedAt) }
        #expect(await eventually { rig.hasBriefJoiner }, "the tab joined it")
        hold.release()
        await today.value
        await fitness.value
        for section in [CoachWhySection.training, .fuel, .recovery] {
            #expect(model.row(section, strainSoFar: rig.strain(12.4), locale: MockCoach.locale, structureV2: true,
                              displayedDay: rig.day()) != nil, "\(section)")
        }
        #expect(rig.calls == 1)
    }

    /// The tabs' trigger is Today's: the same inputs make the same key, and a tab without a row (`app.structure_v2` off)
    /// has a key of its own that asks nothing.
    @Test func aTabsLoadKeyIsTodays() async {
        let rig = Rig()
        let at = rig.clock.now()
        #expect(CoachBriefLoadKey(model: rig.model, scoresUpdatedAt: at, online: true)
            == CoachBriefLoadKey(model: rig.model, scoresUpdatedAt: at, online: true, active: true))
        #expect(CoachBriefLoadKey(model: rig.model, scoresUpdatedAt: at, online: true, active: false).active == false)
    }

    @Test func aRowNeedsStructureV2TheTabsTodayAndAShownBrief() async throws {
        let rig = Rig()
        await rig.model.load()
        let model = rig.model
        let locale = MockCoach.locale
        #expect(model.row(.training, strainSoFar: rig.strain(12.4), locale: locale, structureV2: true, displayedDay: rig.day()) != nil)
        #expect(model.row(.training, strainSoFar: rig.strain(12.4), locale: locale, structureV2: false, displayedDay: rig.day()) == nil,
                "app.structure_v2 off")
        for section in [CoachWhySection.training, .fuel, .recovery] {
            #expect(model.row(section, locale: locale, structureV2: true, displayedDay: rig.day(-1)) == nil, "\(section) on a past day")
        }
        #expect(model.row(.yesterday, locale: locale, structureV2: true, displayedDay: rig.day()) == nil)

        // The card hidden: the brief's flag off, or a brief too old to show.
        let off = Rig(flags: [.structureV2: true, .todayRecommendation: false])
        off.seed(day: off.day())
        await off.model.load()
        #expect(off.model.row(.fuel, locale: locale, structureV2: true, displayedDay: off.day()) == nil, "today.recommendation off")
        let old = Rig(online: false)
        old.seed(day: old.day(-2))
        await old.model.load()
        #expect(old.model.brief == nil)
        #expect(old.model.row(.recovery, locale: locale, structureV2: true, displayedDay: old.day()) == nil, "no brief shown")
    }

    @Test(arguments: [
        ("America/Los_Angeles", "UTC", "2027-01-17", "2027-01-18"),
        ("UTC", "America/Los_Angeles", "2027-01-18", "2027-01-17"),
    ])
    func fitnessAndSleepRowsUseTheAccountDayAcrossMidnightSkew(accountZone: String, phoneZone: String,
                                                              accountDay: String, phoneDay: String) async throws {
        let now = CoachBriefTestSupport.date(year: 2027, month: 1, day: 18, hour: 1, minute: 30)
        let rig = Rig(online: false, clock: TestClock(now: now), accountTimeZone: accountZone)
        rig.seed(day: accountDay)
        await rig.model.load()

        var phoneCalendar = Calendar(identifier: .gregorian)
        phoneCalendar.timeZone = try #require(TimeZone(identifier: phoneZone))
        let phoneToday = DayFormat.string(from: phoneCalendar.startOfDay(for: now), calendar: phoneCalendar)
        #expect(phoneToday == phoneDay)
        #expect(rig.model.accountToday == accountDay)
        for section in [CoachWhySection.training, .recovery] {
            #expect(rig.model.row(section, locale: MockCoach.locale, structureV2: true, displayedDay: phoneToday) == nil)
            #expect(rig.model.row(section, locale: MockCoach.locale, structureV2: true, displayedDay: accountDay) != nil)
        }
    }

    /// Fitness's strain of another day than the brief's (the tab still on an earlier score, or already on a later one):
    /// the range alone, no "so far". The brief's own day says it in words; no row ever draws the needle.
    @Test(arguments: [1, -1])
    func anotherDaysStrainGivesTheFitnessRowTheRangeAlone(_ shift: Int) async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day())
        await rig.model.load()
        let locale = MockCoach.locale
        let other = try #require(rig.model.row(.training, strainSoFar: rig.strain(12.4, shift: shift), locale: locale,
                                               structureV2: true, displayedDay: rig.day()))
        #expect(other.captions.isEmpty)
        #expect(other.ruler?.needle == nil)
        let same = try #require(rig.model.row(.training, strainSoFar: rig.strain(12.4), locale: locale, structureV2: true,
                                              displayedDay: rig.day()))
        #expect(same.captions == ["12.4 so far · in the range"])
        #expect(same.ruler?.needle == nil, "the rows draw no needle")
    }

    @Test func aDatedBriefDatesTheRowsAndDropsSoFar() async throws {
        let rig = Rig(online: false)
        rig.seed(day: rig.day(-1))
        await rig.model.load()
        let row = try #require(rig.model.row(.training, strainSoFar: rig.strain(9.0, shift: -1), locale: MockCoach.locale,
                                             structureV2: true, displayedDay: rig.day()))
        #expect(row.kicker.hasPrefix("From yesterday"), "\(row.kicker)")
        #expect(row.captions.isEmpty, "band only")
    }

    // MARK: PR B review, fix round 1

    /// B1: the no-plan row with `consent` missing offers the consent screen only when agreeing can help (a fresh policy
    /// in force that the confirmed grant isn't to, `ConsentState.policyConsentCanHelp`); otherwise it opens the Why
    /// sheet at Fuel, with the Why hint. A brief is shown only under a confirmed grant, so usually it can't.
    @Test func theNoPlanRowOffersConsentOnlyWhenAgreeingCanHelp() async throws {
        let rig = Rig(online: false)
        let base = MockCoach.brief(.notSetUp, day: rig.day(), stale: false, now: rig.clock.now())
        rig.seed(base.with(setup: CoachSetup(state: .notStarted, missing: [.goal, .consent])))
        await rig.model.load()
        let locale = MockCoach.locale
        func fuel() throws -> CoachRowContent {
            try #require(rig.model.row(.fuel, locale: locale, structureV2: true, displayedDay: rig.day()))
        }

        // No policy answer: never guessed.
        #expect(try fuel().opens == .why)
        #expect(try fuel().accessibilityHint == "Opens how today was decided")

        // The account's grant is to the version in force: the consent screen has nothing to add.
        rig.policy(Rig.grant.policyVersion)
        #expect(try fuel().opens == .why)
        #expect(try fuel().accessibilityHint == "Opens how today was decided")

        // A newer version in force: agreeing to it helps.
        rig.policy("2027-01-15")
        #expect(try fuel().opens == .consent)
        #expect(try fuel().accessibilityHint == "Opens your consent")

        // This phone agreed and waits for RYFT's word: showing the screen again would loop.
        rig.env.consent.consented(to: "2027-01-15", at: rig.clock.now())
        #expect(try fuel().opens == .why)
    }

    /// B2: Today → Fitness → Nutrition → Sleep, one after another with nothing newer: one `GET`. A later
    /// `scoresUpdatedAt`, the account's midnight or a pull to refresh reads again.
    @Test func sequentialTabSwitchesReadOnce() async throws {
        let rig = Rig()
        let at = rig.clock.now()
        for _ in 0..<4 {
            await rig.model.load(scoresUpdatedAt: at)
            rig.clock.advance(by: .seconds(5))
        }
        #expect(rig.calls == 1, "the tabs reuse the brief Today read")

        rig.clock.advance(by: .seconds(60))
        let later = rig.clock.now()
        await rig.model.load(scoresUpdatedAt: later)
        #expect(rig.calls == 2, "a newer score reads again")
        await rig.model.load(scoresUpdatedAt: later)
        #expect(rig.calls == 2)

        await rig.model.load(userInitiated: true, scoresUpdatedAt: later)
        #expect(rig.calls == 3, "pull to refresh always reads")

        rig.clock.advance(by: .seconds(24 * 60 * 60))
        await rig.model.load(scoresUpdatedAt: later)
        #expect(rig.calls == 4, "the account's midnight reads again")
        #expect(rig.model.brief?.day == rig.model.accountToday)
    }

    @Test func timeZoneWest_195_4_hidesTheFutureBriefAndReadsInTheNewZone() async {
        let now = CoachBriefTestSupport.date(year: 2027, month: 1, day: 18, hour: 2, minute: 30)
        let rig = Rig(clock: TestClock(now: now))
        var zone = "UTC"
        rig.api.recoveryTimeZone = zone
        let model = CoachBriefModel(env: rig.env, accountClock: { AccountClock(accountTimeZone: zone) })

        await model.load()
        #expect(model.brief?.day == "2027-01-18")
        #expect(rig.calls == 1)

        zone = "America/Los_Angeles"
        rig.api.recoveryTimeZone = zone
        #expect(model.accountToday == "2027-01-17")
        #expect(model.brief == nil, "the former account day is now in the future")
        await model.load()
        #expect(rig.calls == 2)
        #expect(model.brief?.day == "2027-01-17")

        // The current brief is still eligible and the last read began after midnight in both zones.
        zone = "Pacific/Honolulu"
        rig.api.recoveryTimeZone = zone
        rig.api.coachBriefScenario = .jonas
        #expect(model.accountToday == "2027-01-17")
        #expect(model.brief?.day == "2027-01-17")
        await model.load()
        #expect(rig.calls == 3, "a same-day time zone change requires a fresh read too")
        #expect(model.brief?.stance == .ease)
    }

    @Test(.timeLimit(.minutes(1)))
    func idleTab_195_5_observesAccountMidnightAndReadsAgain() async throws {
        let midnight = CoachBriefTestSupport.date(year: 2027, month: 1, day: 19, hour: 0, minute: 0)
        let clock = TestClock(now: midnight.addingTimeInterval(-30))
        let rig = Rig(clock: clock, accountTimeZone: "Europe/Berlin")
        rig.api.recoveryTimeZone = "Europe/Berlin"
        let model = rig.model
        let visible = Task { await model.loadWhileVisible(scoresUpdatedAt: nil) }
        defer { visible.cancel() }

        try #require(await eventually(timeout: .seconds(5)) {
            model.brief?.day == "2027-01-18" && clock.pendingDeadlines.contains(midnight)
        })
        #expect(rig.calls == 1)
        await confirmation("accountToday changes at the account's midnight") { dayChanged in
            withObservationTracking { _ = model.accountToday } onChange: { dayChanged() }
            clock.advance(by: .seconds(60))
            #expect(await eventually(timeout: .seconds(5)) {
                rig.calls == 2 && model.brief?.day == "2027-01-19"
            })
            #expect(model.accountToday == "2027-01-19")
        }

        let nextMidnight = CoachBriefTestSupport.date(year: 2027, month: 1, day: 20, hour: 0, minute: 0)
        #expect(await eventually(timeout: .seconds(5)) { clock.pendingDeadlines.contains(nextMidnight) })
        visible.cancel()
        await visible.value
        #expect(!clock.pendingDeadlines.contains(nextMidnight))
    }

    @Test(.timeLimit(.minutes(1)))
    func reconnectRevalidatesTheBriefAndTabsShareTheRead() async throws {
        let rig = Rig()
        let scoresUpdatedAt = rig.clock.now()
        await rig.model.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(rig.model.brief?.stance == .build)
        let beforeDisconnect = CoachBriefLoadKey(model: rig.model, scoresUpdatedAt: scoresUpdatedAt, online: true)

        rig.env.connectivityMonitor.update(false)
        await rig.model.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(rig.calls == 1)
        #expect(rig.model.brief?.stance == .build)

        let hold = RequestHold()
        defer { hold.release() }
        rig.api.coachBriefScenario = .jonas
        rig.api.beforeCoachBrief = { await hold.wait() }
        rig.env.connectivityMonitor.update(true)
        #expect(CoachBriefLoadKey(model: rig.model, scoresUpdatedAt: scoresUpdatedAt, online: true) != beforeDisconnect)
        let today = Task { await rig.model.load(scoresUpdatedAt: scoresUpdatedAt) }
        try #require(await eventually { hold.waiting == 1 })
        let fitness = Task { await rig.model.load(scoresUpdatedAt: scoresUpdatedAt) }
        #expect(await eventually { rig.hasBriefJoiner })

        hold.release()
        await today.value
        await fitness.value
        #expect(rig.model.brief?.stance == .ease)
        await rig.model.load(scoresUpdatedAt: scoresUpdatedAt)
        #expect(rig.calls == 2, "the next tab reuses the reconnect read")
    }

    /// B2: without a score write (`scoresUpdatedAt` nil) the tabs still share one read; a brief restored from the disk
    /// (another launch) is read again once, and a new grant reads again.
    @Test(.timeLimit(.minutes(1)))
    func aRestoredBriefIsReadAgainOnceAndANewGrantReadsAgain() async throws {
        let rig = Rig()
        let state = rig.appState()
        try await rig.storeMe(state, consent: rig.consentA)
        let model = CoachBriefModel(env: rig.env)
        rig.seed(day: rig.day(), grant: rig.consentA)
        await model.load()
        #expect(rig.calls == 1, "a copy from the disk is refreshed")
        await model.load()
        await model.load()
        #expect(rig.calls == 1, "nothing newer: no second read")

        let before = model.owner
        rig.clock.advance(by: .seconds(60))
        let regrant = Consent(policyVersion: "2027-01-15", grantedAt: Date(timeIntervalSince1970: 1_800_000_000))
        try await rig.storeMe(state, consent: regrant)
        #expect(await eventually { model.owner != before }, "the new grant moves the owner")
        await model.load()
        #expect(rig.calls == 2, "a brief read under the old grant doesn't answer for the new one")
        await model.load()
        #expect(rig.calls == 2)
        withExtendedLifetime(state) {}
    }
}

private extension Rig {
    /// A cached brief as an earlier read under `grant` left it.
    func seed(_ brief: CoachBrief, grant: Consent? = Rig.grant) {
        store.saveDocument(CoachBriefModel.Cached(account: env.auth.accountID, brief: brief, fetchedAt: clock.now(), grant: grant),
                           key: Repository.coachBriefKey, at: clock.now())
    }

    /// The policy in force, as a fresh `GET /v1/config` answer.
    func policy(_ version: String) {
        env.consent.received(RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 21_600, privacyPolicyVersion: version),
                             at: clock.now(), binding: AccountBinding(env))
    }
}

private extension CoachBrief {
    /// The same brief with another `setup` (a combination no fixture carries).
    func with(setup: CoachSetup) -> CoachBrief {
        CoachBrief(day: day, asOf: asOf, stale: stale, setup: setup, stance: stance, train: train, fuel: fuel,
                   recover: recover, reasons: reasons, confidence: confidence, calibration: calibration,
                   guardrails: guardrails, yesterday: yesterday, levers: levers)
    }
}
