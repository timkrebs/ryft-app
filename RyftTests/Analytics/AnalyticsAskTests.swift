import Foundation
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

    init(api: MockPlatformAPI = MockPlatformAPI(), flag: Bool = true, demo: Bool = false,
         defaults: UserDefaults? = nil, auth: AuthService? = nil) {
        let defaults = defaults ?? AnalyticsRig.freshDefaults()
        let clock = TestClock()
        api.now = { clock.now() }
        flags = StaticFlags([.analyticsEnabled: flag], analytics: AnalyticsFixture.config)
        env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api, demoAPI: api,
                             auth: auth ?? AnalyticsRig.signedInAuth(), persistence: TrainStore(inMemory: true),
                             clock: clock, notifier: MockNotifier(), flags: flags, connectivity: .preview(online: true),
                             defaults: defaults, demoOverride: demo, analyticsSink: FakeAnalyticsSink())
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        model = OnboardingCoordinator(state: AppState(env: env), apiStatus: status) {}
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

    @Test func sharingClosesTheAskAndDismissalKeepsTheYes() async {
        let rig = AskRig()
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk)

        rig.analytics.setOptIn(true)
        #expect(!rig.model.showsAnalyticsAsk)
        rig.model.dismissAnalyticsAsk()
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

    @Test func swipingDeclinesTheAskAcrossRelaunch() async {
        let rig = AskRig()
        await rig.reachTabs()
        #expect(rig.model.showsAnalyticsAsk)

        rig.model.dismissAnalyticsAsk()
        #expect(rig.analytics.optIn == .optedOut && !rig.model.showsAnalyticsAsk)

        let next = await rig.relaunch()
        #expect(!next.model.isFirstRun)
        #expect(next.analytics.optIn == .optedOut && !next.model.showsAnalyticsAsk)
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
