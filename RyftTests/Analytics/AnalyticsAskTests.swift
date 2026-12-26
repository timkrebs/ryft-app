import Foundation
import SwiftUI
import Testing
@testable import Ryft

enum AnalyticsAskGate: CaseIterable, Sendable {
    case consent, reconsent, invite
}

@MainActor
private struct AskRig {
    let env: AppEnvironment
    let status = APIStatus()
    let flags: StaticFlags
    let model: OnboardingCoordinator
    let sink = FakeAnalyticsSink()
    let store = TrainStore(inMemory: true)
    let state: AppState
    private let client: MockAuthClient

    init(api: MockPlatformAPI = MockPlatformAPI(), flag: Bool = true, demo: Bool = false,
         defaults: UserDefaults? = nil, auth: AuthService? = nil, account: UUID = UUID(), client: MockAuthClient? = nil) {
        let defaults = defaults ?? AnalyticsRig.freshDefaults()
        let clock = TestClock()
        api.now = { clock.now() }
        flags = StaticFlags([.analyticsEnabled: flag], analytics: AnalyticsFixture.config)
        let settings = Settings(defaults: defaults)
        let client = client ?? MockAuthClient(session: .preview(id: account))
        self.client = client
        let auth = auth ?? AuthService(client: client, settings: settings, defaults: defaults, wipeLocalData: { _ in true },
                                       launchNotificationStep: { _ in },
                                       deleteRemoteAccount: { AccountDeleted(status: "deleted", authUserDeleted: true) },
                                       postAppleAuthorization: { _ in })
        env = AppEnvironment(settings: settings, health: MockHealthStore(), liveAPI: api, demoAPI: api,
                             auth: auth, persistence: store,
                             clock: clock, notifier: MockNotifier(), flags: flags, connectivity: .preview(online: true),
                             defaults: defaults, demoOverride: demo, analyticsSink: sink)
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        state = AppState(env: env)
        model = OnboardingCoordinator(state: state, apiStatus: status) {}
        state.bindAccountHooks(auth, apiStatus: status)
    }

    var analytics: Analytics { env.analytics }

    func reachTabs() async {
        model.reachedTabs()
        await model.check()
    }

    func relaunch() async -> AskRig {
        let next = AskRig(defaults: env.defaults, auth: env.auth)
        await next.model.check()
        return next
    }

    func signIn(_ account: UUID, check: Bool = true) async {
        client.signInSession = .preview(id: account)
        #expect(await env.auth.logIn(email: "alex@example.com", password: "0123456789"))
        if check { await model.check() }
    }

    func presentAsk() throws -> (AfterFirstRunPresenter, AfterFirstRunPresenter.Sheet) {
        try #require(model.showsAnalyticsAsk)
        let presenter = AfterFirstRunPresenter()
        presenter.update(.init(kind: .analyticsAsk, account: AccountBinding(env)))
        let shown = try #require(presenter.current)
        presenter.didAppear(shown.id)
        return (presenter, shown)
    }
}

@Suite("Analytics: the question over the tabs")
@MainActor
struct AnalyticsAskTests {
    @Test func asksAnExistingUserWithoutAnAnswer() async {
        let rig = AskRig()
        await rig.reachTabs()

        #expect(rig.model.phase == .ready && !rig.model.isFirstRun)
        #expect(rig.analytics.optIn == nil)
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func sharingClosesTheAskAndDismissalKeepsTheYes() async throws {
        let rig = AskRig()
        await rig.reachTabs()
        let (presenter, shown) = try rig.presentAsk()
        let binding = presenter.binding(onboarding: rig.model, env: rig.env)

        presenter.analyticsStep(for: shown, onboarding: rig.model).answerAction(true)()
        #expect(!rig.model.showsAnalyticsAsk)
        binding.wrappedValue = nil
        #expect(rig.analytics.optIn == .optedIn)

        let next = await rig.relaunch()
        #expect(!next.model.isFirstRun)
        #expect(next.analytics.optIn == .optedIn && !next.model.showsAnalyticsAsk)
    }

    @Test func notNowClosesTheAskAcrossRelaunch() async {
        let rig = AskRig()
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk)

        rig.analytics.setOptIn(false)
        #expect(rig.analytics.optIn == .optedOut && !rig.model.showsAnalyticsAsk)

        let next = await rig.relaunch()
        #expect(!next.model.isFirstRun)
        #expect(next.analytics.optIn == .optedOut && !next.model.showsAnalyticsAsk)
    }

