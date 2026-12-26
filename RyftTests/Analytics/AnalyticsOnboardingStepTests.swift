import Foundation
import Testing
@testable import Ryft

// A5 to A8 of docs/work/2026-11-22-analytics-sdk/plan.md (decision B): the usage analytics question is its own onboarding
// step, after invite, consent, about you and wear, before Apple Health. The tests drive `OnboardingCoordinator` and
// `Analytics` the way RootView does: routing picks the screen and `firstRunScreenShown` counts its presentation.

/// What keeps the question from showing although the first run has reached it.
enum AnalyticsStepBlocker: CaseIterable, Sendable, CustomTestStringConvertible {
    case flagOff, analyticsNull, invalidDestination, demo, noopSink, sinkCannotSend

    var testDescription: String { "\(self)" }
}

/// A coordinator on a test graph whose sink is a `FakeAnalyticsSink` that can send.
@MainActor
private final class StepRig {
    let sink = FakeAnalyticsSink()
    let api = MockPlatformAPI()
    let env: AppEnvironment
    let state: AppState
    let model: OnboardingCoordinator
    #if DEBUG
    private(set) var tracked: [AnalyticsEvent] = []
    #endif

    /// `walk`: the account still has to redeem an invite, agree to the policy, say its age and answer "What do you wear?".
    init(flag: Bool = true, config: AnalyticsConfig? = AnalyticsFixture.config, noop: Bool = false, demo: Bool = false,
         walk: Bool = false, health: MockHealthStore = MockHealthStore()) {
        if walk {
            api.betaAccess = false
            api.inviteGateOn = true
            api.accountConsent = nil
        }
        let flags: [FeatureFlag: Bool] = [.analyticsEnabled: flag, .devicesSetup: walk]
        let analyticsSink: AnalyticsSink = noop ? NoopAnalyticsSink() : sink
        if demo {
            let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
            env = AppEnvironment(
                settings: Settings(defaults: defaults), health: health, liveAPI: api, demoAPI: api,
                auth: .preview(), persistence: TrainStore(inMemory: true), clock: TestClock(),
                notifier: MockNotifier(), flags: StaticFlags(flags), connectivity: .preview(online: true),
                defaults: defaults, demoOverride: true, analyticsSink: analyticsSink)
        } else {
            env = AppEnvironment.test(api: api, health: health, flags: flags, analyticsSink: analyticsSink)
        }
        (env.flags as? StaticFlags)?.analytics = config
        state = AppState(env: env)
        let status = APIStatus()
        status.controls.config(RemoteConfig(flags: [:], evaluatedAt: .now, ttlSec: 60, inviteRequired: walk), started: 0)
        model = OnboardingCoordinator(state: state, apiStatus: status) {}
        #if DEBUG
        analytics.onTrack = { [weak self] event in self?.tracked.append(event) }
        #endif
    }

    var analytics: Analytics { env.analytics }

    /// Past every gate, "about you" and "What do you wear?", to where the question would show.
    func finishTheStepsBeforeTheQuestion() async {
        await model.check()
        model.finishAboutYou()
        model.later(.wear)
    }

    var nothingSent: Bool { sink.starts.isEmpty && sink.captures.isEmpty }
}

@Suite("Analytics: the onboarding step (decision B)")
@MainActor
struct AnalyticsOnboardingStepTests {
    // MARK: A5

