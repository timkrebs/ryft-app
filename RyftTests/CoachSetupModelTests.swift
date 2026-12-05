import Foundation
import Testing
@testable import Ryft

// "Set up your coach" (RFT-171, steps 3–5 design-spec §7, design note §6): the steps come from `setup.missing`, the entry
// from the no-plan brief (consent wins, nutrition access hides it), the writes are the goal profile (read-modify-write) and
// `PATCH /v1/me` through the body editor (its consent hold applies), each saved write reads the brief again, and a partial
// success keeps what saved and sends only the rest on Try again. Demo goes through on the mock to a plan.

@MainActor
@Suite("Coach setup")
struct CoachSetupModelTests {
    private let api = MockPlatformAPI()
    private let clock = TestClock()
    private let env: AppEnvironment
    private let state: AppState
    private let onboarding: OnboardingCoordinator
    private let brief: CoachBriefModel
    private let opened = Opened()

    /// How often the sheet asked for the consent screen.
    private final class Opened { var consent = 0 }

    /// The first policy version that names sex and weight (API.md, D337).
    private nonisolated static let bodyPolicy = "2026-12-01"

    init() {
        api.coachBriefScenario = .notSetUp
        env = .test(api: api, clock: clock, flags: [.todayRecommendation: true])
        state = AppState(env: env)
        onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        brief = CoachBriefModel(env: env)
    }

    // MARK: rig

    /// Signed in under a consent to the policy that names weight; `bodyList`: given on the screen that lists it (#170), so
    /// the editor sends a weight; otherwise it holds it for the consent screen. Then the brief is read once.
    private func signedIn(bodyList: Bool = true) async throws {
        api.remoteConfig.privacyPolicyVersion = Self.bodyPolicy
        api.accountConsent = Consent(policyVersion: Self.bodyPolicy, grantedAt: MockData.consentedAt)
        await onboarding.check()
        if bodyList {
            env.consent.consented(to: Self.bodyPolicy, at: clock.now(), settled: true, list: ConsentState.bodyDetailsList,
                                  grant: MockData.consentedAt)
        }
        await brief.load(userInitiated: true)
        _ = try #require(brief.brief, "the brief isn't shown")
    }

    /// The not-set-up brief of the account's today, missing `codes`.
    private func serve(missing codes: [String]) {
        let today = AccountClock(accountTimeZone: nil).day(at: clock.now())
        let base = MockCoach.brief(.notSetUp, day: today, stale: false, now: clock.now())
        api.coachBriefOverride = Self.brief(base, missing: codes.map(CoachSetupNeed.init(rawValue:)))
    }

    private static func brief(_ b: CoachBrief, missing: [CoachSetupNeed]) -> CoachBrief {
        CoachBrief(day: b.day, asOf: b.asOf, stale: b.stale, setup: CoachSetup(state: b.setup.state, missing: missing),
                   stance: b.stance, train: b.train, fuel: b.fuel, recover: b.recover, reasons: b.reasons,
                   confidence: b.confidence, calibration: b.calibration, guardrails: b.guardrails, yesterday: b.yesterday,
                   levers: b.levers)
    }

    private func model() throws -> CoachSetupModel {
        let missing = try #require(brief.brief?.setup.missing)
        let opened = opened
        return CoachSetupModel(missing: missing, state: state, brief: brief, body: onboarding.bodySettings,
                               locale: Locale(identifier: "en_GB")) { opened.consent += 1 }
    }

    /// The stored profile a setup merges onto: everything but goal and height set.
    private static let stored = NutritionGoalProfile(goal: .marathon, raceDate: "2027-04-11", heightCm: 181, bodyFatPct: 14,
                                                     ftpW: 260, hrMax: 188, hrRest: 48, gutTrained: true, recreational: false,
                                                     sweatNaMgPerL: 900, goalAdjustment: -5, trainLow: true)

    private func awaitRereads(_ model: CoachSetupModel) async {
        for task in model.rereads { await task.value }
    }

    // MARK: steps and entry

