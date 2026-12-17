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
                    wipeLocalData: { store.wipe(parkingActivitiesOf: $0.parking, at: clock.now()) },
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

    func switchToB() async throws {
        let next = Session.preview(id: UUID(), email: "b@example.test")
        let user = User(id: next.user.id, name: "Account B", email: next.user.email, provider: "apple", tz: "Europe/Lisbon",
                        maxHr: 180, sleepBaseMin: 420, weightKg: 58, servesBodyFields: true)
        api.meAnswer = user
        let previous = auth.accountID
        client.emit(.signedIn, next)
        try #require(await eventually { auth.accountID == next.user.id.uuidString })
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
