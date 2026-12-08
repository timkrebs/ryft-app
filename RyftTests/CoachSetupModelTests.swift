import Foundation
import Testing
@testable import Ryft

// Coach setup uses the brief, the body settings editor and the Nutrition-to-Recovery enrollment.

@MainActor
@Suite("Coach setup")
struct CoachSetupModelTests {
    private let api = MockPlatformAPI()
    private let clock = TestClock()
    private let env: AppEnvironment
    private let state: AppState
    private let onboarding: OnboardingCoordinator
    private let brief: CoachBriefModel

    init() {
        api.coachBriefScenario = .notSetUp
        env = .test(api: api, clock: clock, flags: [.todayRecommendation: true, .nutritionEnabled: true])
        state = AppState(env: env)
        onboarding = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
        brief = CoachBriefModel(state: state)
    }

    // MARK: rig

    private func signedIn() async throws {
        await onboarding.check()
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
        return CoachSetupModel(missing: missing, state: state, brief: brief, body: onboarding.bodySettings,
                               locale: Locale(identifier: "en_GB"))
    }

    /// The stored profile a setup merges onto, including race settings and optional body inputs.
    private static let stored = NutritionGoalProfile(goal: .marathon, raceDate: "2027-04-11", heightCm: 181, bodyFatPct: 14,
                                                     ftpW: 260, hrMax: 188, hrRest: 48, gutTrained: true, recreational: false,
                                                     sweatNaMgPerL: 900, goalAdjustment: nil, trainLow: true)

    private func awaitRereads(_ model: CoachSetupModel) async {
        for task in model.rereads { await task.value }
    }

    // MARK: steps and entry