    @Test func noEventBeforeTheYes() async {
        let health = MockHealthStore()
        health.access = .notAsked
        let rig = StepRig(walk: true, health: health)
        #expect(!rig.model.showsAnalyticsStep, "the first check hasn't answered")
        await rig.model.check()
        #expect(rig.model.phase == .ready && rig.model.isFirstRun)

        // invite
        #expect(rig.model.flowStep == .invite && !rig.model.showsAnalyticsStep)
        rig.model.firstRunScreenShown(.invite)
        rig.model.inviteCode = "RYFT7K3MQX9P"
        #expect(await rig.model.redeemInvite())
        // consent
        #expect(rig.model.flowStep == .consent && !rig.model.showsAnalyticsStep)
        rig.model.firstRunScreenShown(.consent)
        #expect(await rig.model.agree())
        // about you
        #expect(rig.model.flowStep == .aboutYou && !rig.model.showsAnalyticsStep)
        rig.model.firstRunScreenShown(.aboutYou)
        rig.model.finishAboutYou()
        // wear
        #expect(rig.model.flowStep == .wear && !rig.model.showsAnalyticsStep)
        rig.model.firstRunScreenShown(.wear)
        rig.model.later(.wear)

        // the question
        #expect(rig.model.flowStep == nil && rig.model.showsAnalyticsStep)
        #expect(rig.analytics.optIn == nil)
        #expect(rig.nothingSent, "nothing started, nothing captured through four steps and the question")

        // Something tracked while the question is on screen is dropped, never kept for the yes.
        rig.analytics.track(.onboardingStep(.health))
        #expect(rig.nothingSent)

        rig.analytics.setOptIn(true)
        #expect(rig.sink.starts.count == 1)
        #expect(rig.sink.captures.isEmpty, "what came before the yes isn't sent after it")
        #expect(!rig.model.showsAnalyticsStep, "answered")

        #expect(rig.model.firstRunScreen == .health)
        rig.model.firstRunScreenShown(rig.model.firstRunScreen)
        #expect(rig.sink.captures == [FakeAnalyticsSink.Capture(name: "onboarding_step", properties: ["step": "health"])])
        #expect(rig.sink.calls.count == 2)
        if case .start = rig.sink.calls[0] {} else { Issue.record("the start comes first: \(rig.sink.calls)") }
    }

