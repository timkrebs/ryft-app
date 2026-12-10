import Foundation
import Testing
@testable import Ryft

@MainActor
private final class ConsentEntryRig {
    let clock = TestClock()
    let api = MockPlatformAPI()
    let state: AppState
    let onboarding: OnboardingCoordinator
    let brief: CoachBriefModel
    let entry: CoachConsentEntry
    let grant: Consent
    let policyVersion: String
    var whyCount = 0

    init(grantVersion: String = "2026-12-01", policyVersion: String = "2026-12-08",
         demo: Bool = false, policyKnown: Bool = true, auth: AuthService? = nil) async {
        self.policyVersion = policyVersion
        let env = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: [.todayRecommendation: true], demo: demo)
        state = AppState(env: env)
        onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        brief = CoachBriefModel(state: state, onboarding: onboarding)
        entry = CoachConsentEntry(state: state, onboarding: onboarding, brief: brief)
        grant = Consent(policyVersion: grantVersion, grantedAt: clock.now())
        api.accountConsent = grant
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600,
                                      privacyPolicyVersion: grant.policyVersion)
        if !policyKnown { api.faults["config"] = .init(.status(400, retryAfter: nil)) }
        await onboarding.check()
        onboarding.reachedTabs()
        // The policy advances after the account check. The next sync status will see the new version too.
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600, privacyPolicyVersion: policyVersion)
        if policyKnown { env.consent.received(api.remoteConfig, at: clock.now(), binding: AccountBinding(env)) }
        serve([.consent])
        await brief.load()
    }

    var row: CoachRowContent? {
        brief.row(.fuel, locale: MockCoach.locale, structureV2: true, displayedDay: brief.accountToday)
    }

    /// A cached profile write says current while the last confirmed GET still shows the older grant.
    func cacheCurrentConsent() async {
        var user = MockData.user
        user.consent = Consent(policyVersion: policyVersion, grantedAt: clock.now())
        _ = await state.repository.store(user: user).committed()
    }

    func serve(_ missing: [CoachSetupNeed]) {
        let base = MockCoach.brief(.notSetUp, day: brief.accountToday, stale: false, now: clock.now())
        api.coachBriefOverride = base.with(setup: CoachSetup(state: .notStarted, missing: missing))
    }

    func tap() async {
        await entry.open { whyCount += 1 }
    }
}