    @Test func stepsFromMissing() {
        func steps(_ codes: [String]) -> [CoachSetupStep] { CoachSetupStep.steps(from: codes.map(CoachSetupNeed.init(rawValue:))) }
        #expect(steps(["goal", "height", "weight"]) == [.goal, .body([.height]), .recovery, .done])
        #expect(steps(["goal"]) == [.goal, .done])
        // The body numbers in the sheet's order, whatever the served order.
        #expect(steps(["birth_year", "weight"]) == [.body([.birthYear]), .recovery, .done])
        #expect(steps(["weight", "goal", "birth_year", "height"]) == [.goal, .body([.height, .birthYear]), .recovery, .done])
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

    @Test func review196_1ConfirmsBirthYearBeforeGoalProfile() async throws {
        serve(missing: ["birth_year", "goal"])
        api.goalProfileRequiresAdult = true
        try await signedIn()
        let model = try model()
        await model.load()
        model.select(.marathon)
        await model.next()
        model.birthYear = 1990
        model.height = "181"
        let hold = RequestHold()
        api.beforePatchMe = { await hold.wait() }
        let save = Task { await model.save() }
        #expect(await eventually { hold.waiting == 1 })
        #expect(api.count("saveNutritionGoalProfile") == 0, "the age PATCH must be confirmed before the PUT")
        hold.release()
        await save.value

        #expect(api.mePatches.last?.birthYear == 1990)
        #expect(api.count("saveNutritionGoalProfile") == 1)
        #expect(api.goalProfilePuts.last?.goal == .marathon)
        #expect(model.saved == [.birthYear, .goalProfile])
        #expect(model.step == .done && model.notice == nil)
        await awaitRereads(model)
    }

    @Test func review196_1AccountMinimumIsBelowCoachingAge() async throws {
        serve(missing: ["birth_year", "goal"])
        api.goalProfileRequiresAdult = true
        try await signedIn()
        let model = try model()
        let youngest = OnboardingCoordinator.latestBirthYear(now: clock.now())
        #expect(model.birthYears.contains(youngest))
        await model.load()
        model.select(.marathon)
        await model.next()
        model.birthYear = youngest
        model.height = "181"
        await model.save()

        #expect(api.count("saveNutritionGoalProfile") == 0)
        #expect(model.notice == .coachingAge)
        #expect(model.step == .body([.height, .birthYear]))
    }

    @Test func coachingAge_196_1_rejects18AndAccepts19In2026() async throws {
        clock.set(try #require(ISO8601DateFormatter().date(from: "2026-07-01T12:00:00Z")))
        serve(missing: ["birth_year", "goal"])
        api.goalProfileRequiresAdult = true
        try await signedIn()
        let model = try model()
        await model.load()
        model.select(.marathon)
        await model.next()
        model.height = "181"

        model.birthYear = 2008
        await model.save()
        #expect(api.mePatches.isEmpty)
        #expect(api.goalProfilePuts.isEmpty)
        #expect(model.notice == .coachingAge)

        model.birthYear = 2007
        await model.save()
        #expect(api.mePatches.map(\.birthYear) == [2007])
        #expect(api.goalProfilePuts.count == 1)
        #expect(model.saved == [.birthYear, .goalProfile])
        #expect(model.step == .done && model.notice == nil)
        await awaitRereads(model)
    }

    @Test func openingProfile_196_2_skipsSatisfiedSteps() async throws {
        serve(missing: ["goal", "height"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        clock.advance(by: .seconds(1))
        api.coachBriefOverride = MockCoach.brief(.mara, day: brief.accountToday, stale: false, now: clock.now())
        await model.load()

        #expect(model.goal == .marathon)
        #expect(model.steps == [.done])
        #expect(api.goalProfilePuts.isEmpty)
        await awaitRereads(model)
        #expect(model.done == .ready)
    }

    @Test(arguments: [NutritionTrainingGoal.hypertrophy, .cyclingRace, .recomposition])
    func goalChange_196_2_clearsOnlyDisallowedFields(_ goal: NutritionTrainingGoal) async throws {
        serve(missing: ["goal"])
        var stored = Self.stored
        if goal == .cyclingRace {
            stored.goal = .recomposition
            stored.raceDate = nil
            stored.goalAdjustment = 0.18
        } else if goal == .recomposition {
            stored.goal = .hypertrophy
            stored.raceDate = nil
            stored.goalAdjustment = 0.10
        }
        api.goalProfile = stored
        try await signedIn()
        let model = try model()
        model.select(goal)
        await model.load()
        #expect(model.canGoNext)
        let source = try #require(model.goalChangeSource)
        let words = CoachSetupWords(bundle: model.bundle, locale: model.locale)
        let notices = words.goalChange(from: source, to: goal)
        switch goal {
        case .hypertrophy: #expect(notices == ["Changing your goal will clear your race date."])
        case .cyclingRace: #expect(notices == ["Changing your goal will clear your preferred surplus or deficit."])
        case .recomposition: #expect(notices.isEmpty)
        case .marathon: Issue.record("No case uses Marathon as the new goal")
        }
        await model.next()

        var expected = stored
        expected.goal = goal
        expected.raceDate = nil
        if goal == .cyclingRace { expected.goalAdjustment = nil }
        #expect(api.goalProfilePuts == [expected])
        #expect(model.step == .done)
        #expect(api.mePatches.isEmpty)
        await awaitRereads(model)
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
        #expect(api.count("nutritionGoalProfile") == 2)
        #expect(api.goalProfilePutPreconditions == [.ifAbsent])
        #expect(model.step == .done)
    }

    @Test func review196_2OnlyRecoveryEnrollmentClearsWeight() async throws {
        let missingBefore = try await api.coachBrief(day: nil).setup.missing
        #expect(missingBefore.contains(.weight))
        _ = try await api.patchMe(UserPatch(weightKg: .some(72.4)))
        let afterAccountWeight = try await api.coachBrief(day: nil)
        #expect(afterAccountWeight.setup.missing.contains(.weight))

        try await signedIn()
        let model = try model()
        await model.load()
        model.select(.marathon)
        await model.next()
        model.height = "181"
        await model.save()
        #expect(model.step == .recovery)
        await model.loadRecovery()
        #expect(model.recovery.values["mass"] == "72.4")
        #expect(api.count("saveNutritionRecoveryProfile") == 0, "opening the form does not opt in")
        await awaitRereads(model)

        clock.advance(by: .seconds(1))
        let briefsBeforeEnrollment = api.count("coachBrief")
        await model.saveRecovery()
        await awaitRereads(model)
        let profile = try await api.nutritionRecoveryProfile()
        #expect(profile?.bodyMassKg == 72.4)
        #expect(api.mePatches.filter { $0.weightKg != nil }.count == 1, "only the initial account weigh-in")
        #expect(api.count("coachBrief") == briefsBeforeEnrollment + 1)
        #expect(model.rereads.count == 2)
        #expect(model.step == .done && model.done == .ready)
        #expect(brief.brief?.fuel != nil)

        try await api.deleteNutritionRecoveryProfile()
        let afterOptOut = try await api.coachBrief(day: nil)
        #expect(afterOptOut.setup.missing.contains(.weight))
    }

    @Test func review196_2RecoveryEnrollmentRequiresFullNutritionAccess() async throws {
        serve(missing: ["weight"])
        try await signedIn()
        let flags = try #require(env.flags as? StaticFlags)
        flags.overrides = [.todayRecommendation: true, .nutritionDiaryEnabled: true, .nutritionEnabled: false]
        let model = try model()
        await model.loadRecovery()
        await model.saveRecovery()
        #expect(!model.recovery.hasAccess)
        #expect(api.count("nutritionRecoveryProfile") == 0)
        #expect(api.count("saveNutritionRecoveryProfile") == 0)
    }

    @Test func recoveryRetry_196_3_completesWhenTheLostWriteMatches() async throws {
        serve(missing: ["weight"])
        try await signedIn()
        let model = try model()
        await model.loadRecovery()
        model.recovery.values["mass"] = "70"
        model.recovery.nextWorkout = clock.now().addingTimeInterval(3600.5)
        model.recovery.hasNextWorkout = true
        api.losesNextRecoveryProfileAnswer = URLError(.networkConnectionLost)
        await model.saveRecovery()
        #expect(model.step == .recovery)
        #expect(api.count("saveNutritionRecoveryProfile") == 1)

        let reads = api.count("nutritionRecoveryProfile")
        await model.saveRecovery()
        #expect(api.count("nutritionRecoveryProfile") == reads + 1)
        #expect(api.count("saveNutritionRecoveryProfile") == 1)
        #expect(model.saved == [.weight] && model.step == .done)
        #expect(model.recovery.profile?.bodyMassKg == 70)
        await awaitRereads(model)
    }

    enum RecoveryChange: CaseIterable, Sendable {
        case edited, optedOut, optedOutDuringConfirmation
    }

    @Test(arguments: RecoveryChange.allCases)
    func recoveryRetry_196_3_requiresConfirmationForNewerState(_ change: RecoveryChange) async throws {
        serve(missing: ["weight"])
        try await signedIn()
        let model = try model()
        await model.loadRecovery()
        model.recovery.values["mass"] = "70"
        api.losesNextRecoveryProfileAnswer = URLError(.timedOut)
        await model.saveRecovery()
        let attempted = try #require(try await api.nutritionRecoveryProfile())
        #expect(attempted.bodyMassKg == 70)

        let optedOut = change == .optedOut
        let latest: NutritionRecoveryProfile?
        if optedOut {
            try await api.deleteNutritionRecoveryProfile()
            latest = nil
        } else {
            var edited = attempted
            edited.bodyMassKg = 82
            edited.expectedBedtime = "22:00"
            latest = try await api.saveNutritionRecoveryProfile(edited)
        }
        let writes = api.count("saveNutritionRecoveryProfile")
        let connectivity = try #require(env.connectivity as? ConnectivityMonitor)
        connectivity.update(false)
        await model.saveRecovery()
        connectivity.update(true)
        await model.saveRecovery()

        #expect(model.step == .recovery && model.saved.isEmpty)
        #expect(model.recovery.hasSaveConflict && model.recovery.profile == latest)
        #expect(model.recovery.values["mass"] == (optedOut ? nil : "82"))
        #expect(model.recovery.bedtime == (optedOut ? "" : "22:00"))
        #expect(model.recovery.saveConflictMessage != nil)
        #expect(api.count("saveNutritionRecoveryProfile") == writes)
        await model.saveRecovery()
        #expect(api.count("saveNutritionRecoveryProfile") == writes)

        if change == .optedOutDuringConfirmation {
            // Confirmation for the displayed profile cannot undo a later opt-out.
            try await api.deleteNutritionRecoveryProfile()
            await model.saveRecovery(confirmingConflict: true)
            #expect(model.recovery.hasSaveConflict && model.recovery.profile == nil)
            #expect(api.count("saveNutritionRecoveryProfile") == writes)
        }
        await model.saveRecovery(confirmingConflict: true)
        #expect(api.count("saveNutritionRecoveryProfile") == writes + 1)
        #expect(try await api.nutritionRecoveryProfile() == attempted)
        #expect(model.saved == [.weight] && model.step == .done)
        await awaitRereads(model)
    }

    @Test func partialSuccessKeepsWhatSaved() async throws {
        serve(missing: ["goal", "height", "weight"])
        try await signedIn()
        let model = try model()
        await model.load()
        model.select(.hypertrophy)
        await model.next()
        model.height = "181"
        await model.save()
        await model.loadRecovery()
        model.recovery.values["mass"] = "70"
        api.faults["saveNutritionRecoveryProfile"] = FaultInjection.Rule(.status(500, retryAfter: nil))
        await model.saveRecovery()
        #expect(model.saved == [.goalProfile])
        #expect(api.goalProfilePuts.count == 1)
        #expect(model.recovery.failure != nil)
        #expect(model.step == .recovery)

        api.faults["saveNutritionRecoveryProfile"] = nil
        await model.saveRecovery()
        #expect(api.goalProfilePuts.count == 1)
        #expect(model.saved == [.goalProfile, .weight])
        #expect(model.step == .done)
        await awaitRereads(model)
        #expect(model.done == .partial)
    }

    @Test func versionedUpdateUsesTheOpeningProfileWithoutAnotherRead() async throws {
        serve(missing: ["goal"])
        var stored = Self.stored
        stored.version = "original"
        api.goalProfile = stored
        try await signedIn()
        let model = try model()
        model.select(.cyclingRace)
        await model.load()
        await model.next()

        #expect(api.count("nutritionGoalProfile") == 1)
        #expect(api.goalProfilePutPreconditions == [.ifMatch("original")])
        #expect(api.goalProfilePuts == [stored.applyingGoal(.cyclingRace)])
        #expect(model.profile == api.goalProfile && model.profile?.version != "original")
        #expect(model.step == .done)
        await awaitRereads(model)
    }

    @Test func aConcurrentCreateOnALegacyServerShowsAConflictBeforeWriting() async throws {
        serve(missing: ["goal"])
        api.goalProfilePreconditionsEnabled = false
        try await signedIn()
        let model = try model()
        await model.load()
        #expect(model.profileRead && model.profile == nil)
        model.select(.cyclingRace)
        await model.next()
        model.height = "176"

        api.goalProfile = Self.stored
        await model.save()

        let conflict = try #require(model.profileConflict)
        #expect(conflict.previous == nil && conflict.latest == Self.stored)
        #expect(api.count("nutritionGoalProfile") == 2)
        #expect(api.count("saveNutritionGoalProfile") == 0)
        #expect(api.goalProfile == Self.stored)
    }

    @Test(arguments: [false, true])
    func changedFieldsAreShownBeforeConfirmingWrite(versioned: Bool) async throws {
        serve(missing: ["goal"])
        var original = Self.stored
        if versioned { original.version = "original" }
        api.goalProfile = original
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
        await model.load()
        var newer = original
        newer.raceDate = "2027-05-09"
        newer.hrMax = 192
        if versioned { newer.version = "newer" }
        api.goalProfile = newer
        await model.next()

        let conflict = try #require(model.profileConflict)
        #expect(conflict.previous == original && conflict.latest == newer)
        let words = CoachSetupWords(bundle: model.bundle, locale: model.locale)
        let message = words.conflict(from: model.profile, to: conflict.latest)
        #expect(message.contains("Race day") && message.contains("Maximum heart rate (bpm)"))
        let source = try #require(model.goalChangeSource)
        #expect(words.goalChange(from: source, to: .hypertrophy) == ["Changing your goal will clear your race date."])
        #expect(api.goalProfilePuts.isEmpty)
        #expect(api.count("nutritionGoalProfile") == (versioned ? 1 : 2))
        #expect(!model.canGoNext)

        await model.confirmGoalProfileWrite()
        newer.goal = .hypertrophy
        newer.raceDate = nil
        #expect(api.goalProfilePuts == [newer])
        #expect(api.goalProfilePutPreconditions == (versioned ? [.ifMatch("original"), .ifMatch("newer")] : [.unconditional]))
        #expect(api.count("nutritionGoalProfile") == (versioned ? 1 : 3))
        #expect(model.profileConflict == nil && model.step == .done)
        await awaitRereads(model)
    }

    @Test func review196_3DeletionDoesNotRecreateAndReloadAdoptsAbsence() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
        await model.load()
        api.goalProfile = nil
        await model.next()

        let conflict = try #require(model.profileConflict)
        #expect(conflict.latest == nil)
        #expect(api.count("saveNutritionGoalProfile") == 0)
        await model.reloadGoalProfile()
        #expect(model.profile == nil && model.profileConflict == nil)
        #expect(model.height.isEmpty)
        #expect(model.steps == [.goal, .body([.height]), .done])
        #expect(api.count("saveNutritionGoalProfile") == 0)
    }

    @Test func review196_3ReloadAdoptsLatestGoalAndHeight() async throws {
        serve(missing: ["goal", "height"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
        await model.load()
        var newer = Self.stored
        newer.goal = .cyclingRace
        newer.heightCm = 177
        api.goalProfile = newer
        await model.next()
        #expect(model.profileConflict?.latest == newer)
        #expect(api.count("saveNutritionGoalProfile") == 0)
        newer.heightCm = 178
        api.goalProfile = newer
        await model.reloadGoalProfile()

        #expect(model.profile == newer && model.profileConflict == nil)
        #expect(model.goal == .cyclingRace && model.heightValue == 178)
        #expect(api.count("saveNutritionGoalProfile") == 0)
        await awaitRereads(model)
    }

    @Test(arguments: [false, true])
    func aSecondConflictReportsRemovalAndConfirmationChecksAbsence(versioned: Bool) async throws {
        serve(missing: ["goal"])
        var original = Self.stored
        if versioned { original.version = "original" }
        api.goalProfile = original
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
        await model.load()
        var newer = Self.stored
        newer.hrRest = 52
        if versioned { newer.version = "newer" }
        api.goalProfile = newer
        await model.next()
        #expect(model.profileConflict?.latest == newer)
        api.goalProfile = nil
        await model.confirmGoalProfileWrite()
        let deleted = try #require(model.profileConflict)
        #expect(deleted.previous == newer && deleted.latest == nil)
        #expect(api.goalProfilePuts.isEmpty)
        await model.confirmGoalProfileWrite()
        let conditions: [GoalProfilePrecondition] = versioned ? [.ifMatch("original"), .ifMatch("newer"), .ifAbsent] : [.ifAbsent]
        #expect(api.goalProfilePutPreconditions == conditions)
        #expect(api.goalProfilePuts.count == 1)
        #expect(api.count("nutritionGoalProfile") == (versioned ? 2 : 4))
        #expect(api.goalProfile?.goal == .hypertrophy)
        await awaitRereads(model)
    }

    @Test(arguments: [true, false])
    func conflictWithoutCurrentReloadsAndShowsANoticeWithoutResending(reloadAllowed: Bool) async throws {
        serve(missing: ["goal"])
        var original = Self.stored
        original.version = "original"
        api.goalProfile = original
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
        await model.load()

        var newer = original
        newer.heightCm = 177
        newer.version = "newer"
        api.goalProfile = newer
        api.goalProfileCurrentReadable = false
        if !reloadAllowed { api.faults["nutritionGoalProfile"] = .init(.notFound) }
        await model.next()

        #expect(model.profileRead == reloadAllowed)
        if reloadAllowed {
            #expect(model.profile == newer && model.heightValue == 177)
        } else {
            #expect(!model.canGoNext)
        }
        #expect(model.notice == .profileChangedElsewhere && model.profileConflict == nil)
        #expect(!model.canResolveConflict)
        #expect(api.count("nutritionGoalProfile") == 2)
        #expect(api.goalProfilePutPreconditions == [.ifMatch("original")])
        #expect(api.goalProfilePuts.isEmpty)
        await awaitRereads(model)
    }

    /// Next on the goal step only while the sheet is still the account's that opened it, as Save (review C5).
    @Test func nextWaitsForTheAccountThatOpenedTheSheet() async throws {
        serve(missing: ["goal"])
        api.goalProfile = Self.stored
        try await signedIn()
        let model = try model()
        model.select(.hypertrophy)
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

    @Test func done_196_4_waitsForTheCurrentAccountDay() async throws {
        // Just after midnight in the account's zone, while UTC is still on the previous day.
        clock.set(try #require(ISO8601DateFormatter().date(from: "2026-10-19T10:30:00Z")))
        await onboarding.check()
        // Set the account's zone after onboarding has synced the phone's zone.
        state.user = try await api.patchMe(UserPatch(tz: "Pacific/Kiritimati"))
        let initial = MockCoach.brief(.notSetUp, day: "2026-10-20", stale: false, now: clock.now())
        api.coachBriefOverride = Self.brief(initial, missing: [.birthYear])
        await brief.load(userInitiated: true)
        #expect(brief.accountToday == "2026-10-20")
        let model = try model()
        model.birthYear = 1990
        clock.advance(by: .seconds(1))
        api.coachBriefOverride = MockCoach.brief(.jonas, day: "2026-10-19", stale: false, now: clock.now())
        await model.save()
        await awaitRereads(model)

        #expect(model.step == .done && model.saved == [.birthYear])
        #expect(brief.brief?.day == "2026-10-19" && brief.brief?.stale == false && brief.brief?.fuel != nil)
        #expect(brief.cached?.fetchedAt == clock.now())
        #expect(model.done == .unanswered && model.presentation == nil)

        clock.advance(by: .seconds(1))
        api.coachBriefOverride = MockCoach.brief(.jonas, day: "2026-10-20", stale: false, now: clock.now())
        await brief.load(userInitiated: true, scoresUpdatedAt: clock.now())
        #expect(model.done == .ready && model.presentation != nil)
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
        #expect(model.step == .done)
        await awaitRereads(model)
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
        #expect(model.step == .done)
        await awaitRereads(model)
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
        model.select(.hypertrophy)
        await model.next()
        model.height = "180"
        #expect(model.canSave)
        await model.save()
        await awaitRereads(model)
        #expect(model.step == .recovery)
        await model.loadRecovery()
        #expect(model.recovery.values["mass"] == "78.2")
        clock.advance(by: .seconds(1))
        await model.saveRecovery()
        await awaitRereads(model)
        #expect(model.done == .ready)
        #expect(brief.brief?.fuel != nil)
        #expect(brief.setupEntry == nil)
    }
}