    @Test func theOnboardingFunnelOnlyCapturesResultsAfterOptIn() async {
        let health = MockHealthStore()
        health.access = .notAsked
        let rig = StepRig(walk: true, health: health)
        let version = "2026-12-17"
        let now = rig.env.clock.now()
        rig.api.remoteConfig = RemoteConfig(flags: rig.api.remoteConfig.flags, evaluatedAt: now, ttlSec: 60,
                                            privacyPolicyVersion: version)
        rig.api.accountConsent = Consent(policyVersion: version, grantedAt: now)
        rig.api.betaAccess = true
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(rig.model.firstRunScreen == .analytics)
        #expect(rig.tracked.isEmpty)
        #expect(rig.nothingSent)

        rig.model.answerAnalytics(true, for: AccountBinding(rig.env))
        #expect(rig.sink.captures.isEmpty)
        #expect(rig.model.firstRunScreen == .health)
        rig.model.firstRunScreenShown(.health)
        rig.model.healthIntroAnswered(.continued)
        #expect(rig.tracked == [.onboardingStep(.health), .onboardingStepResult(.health, .continued)])
        #expect(rig.sink.captures == [
            .init(name: "onboarding_step", properties: ["step": "health"]),
            .init(name: "onboarding_step_result", properties: ["step": "health", "result": "continued"]),
        ])
    }

    @Test func aNewPolicyOnHealthSendsAnotherConsentStepEvent() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        let consent = FakeAnalyticsSink.Capture(name: "onboarding_step", properties: ["step": "consent"])
        #expect(rig.sink.captures.filter { $0 == consent }.count == 1)

        model.firstRunScreenShown(model.firstRunScreen)
        model.later(.aboutYou)
        model.firstRunScreenShown(model.firstRunScreen)
        model.later(.wear)
        try #require(model.firstRunScreen == .health)
        model.firstRunScreenShown(model.firstRunScreen)
        let shown = model.firstRunShown

        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-01"
        try await rig.env.consent.fetchConfig()
        try #require(model.firstRunScreen == .consent)
        model.firstRunScreenShown(model.firstRunScreen)

        #expect(rig.sink.captures.filter { $0 == consent }.count == 2)
        #expect(rig.sink.captures.last == consent)
        #expect(model.firstRunShown == shown)
    }

    @Test func wearBackReturnsToTheSameSlotAfterContinuingAboutYou() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        let account = try #require(rig.env.auth.accountID)
        let aboutKey = "onboarding.aboutYouDone.\(account)"
        let wearKey = "onboarding.wearAsked.\(account)"
        #expect(model.firstRunBackAction(from: .aboutYou) == nil)
        model.firstRunScreenShown(.aboutYou)
        model.finishAboutYou()

        #expect(model.firstRunScreen == .wear)
        model.firstRunScreenShown(.wear)
        let about = try #require(model.progress(for: .aboutYou))
        let wear = try #require(model.progress(for: .wear))
        let captures = rig.sink.captures
        #expect(captures.suffix(2).map { $0.properties["step"] } == ["about_you", "wear"])
        #if DEBUG
        let tracked = rig.tracked
        #expect(tracked.filter { $0 == .onboardingStepResult(.aboutYou, .continued) }.count == 1)
        #endif

        let back = try #require(model.firstRunBackAction(from: .wear))
        back()
        #expect(model.firstRunScreen == .aboutYou && model.flowStep == .aboutYou)
        #expect(model.progress(for: .aboutYou) == about)
        #expect(rig.env.defaults.bool(forKey: aboutKey))
        #expect(rig.env.defaults.object(forKey: wearKey) == nil)

        model.firstRunScreenShown(.aboutYou)
        #expect(await model.saveAboutYou(birthYear: 1990))
        #expect(model.firstRunScreen == .aboutYou && model.aboutYouSaved)
        model.finishAboutYou()
        #expect(model.firstRunScreen == .wear)
        model.firstRunScreenShown(.wear)
        #expect(model.progress(for: .wear) == wear)
        #expect(model.firstRunReturnPath == [.wear])
        #expect(model.firstRunShown == [.invite, .consent, .aboutYou, .wear])
        #expect(rig.env.defaults.bool(forKey: aboutKey))
        #expect(rig.env.defaults.object(forKey: wearKey) == nil)
        #expect(rig.sink.captures == captures)
        #if DEBUG
        #expect(rig.tracked == tracked)
        #endif

        model.answerWear(["apple_watch"])
        #expect(model.firstRunReturnPath.isEmpty)
        #expect(model.firstRunScreen == .health)
    }

    @Test func prefilledAboutYouWritesOnlyEditsAndKeepsConsentDeferred() async throws {
        let rig = try await rigOnAboutYou(policy: "2026-11-28")
        let model = rig.model
        try #require(rig.env.consent.coversBodyDetails(of: model.user))
        model.firstRunScreenShown(.aboutYou)
        try #require(await model.saveAboutYou(birthYear: 1990, sex: .female))
        model.finishAboutYou()
        try #require(model.firstRunScreen == .wear)

        let back = try #require(model.firstRunBackAction(from: .wear))
        back()
        var baseline = try #require(model.aboutYouBaseline)
        let weight = try #require(await model.bodyDetailsPrefillWeight())
        baseline.weightKg = weight
        #expect(baseline.birthYear == 1990 && baseline.sex == .female && model.user?.weightSource == .healthkit)
        let patchCount = rig.api.mePatches.count

        try #require(await model.saveAboutYou(birthYear: 1991, sex: baseline.sex, weightKg: weight, baseline: baseline))
        let edits = rig.api.mePatches.dropFirst(patchCount)
        #expect(edits.count == 1 && edits.first?.birthYear == 1991 && edits.first?.carriesBodyDetails == false)
        #expect(model.user?.weightSource == .healthkit)
        model.finishAboutYou()

        rig.api.remoteConfig.privacyPolicyVersion = "2026-12-01"
        try await rig.env.consent.fetchConfig()
        try #require(model.firstRunScreen == .consent)
        model.firstRunScreenShown(.consent)
        model.later(.consent)
        try #require(model.firstRunScreen == .wear)
        back()
        baseline = try #require(model.aboutYouBaseline)
        baseline.weightKg = weight
        let writesBeforeContinue = rig.api.mePatches.count

        try #require(await model.saveAboutYou(birthYear: baseline.birthYear, sex: baseline.sex, weightKg: weight, baseline: baseline))
        #expect(rig.api.mePatches.count == writesBeforeContinue)
        #expect(!model.bodySettings.holdsBodyDetails)
        #expect(model.deferred.contains(.consent))
        #expect(model.firstRunScreen == .wear)
    }

    @Test func revisitingAboutYouClearsSavedAndConsentHeldBodyDetails() async throws {
        let rig = try await rigOnAboutYou(policy: "2026-11-28")
        let model = rig.model
        model.firstRunScreenShown(.aboutYou)
        try #require(await model.saveAboutYou(birthYear: 1990, sex: .female, weightKg: 64.5))
        try #require(model.user?.sex == .female && model.user?.weightSource == .manual)
        model.finishAboutYou()
        model.firstRunScreenShown(.wear)
        let back = try #require(model.firstRunBackAction(from: .wear))

        let updatedPolicy = "2026-12-01"
        rig.api.remoteConfig.privacyPolicyVersion = updatedPolicy
        try await rig.env.consent.fetchConfig()
        try #require(model.firstRunScreen == .consent)
        model.firstRunScreenShown(.consent)
        let patchCount = rig.api.mePatches.count
        try #require(await model.bodySettings.saveBodyDetails(UserPatch(sex: .male, weightKg: 65.5)))
        try #require(model.bodySettings.holdsBodyDetails && rig.api.mePatches.count == patchCount)
        model.later(.consent)
        back()
        var baseline = try #require(model.aboutYouBaseline)
        baseline.weightKg = await model.bodyDetailsPrefillWeight()
        try #require(baseline.sex == .male && baseline.weightKg == 65.5)

        rig.api.failNext = APIError.http(429, "busy")
        #expect(!(await model.saveAboutYou(birthYear: baseline.birthYear, baseline: baseline)))
        #expect(!model.bodySettings.holdsBodyDetails)
        try #require(model.firstRunScreen == .aboutYou)

        try #require(await model.saveAboutYou(birthYear: baseline.birthYear, baseline: baseline))
        let clears = rig.api.mePatches.dropFirst(patchCount)
        let clear = try #require(clears.first)
        #expect(clears.count == 1 && clear.birthYear == nil && clear.sex == .some(nil) && clear.weightKg == .some(nil))
        #expect(model.user?.sex == nil && model.user?.weightSource == .healthkit)
        try #require(model.firstRunScreen == .wear)

        back()
        baseline = try #require(model.aboutYouBaseline)
        baseline.weightKg = await model.bodyDetailsPrefillWeight()
        try #require(baseline.weightKg != nil && model.bodySettings.weightSource == .healthkit)
        try #require(await model.saveAboutYou(birthYear: baseline.birthYear, baseline: baseline))
        #expect(rig.api.mePatches.count == patchCount + 1)

        model.show(.consent)
        try #require(await model.agree(shown: updatedPolicy))
        #expect(rig.env.consent.coversBodyDetails(of: model.user))
        #expect(rig.api.mePatches.count == patchCount + 1 && !model.bodySettings.holdsBodyDetails)
    }

    @Test func wearKeepsUnsubmittedTrackersAcrossBack() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        let saved = ["apple_watch"]
        let draft = ["garmin", "oura"]
        model.devices.set(saved)
        model.firstRunScreenShown(.aboutYou)
        model.finishAboutYou()
        try #require(model.firstRunScreen == .wear)
        #expect(model.wearSelection == saved)

        model.wearSelection = draft
        let back = try #require(model.firstRunBackAction(from: .wear))
        back()
        try #require(model.firstRunScreen == .aboutYou)
        model.finishAboutYou()
        try #require(model.firstRunScreen == .wear)
        #expect(model.wearSelection == draft)
        #expect(model.devices.trackers == saved)

        model.later(.wear)
        #expect(model.wearSelection == saved)
        model.firstRunScreenShown(.health)
        let backFromHealth = try #require(model.firstRunBackAction(from: .health))
        backFromHealth()
        try #require(model.firstRunScreen == .wear)
        model.wearSelection = []
        #expect(model.wearSelection.isEmpty)

        let account = try #require(rig.env.auth.accountID)
        model.switchAccount(nil)
        model.switchAccount(account)
        #expect(model.wearSelection == saved)
    }

    @Test func wearKeepsHiddenSavedTrackersOnContinueAndOnEdit() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        model.later(.aboutYou)
        model.firstRunScreenShown(.wear)
        model.answerWear(["apple_watch", "garmin", "oura"])
        model.devices.markSetUp("garmin")
        model.devices.markLater("oura")
        let saved = try #require(model.devices.selection)
        try #require(model.firstRunScreen == .health)
        model.firstRunScreenShown(.health)
        let back = try #require(model.firstRunBackAction(from: .health))

        let catalog = TrackerCatalog.bundled
        let bundledDate = try #require(DayFormat.date(from: String(catalog.version.prefix(10))))
        let newer = DayFormat.string(from: DayFormat.shift(bundledDate, days: 1))
        let clock = try #require(rig.env.clock as? TestClock)
        clock.set(DayFormat.shift(bundledDate, days: 2))
        var body = try #require(try JSONSerialization.jsonObject(with: Data(TrackerCatalog.bundledJSON.utf8)) as? [String: Any])
        let trackers = try #require(body["trackers"] as? [[String: Any]])
        body["version"] = "\(newer).1"
        body["trackers"] = trackers.filter { tracker in
            let id = tracker["id"] as? String
            return id != "garmin" && id != "oura"
        }
        let hidden = try JSONSerialization.data(withJSONObject: body)
        body["version"] = "\(newer).2"
        body["trackers"] = trackers
        let restored = try JSONSerialization.data(withJSONObject: body)
        let content = try #require(rig.env.content as? MockContentSource)
        content.script([.success(.fetched(hidden, etag: nil)), .success(.fetched(restored, etag: nil))])
        await rig.env.catalogStore.refreshIfDue(force: true)

        back()
        try #require(model.firstRunScreen == .wear && model.wearSelection == ["apple_watch"])
        model.answerWear(model.wearSelection)
        #expect(model.firstRunScreen == .health)
        #expect(model.devices.selection == saved)

        back()
        try #require(model.firstRunScreen == .wear)
        model.wearSelection = ["polar"]
        model.answerWear(model.wearSelection)
        #expect(model.firstRunScreen == .health)
        #expect(model.devices.trackers == ["polar"])
        await rig.env.catalogStore.refreshIfDue(force: true)

        let reloaded = TrackerSelectionStore(env: rig.env)
        #expect(reloaded.trackers == ["garmin", "oura", "polar"])
        #expect(reloaded.selection?.setUp == ["garmin"] && reloaded.selection?.later == ["oura"])
    }

    @Test func consentInterruptsARevisitAndReturnsThroughWearToHealth() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        model.firstRunScreenShown(model.firstRunScreen)
        model.later(.aboutYou)
        model.firstRunScreenShown(model.firstRunScreen)
        model.answerWear(["apple_watch"])
        try #require(model.firstRunScreen == .health)
        model.firstRunScreenShown(model.firstRunScreen)

        let back = try #require(model.firstRunBackAction(from: .health))
        back()
        try #require(model.flowStep == .wear && model.firstRunScreen == .wear)
        model.firstRunScreenShown(model.firstRunScreen)

        let updatedPolicy = "2026-12-01"
        rig.api.remoteConfig.privacyPolicyVersion = updatedPolicy
        try await rig.env.consent.fetchConfig()
        try #require(model.flowStep == .consent && model.firstRunScreen == .consent)
        model.firstRunScreenShown(model.firstRunScreen)
        try #require(await model.agree(shown: updatedPolicy))

        try #require(model.flowStep == .wear && model.firstRunScreen == .wear)
        model.firstRunScreenShown(model.firstRunScreen)
        model.answerWear(["apple_watch"])
        #expect(model.firstRunScreen == .health)
    }

    @Test(arguments: [false, true])
    func healthBackReturnsThroughWearAndKeepsAnswers(skipWear: Bool) async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        let account = try #require(rig.env.auth.accountID)
        let wearKey = "onboarding.wearAsked.\(account)"
        model.firstRunScreenShown(.aboutYou)
        model.later(.aboutYou)
        model.firstRunScreenShown(.wear)
        model.answerWear(["apple_watch"])
        #expect(model.firstRunScreen == .health)
        model.firstRunScreenShown(.health)
        let captures = rig.sink.captures
        let shown = model.firstRunShown
        let wear = try #require(model.progress(for: .wear))
        let health = try #require(model.progress(for: .health))
        #if DEBUG
        let tracked = rig.tracked
        #expect(tracked.filter { $0 == .onboardingStepResult(.wear, .continued) }.count == 1)
        #endif

        let backFromHealth = try #require(model.firstRunBackAction(from: .health))
        backFromHealth()
        #expect(model.firstRunScreen == .wear && model.flowStep == .wear)
        #expect(model.devices.trackers == ["apple_watch"])
        #expect(rig.env.defaults.bool(forKey: wearKey))
        model.firstRunScreenShown(.wear)
        let backFromWear = try #require(model.firstRunBackAction(from: .wear))
        backFromWear()
        #expect(model.firstRunScreen == .aboutYou)
        model.firstRunScreenShown(.aboutYou)
        model.later(.aboutYou)
        #expect(model.firstRunScreen == .wear && model.progress(for: .wear) == wear)
        model.firstRunScreenShown(.wear)
        if skipWear { model.later(.wear) } else { model.answerWear(["iphone"]) }
        #expect(model.firstRunScreen == .health && model.progress(for: .health) == health)
        model.firstRunScreenShown(.health)
        #expect(model.firstRunShown == shown)
        #expect(rig.env.defaults.bool(forKey: wearKey))
        #expect(model.devices.trackers == (skipWear ? ["apple_watch"] : ["iphone"]))
        #expect(rig.sink.captures == captures)
        #if DEBUG
        #expect(rig.tracked == tracked)
        #endif
    }

    @Test func accountSwitchAndRelaunchLeaveTheRevisitBehind() async throws {
        let rig = try await rigOnAboutYou()
        let model = rig.model
        let account = try #require(rig.env.auth.accountID)
        model.later(.aboutYou)
        model.answerWear(["apple_watch"])
        #expect(model.firstRunScreen == .health)
        model.firstRunScreenShown(.health)
        let back = try #require(model.firstRunBackAction(from: .health))
        back()
        #expect(model.firstRunScreen == .wear)

        let relaunched = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await relaunched.check()
        #expect(relaunched.firstRunScreen == .health && relaunched.firstRunShown.isEmpty)
        #expect(relaunched.firstRunBackAction(from: .health) == nil)

        model.switchAccount(nil)
        model.switchAccount(account)
        await model.check()
        #expect(model.firstRunScreen == .health && model.firstRunShown.isEmpty)
        back()
        #expect(model.firstRunScreen == .health)
    }

    private func rigOnAboutYou(policy: String = MockData.policyVersion) async throws -> StepRig {
        let health = MockHealthStore()
        health.access = .notAsked
        let rig = StepRig(walk: true, health: health)
        rig.api.remoteConfig.privacyPolicyVersion = policy
        let model = rig.model
        await model.check()
        model.firstRunScreenShown(.invite)
        model.inviteCode = "RYFT7K3MQX9P"
        try #require(await model.redeemInvite())
        rig.analytics.setOptIn(true)
        model.firstRunScreenShown(.consent)
        try #require(await model.agree())
        try #require(model.firstRunScreen == .aboutYou)
        return rig
    }

    @Test func theYesStartsWithoutANewIDOnAFirstInstall() async throws {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        rig.analytics.setOptIn(true)
        let start = try #require(rig.sink.starts.first)
        #expect(!start.newID)
        #expect(start.destination == AnalyticsDestination(AnalyticsFixture.config))
    }

    // MARK: A6

    @Test func notNowSendsNothing() async {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(rig.model.showsAnalyticsStep)

        rig.analytics.setOptIn(false) // the button "Not now"

        #expect(rig.analytics.optIn == .optedOut)
        #expect(rig.env.auth.accountID.flatMap { rig.env.defaults.string(forKey: Analytics.answerKey($0)) } == "out")
        #expect(rig.sink.starts.isEmpty)
        #expect(!rig.model.showsAnalyticsStep)

        // RootView's later screens: Apple Health, tracker setup, then the tabs.
        rig.analytics.track(.onboardingStep(.health))
        rig.analytics.track(.healthAccessRequested)
        rig.env.settings.healthIntroDone = true
        rig.analytics.track(.onboardingStep(.trackerSetup))
        rig.model.reachedTabs() // tracks `done`
        rig.analytics.track(.firstSyncCompleted)

        #expect(rig.sink.starts.isEmpty && rig.sink.captures.isEmpty && rig.sink.queued.isEmpty)
        #expect(!rig.model.showsAnalyticsStep)
    }

    @Test func notNowDoesNotComeBack() async {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        rig.analytics.setOptIn(false)

        await rig.model.check(force: true)
        let flags = rig.env.flags as? StaticFlags
        flags?.overrides[.analyticsEnabled] = false
        flags?.overrides[.analyticsEnabled] = true
        flags?.analytics = AnalyticsFixture.otherConfig
        #expect(!rig.model.showsAnalyticsStep && !rig.analytics.showsPrompt)

        // A fresh coordinator on the same phone (an app start): still answered.
        let next = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await next.check()
        next.finishAboutYou()
        next.later(.wear)
        #expect(!next.showsAnalyticsStep)
        #expect(rig.sink.starts.isEmpty && rig.sink.captures.isEmpty)
    }

    // MARK: A7

    @Test func stepOrder() async {
        let rig = StepRig(walk: true)
        #expect(!rig.model.showsAnalyticsStep, "before the first check")
        await rig.model.check()

        var seen: [String] = []
        // Whatever step the first run is on, the question isn't; it comes when `flowStep` is nil.
        while let step = rig.model.flowStep {
            seen.append(step.rawValue)
            #expect(!rig.model.showsAnalyticsStep, "\(step) comes before the question")
            switch step {
            case .invite:
                rig.model.inviteCode = "RYFT7K3MQX9P"
                _ = await rig.model.redeemInvite()
            case .consent: _ = await rig.model.agree()
            case .aboutYou: rig.model.finishAboutYou()
            case .wear: rig.model.later(.wear)
            }
        }
        #expect(seen == ["invite", "consent", "aboutYou", "wear"])
        #expect(rig.model.showsAnalyticsStep, "then the question")
        #expect(rig.model.firstRunScreen == .analytics)
    }

    /// `Settings.healthIntroDone` is per install and turns true by itself when iOS already asked (`accessStatus() ==
    /// .asked`): another account's first run on this phone. That account still sees the question.
    @Test func aSecondAccountOnAPhoneWhereHealthWasAskedIsStillAsked() async {
        let rig = StepRig()
        rig.env.settings.healthIntroDone = true
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(rig.model.isFirstRun && rig.model.flowStep == nil)
        #expect(rig.model.showsAnalyticsStep)

        rig.analytics.setOptIn(true)
        #expect(!rig.model.showsAnalyticsStep, "answered")
        #expect(rig.sink.starts.count == 1)
    }

    @Test func theControlShowsTheQuestionWhereNothingBlocksIt() async {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(rig.model.showsAnalyticsStep)
    }

    @Test(arguments: AnalyticsStepBlocker.allCases)
    func neverWithTheFlagOffAnalyticsNullDemoOrASinkThatCantSend(_ blocker: AnalyticsStepBlocker) async {
        let rig: StepRig
        switch blocker {
        case .flagOff: rig = StepRig(flag: false)
        case .analyticsNull: rig = StepRig(config: nil)
        case .invalidDestination:
            rig = StepRig(config: AnalyticsConfig(host: "https://example.org", projectKey: AnalyticsFixture.key))
        case .demo: rig = StepRig(demo: true)
        case .noopSink: rig = StepRig(noop: true)
        case .sinkCannotSend:
            rig = StepRig()
            rig.sink.canSend = false
        }
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(rig.model.phase == .ready && rig.model.flowStep == nil)
        #expect(!rig.model.showsAnalyticsStep, "\(blocker)")
        #expect(rig.nothingSent)
    }

    @Test func theQuestionAppearsWhenTheConfigArrivesAfterTheOtherSteps() async {
        let rig = StepRig(flag: false, config: nil)
        await rig.finishTheStepsBeforeTheQuestion()
        #expect(!rig.model.showsAnalyticsStep)

        let flags = rig.env.flags as? StaticFlags
        flags?.overrides[.analyticsEnabled] = true
        #expect(!rig.model.showsAnalyticsStep, "no destination yet")
        flags?.analytics = AnalyticsFixture.config
        #expect(rig.model.showsAnalyticsStep, "still before Apple Health")
        #expect(rig.nothingSent)
    }

    // MARK: A8

    @Test func accountsPastOnboardingDoNotSeeTheFirstRunStep() async {
        let rig = StepRig()
        rig.model.reachedTabs() // this account reached the tabs on this phone (first run done)
        await rig.model.check()
        #expect(!rig.model.isFirstRun && rig.model.phase == .ready)

        #expect(!rig.model.showsAnalyticsStep, "no step")
        #expect(rig.analytics.optIn == nil, "nothing answered for them")
        #expect(rig.analytics.showsToggle, "Profile → Privacy still offers the switch")
        #expect(rig.nothingSent)
    }

    @Test func firstRunDoneIsKeptAcrossAnAppStart() async {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        rig.model.reachedTabs()

        let next = OnboardingCoordinator(state: rig.state, apiStatus: APIStatus()) {}
        await next.check()
        #expect(!next.isFirstRun && !next.showsAnalyticsStep)
        #expect(rig.analytics.showsToggle)
    }

    @Test func signingOutDoesNotBringBackTheFirstRunStep() async {
        let rig = StepRig()
        await rig.finishTheStepsBeforeTheQuestion()
        rig.analytics.setOptIn(true)
        rig.model.reachedTabs()
        rig.state.bindAccountHooks(rig.env.auth, apiStatus: APIStatus())
        await rig.env.auth.signOut()

        #expect(rig.analytics.optIn == nil)
        #expect(!rig.model.showsAnalyticsStep)
        #expect(!rig.analytics.showsToggle)
    }

    @Test func theProfileToggleStillOptsInAfterTheFirstRun() async {
        let rig = StepRig()
        rig.model.reachedTabs()
        await rig.model.check()
        rig.analytics.setOptIn(true)
        #expect(rig.sink.starts.count == 1)
        rig.analytics.track(.screenViewed(.today))
        #expect(rig.sink.captures.map(\.name) == ["screen_viewed"])
        #expect(!rig.model.showsAnalyticsStep)
    }
}