@MainActor
@Suite("Coach consent entry", .timeLimit(.minutes(1)))
struct CoachConsentEntryTests {
    @Test func currentConsentWaitsWithoutOpeningAnything() async throws {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let env = r.state.env
        let before = r.api.count("me")
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let load = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("me") == before + 1 })
        #expect(r.row?.opens == .consent && r.brief.setupEntry == .consent)
        await gate.open()
        await load.value
        #expect(r.api.count("me") == before + 1 && r.row?.opens == .nothing)
        let refusal = APIError.http(403, "", code: .consentRequired)
        let configs = r.api.count("config")
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(reconciled)
        #expect(r.api.count("config") == configs)
        #expect(NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: env))
        let invite = APIError.http(403, "", code: .inviteRequired)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: invite, refusedUnder: r.grant, reconciled: reconciled, in: env))
        #expect(!r.brief.canReviewConsent && r.brief.setupEntry == nil)
        for (language, message) in [("en", "Coaching opens with the next privacy update."),
                                    ("de", "Coaching startet mit der nächsten Aktualisierung der Datenschutzerklärung.")] {
            let locale = Locale(identifier: language)
            let row = try #require(r.brief.row(.fuel, locale: locale, structureV2: true, displayedDay: r.brief.accountToday))
            #expect(row.opens == .nothing && row.accessibilityHint.isEmpty)
            #expect(row.captions == [message] && row.accessibilityLabel.contains(message))
            let card = try #require(r.brief.presentation(strainSoFar: nil, locale: locale)?.card(setup: r.brief.setupEntry))
            #expect(card.fuel.captions == [message] && card.fuel.actionTitle == nil)
            #expect(card.fuel.accessibilityLabel.contains(message))
        }
        let reads = r.api.count("me")
        await r.tap()
        #expect(r.api.count("me") == reads && r.whyCount == 0)
        #expect(!r.onboarding.missing.contains(.consent) && r.onboarding.sheetStep == nil)
    }

    @Test func briefReadFindsRemoteWithdrawalAndOffersAccountConsent() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let reads = r.api.count("me")
        r.api.accountConsent = nil
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let load = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        #expect(r.row?.opens == .consent)
        await gate.open()
        await load.value
        #expect(r.api.count("me") == reads + 1 && r.state.env.confirmedConsent() == nil)
        #expect(r.brief.policyWaitConfirmed == nil && r.brief.canReviewConsent)
        #expect(await eventually { r.row?.opens == .consent && r.brief.brief == nil })
        #expect(r.brief.cached == nil && r.row?.captions == ["Review consent"])
        #expect(r.onboarding.sheetStep == .consent)
        r.onboarding.later(.consent)
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.whyCount == 0)
        r.brief.forget()
        #expect(r.row == nil)
    }

    @Test func failedGrantReadKeepsTheCoachRowActionable() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let reads = r.api.count("me")
        r.api.faults["me"] = .init(.status(503, retryAfter: nil))
        await r.brief.load(userInitiated: true)
        #expect(r.api.count("me") == reads + 1 && r.state.env.confirmedConsent() == r.grant)
        #expect(r.row?.opens == .consent && r.brief.setupEntry == .consent)
        await r.tap()
        #expect(r.whyCount == 1 && r.onboarding.sheetStep == nil)
        r.api.faults["me"] = nil
        await r.tap()
        #expect(r.row?.opens == .nothing && r.onboarding.sheetStep == nil && r.whyCount == 1)
    }

    @Test func failedGrantReadAfterCoachingRefusalKeepsRefresh() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let reads = r.api.count("me")
        let refusal = APIError.http(403, "", code: .consentRequired)
        r.api.faults["me"] = .init(.status(503, retryAfter: nil))
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(!reconciled && r.api.count("me") == reads + 1)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: r.state.env))
    }

    @Test func supersededGrantReadCannotConfirmAPolicyWait() async throws {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let user = try #require(r.state.user)
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let reads = r.api.count("me")
        let load = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        r.clock.advance(by: .seconds(1))
        let repository = r.state.repository
        _ = await repository.store(user: user, asOf: repository.userChange()).committed()
        await gate.open()
        await load.value
        #expect(r.state.env.confirmedConsent() == r.grant)
        #expect(r.row?.opens == .consent && r.brief.policyWaitConfirmed == nil)
    }

    @Test func joinedBriefLoadsCheckTheGrantOnce() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let briefs = r.api.count("coachBrief"), users = r.api.count("me")
        let gate = Gate()
        r.api.beforeCoachBrief = { await gate.wait() }
        let first = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("coachBrief") == briefs + 1 })
        let second = Task { await r.brief.load(userInitiated: true) }
        let reads = r.state.env.reads
        #expect(await eventually { reads.inFlight.contains { $0.resource == .coachBrief && reads.joiners(for: $0) == 1 } })
        await gate.open()
        await first.value
        await second.value
        #expect(r.api.count("coachBrief") == briefs + 1 && r.api.count("me") == users + 1)
        #expect(r.row?.opens == .nothing)
    }

    @Test func coachingRefusalReconcilesAWithdrawalOnAnotherDevice() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let env = r.state.env
        let requestGrant = env.confirmedConsent()
        let refusal = APIError.http(403, "", code: .consentRequired)
        #expect(requestGrant == r.grant && r.onboarding.sheetStep == nil)
        r.api.accountConsent = nil
        let reads = r.api.count("me")
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(reconciled)
        #expect(r.api.count("me") == reads + 1 && env.confirmedConsent() == nil)
        #expect(r.onboarding.sheetStep == .consent)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: requestGrant, reconciled: reconciled, in: env))

        await r.cacheCurrentConsent()
        #expect(r.state.user?.consent == requestGrant && env.confirmedConsent() == nil)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: requestGrant, reconciled: reconciled, in: env))
    }

    @Test func coachingRefusalExpiresWhenTheGrantChangesAtTheSameVersion() async throws {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        let env = r.state.env
        let refusal = APIError.http(403, "", code: .consentRequired)
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: env))
        r.clock.advance(by: .seconds(1))
        r.api.accountConsent = Consent(policyVersion: r.policyVersion, grantedAt: r.clock.now())
        try await r.state.repository.refreshUser(mode: .latest)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: env))
        #expect(NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.api.accountConsent, reconciled: reconciled, in: env))
    }

    @Test(arguments: ["2026-12-01", "2026-12-08"])
    func voiceOverReadsTheCoachRowAndOffersOnlyAvailableActions(grantVersion: String) async throws {
        let r = await ConsentEntryRig(grantVersion: grantVersion)
        let content = try #require(r.row)
        let actionable = grantVersion != r.policyVersion
        try await HostedWindow.run(width: 390, height: 300, CoachRow(content) {}) { window in
            try await window.settle()
            let row = try #require(window.nodes().first { $0.identifier == "coach.row.nutrition" })
            #expect(row.label == content.accessibilityLabel)
            #expect(row.traits.contains(.button) == actionable)
            #expect((row.hint ?? "") == (actionable ? "Opens your consent" : ""))
        }
    }

    @Test func newerPolicyRestoresTheConsentAction() async throws {
        let r = await ConsentEntryRig(policyVersion: "2026-12-01")
        #expect(r.row?.opens == .nothing)
        r.clock.advance(by: .seconds(3600))
        r.api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: r.clock.now(), ttlSec: 3600, privacyPolicyVersion: "2026-12-08")
        let configs = r.api.count("config")
        let refusal = APIError.http(403, "", code: .consentRequired)
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(reconciled)
        #expect(r.api.count("config") == configs + 1)
        #expect(!NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: r.state.env))
        #expect(r.row?.opens == .consent && r.brief.setupEntry == .consent)
        let card = try #require(r.brief.presentation(strainSoFar: nil, locale: MockCoach.locale)?.card(setup: r.brief.setupEntry))
        #expect(card.fuel.actionTitle == "Review consent")
        r.onboarding.later(.consent)
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.whyCount == 0)
    }

    @Test(arguments: [true, false])
    func coachRowRechecksExpiredPolicyAfterStoringBrief(policyAdvances: Bool) async {
        let r = await ConsentEntryRig(policyVersion: "2026-12-01")
        #expect(r.row?.opens == .nothing)
        r.clock.advance(by: .seconds(3600))
        if policyAdvances {
            r.api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: r.clock.now(), ttlSec: 3600, privacyPolicyVersion: "2026-12-08")
        }
        let configs = r.api.count("config")
        let gate = Gate()
        r.api.beforeConfig = { await gate.wait() }
        let load = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("config") == configs + 1 })
        #expect(r.brief.cached?.fetchedAt == r.clock.now())
        #expect(r.row?.opens == .consent && r.brief.canReviewConsent)
        await gate.open()
        await load.value
        #expect(r.api.count("config") == configs + 1)
        #expect(r.row?.opens == (policyAdvances ? .consent : .nothing))
        #expect(r.brief.setupEntry == (policyAdvances ? .consent : nil))
    }

    @Test(arguments: [true, false])
    func failedConfigReadUsesTheLastKnownPolicy(policyKnown: Bool) async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08", policyKnown: policyKnown)
        r.clock.advance(by: .seconds(3600))
        r.api.faults["config"] = .init(.status(503, retryAfter: nil))
        let configs = r.api.count("config")
        let refusal = APIError.http(403, "", code: .consentRequired)
        let reconciled = await NutritionCoachingAccess.reconcileConsent(in: r.state)
        #expect(reconciled)
        #expect(r.api.count("config") == configs + 1)
        #expect(NutritionCoachingAccess.waitsForPolicy(error: refusal, refusedUnder: r.grant, reconciled: reconciled, in: r.state.env) == policyKnown)
    }

    @Test func rereadFindingCurrentConsentStopsBeforeEitherPresentation() async {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        r.api.accountConsent = Consent(policyVersion: r.policyVersion, grantedAt: r.clock.now())
        let reads = r.api.count("me")
        await r.tap()
        #expect(r.api.count("me") == reads + 1 && r.whyCount == 0)
        #expect(!r.onboarding.missing.contains(.consent) && r.onboarding.sheetStep == nil)
    }

    @Test func stalePolicyTapOpensWhyWhenConfigFails() async {
        let r = await ConsentEntryRig(grantVersion: "2026-12-08")
        r.clock.advance(by: .seconds(3600))
        r.api.faults["config"] = .init(.status(503, retryAfter: nil))
        let configs = r.api.count("config")
        #expect(r.row?.opens == .consent)
        await r.tap()
        #expect(r.api.count("config") == configs + 1 && r.row?.opens == .consent)
        #expect(r.whyCount == 1 && r.onboarding.sheetStep == nil)
    }

    @Test(arguments: [true, false])
    func serverMissingRereadsMeOnceAndOffersConsent(stillGranted: Bool) async {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        #expect(r.state.env.confirmedConsent() == r.grant)
        #expect(r.onboarding.sheetStep == nil)
        #expect(r.row?.opens == .consent && r.row?.accessibilityHint == "Opens your consent")
        r.api.accountConsent = stillGranted ? r.grant : nil
        let reads = r.api.count("me")
        let configs = r.api.count("config")
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let first = Task { await r.tap() }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        var secondReturned = false
        let second = Task {
            await r.tap()
            secondReturned = true
        }
        #expect(await eventually { secondReturned })
        #expect(r.onboarding.sheetStep == nil && r.whyCount == 0)
        await gate.open()
        await first.value
        await second.value
        #expect(r.api.count("me") == reads + 1 && r.api.count("config") == configs)
        #expect(r.state.env.confirmedConsent() == r.api.accountConsent)
        #expect(r.state.env.consent.policyConsentCanHelp())
        #expect(r.onboarding.sheetStep == .consent && r.whyCount == 0)
    }

    @Test func goalOnlyStillOpensSetupWhenTheCachedUserLacksConsent() async {
        let r = await ConsentEntryRig()
        var user = MockData.user
        user.consent = nil
        _ = await r.state.repository.store(user: user).committed()
        #expect(r.onboarding.missing.contains(.consent))
        #expect(r.row?.opens == .consent)
        r.serve([.goal])
        await r.brief.load(userInitiated: true)
        #expect(r.row?.opens == .setup && r.brief.setupEntry == .setup)
    }

    @Test func offlineTapOffersFromTheShownBrief() async {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        let reads = r.api.count("me")
        r.state.env.connectivityMonitor.update(false)
        await r.tap()
        #expect(r.row?.opens == .consent && r.onboarding.sheetStep == .consent)
        #expect(r.api.count("me") == reads && r.whyCount == 0)
    }

    @Test func aSupersededUserReadPreservesTheNewerWrite() async throws {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        let reads = r.api.count("me")
        r.api.accountConsent = nil
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let pending = Task { await r.tap() }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        r.clock.advance(by: .seconds(1))
        let repository = r.state.repository
        let current = try #require(r.state.user)
        _ = await repository.store(user: current, asOf: repository.userChange()).committed()
        await gate.open()
        await pending.value
        #expect(r.api.count("me") == reads + 1)
        #expect(r.state.user?.consent == current.consent && r.state.env.confirmedConsent() == r.grant)
        #expect(r.onboarding.sheetStep == .consent)
    }

    @Test(arguments: [5, 60, 61])
    func pendingAgreementBlocksOnlyInsideTheWindow(age: Int) async {
        let r = await ConsentEntryRig()
        let consent = r.state.env.consent
        consent.consented(to: r.policyVersion, at: r.clock.now())
        r.clock.advance(by: .seconds(age))
        let reads = r.api.count("me")
        r.api.faults["me"] = .init(.status(503, retryAfter: nil))
        await r.tap()
        let young = age < 60
        #expect(r.api.count("me") == reads + 1)
        #expect(consent.unsettledAgreement == r.policyVersion)
        #expect((r.onboarding.sheetStep == .consent) == !young)
        #expect(r.whyCount == (young ? 1 : 0))
        // The confirmed grant is still the older one.
        #expect(consent.policyConsentCanHelp() == !young)
    }

    @Test func stalePolicyIsReadOnceAndAFailedPostCanBeRetried() async throws {
        let r = await ConsentEntryRig()
        r.clock.advance(by: .seconds(3600))
        let configs = r.api.count("config")
        let briefReads = r.api.count("coachBrief")
        let before = r.brief.owner
        await r.tap()
        #expect(r.api.count("config") == configs + 1)
        try #require(r.onboarding.sheetStep == .consent)
        r.api.faults["consent"] = .init(.status(500, retryAfter: nil), times: 1)
        #expect(await r.onboarding.agree() == false)
        #expect(r.onboarding.errorMessage != nil && r.onboarding.sheetStep == .consent)
        #expect(!r.onboarding.isWorking && r.onboarding.canAgree(healthConsent: true, showsCrashReportsPrompt: false))
        r.serve([.goal])
        #expect(await r.onboarding.agree())
        #expect(r.api.count("consent") == 2 && r.state.env.consent.agreement?.settled == true)
        #expect(!r.onboarding.missing.contains(.consent) && r.onboarding.errorMessage == nil)
        #expect(r.state.env.confirmedConsent() == Consent(policyVersion: r.policyVersion, grantedAt: r.clock.now()))
        // The visible tab's task is keyed by this owner.
        #expect(await eventually { r.brief.owner != before })
        await r.brief.load()
        #expect(r.api.count("coachBrief") == briefReads + 1 && r.row?.opens == .setup)
    }

    @Test func offeredConsentWithoutAPolicyCanRetryItsVersionRead() async {
        let r = await ConsentEntryRig(policyKnown: false)
        #expect(r.onboarding.sheetStep == nil)
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.onboarding.policyVersion == nil)
        await r.onboarding.loadPolicyIfMissing()
        #expect(r.onboarding.policyRead == .failed && !r.onboarding.canAgree)
        r.api.faults["config"] = nil
        await r.onboarding.loadPolicyIfMissing()
        #expect(r.onboarding.policyVersion == r.policyVersion && r.onboarding.canAgree)
        #expect(await r.onboarding.agree())
        #expect(r.onboarding.sheetStep == nil)
    }

    @Test func settlementDropsAnOutstandingBriefWithoutChangingTheGrant() async throws {
        let r = await ConsentEntryRig(policyVersion: "2026-12-01")
        let original = try #require(r.brief.cached)
        let before = r.brief.owner
        let reads = r.api.count("coachBrief")
        let gate = Gate()
        r.api.beforeCoachBrief = { await gate.wait() }
        r.serve([.weight])
        let old = Task { await r.brief.load(userInitiated: true) }
        #expect(await eventually { r.api.count("coachBrief") == reads + 1 })
        r.state.env.consent.consented(to: r.grant.policyVersion, at: r.clock.now())
        try await r.state.repository.refreshUser(mode: .latest)
        await gate.open()
        await old.value
        #expect(r.state.env.consent.agreement?.settled == true)
        #expect(r.brief.owner != before && r.brief.availability == .unknown)
        #expect(r.brief.cached == original)
        r.serve([.goal])
        await r.brief.load()
        #expect(r.api.count("coachBrief") == reads + 2 && r.row?.opens == .setup)
    }

    @Test(arguments: [true, false])
    func accountResetDropsTheOfferAndAPendingTap(signOut: Bool) async {
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let client = MockAuthClient(session: .preview(), signInSession: .preview(id: UUID()))
        let auth = AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                               wipeLocalData: { _ in true }, launchNotificationStep: { _ in })
        let r = await ConsentEntryRig(auth: auth)
        await r.cacheCurrentConsent()
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent)
        r.clock.advance(by: .seconds(3600))
        let reads = r.api.count("me")
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let pending = Task { await r.tap() }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        let original = auth.accountID
        if signOut {
            await auth.signOut()
        } else {
            _ = await auth.logIn(email: "alex@example.com", password: "0123456789")
        }
        #expect(auth.accountID != original && (auth.accountID == nil) == signOut)
        r.onboarding.switchAccount(auth.accountID)
        await gate.open()
        await pending.value
        #expect(!r.onboarding.missing.contains(.consent) && r.whyCount == 0)
    }

    @Test func withdrawalPreventsBothAnOfferAndALatePresentation() async {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        let reads = r.api.count("me")
        let gate = Gate()
        r.api.beforeMe = { await gate.wait() }
        let pending = Task { await r.tap() }
        #expect(await eventually { r.api.count("me") == reads + 1 })
        let withdrawal = Gate()
        r.api.beforeRevokeConsent = { await withdrawal.wait() }
        let withdrawing = Task { await r.onboarding.withdrawConsent() }
        #expect(await eventually { r.state.env.consent.withdrawalInFlight })
        await r.tap()
        #expect(r.row == nil && r.api.count("me") == reads + 1 && r.onboarding.sheetStep == nil)
        await gate.open()
        await pending.value
        await withdrawal.open()
        #expect(await withdrawing.value)
        #expect(r.onboarding.sheetStep == nil && r.whyCount == 0 && r.row == nil)
    }

    @Test func offerPreservesOpenAndClosedUploadGates() async {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        #expect(r.onboarding.uploadGate(for: .healthKit) == nil)
        r.api.faults["me"] = .init(.status(400, retryAfter: nil))
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.onboarding.uploadGate(for: .healthKit) == nil)
        r.onboarding.switchAccount(r.state.env.auth.accountID)
        r.state.env.consent.consented(to: r.policyVersion, at: r.clock.now())
        #expect(r.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        r.onboarding.offerConsent()
        #expect(r.onboarding.missing.contains(.consent) && r.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
    }

    @Test func confirmedGrantFromAnotherDeviceSatisfiesAnOutstandingOffer() async throws {
        let r = await ConsentEntryRig()
        await r.cacheCurrentConsent()
        #expect(r.onboarding.sheetStep == nil && r.onboarding.uploadGate(for: .healthKit) == nil)
        r.onboarding.offerConsent()
        #expect(r.onboarding.sheetStep == .consent && r.onboarding.uploadGate(for: .healthKit) == nil)
        r.api.accountConsent = Consent(policyVersion: r.policyVersion, grantedAt: r.clock.now())
        try await r.state.repository.refreshUser(mode: .latest)
        #expect(r.state.env.confirmedConsent() == r.api.accountConsent)
        #expect(r.onboarding.sheetStep == nil && r.onboarding.uploadGate(for: .healthKit) == nil)
    }

    @Test func localMissingOffersImmediatelyAndDemoOpensWhy() async throws {
        let r = await ConsentEntryRig()
        r.api.accountConsent = Consent(policyVersion: "2026-11-28", grantedAt: r.clock.now())
        try await r.state.repository.refreshUser(mode: .latest)
        await r.brief.load()
        #expect(r.row?.opens == .consent)
        r.onboarding.later(.consent)
        let reads = r.api.count("me")
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.api.count("me") == reads)
        let demo = await ConsentEntryRig(demo: true)
        #expect(!demo.state.env.consent.consentIsCurrent(demo.grant))
        #expect(demo.row?.opens == .why)
        await demo.tap()
        #expect(demo.onboarding.sheetStep == nil && demo.api.count("me") == 0)
    }

    @Test func developerLineDistinguishesCoachingRefusalsFromAccountGates() async throws {
        let r = await ConsentEntryRig(policyVersion: "2026-12-01")
        let account = try #require(r.state.env.auth.accountID)
        let status = APIStatus()
        let path = "/v1/coaching/daily-briefing?account=\(account)"
        func record(_ method: String, _ path: String, _ httpStatus: Int, _ code: APIErrorCode) {
            status.record(.init(date: r.clock.now(), method: method, path: path, status: httpStatus, code: code.rawValue, requestID: account))
        }
        func line() -> String {
            ConsentDiagnostics.line(policy: (nil, false), grants: (nil, nil), pending: nil, now: r.clock.now(),
                                    gated: status.gates.contains(.consentRequired), failures: status.failures)
        }
        record("GET", "/v1/age", 403, .consentRequired)
        #expect(line().hasSuffix("coaching 403: no"))
        record("GET", "/v1/me", 403, .consentRequired)
        record("POST", path, 403, .consentRequired)
        record("GET", path, 500, .consentRequired)
        record("GET", path, 403, .inviteRequired)
        #expect(line() == "policy — stale · me — · confirmed — · unsettled none · gate consent_required: no · coaching 403: no")
        record("GET", path, 403, .consentRequired)
        #expect(line() == "policy — stale · me — · confirmed — · unsettled none · gate consent_required: no · coaching 403: yes")
        r.state.env.consent.consented(to: r.grant.policyVersion, at: r.clock.now())
        r.clock.advance(by: .seconds(43.9))
        r.api.failure = APIError.http(403, "", code: .consentRequired)
        await r.brief.load(userInitiated: true)
        let consent = r.state.env.consent
        let gated = ConsentDiagnostics.line(policy: (consent.latestPolicyVersion, consent.isPolicyFresh(at: r.clock.now())),
                                            grants: (nil, r.state.env.confirmedConsent()?.policyVersion), pending: consent.pendingAgreement,
                                            now: r.clock.now(), gated: r.brief.lastGate == .consentRequired, failures: [])
        #expect(gated == "policy 2026-12-01 fresh · me — · confirmed 2026-12-01 · unsettled 2026-12-01 (+43s) · gate consent_required: yes · coaching 403: no")
        #expect(!gated.contains(account))
        r.brief.forget()
        #expect(r.brief.lastGate == nil)
    }
}