    @Test func aSwipeStillDeclinesWhenAGateIsQueued() async throws {
        let rig = AskRig()
        await rig.reachTabs()
        let (presenter, shown) = try rig.presentAsk()
        let swipe = presenter.binding(onboarding: rig.model, env: rig.env)

        rig.status.observe([.consentRequired], enforced: true)
        let gate = try #require(rig.model.sheetStep)
        let nextGate = AfterFirstRunPresenter.Request(kind: .gate(gate), account: AccountBinding(rig.env))
        presenter.update(nextGate)
        #expect(swipe.wrappedValue == nil && rig.analytics.optIn == nil)

        swipe.wrappedValue = nil
        #expect(rig.analytics.optIn == .optedOut && !rig.model.showsAnalyticsAsk)
        presenter.didDismiss(shown.id, next: nextGate)
        #expect(presenter.current?.request == nextGate)
        presenter.binding(onboarding: rig.model, env: rig.env).wrappedValue = nil
        #expect(rig.model.sheetStep == nil && !rig.model.showsAnalyticsAsk)

        let next = await rig.relaunch()
        #expect(!next.model.isFirstRun)
        #expect(next.analytics.optIn == .optedOut && !next.model.showsAnalyticsAsk)
    }

    @Test func staleButtonsKeepTheNextAccountAndProfileAnswerIntact() async throws {
        let account = UUID()
        let rig = AskRig(account: account)
        await rig.reachTabs()
        let (presenter, shown) = try rig.presentAsk()
        let step = presenter.analyticsStep(for: shown, onboarding: rig.model)
        let share = step.answerAction(true)
        let decline = step.answerAction(false)

        await rig.signIn(UUID())
        await rig.reachTabs()
        share()
        decline()
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.analytics.optIn == nil && rig.model.showsAnalyticsAsk)
        #expect(rig.sink.starts.isEmpty && rig.sink.captures.isEmpty)

