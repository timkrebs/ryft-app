import Foundation
import Testing
@testable import Ryft

@Suite("Crash reporting: onboarding choices")
@MainActor
struct CrashReportingOnboardingTests {
    @Test(arguments: [CrashReporting.OptIn.optedIn, .optedOut])
    func reconsentAsksOnceAndRequiresAnAnswerToContinue(answer: CrashReporting.OptIn) async {
        let rig = Rig(earlierVersion: MockData.policyVersion)
        rig.model.reachedTabs()
        await rig.model.check()
        let showsPrompt = rig.model.showsCrashReportsOnReconsent
        #expect(showsPrompt)
        #expect(!rig.model.canAgree(healthConsent: true, showsCrashReportsPrompt: showsPrompt))

        rig.model.answerCrashReports(answer, for: AccountBinding(rig.env))
        #expect(rig.reporting.answer == answer)
        #expect(!rig.model.showsCrashReportsOnReconsent, "a later presentation will skip the question")
        #expect(rig.model.canAgree(healthConsent: true, showsCrashReportsPrompt: showsPrompt))
        #expect(!rig.model.canAgree(healthConsent: false, showsCrashReportsPrompt: showsPrompt))
    }

    @Test(arguments: [CrashReporting.OptIn.optedIn, .optedOut])
    func reconsentKeepsTheAccountsPriorAnswer(_ answer: CrashReporting.OptIn) async throws {
        let rig = Rig(earlierVersion: "2026-12-08", policyVersion: "2026-12-17")
        let account = try #require(rig.env.auth.accountID)
        let key = CrashReporting.answerKey(account)
        rig.env.defaults.set(answer.rawValue, forKey: key)
        rig.model.reachedTabs()
        await rig.model.check()

        #expect(rig.model.earlierConsent?.policyVersion == "2026-12-08")
        #expect(!rig.model.showsCrashReportsOnReconsent)
        #expect(rig.model.canAgree(healthConsent: true, showsCrashReportsPrompt: false))
        #expect(await rig.model.agree(shown: "2026-12-17"))
        #expect(rig.state.repository.user()?.consent?.policyVersion == "2026-12-17")
        #expect(rig.env.defaults.string(forKey: key) == answer.rawValue)
        #expect(rig.reporting.answer == answer)
        #expect(!rig.reporting.showsPrompt)
    }

    @Test func firstConsentDoesNotAskInTheConsentCard() async {
        let rig = Rig(earlierVersion: nil)
        await rig.model.check()
        #expect(rig.model.flowStep == .consent)
        #expect(rig.reporting.showsPrompt)
        #expect(!rig.model.showsCrashReportsOnReconsent)
        #expect(rig.model.canAgree(healthConsent: true, showsCrashReportsPrompt: false))
    }

    @Test func reconsentToANonNamingVersionDoesNotAsk() async {
        let rig = Rig(earlierVersion: "2026-10-19", policyVersion: MockData.policyVersion)
        await rig.model.check()
        #expect(rig.model.earlierConsent != nil)
        #expect(rig.reporting.showsPrompt)
        #expect(!rig.model.showsCrashReportsOnReconsent)
    }

    @Test(arguments: [false, true], [CrashReporting.OptIn.optedIn, .optedOut])
    func firstRunAsksAfterAnalyticsAndEitherAnswerAdvances(analyticsDue: Bool, answer: CrashReporting.OptIn) async {
        let rig = Rig(analyticsDue: analyticsDue)
        await rig.finishEarlierSteps()
        if analyticsDue {
            #expect(rig.model.firstRunScreen == .analytics)
            #expect(!rig.model.showsCrashReportsStep)
            rig.model.firstRunScreenShown(.analytics)
            rig.model.answerAnalytics(false, for: AccountBinding(rig.env))
        }
        #expect(rig.model.firstRunScreen == .crashReports)
        #expect(rig.model.showsCrashReportsStep)
        rig.model.firstRunScreenShown(.crashReports)

        rig.model.answerCrashReports(answer, for: AccountBinding(rig.env))
        #expect(rig.reporting.answer == answer)
        #expect(!rig.model.showsCrashReportsStep)
        #expect(rig.model.firstRunScreen == .health)
    }