    @Test func stepsFromMissing() {
        func steps(_ codes: [String]) -> [CoachSetupStep] { CoachSetupStep.steps(from: codes.map(CoachSetupNeed.init(rawValue:))) }
        #expect(steps(["goal", "height", "weight"]) == [.goal, .body([.height, .weight]), .done])
        #expect(steps(["goal"]) == [.goal, .done])
        // The body numbers in the sheet's order, whatever the served order.
        #expect(steps(["birth_year", "weight"]) == [.body([.weight, .birthYear]), .done])
        #expect(steps(["weight", "goal", "birth_year", "height"]) == [.goal, .body([.height, .weight, .birthYear]), .done])
        // Consent, nutrition access and codes the app doesn't know are no step.
        #expect(steps(["goal", "consent", "nutrition_access", "sweat_rate"]) == [.goal, .done])
        #expect(steps(["consent"]).isEmpty)
        #expect(steps(["nutrition_access", "sweat_rate"]).isEmpty)
        #expect(steps([]).isEmpty)
    }

    @Test func consentOpensTheGate() throws {
        let base = MockCoach.brief(.notSetUp, day: "2027-01-18", stale: false, now: clock.now())
        let withConsent = Self.brief(base, missing: [.consent, .goal, .height])
        // Consent missing wins over every other code, and is offered only when agreeing can help.
        #expect(withConsent.setupEntry(consentCanHelp: true) == .consent)
        #expect(withConsent.setupEntry(consentCanHelp: false) == nil)
        #expect(Self.brief(base, missing: [.goal]).setupEntry(consentCanHelp: true) == .setup)
        // A plan, or setup ready: nothing.
        let ready = MockCoach.brief(.mara, day: "2027-01-18", stale: false, now: clock.now())
        #expect(ready.setupEntry(consentCanHelp: true) == nil)
    }

    @Test func nutritionAccessHidesEntry() {
        let base = MockCoach.brief(.notSetUp, day: "2027-01-18", stale: false, now: clock.now())
        #expect(Self.brief(base, missing: [.goal, .nutritionAccess]).setupEntry(consentCanHelp: true) == nil)
        #expect(Self.brief(base, missing: [.nutritionAccess]).setupEntry(consentCanHelp: true) == nil)
        // Only codes the app doesn't know: nothing in the app can fix it.
        #expect(Self.brief(base, missing: [CoachSetupNeed(rawValue: "sweat_rate")]).setupEntry(consentCanHelp: true) == nil)
        #expect(Self.brief(base, missing: [.goal, .height, .weight]).setupEntry(consentCanHelp: false) == .setup)
    }

    // MARK: writes

    @Test func birthYearPatches() async throws {
        serve(missing: ["birth_year"])
        try await signedIn()
        let model = try model()
        #expect(model.steps == [.body([.birthYear]), .done])
        await model.load()
        // Nothing of the goal profile is read or written for a birth year alone.
        #expect(api.count("nutritionGoalProfile") == 0)
        #expect(!model.canSave)
        model.birthYear = 1990
        #expect(model.canSave)
        await model.save()
        #expect(api.mePatches.last?.birthYear == 1990)
        #expect(api.mePatches.allSatisfy { $0.weightKg == nil })
        #expect(api.goalProfilePuts.isEmpty)
        #expect(model.saved == [.birthYear])
        #expect(model.step == .done)
        #expect(model.notice == nil)
    }