        let (nextPresenter, nextShown) = try rig.presentAsk()
        let nextShare = nextPresenter.analyticsStep(for: nextShown, onboarding: rig.model).answerAction(true)
        rig.analytics.setOptIn(false) // Profile's switch answers before the closing sheet's action arrives.
        nextShare()
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.analytics.optIn == .optedOut)
        #expect(rig.sink.starts.isEmpty && rig.sink.captures.isEmpty)

        await rig.signIn(account)
        share()
        #expect(rig.analytics.optIn == nil && rig.model.showsAnalyticsAsk)
        #expect(rig.sink.starts.isEmpty)
    }

    @Test func answersBelongToTheirAccountsAcrossSignOutExpiryAndDeletion() async {
        let a = UUID(), b = UUID()
        let defaults = AnalyticsRig.freshDefaults()
        defaults.set("in", forKey: Analytics.optInKey)
        let rig = AskRig(defaults: defaults, account: a)
        await rig.reachTabs()
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.model.showsAnalyticsAsk && rig.sink.starts.isEmpty)
        #expect(defaults.object(forKey: Analytics.optInKey) == nil)
        rig.analytics.setOptIn(false)
        await rig.env.auth.signOut()

        await rig.signIn(b)
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk && rig.analytics.optIn == nil)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.isEmpty)
        rig.analytics.setOptIn(true)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.count == 1)

        await rig.env.auth.signOut(reason: .sessionExpired)
        #expect(rig.sink.queued.isEmpty && rig.analytics.running == nil && rig.analytics.optIn == nil)
        #expect(rig.sink.forgets > 0 && defaults.object(forKey: Analytics.optInKey) == nil)
        await rig.signIn(a)
        #expect(!rig.model.isFirstRun && !rig.model.showsAnalyticsAsk && rig.analytics.optIn == .optedOut)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.count == 1)

        await rig.signIn(b)
        #expect(!rig.model.showsAnalyticsAsk && rig.analytics.optIn == .optedIn)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.count == 2 && rig.sink.starts.map(\.newID) == [true, true])
        #expect(await rig.env.auth.deleteAccount())

        await rig.signIn(b)
        #expect(rig.model.showsAnalyticsAsk && rig.analytics.optIn == nil)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.count == 2)
    }

    @Test(arguments: [true, false], [false, true])
    func restoresTheSameAccountsLegacyAnswer(_ share: Bool, _ alreadyAnswered: Bool) async {
        let account = UUID()
        let defaults = AnalyticsRig.freshDefaults()
        let previous = AskRig(defaults: defaults, account: account)
        previous.model.reachedTabs()
        if alreadyAnswered { previous.analytics.setOptIn(!share) }
        let legacy: Analytics.OptIn = share ? .optedIn : .optedOut
        defaults.set(legacy.rawValue, forKey: Analytics.optInKey)

        let upgraded = AskRig(defaults: defaults, account: account)
        #expect(defaults.object(forKey: Analytics.optInKey) == nil)
        await upgraded.model.check()
        #expect(!upgraded.model.isFirstRun && !upgraded.model.showsAnalyticsAsk)
        let expected = alreadyAnswered ? !share : share
        #expect(upgraded.analytics.optIn == (expected ? .optedIn : .optedOut))
        upgraded.analytics.track(.screenViewed(.today))
        #expect(upgraded.sink.captures.count == (expected ? 1 : 0))
    }

    @Test func aSignedOutUpgradeDiscardsTheLegacyAnswerBeforeSignIn() async {
        let account = UUID()
        let defaults = AnalyticsRig.freshDefaults()
        let previous = AskRig(defaults: defaults, account: account)
        previous.model.reachedTabs()
        defaults.set("in", forKey: Analytics.optInKey)

        let upgraded = AskRig(defaults: defaults, client: MockAuthClient())
        #expect(await eventually { upgraded.env.auth.state == .signedOut })
        #expect(defaults.object(forKey: Analytics.optInKey) == nil)
        #expect(defaults.bool(forKey: Analytics.resetOwedKey))
        await upgraded.signIn(account)
        #expect(upgraded.analytics.optIn == nil && upgraded.model.showsAnalyticsAsk)
    }

    @Test func anOwedWipeDiscardsTheLegacyAnswerEvenWhenLaunchClearsTheDebt() async throws {
        let account = UUID()
        let defaults = AnalyticsRig.freshDefaults()
        let settings = Settings(defaults: defaults)
        let ledger = WipeLedger(file: nil)
        let client = MockAuthClient(session: .preview(id: account))
        let auth = AuthService(client: client, settings: settings, defaults: defaults,
                               wipeLocalData: { _ in false }, ledger: ledger)
        let previous = AskRig(defaults: defaults, auth: auth, client: client)
        await previous.reachTabs()
        await auth.rejectedAfterRefresh()
        await previous.signIn(account)
        try #require(auth.owedWipe?.publishedOver == true)
        defaults.set("in", forKey: Analytics.optInKey)

        let nextAuth = AuthService(client: MockAuthClient(session: .preview(id: account)), settings: settings,
                                   defaults: defaults, wipeLocalData: { _ in true }, ledger: ledger)
        let upgraded = AskRig(defaults: defaults, auth: nextAuth)
        #expect(nextAuth.isSignedIn && nextAuth.owedWipe == nil)
        #expect(defaults.object(forKey: Analytics.optInKey) == nil)
        await upgraded.model.check()
        #expect(upgraded.analytics.optIn == nil && upgraded.model.showsAnalyticsAsk)
    }

    @Test(arguments: [false, true], [false, true])
    func signingBackInKeepsAnUnansweredWithdrawalHeld(_ expires: Bool, _ stillConsented: Bool) async throws {
        let account = UUID()
        let api = MockPlatformAPI()
        let rig = AskRig(api: api, account: account)
        await rig.reachTabs()
        rig.analytics.setOptIn(true)
        rig.analytics.track(.screenViewed(.today))
        try #require(rig.sink.captures.count == 1)

        api.faults["revokeConsent"] = .init(.timeout)
        if !stillConsented { api.beforeRevokeConsent = { api.accountConsent = nil } }
        api.faults["me"] = .init(.status(404, retryAfter: nil))
        let reads = api.count("me")
        #expect(await rig.model.withdrawConsent() == false)
        #expect(api.count("me") == reads + 1)
        try #require(rig.env.consent.withdrawalUnresolvedSince != nil && rig.env.consent.withdrawnAt == nil)
        #expect(rig.sink.queued.isEmpty)

        if expires { await rig.env.auth.rejectedAfterRefresh() } else { await rig.env.auth.signOut() }
        rig.model.switchAccount(nil)
        await rig.signIn(account, check: false)
        rig.model.switchAccount(rig.env.auth.accountID)
        #expect(rig.env.consent.withdrawalUnresolvedSince == nil)
        #expect(rig.analytics.optIn == .optedIn)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.count == 1 && rig.analytics.running == nil)

        let next = AskRig(api: api, defaults: rig.env.defaults, account: account)
        await next.model.check()
        next.analytics.track(.screenViewed(.today))
        #expect(next.sink.starts.isEmpty && next.sink.captures.isEmpty)
        try #require(next.env.consent.latestPolicyVersion != nil)

        // A refused retry restores the earlier hold, even after the upload hold has gone.
        api.faults["revokeConsent"] = .init(.status(503, retryAfter: nil))
        #expect(await next.model.withdrawConsent() == false)
        #expect(next.env.consent.analyticsWithdrawalHoldSince != nil && next.env.consent.withdrawalUnresolvedSince == nil)

        api.faults["me"] = nil
        await next.model.check(force: true)
        #expect(next.env.consent.analyticsWithdrawalHoldSince == nil)
        #expect((next.env.consent.withdrawnAt == nil) == stillConsented)
        next.analytics.track(.screenViewed(.today))
        #expect(next.sink.captures.count == (stillConsented ? 1 : 0))
    }

    @Test func expiryDuringFailedDeletionKeepsTheAnswerThroughAnOwedWipe() async {
        let account = UUID()
        let defaults = AnalyticsRig.freshDefaults()
        let ledger = WipeLedger(file: nil)
        let response = Gate()
        let auth = AuthService(client: MockAuthClient(session: .preview(id: account)), settings: Settings(defaults: defaults),
                               defaults: defaults, wipeLocalData: { _ in false }, deleteRemoteAccount: {
            await response.wait()
            throw APIError.http(503, "database unavailable")
        }, ledger: ledger)
        let rig = AskRig(defaults: defaults, auth: auth)
        await rig.reachTabs()
        rig.analytics.setOptIn(false)

        let deleting = Task { await auth.deleteAccount() }
        #expect(await eventually { auth.isDeletingAccount })
        await auth.rejectedAfterRefresh()
        #expect(!auth.isSignedIn)
        #expect(ledger.entry?.wipe.reason == .accountDeleted(background: false))
        #expect(ledger.entry?.wipe.trainParking == nil)
        #expect(defaults.string(forKey: Analytics.answerKey(account.uuidString)) == Analytics.OptIn.optedOut.rawValue)
        await response.open()
        #expect(await deleting.value == false)

        let client = MockAuthClient()
        let relaunched = AuthService(client: client, settings: Settings(defaults: defaults),
                                     defaults: defaults, wipeLocalData: { _ in true }, ledger: ledger)
        #expect(relaunched.owedWipe == nil)
        let next = AskRig(defaults: defaults, auth: relaunched, client: client)
        #expect(await eventually { relaunched.state == .signedOut })
        await next.signIn(account)
        #expect(next.analytics.optIn == .optedOut && !next.model.showsAnalyticsAsk)
    }

    @Test func theAskWaitsForTodaysSyncDetailsToClose() async throws {
        let rig = AskRig(flag: false)
        let sync = SyncService(env: rig.env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: rig.state, sync: sync), clock: rig.env.clock)
        let screens = ScreenModels(state: rig.state, sync: sync, coordinator: coordinator,
                                   store: rig.store, library: TrainPreview.library, apiStatus: rig.status)
        let onboarding = screens.onboarding
        onboarding.reachedTabs()
        await onboarding.check()
        let presenter = AfterFirstRunPresenter()
        let today = TodayView()
            .afterFirstRunSheet(presenter, onboarding: onboarding, env: rig.env,
                                gate: { onboarding.sheetStep }, allowsAsk: { true })
            .environment(screens)
            .environment(rig.env.settings)
            .environment(\.appEnvironment, rig.env)
            .environment(\.tabPresentations, rig.env.tabPresentations)

        try await HostedWindow.run(width: 390, height: 844, today) { w in
            screens.today.showsSyncDetails = true
            try await w.wait("Sync details") {
                w.presentedNodes()?.contains { $0.identifier == "syncDetails.state" } == true
            }
            rig.flags.overrides[.analyticsEnabled] = true
            #expect(onboarding.showsAnalyticsAsk)
            try await w.settle()
            #expect(presenter.current == nil)

            screens.today.showsSyncDetails = false
            try await w.wait("the analytics question") {
                w.presentedNodes()?.contains { $0.identifier == "analytics.decline" } == true
            }
            let decline = try #require(w.presentedNodes()?.first { $0.identifier == "analytics.decline" })
            decline.activate()
            try await w.wait("the question closes") { w.presentedNodes() == nil && presenter.current == nil }
            #expect(rig.analytics.optIn == .optedOut && !onboarding.showsAnalyticsAsk)
        }
    }

    @Test(arguments: AnalyticsAskGate.allCases)
    func waitsForAGateToBeAnsweredOrDeferred(_ gate: AnalyticsAskGate) async {
        let api = MockPlatformAPI()
        let expectedStep: OnboardingCoordinator.Step
        switch gate {
        case .consent:
            api.accountConsent = nil
            expectedStep = .consent
        case .reconsent:
            api.accountConsent = Consent(policyVersion: "2026-01-01", grantedAt: .now)
            expectedStep = .consent
        case .invite:
            api.betaAccess = false
            api.inviteGateOn = true
            expectedStep = .invite
        }
        let rig = AskRig(api: api)
        rig.status.controls.config(RemoteConfig(flags: [:], evaluatedAt: .now, ttlSec: 60, inviteRequired: api.inviteGateOn), started: 0)
        await rig.reachTabs()
        #expect(rig.analytics.showsPrompt)
        #expect(rig.model.sheetStep == expectedStep)
        #expect(!rig.model.showsAnalyticsAsk)

        switch gate {
        case .consent:
            #expect(await rig.model.agree())
        case .reconsent:
            rig.model.sheetStep = nil
        case .invite:
            rig.model.inviteCode = "RYFT7K3MQX9P"
            #expect(await rig.model.redeemInvite())
        }
        #expect(rig.model.sheetStep == nil)
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func aGateThatArrivesLaterTakesPriority() async {
        let rig = AskRig()
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk)

        rig.status.observe([.consentRequired], enforced: true)
        #expect(rig.model.sheetStep == .consent)
        #expect(!rig.model.showsAnalyticsAsk && rig.analytics.optIn == nil)

        rig.model.sheetStep = nil
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func waitsForTheAccountHint() async {
        let api = MockPlatformAPI()
        api.accountHint = AccountHint(kind: "other_account_on_device", otherProvider: "email", otherLastSync: .now)
        let rig = AskRig(api: api)
        await rig.reachTabs()
        #expect(rig.model.accountHint != nil && rig.model.sheetStep == nil)
        #expect(!rig.model.showsAnalyticsAsk)

        rig.model.keepThisAccount()
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func waitsUntilTheAccountCheckIsReady() async {
        let rig = AskRig()
        rig.model.reachedTabs()
        #expect(!rig.model.isFirstRun && rig.model.phase == .idle)
        #expect(!rig.model.showsAnalyticsAsk)

        await rig.model.check()
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func neverAsksInDemo() async {
        let account = AskRig()
        await account.reachTabs()

        let rig = AskRig(demo: true, defaults: account.env.defaults, auth: account.env.auth)
        rig.model.switchAccount(rig.env.auth.accountID)
        await rig.model.check()
        #expect(!rig.model.isFirstRun && rig.model.phase == .ready)
        #expect(rig.env.isDemo && !rig.model.showsAnalyticsAsk)
    }

    @Test func waitsForTheFlag() async {
        let rig = AskRig(flag: false)
        await rig.reachTabs()
        #expect(!rig.analytics.showsPrompt && !rig.model.showsAnalyticsAsk)

        rig.flags.overrides[.analyticsEnabled] = true
        #expect(rig.model.showsAnalyticsAsk)
    }

    @Test func neverAsksWhenSignedOut() async {
        let rig = AskRig()
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk)

        await rig.env.auth.signOut()
        #expect(!rig.env.auth.isSignedIn && !rig.model.showsAnalyticsAsk)
    }

    @Test func theFirstRunUsesItsOwnStep() async {
        let rig = AskRig()
        await rig.model.check()
        rig.model.finishAboutYou()
        rig.model.later(.wear)

        #expect(rig.model.showsAnalyticsStep && !rig.model.showsAnalyticsAsk)
    }

    @Test(arguments: [true, false])
    func anAnswerInProfileSuppressesTheAsk(_ share: Bool) async {
        let rig = AskRig()
        rig.analytics.setOptIn(share)
        await rig.reachTabs()

        #expect(rig.analytics.optIn == (share ? .optedIn : .optedOut))
        #expect(!rig.model.showsAnalyticsAsk)
    }

    @Test(arguments: [true, false])
    func anAnswerDuringOnboardingSuppressesTheAsk(_ share: Bool) async {
        let rig = AskRig()
        await rig.model.check()
        rig.model.finishAboutYou()
        rig.model.later(.wear)
        #expect(rig.model.showsAnalyticsStep)

        rig.analytics.setOptIn(share)
        rig.model.reachedTabs()
        #expect(!rig.model.showsAnalyticsAsk)
    }
}
