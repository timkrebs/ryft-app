#if DEBUG
import Auth
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLiveProfileTests {
    /// About you: the units row, the weight shown and the weight saved agree. Weight is kilograms in every locale, so an
    /// imperial phone (en_US) reads "Metric", never "Imperial" next to "78.2 kg".
    @Test(arguments: ["en_US", "en_GB", "de_DE"])
    func aboutYouUnitsMatchTheKilogramWeight(_ identifier: String) throws {
        let locale = Locale(identifier: identifier)
        let units = DirectionLiveAboutYou.units(locale: locale)
        #expect(units != String(localized: "profile_imperial", table: "Direction", locale: locale))
        #expect(units.hasPrefix(String(localized: "metric", table: "Direction", locale: locale)))
        let baseline = OnboardingCoordinator.AboutYouBaseline(birthYear: 1998, sex: nil, weightKg: 78.2)
        let shown = DirectionLiveAboutYou.Draft(baseline: baseline).weight(locale: locale)
        #expect(BodyWeight.parse(shown, locale: locale) == 78.2, "the shown value is what gets saved, in kg")
    }

    @Test func debugImportResumesOnlyForTheOwningAccount() async throws {
        let rig = DirectionProfileTestRig(flags: [.designDirection: true, .trainImport: true])
        let importer = rig.screens.importer
        let open = try #require(rig.input().live?.debugImport?.run)
        let account = try #require(importer.uploader.currentAccount)
        importer.uploader.gate = { _ in .gate(.consentRequired) }
        let plan = ImportUploadPlan(sessions: ImportUploadHarness.sessions(1))
        try #require(await importer.uploader.start(plan, account: account, source: .alphaProgression,
                                                  zone: ImportBuildFixture.berlin, duplicatesChecked: true))
        await importer.uploader.resume()
        try #require(importer.showsResumeRow)
        open()
        let resumed = try #require(importer.flow)
        #expect(resumed.step == .result && !resumed.blockedByRunningJob)
        resumed.close()
        try await rig.switchToB()
        open()
        #expect(importer.flow == nil && !importer.showsUnavailable)
    }

    @Test func absentBodyValuesStayMissing() async throws {
        let rig = DirectionProfileTestRig()
        // The device's own zone: with another one, onboarding's check PATCHes `tz`, and the mock answers that PATCH on top
        // of `MockData.user` (birth year, weight, a learned sleep need), not this user. A UTC runner failed so (run 49656162830).
        let user = User(id: rig.session.user.id, name: "Account A", tz: TimeZone.current.identifier, maxHr: 190,
                        sleepBaseMin: 460, servesBodyFields: true)
        rig.api.meAnswer = user
        await rig.ready()
        let input = rig.input()
        let live = try #require(input.live)
        #expect(input.data.birthYear == nil && input.data.weight == nil)
        #expect(live.body.first { $0.id == "weight" }?.value == String(localized: "Not set", locale: rig.locale))
        #expect(live.baselines.first { $0.id == "sleepNeed" }?.detail == String(localized: "Default"))
        #expect(input.data.sleepNeed == 460)
    }

    @Test func sexAndWeightStayOnDeviceWithoutNamedConsent() async throws {
        let rig = DirectionProfileTestRig()
        rig.api.enforcesConsent = true
        await rig.ready()
        try #require(rig.state.user?.servesBodyFields == true)
        #expect(!rig.env.consent.coversBodyDetails(of: rig.state.user))
        let rows = try #require(rig.input().live?.body)
        let sex = try #require(rows.first { $0.id == "sex" }?.save)
        let weight = try #require(rows.first { $0.id == "weight" }?.save)
        #expect(await sex("female") == nil)
        #expect(await weight("72.5") == nil)
        #expect(rig.screens.bodySettings.holdsBodyDetails)
        #expect(rig.input().data.weight == 72.5)
        #expect(rig.api.mePatches.isEmpty)
    }

    @Test func confirmedWeightChangeUsesTheExistingRecompute() async throws {
        let rig = DirectionProfileTestRig()
        let policyVersion = "2026-11-28"
        let grantedAt = rig.clock.now()
        rig.api.remoteConfig.privacyPolicyVersion = policyVersion
        rig.api.accountConsent = Consent(policyVersion: policyVersion, grantedAt: grantedAt)
        await rig.ready()
        rig.env.consent.consented(to: policyVersion, at: grantedAt, settled: true, list: ConsentState.bodyDetailsList, grant: grantedAt)
        try #require(rig.env.consent.coversBodyDetails(of: rig.state.user))
        // Recompute returns immediately, so this test doesn't wait for the score polling clock.
        rig.api.faults["recompute"] = .init(.status(429, retryAfter: nil))
        let save = try #require(rig.input().live?.body.first { $0.id == "weight" }?.save)
        #expect(await save("73.5") == nil)
        try #require(await eventually { rig.api.count("recompute") == 1 })
        #expect(rig.api.mePatches.count == 1 && rig.state.user?.weightKg == 73.5)
    }

    @Test func wakeTimeAndWindDownUseTheSavedSleepSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let wake = try #require(rig.input().live?.schedule.first { $0.id == "wakeWeekdays" }?.save)
        #expect(await wake("405") == nil)
        #expect(rig.screens.bedtime.schedule?.wake.prefix(5).allSatisfy { $0 == "06:45" } == true)
        let reminder = try #require(rig.input().live?.schedule.first { $0.id == "windDown" }?.save)
        #expect(await reminder("45") == nil)
        #expect(rig.screens.bedtime.schedule?.reminderOn == true && rig.screens.bedtime.schedule?.windDownMin == 45)
        #expect(rig.api.count("patchMe") == 0)
    }

    @Test func aNewAccountGetsFreshInputAndOldEditorsCannotWrite() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let previous = rig.input()
        let save = try #require(previous.live?.timeZone.save)
        let account = try #require(rig.auth.accountID)
        #expect(previous.data.email == "a@example.test" && previous.data.weight == 72)
        try await rig.switchToB()
        let next = rig.input()
        #expect(next.data.email == "b@example.test" && next.data.weight == 58)
        #expect(next.data.name == "Account B" && next.data.timeZone == "Europe/Lisbon")
        #expect(rig.auth.accountID != account)
        _ = await save("America/Los_Angeles")
        previous.preferences.wrappedValue.anonymousUsage = true
        #expect(rig.api.count("patchMe") == 0)
        #expect(!rig.input().settings.anonymousUsage)
    }

    @Test(arguments: [false, true])
    func privacyControlsRemainAvailableWithRemoteFlagsMissingOrOff(explicitOff: Bool) async throws {
        let flags = explicitOff ? Dictionary(uniqueKeysWithValues: FeatureFlag.allCases.map { ($0, false) }) : [:]
        let rig = DirectionProfileTestRig(flags: flags)
        await rig.ready()
        rig.env.analytics.setOptIn(true)
        let prompts = ProfilePrompts()
        let input = rig.input(prompts: prompts)
        let privacy = try #require(input.live?.privacy)
        #expect(!privacy.withdraw.disabled && !privacy.delete.disabled)
        privacy.withdraw.run()
        #expect(prompts.showWithdrawConfirm)
        privacy.delete.run()
        #expect(prompts.deleteConfirmation == AccountBinding(rig.env))
        input.preferences.wrappedValue.anonymousUsage = false
        #expect(rig.env.analytics.optIn == .optedOut)
    }

    @Test func anUnchangedPreferenceSendsNothingAndOneGoalSendsOnePatch() async throws {
        let rig = DirectionProfileTestRig(flags: [.sleepPlanner: true])
        await rig.ready()
        let planner = rig.screens.bedtime
        let schedule = planner.schedule
        let draft = planner.draft
        let numerals = rig.env.settings.heroNumerals
        try #require(rig.env.analytics.optIn == nil && rig.env.crashReporting.answer == nil)
        let preferences = rig.input().preferences
        let first = preferences.wrappedValue
        preferences.wrappedValue = first
        await Task.yield()
        #expect(rig.api.count("patchMe") == 0 && rig.api.count("patchNotifications") == 0)
        preferences.wrappedValue.goal = .strength
        try #require(await eventually { rig.state.user?.goal == .strength && !rig.screens.profileAccountSettings.isSaving })
        #expect(rig.api.count("patchMe") == 1 && rig.api.count("patchNotifications") == 0)
        let patch = try #require(rig.api.mePatches.first)
        #expect(patch.goal == .some(.strength) && patch.tz == nil && !patch.carriesBodyDetails)
        preferences.wrappedValue.goal = .strength
        await Task.yield()
        #expect(rig.api.count("patchMe") == 1)
        #expect(rig.env.analytics.optIn == nil && rig.env.crashReporting.answer == nil)
        #expect(rig.env.settings.heroNumerals == numerals)
        #expect(planner.schedule == schedule && planner.draft == draft)
    }

    @Test func twoRapidGoalEditsDisableTheRowsOnTheFirstTap() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let goals = try #require(rig.input().live)
        goals.selectGoal(DirectionProfileGoal.strength.rawValue)
        #expect(rig.input().live?.goalSaving == true)
        goals.selectGoal(DirectionProfileGoal.endurance.rawValue)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.strength.rawValue)
        try #require(await eventually { rig.state.user?.goal == .strength && rig.input().live?.goalSaving == false })
        #expect(rig.api.mePatches.map(\.goal) == [.some(.strength)])
    }

    @Test func goalDetailSkipClearsTheLegacyBodyCompositionGoal() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .bodyComposition
        user.servesGoalDetail = true
        user.focusMetrics = []
        rig.api.meAnswer = user
        await rig.ready()
        let page = try #require(rig.input().live)
        let ids = DirectionProfileGoal.prototypeChoices.map(\.rawValue) + [DirectionProfileGoal.bodyComposition.rawValue, "clear"]
        #expect(page.goals.map(\.id) == ids)
        #expect(page.goalSelection == DirectionProfileGoal.bodyComposition.rawValue)
        page.selectGoal("clear")
        #expect(rig.input().live?.goalSelection == "clear")
        #expect(rig.state.user?.goal == .bodyComposition)
        try #require(await eventually { !rig.screens.profileAccountSettings.isSaving })
        let patches = rig.api.mePatches
        try #require(patches.count == 1)
        #expect(try DirectionPackageRContractTests.body(patches[0]) == #"{"goal_detail":null}"#)
        #expect(rig.state.user?.goal == nil && rig.state.user?.goalDetail == nil && rig.state.user?.focusMetrics == [])
        #expect(rig.input().live?.goalSelection == "clear")
    }

    @Test func goalDetailDraftRemainsSelectedDuringSaveAndAfterFailure() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "health"
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        let page = try #require(rig.input().live)
        page.selectGoal(DirectionProfileGoal.sleep.rawValue)
        #expect(rig.input().live?.goalSaving == true)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.sleep.rawValue)
        try #require(await eventually { rig.screens.profileAccountSettings.goalFailure != nil })
        #expect(rig.state.user?.goalDetail == "health")
        let failed = try #require(rig.input().live)
        #expect(failed.goalSelection == DirectionProfileGoal.sleep.rawValue)

        rig.api.faults["patchMe"] = nil
        let retry = try #require(failed.retryGoal)
        retry.run()
        try #require(await eventually { !rig.screens.profileAccountSettings.isSaving })
        #expect(rig.state.user?.goalDetail == "sleep_recovery")
        #expect(rig.screens.profileAccountSettings.goalFailure == nil)
    }

    @Test func unknownGoalDetailHasNoSelection() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .health
        user.goalDetail = "future_goal"
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        #expect(rig.input().live?.goalSelection == nil)
        #expect(rig.input().live?.goals.count == 6)
    }

    @Test(arguments: [false, true])
    func goalPatchWinsOverAnOverlappingOldReadInEitherResponseOrder(getFirst: Bool) async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.goal = .performance
        user.goalDetail = "event"
        user.focusMetrics = ["hrv", "rhr", "sleep"]
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let heldPatch = Gate(), heldGet = Gate()
        defer {
            Task {
                await heldPatch.open()
                await heldGet.open()
            }
        }
        let patchArrived = DoneFlag(), getArrived = DoneFlag()
        rig.api.beforePatchMe = {
            await MainActor.run { patchArrived.on = true }
            await heldPatch.wait()
        }
        let patch = Task { try await rig.state.patchUser(UserPatch(goalDetail: .some("strength"))) }
        try #require(await eventually { patchArrived.on })
        rig.clock.advance(by: .seconds(1))

        // The PATCH answer is held. Make the overlapping GET return the goal from before the write.
        var oldRead = user
        oldRead.birthYear = 1985
        rig.api.meAnswer = oldRead
        rig.api.beforeMe = {
            await MainActor.run { getArrived.on = true }
            await heldGet.wait()
        }
        let read = Task { try await rig.state.repository.refreshUser(mode: .latest) }
        try #require(await eventually { getArrived.on })
        var saved = oldRead
        saved.goal = .strength
        saved.goalDetail = "strength"
        saved.focusMetrics = ["hrv", "sleep"]
        rig.api.meAnswer = saved
        rig.api.beforeMe = nil
        rig.clock.advance(by: .seconds(1))
        if getFirst {
            await heldGet.open()
            try await read.value
            #expect(rig.state.user?.goalDetail == "event")
            await heldPatch.open()
            #expect(try await patch.value)
            #expect(rig.state.user?.birthYear == 1985)
        } else {
            await heldPatch.open()
            #expect(try await patch.value)
            #expect(rig.state.user?.goalDetail == "strength")
            await heldGet.open()
            try await read.value
        }
        #expect(rig.state.user?.goal == .strength && rig.state.user?.goalDetail == "strength")
        #expect(rig.state.user?.focusMetrics == ["hrv", "sleep"])
    }

    @Test func aNonCurrentLegacyPatchAnswerClearsTheBodyFieldsCapability() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let repository = rig.state.repository
        let previous = repository.userChange()
        try await rig.switchToB()
        try await repository.refreshUser(mode: .latest)
        try #require(!repository.isCurrent(previous) && repository.takesBodyFields)
        let currentID = try #require(rig.state.user?.id)
        var legacy = MockData.user
        legacy.servesBodyFields = false
        let result = await repository.store(user: legacy, asOf: previous).committed()
        #expect(result.dropped)
        #expect(!repository.takesBodyFields)
        #expect(rig.state.user?.id == currentID && rig.state.user?.servesBodyFields == true)
    }

    @Test func aLateGoalAnswerNeverReplacesTheNextAccountsGoalOrFocus() async throws {
        let rig = DirectionProfileTestRig()
        var user = MockData.user
        user.servesGoalDetail = true
        rig.api.meAnswer = user
        await rig.ready()
        let held = Gate()
        defer { Task { await held.open() } }
        let arrived = DoneFlag()
        rig.api.beforePatchMe = {
            await MainActor.run { arrived.on = true }
            await held.wait()
        }
        let previous = try #require(rig.input().live)
        let patch = Task { try await rig.state.patchUser(UserPatch(goalDetail: .some("sleep_recovery"))) }
        try #require(await eventually { arrived.on })
        try await rig.switchToB(goalDetail: "health", focusMetrics: ["rhr", "hrv", "spo2"])
        await held.open()
        #expect(try await !patch.value)
        previous.selectGoal(DirectionProfileGoal.event.rawValue)
        #expect(!rig.screens.profileAccountSettings.isSaving && rig.api.mePatches.count == 1)
        #expect(rig.input().live?.goalSelection == DirectionProfileGoal.healthy.rawValue)
        let day = DirectionLiveMeasurementTests.reads(rig.state)
        rig.state.today = DayDetail(score: DailyScore(day: day.key, hrvMs: 65, rhr: 49), sleep: nil, workouts: [])
        let focus = try #require(DirectionLiveMeasurements.focus(user: rig.state.user, health: day.health, locale: rig.locale))
        #expect(focus.metric == .rhr && focus.reading.value == "49" && focus.basedOnGoals)
    }

    @Test func preferencesCannotWriteNotificationCategoriesOrSchedule() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true, .sleepPlanner: true])
        rig.notifier.status = .authorized
        await rig.ready()
        let planner = rig.screens.bedtime
        let schedule = planner.schedule
        let binding = rig.input().preferences
        var changes = binding.wrappedValue
        changes.morning.toggle()
        changes.workout.toggle()
        changes.newData.toggle()
        changes.wake = (changes.wake + 60) % 1440
        changes.windDown.toggle()
        binding.wrappedValue = changes
        await Task.yield()
        #expect(planner.schedule == schedule)
        #expect(rig.api.count("patchNotifications") == 0)
    }

    @Test func aFailedGoalKeepsTheChoiceAndCanRetry() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        rig.api.faults["patchMe"] = .init(.status(429, retryAfter: nil))
        rig.input().preferences.wrappedValue.goal = .strength
        try #require(await eventually { rig.screens.profileAccountSettings.goalFailure != nil })
        let input = rig.input()
        #expect(input.settings.goal == .strength && rig.state.user?.goal != .strength)
        #expect(input.live?.goalFailure == SettingsWriteFailure.busy.saveMessage)
        rig.api.faults["patchMe"] = nil
        let retry = try #require(input.live?.retryGoal)
        retry.run()
        try #require(await eventually { rig.state.user?.goal == .strength && rig.screens.profileAccountSettings.goalFailure == nil })
        #expect(rig.api.count("patchMe") == 2)
    }

    @Test func aFailedNotificationChoiceStaysVisibleAndRetriesTheOriginalField() async throws {
        let rig = DirectionProfileTestRig(flags: [.pushEnabled: true])
        await rig.ready()
        let initial = rig.input().settings
        let categories = try #require(rig.input().live?.notifications.categories)
        let morning = try #require(categories.first { $0.id == NotificationCategory.morningScore.rawValue }?.isOn)
        let workout = try #require(categories.first { $0.id == NotificationCategory.sessionScored.rawValue }?.isOn)
        rig.api.faults["patchNotifications"] = .init(.status(429, retryAfter: nil))
        morning.wrappedValue = !initial.morning
        try #require(await eventually { rig.screens.profileNotifications.draftFailure != nil })
        #expect(rig.input().settings.morning != initial.morning)
        #expect(rig.input().settings.workout == initial.workout)
        #expect(rig.input().live?.notifications.failure == SettingsWriteFailure.busy.saveMessage)
        rig.api.faults["patchNotifications"] = nil
        workout.wrappedValue = !initial.workout
        try #require(await eventually { rig.api.count("patchNotifications") == 2 && !rig.screens.profileNotifications.saving })
        #expect(rig.input().settings.morning != initial.morning && rig.api.prefs.isOn(.morningScore) == initial.morning)
        let retry = try #require(rig.input().live?.notifications.retry)
        retry.run()
        try #require(await eventually { rig.api.count("patchNotifications") == 3 && !rig.screens.profileNotifications.saving })
        #expect(!rig.screens.profileNotifications.canRetry)
        #expect(rig.api.prefs.isOn(.morningScore) != initial.morning && rig.api.prefs.isOn(.sessionScored) != initial.workout)

        let quietHours = try #require(rig.input().live?.notifications.edits.first { $0.id == "quietHours" }?.save)
        rig.api.faults["patchNotifications"] = .init(.status(429, retryAfter: nil))
        #expect(await quietHours("on") == SettingsWriteFailure.busy.saveMessage)
        #expect(rig.screens.profileNotifications.quietHoursOn && rig.api.prefs.quietHours == nil)
        rig.api.faults["patchNotifications"] = nil
        #expect(await quietHours("on") == nil)
        #expect(rig.api.prefs.quietHours == NotificationSettingsViewModel.defaultQuietHours && rig.api.count("patchNotifications") == 5)
    }
}