    @Test func goalProfileReadModifyWrite() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        await model.load()
        // Prefilled from the stored profile; Next writes at once (no body step).
        #expect(model.goal == .marathon)
        #expect(model.steps == [.goal, .done])
        model.select(.hypertrophy)
        #expect(model.canGoNext)
        await model.next()
        let put = try #require(api.goalProfilePuts.last)
        #expect(api.goalProfilePuts.count == 1)
        // The goal changed; every other field is the stored profile's.
        var expected = Self.stored
        expected.goal = .hypertrophy
        #expect(put == expected)
        #expect(model.step == .done)
        #expect(api.mePatches.isEmpty)
    }

    @Test func withoutAProfileTheGoalGoesWithAHeightAndTheEditorsDefaults() async throws {
        serve(missing: ["goal"])
        api.goalProfile = nil
        try await signedIn()
        let model = try model()
        await model.load()
        // The profile requires a height: asked on a body step of its own.
        #expect(model.steps == [.goal, .body([.height]), .done])
        #expect(model.stepCount == 3)
        model.select(.cyclingRace)
        await model.next()
        #expect(model.step == .body([.height]))
        #expect(api.goalProfilePuts.isEmpty)
        model.height = "300"
        #expect(model.heightInvalid)
        #expect(!model.canSave)
        model.height = "176"
        await model.save()
        let put = try #require(api.goalProfilePuts.last)
        #expect(put == NutritionGoalProfile(goal: .cyclingRace, raceDate: nil, heightCm: 176, bodyFatPct: nil, ftpW: nil,
                                            hrMax: nil, hrRest: nil, gutTrained: false, recreational: true,
                                            sweatNaMgPerL: nil, goalAdjustment: nil, trainLow: false))
        #expect(model.step == .done)
    }

    @Test func briefRereadsAfterEachWrite() async throws {
        // The mock clears what the setup wrote (G10's reading): goal and height by the profile, weight by `PATCH /v1/me`.
        api.goalProfile = nil
        try await signedIn()
        let model = try model()
        // The clock moves while the weight is on its way, so its re-read is asked after the profile's.
        api.beforePatchMe = { [clock] in clock.advance(by: .seconds(1)) }
        await model.load()
        #expect(model.steps == [.goal, .body([.height, .weight]), .done])
        let before = api.count("coachBrief")
        model.select(.marathon)
        await model.next()
        model.height = "181"
        model.weight = "72.4"
        #expect(model.done == .pending)
        await model.save()
        #expect(model.rereads.count == 2)
        await awaitRereads(model)
        #expect(api.count("coachBrief") >= before + 2)
        #expect(api.mePatches.contains { $0.weightKg == .some(72.4) })
        #expect(model.step == .done)
        #expect(model.done == .ready)
        #expect(brief.brief?.fuel != nil)
    }

    @Test func partialSuccessKeepsWhatSaved() async throws {
        serve(missing: ["goal", "height", "weight"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        await model.load()
        model.select(.hypertrophy)
        await model.next()
        model.weight = "70"
        api.faults["patchMe"] = FaultInjection.Rule(.status(500, retryAfter: nil))
        await model.save()
        // The profile saved; the weight didn't: the sheet stays on the step with the failure, and Done waits.
        #expect(model.saved == [.goalProfile])
        #expect(api.goalProfilePuts.count == 1)
        guard case .failed = model.notice else {
            Issue.record("expected a failure notice, got \(String(describing: model.notice))")
            return
        }
        #expect(model.step == .body([.height, .weight]))
        // Try again sends only what isn't saved.
        api.faults["patchMe"] = nil
        await model.retry()
        #expect(api.goalProfilePuts.count == 1)
        #expect(api.mePatches.last?.weightKg == .some(70))
        #expect(model.saved == [.goalProfile, .weight])
        #expect(model.step == .done)
        await awaitRereads(model)
        // The served brief still has no plan (the override): Done says what is missing.
        #expect(model.done == .partial)
    }

    @Test func aHeldWeightShowsTheConsentNoticeAndHoldsSave() async throws {
        serve(missing: ["weight"])
        try await signedIn(bodyList: false)
        let model = try model()
        model.weight = "70"
        await model.save()
        #expect(!api.mePatches.contains { $0.setsBodyDetails })
        #expect(model.notice == .consent(canHelp: true))
        #expect(model.consentHolds)
        #expect(!model.canSave)
        #expect(model.step == .body([.weight]))
        model.reviewConsent()
        #expect(opened.consent == 1)
    }

    /// The consent RYFT holds is to the policy in force (MockData's), and that version doesn't name weight: the editor keeps
    /// it on this phone, and agreeing again can't help, so the notice is one line without "Review consent" (review C2).
    @Test func aWeightTheCurrentPolicyCantCoverOffersNoConsentScreen() async throws {
        serve(missing: ["weight"])
        await onboarding.check()
        await brief.load(userInitiated: true)
        let model = try model()
        model.weight = "70"
        await model.save()
        #expect(!api.mePatches.contains { $0.setsBodyDetails })
        #expect(model.notice == .consent(canHelp: false))
        #expect(model.consentHolds)
        #expect(!model.canSave)
        model.reviewConsent()
        #expect(opened.consent == 0)
    }

    /// Next on the goal step only while the sheet is still the account's that opened it, as Save (review C5).
    @Test func nextWaitsForTheAccountThatOpenedTheSheet() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        await model.load()
        #expect(model.canGoNext)
        await env.auth.signOut()
        #expect(!model.canGoNext)
        await model.next()
        #expect(api.goalProfilePuts.isEmpty)
    }

    /// Done after a brief read that didn't answer (a `429` hold here; offline and gated the same): no promise of timing
    /// (review C6).
    @Test func aBriefReadWithoutAnAnswerPromisesNoTiming() async throws {
        serve(missing: ["birth_year"])
        try await signedIn()
        let model = try model()
        model.birthYear = 1990
        // The brief on screen was read before the write.
        clock.advance(by: .seconds(1))
        api.faults["coachBrief"] = FaultInjection.Rule(.status(429, retryAfter: 60))
        await ReadScheduler.$automaticRetries.withValue(false) { await model.save() }
        #expect(model.step == .done)
        await awaitRereads(model)
        #expect(model.done == .unanswered)
    }

    // MARK: offline and Demo

    /// Opened offline: nothing is read and Next waits under the offline notice; back online the profile is read without
    /// another opening (review C1).
    @Test func openedOfflineReadsTheProfileBackOnline() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        let connectivity = try #require(env.connectivity as? ConnectivityMonitor)
        connectivity.update(false)
        await model.load()
        #expect(api.count("nutritionGoalProfile") == 0)
        #expect(model.isOffline && !model.canGoNext)
        connectivity.update(true)
        #expect(await eventually(timeout: .seconds(3)) { model.profileRead })
        #expect(api.count("nutritionGoalProfile") == 1)
        #expect(model.goal == .marathon)
        #expect(model.canGoNext)
    }

    /// Back online, a read that fails says so with Try again, which reads again (review C1).
    @Test func aProfileReadFailingBackOnlineOffersTryAgain() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        let connectivity = try #require(env.connectivity as? ConnectivityMonitor)
        connectivity.update(false)
        await model.load()
        api.faults["nutritionGoalProfile"] = FaultInjection.Rule(.status(503, retryAfter: nil))
        connectivity.update(true)
        let failed = await eventually(timeout: .seconds(3)) {
            if case .failed = model.notice { return true }
            return false
        }
        #expect(failed)
        #expect(!model.canGoNext)
        api.faults["nutritionGoalProfile"] = nil
        await model.retry()
        #expect(model.profileRead && model.notice == nil)
        #expect(model.canGoNext)
    }

    /// A goal tapped before the profile answered is the user's choice: the read doesn't overwrite it (review C6).
    @Test func aGoalTappedBeforeTheProfileAnswersIsKept() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        let connectivity = try #require(env.connectivity as? ConnectivityMonitor)
        connectivity.update(false)
        await model.load()
        model.select(.hypertrophy)
        connectivity.update(true)
        #expect(await eventually(timeout: .seconds(3)) { model.profileRead })
        #expect(model.goal == .hypertrophy)
        await model.next()
        #expect(api.goalProfilePuts.last?.goal == .hypertrophy)
        #expect(api.goalProfilePuts.last?.heightCm == Self.stored.heightCm)
    }


    @Test func offlineSendsNothing() async throws {
        serve(missing: ["birth_year"])
        try await signedIn()
        let model = try model()
        try #require(env.connectivity as? ConnectivityMonitor).update(false)
        model.birthYear = 1990
        #expect(model.isOffline)
        #expect(!model.canSave)
        await model.save()
        #expect(api.mePatches.isEmpty)
    }

    @Test func demo() async throws {
        let demoAPI = MockPlatformAPI()
        demoAPI.coachBriefScenario = .notSetUp
        let defaults = UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        demoAPI.now = { [clock] in clock.now() }
        demoAPI.beforePatchMe = { [clock] in clock.advance(by: .seconds(1)) }
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: demoAPI,
                                 demoAPI: demoAPI, auth: .preview(), persistence: TrainStore(inMemory: true), clock: clock,
                                 notifier: MockNotifier(), flags: StaticFlags([.todayRecommendation: true]),
                                 connectivity: .preview(online: true), defaults: defaults, demoOverride: true)
        let state = AppState(env: env)
        state.user = MockData.user
        let onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        let brief = CoachBriefModel(env: env)
        await brief.load(userInitiated: true)
        let missing = try #require(brief.brief?.setup.missing)
        #expect(brief.setupEntry == .setup)
        let model = CoachSetupModel(missing: missing, state: state, brief: brief, body: onboarding.bodySettings,
                                    locale: Locale(identifier: "en_GB"))
        await model.load()
        // The account's weight prefills the field, from Apple Health as the mock user has it; nothing is read from Health.
        #expect(model.weight == "78.2")
        #expect(model.weightFromHealth)
        model.select(.hypertrophy)
        await model.next()
        model.height = "180"
        #expect(model.canSave)
        await model.save()
        await awaitRereads(model)
        #expect(model.done == .ready)
        #expect(brief.brief?.fuel != nil)
        #expect(brief.setupEntry == nil)
    }
}
