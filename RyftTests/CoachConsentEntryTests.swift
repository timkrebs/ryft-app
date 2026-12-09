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
    var whyCount = 0

    init(demo: Bool = false, policyKnown: Bool = true, auth: AuthService? = nil) async {
        let env = AppEnvironment.test(api: api, clock: clock, auth: auth, flags: [.todayRecommendation: true], demo: demo)
        state = AppState(env: env)
        onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        brief = CoachBriefModel(state: state, onboarding: onboarding)
        entry = CoachConsentEntry(state: state, onboarding: onboarding, brief: brief)
        grant = Consent(policyVersion: "2026-12-01", grantedAt: clock.now())
        api.accountConsent = grant
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600,
                                      privacyPolicyVersion: grant.policyVersion)
        if !policyKnown { api.faults["config"] = .init(.status(400, retryAfter: nil)) }
        await onboarding.check()
        onboarding.reachedTabs()
        serve([.consent])
        await brief.load()
    }

    var row: CoachRowContent? {
        brief.row(.fuel, locale: MockCoach.locale, structureV2: true, displayedDay: brief.accountToday)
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
    @Test(arguments: [true, false])
    func serverMissingRereadsMeOnceAndOffersConsent(stillGranted: Bool) async {
        let r = await ConsentEntryRig()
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
        #expect(r.state.env.consent.policyConsentCanHelp() == !stillGranted)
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
        let reads = r.api.count("me")
        r.state.env.connectivityMonitor.update(false)
        await r.tap()
        #expect(r.row?.opens == .consent && r.onboarding.sheetStep == .consent)
        #expect(r.api.count("me") == reads && r.whyCount == 0)
    }

    @Test func aSupersededUserReadPreservesTheNewerWrite() async throws {
        let r = await ConsentEntryRig()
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
        #expect(r.state.user?.consent == r.grant && r.state.env.confirmedConsent() == r.grant)
        #expect(r.onboarding.sheetStep == .consent)
    }

    @Test(arguments: [5, 60, 61])
    func pendingAgreementBlocksOnlyInsideTheWindow(age: Int) async {
        let r = await ConsentEntryRig()
        let consent = r.state.env.consent
        consent.consented(to: r.grant.policyVersion, at: r.clock.now())
        r.clock.advance(by: .seconds(age))
        let reads = r.api.count("me")
        r.api.faults["me"] = .init(.status(503, retryAfter: nil))
        await r.tap()
        let young = age < 60
        #expect(r.api.count("me") == reads + 1)
        #expect(consent.unsettledAgreement == r.grant.policyVersion)
        #expect((r.onboarding.sheetStep == .consent) == !young)
        #expect(r.whyCount == (young ? 1 : 0))
        // With a different confirmed grant, the policy rule uses the same boundary.
        r.state.env.confirmedConsent = { nil }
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
        #expect(r.state.env.confirmedConsent() == r.grant)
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
        #expect(r.onboarding.policyVersion == r.grant.policyVersion && r.onboarding.canAgree)
        #expect(await r.onboarding.agree())
        #expect(r.onboarding.sheetStep == nil)
    }

    @Test func settlementDropsAnOutstandingBriefWithoutChangingTheGrant() async throws {
        let r = await ConsentEntryRig()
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
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent)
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
        #expect(r.onboarding.uploadGate(for: .healthKit) == nil)
        await r.tap()
        #expect(r.onboarding.sheetStep == .consent && r.onboarding.uploadGate(for: .healthKit) == nil)
        r.onboarding.switchAccount(r.state.env.auth.accountID)
        r.state.env.consent.consented(to: r.grant.policyVersion, at: r.clock.now())
        #expect(r.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
        r.onboarding.offerConsent()
        #expect(r.onboarding.missing.contains(.consent) && r.onboarding.uploadGate(for: .healthKit) == .gate(.consentRequired))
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
        #expect(demo.row?.opens == .why)
        await demo.tap()
        #expect(demo.onboarding.sheetStep == nil && demo.api.count("me") == 0)
    }

    @Test func developerLineShowsOnlyVersionsFreshnessAgeAndGate() async throws {
        let r = await ConsentEntryRig()
        let account = try #require(r.state.env.auth.accountID)
        let empty = ConsentDiagnostics.line(policy: (nil, false), me: nil, confirmed: nil, pending: nil, now: r.clock.now(), gated: false)
        #expect(empty == "policy — stale · me — · confirmed — · unsettled none · gate consent_required: no")
        r.state.env.consent.consented(to: r.grant.policyVersion, at: r.clock.now())
        r.clock.advance(by: .seconds(43.9))
        r.api.failure = APIError.http(403, "", code: .consentRequired)
        await r.brief.load(userInitiated: true)
        let consent = r.state.env.consent
        let line = ConsentDiagnostics.line(policy: (consent.latestPolicyVersion, consent.isPolicyFresh(at: r.clock.now())),
                                           me: nil, confirmed: r.state.env.confirmedConsent()?.policyVersion, pending: consent.pendingAgreement,
                                           now: r.clock.now(), gated: r.brief.lastGate == .consentRequired)
        #expect(line == "policy 2026-12-01 fresh · me — · confirmed 2026-12-01 · unsettled 2026-12-01 (+43s) · gate consent_required: yes")
        #expect(!line.contains(account))
        r.brief.forget()
        #expect(r.brief.lastGate == nil)
    }
}