@MainActor
final class DirectionProfileTestRig {
    let api = MockPlatformAPI()
    let clock = TestClock(now: MockData.today)
    let locale = Locale(identifier: "en")
    let defaults: UserDefaults
    let store = TrainStore(inMemory: true)
    let notifier = MockNotifier()
    let session = Session.preview(id: MockData.user.id, email: "a@example.test")
    let client: MockAuthClient
    let auth: AuthService
    let env: AppEnvironment
    let state: AppState
    let screens: ScreenModels
    let train: TrainCoordinator

    init(flags: [FeatureFlag: Bool] = [:], analyticsSink: AnalyticsSink = NoopAnalyticsSink(), welcomeOpen: Bool = false) {
        guard let defaults = UserDefaults(suiteName: "ryft.test.direction.profile.\(UUID().uuidString)") else {
            preconditionFailure("Could not create the Direction profile defaults suite")
        }
        self.defaults = defaults
        client = MockAuthClient(session: session)
        auth = Self.auth(client: client, api: api, store: store, clock: clock, defaults: defaults)
        env = .test(api: api, clock: clock, notifier: notifier, auth: auth, flags: flags, analyticsSink: analyticsSink,
                    persistence: store, defaults: defaults)
        env.settings.healthIntroDeclined = true
        state = AppState(env: env)
        let sync = SyncService(env: env)
        let coordinator = SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: clock)
        train = TrainCoordinator(sync: TrainPreview.sync, library: TrainPreview.library, liveActivities: false)
        let status = APIStatus()
        screens = ScreenModels(state: state, sync: sync, coordinator: coordinator, store: store,
                               library: TrainPreview.library, apiStatus: status, train: train)
        state.bindAccountHooks(auth, apiStatus: status)
        if !welcomeOpen {
            env.settings.closeDirectionWelcome(account: "demo")
            env.settings.closeDirectionWelcome(account: session.user.id.uuidString)
            let accountWillChange = auth.onAccountWillChange
            auth.onAccountWillChange = { [settings = env.settings] from, to, reason in
                if let to { settings.closeDirectionWelcome(account: to) }
                accountWillChange?(from, to, reason)
            }
        }
        auth.beforeSignOut = { [push = screens.push] in await push.signOut() }
        var user = MockData.user
        user.email = session.user.email
        user.weightKg = 72
        user.weightSource = .manual
        api.meAnswer = user
    }

    static func auth(client: MockAuthClient, api: MockPlatformAPI, store: TrainStore,
                     clock: TestClock, defaults: UserDefaults) -> AuthService {
        AuthService(client: client, settings: Settings(defaults: defaults), defaults: defaults,
                    wipeLocalData: { store.wipe($0) },
                    launchNotificationStep: { _ in }, deleteRemoteAccount: { try await api.deleteMe() },
                    now: { clock.now() }, authEntry: .social, restoreClock: clock)
    }

    func ready() async {
        screens.onboarding.reachedTabs()
        await screens.onboarding.check(force: true)
    }

    func input(prompts: ProfilePrompts? = nil) -> DirectionProfileInput {
        DirectionLiveProfile(state: state, screens: screens, locale: locale)
            .input(prompts: prompts ?? ProfilePrompts(), appIcons: DirectionAppIconPicker(client: DirectionMemoryAppIcons()), policy: {}, signInMethods: {})
    }

    func switchToB(goalDetail: String? = nil, focusMetrics: [String]? = nil) async throws {
        let next = Session.preview(id: UUID(), email: "b@example.test")
        let user = User(id: next.user.id, name: "Account B", email: next.user.email, provider: "apple", tz: "Europe/Lisbon",
                        maxHr: 180, sleepBaseMin: 420, goal: goalDetail == nil ? nil : .health, weightKg: 58, servesBodyFields: true,
                        goalDetail: goalDetail, focusMetrics: focusMetrics, servesGoalDetail: goalDetail != nil)
        api.meAnswer = user
        let previous = auth.accountID
        client.signInSession = next
        await auth.signInWithApple(idToken: "test", nonce: "test", fullName: nil, directionEntry: true)
        try #require(auth.accountID == next.user.id.uuidString, Comment(rawValue: auth.errorMessage ?? "Account B was not published"))
        state.accountChanged(from: previous)
        screens.onboarding.switchAccount(auth.accountID)
        state.user = user
    }

    func root(at route: DirectionProfileRoute, locale: Locale? = nil) -> some View {
        DirectionLiveTabs()
            .environment(\.directionProfileEntry, .path([route]))
            .directionPresented()
            .environment(\.locale, locale ?? self.locale)
            .environment(\.appEnvironment, env)
            .environment(screens)
            .environment(env.settings)
            .environment(auth)
            .environment(state)
            .environment(train)
            .environment(env.connectivityMonitor)
    }
}
#endif