    @Test func demoNeverAsksInEitherOnboardingSurface() async {
        let rig = Rig(earlierVersion: MockData.policyVersion, demo: true)
        await rig.finishEarlierSteps()
        #expect(!rig.reporting.showsPrompt)
        #expect(!rig.model.showsCrashReportsOnReconsent)
        #expect(!rig.model.showsCrashReportsStep)
        #expect(rig.model.firstRunScreen != .crashReports)
        rig.model.answerCrashReports(.optedIn, for: AccountBinding(rig.env))
        #expect(rig.reporting.answer == nil)
    }

    @Test func anUnansweredAccountPastFirstRunStaysOff() async {
        let rig = Rig()
        rig.model.reachedTabs()
        await rig.model.check()
        #expect(!rig.model.isFirstRun)
        #expect(!rig.model.showsCrashReportsStep)
        #expect(!rig.model.showsCrashReportsOnReconsent)
        #expect(!rig.reporting.isEnabled)
    }

    @Test func staleAccountBindingCannotAnswerForAnotherSession() async throws {
        let rig = Rig()
        await rig.finishEarlierSteps()
        let account = AccountBinding(rig.env)
        let accountID = try #require(account.account)
        rig.env.auth.beforeSignOut = {
            #expect(rig.env.auth.isLeaving)
            #expect(!rig.reporting.showsPrompt)
            rig.model.answerCrashReports(.optedIn, for: account)
            #expect(rig.env.defaults.object(forKey: CrashReporting.answerKey(accountID)) == nil)
        }
        await rig.env.auth.signOut()
        rig.env.auth.beforeSignOut = nil
        let nextID = UUID()
        rig.authClient.signInSession = .preview(id: nextID)
        try #require(await rig.env.auth.logIn(email: "alex@example.com", password: "0123456789"))
        #expect(rig.env.auth.accountID == nextID.uuidString)
        rig.model.answerCrashReports(.optedOut, for: account)
        #expect(rig.env.defaults.object(forKey: CrashReporting.answerKey(accountID)) == nil)
        #expect(rig.reporting.answer == nil)
    }

    @MainActor
    private final class Rig {
        let authClient = MockAuthClient(session: .preview())
        let env: AppEnvironment
        let state: AppState
        let model: OnboardingCoordinator
        var reporting: CrashReporting { env.crashReporting }

        init(earlierVersion: String? = "2026-12-08", policyVersion: String = "2026-12-08", demo: Bool = false,
             analyticsDue: Bool = false) {
            let api = MockPlatformAPI()
            api.remoteConfig.privacyPolicyVersion = policyVersion
            api.accountConsent = earlierVersion.map { Consent(policyVersion: $0, grantedAt: MockData.consentedAt) }
            let health = MockHealthStore()
            health.access = .notAsked
            let defaults = UserDefaults(suiteName: "ryft.test.crash-onboarding.\(UUID())") ?? .standard
            let settings = Settings(defaults: defaults)
            let auth = AuthService(client: authClient, settings: settings, defaults: defaults, wipeLocalData: { _ in true })
            let flags = StaticFlags([.analyticsEnabled: analyticsDue, .devicesSetup: false], analytics: AnalyticsFixture.config)
            let clock = TestClock()
            api.now = { clock.now() }
            env = AppEnvironment(settings: settings, health: health, liveAPI: api, demoAPI: api,
                                 auth: auth, persistence: TrainStore(inMemory: true), clock: clock,
                                 notifier: MockNotifier(), flags: flags, connectivity: .preview(online: true),
                                 defaults: defaults, demoOverride: demo, analyticsSink: FakeAnalyticsSink(),
                                 crashReportingSDK: CrashReportingGateTests.RecordingSDK())
            env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
            state = AppState(env: env)
            model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        }

        func finishEarlierSteps() async {
            await model.check()
            model.finishAboutYou()
            model.later(.wear)
        }
    }
}
