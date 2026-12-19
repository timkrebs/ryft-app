import Foundation
import Testing
@testable import Ryft

@MainActor
struct BetaScopeTests {
    @Test func coachEntryPointsGoneWithTheFlagOff() async throws {
        let api = MockPlatformAPI(flags: ["today.recommendation": true])
        api.coachBriefScenario = .notSetUp
        let env = AppEnvironment.test(api: api, demo: true)
        let flags = try #require(env.flags as? StaticFlags)
        let registrar = PushRegistrar(env: env)
        let brief = CoachBriefModel(env: env)
        let status = AthleteStatusStore(env: env)
        for enabled in [false, true] {
            if enabled { flags.overrides[.todayRecommendation] = true }
            await brief.load(userInitiated: true)
            #expect((brief.presentation(strainSoFar: nil, locale: .current)?.why != nil) == enabled)
            for section: CoachWhySection in [.training, .recovery, .fuel] {
                #expect((brief.row(section, locale: .current, structureV2: true, displayedDay: brief.accountToday) != nil) == enabled)
            }
            #expect((brief.setupEntry == .setup) == enabled)
            #expect(status.enabled == enabled)
            #expect(registrar.allowsCategory(NotificationCategory.coachGuardrail.rawValue) == enabled)
        }
    }

    @Test func diaryPhotoAndPilotUseTheirOwnGates() throws {
        let env = AppEnvironment.test()
        let flags = try #require(env.flags as? StaticFlags)
        #expect(!env.showsNutritionEntry && !env.showsNutritionTab && !env.mealPhotoEnabled)
        flags.overrides[.nutritionRecognition] = true
        #expect(!env.mealPhotoEnabled)
        flags.overrides[.nutritionDiaryEnabled] = true
        #expect(env.showsNutritionEntry && env.showsNutritionTab && env.mealPhotoEnabled)
        #expect(!FeatureRoute.pilot.isAvailable(in: flags))
        flags.overrides = [.nutritionEnabled: true]
        #expect(flags.nutritionAccess == .full && env.showsNutritionEntry && !env.mealPhotoEnabled)
        flags.overrides = [.hydrationEnabled: true]
        #expect(env.showsNutritionTab && !env.showsNutritionEntry)
    }

    @Test func addSleepFallsBackOnlyWhenAManualNightIsOffered() throws {
        let flags = StaticFlags()
        func resolve(checkin: Bool) -> QuickLogSleepRoute? {
            QuickLogSleepRoute.resolve(structureV2: flags.newest(.structureV2), checkinEnabled: flags.newest(.recoveryCheckin),
                                       checkinOffered: checkin, manualOffered: flags.newest(.activitiesManual))
        }
        #expect(resolve(checkin: true) == .checkin)
        #expect(resolve(checkin: false) == nil)
        #expect(!QuickLogRoute.available(nutrition: false, train: true, myDay: true, canAddActivity: false,
                                         journal: true, sleep: resolve(checkin: false)).contains(.sleep))
        flags.overrides[.activitiesManual] = true
        #expect(resolve(checkin: false) == .manual)
        #expect(resolve(checkin: true) == .checkin)
    }

    @Test(arguments: ["https://ryftlab.de/h/", "ryft://h/"])
    func aDisabledStickerClosesQuickLogAndSelectsToday(prefix: String) async throws {
        let state = AppState(env: .test())
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                                    insights: InsightsViewModel(state: state))
        let id = UUID()
        let url = try #require(URL(string: prefix + id.uuidString))
        state.selectedTab = .sleep
        state.showsQuickLog = true
        #expect(await router.open(url))
        #expect(state.selectedTab == .today && !state.showsQuickLog && state.quickLogDestination == nil)
        let parsed = try #require(AppRoute(url: url))
        #expect(parsed.available(hydration: true) == .hydrationTag(id))
    }

    @Test func ordinaryTodayKeepsQuickLogAndTheTodayStack() async {
        let state = AppState(env: .test())
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                                    insights: InsightsViewModel(state: state))
        router.holdsProfile = { true }
        state.showsProfile = true
        state.showsQuickLog = true
        state.selectedTab = .sleep
        let stack = state.tabStackIDs[.today]
        await router.open(.today)
        #expect(state.selectedTab == .today && state.showsQuickLog && state.tabStackIDs[.today] == stack)
        await router.open(.hydrationTag(UUID()))
        #expect(!state.showsQuickLog && state.showsProfile && state.tabStackIDs[.today] != stack)
    }

    /// Signed out, the flags are the compiled defaults, not the account's: a sticker waits as it came (its flag is
    /// checked once it opens for the account), and nothing navigates.
    @Test(arguments: [false, true])
    func aStickerScannedSignedOutWaitsForTheAccountsFlag(enabled: Bool) async throws {
        let clock = TestClock(now: MockData.today)
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.pending-sticker.\(UUID().uuidString)"))
        let persistence = TrainStore(inMemory: true)
        let flags = FlagStore(store: persistence, defaults: defaults)
        let api = MockPlatformAPI()
        let auth = AuthService.preview(signedIn: false)
        let env = AppEnvironment(settings: Settings(defaults: defaults), health: MockHealthStore(), liveAPI: api, demoAPI: api,
                                 auth: auth, persistence: persistence, clock: clock, notifier: MockNotifier(), flags: flags,
                                 connectivity: .preview(online: false), defaults: defaults, demoOverride: false)
        env.hydrationGate = { _ in nil } // Test rollout with consent open, as in AppEnvironment.test.
        let state = AppState(env: env)
        let scan = HydrationScanCoordinator(state: state, store: HydrationStore(env: env))
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: persistence),
                                    insights: InsightsViewModel(state: state), hydration: scan)
        state.selectedTab = .sleep
        let id = UUID()
        await router.open(.hydrationTag(id))
        try #require(await auth.logIn(email: "tim@example.com", password: "secret"))
        flags.switchAccount("previous-account")
        flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: !enabled], evaluatedAt: clock.now(), ttlSec: 3600),
                    fetchedAt: clock.now())
        router.openPending()
        #expect(router.pending == .hydrationTag(id) && scan.presented == nil)
        flags.switchAccount(auth.accountID)
        router.openPending()
        #expect(router.pending == .hydrationTag(id) && state.selectedTab == .sleep && scan.presented == nil)
        flags.apply(RemoteConfig(flags: [FeatureFlag.hydrationEnabled.rawValue: enabled], evaluatedAt: clock.now(), ttlSec: 3600),
                    fetchedAt: clock.now())
        try #require(await eventually { router.pending == nil })
        if enabled {
            #expect(await eventually { scan.presented == .setup(tagID: id, restoreRevision: nil) })
        } else {
            #expect(state.selectedTab == .today && scan.presented == nil)
        }
    }

    @Test func optionalRequestsSeeAPendingRollbackBeforeScreensApplyIt() throws {
        let store = TrainStore(inMemory: true)
        let defaults = try #require(UserDefaults(suiteName: "ryft.beta.\(UUID().uuidString)"))
        let flags = FlagStore(store: store, defaults: defaults)
        let now = TestClock().now()
        let routes: [(String, FeatureFlag)] = [
            ("/v1/train/import", .trainImport), ("/v1/me/plus/token", .plusEnabled),
            ("/v1/coach/brief?day=2026-12-10", .todayRecommendation), ("/v1/hydration/changes", .hydrationEnabled),
            ("/v1/nutrition/meals", .nutritionDiaryEnabled), ("/v1/nutrition/glucose", .nutritionEnabled),
        ]
        let allOn = Dictionary(uniqueKeysWithValues: routes.map { ($0.1.rawValue, true) })
        for (path, _) in routes { #expect(try #require(FeatureRoute(path: path)).isAvailable(in: flags) == false) }
        flags.apply(RemoteConfig(flags: allOn, evaluatedAt: now, ttlSec: 3600), fetchedAt: now)
        for (path, _) in routes { #expect(try #require(FeatureRoute(path: path)).isAvailable(in: flags)) }
        flags.apply(RemoteConfig(flags: [:], evaluatedAt: now, ttlSec: 3600), fetchedAt: now)
        for (path, flag) in routes {
            #expect(flags.isOn(flag))
            #expect(try #require(FeatureRoute(path: path)).isAvailable(in: flags) == false)
        }
        #expect(FeatureRoute(path: "/v1/me") == nil)
    }

    @Test func nutritionPilotEntryPointsGoneWithTheFlagOff() throws {
        let env = AppEnvironment.test()
        let flags = try #require(env.flags as? StaticFlags)
        for enabled in [false, true] {
            if enabled { flags.overrides[.nutritionEnabled] = true }
            var facts = ProfileRowFacts(journalLive: true)
            facts.isSignedIn = true
            let rows = ProfilePage.sections(.privacyAndData, facts).flatMap(\.rows)
            #expect(rows.contains(.nutritionPrivacy))
            #expect(ProfileRoute.nutritionPrivacy.isAvailable(in: flags))
            #expect(env.showsNutritionEntry == enabled)
            #expect(FeatureRoute.pilot.isAvailable(in: flags) == enabled)
        }
    }

    @Test func nutritionPrivacyOffersRemovalWithOnlyDiaryAccess() {
        let env = AppEnvironment.test(flags: [.nutritionDiaryEnabled: true])
        let editor = NutritionGoalEditorModel(env: env, timezone: "UTC", removalOnly: true)
        #expect(!editor.hasProfileAccess && !editor.canSubmit && editor.canConfirmUnconditionalRemoval)
        #expect(ProfilePage.sections(.privacyAndData, .init(isSignedIn: true)).flatMap(\.rows).contains(.nutritionPrivacy))
        #expect(!ProfilePage.sections(.privacyAndData, .init(isSignedIn: false)).flatMap(\.rows).contains(.nutritionPrivacy))
    }

    @Test func photoMealLogEntryPointsGoneWithTheFlagOff() throws {
        let rig = try PlusRig(kit: MockStoreKitClient())
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides[.nutritionDiaryEnabled] = true
        flags.overrides.removeValue(forKey: .nutritionRecognition)
        var user = rig.user(plus: nil)
        user.birthYear = 1990
        user.aiConsents = ["meal_photo": .init(choice: .granted, policyVersion: nil, decidedAt: nil, revision: "test")]
        flags.plus = PlusConfig(productIds: rig.config.productIds, subscriptionGroupId: rig.config.subscriptionGroupId,
                                features: ["nutrition.photo": false])
        let introduction = PlusIntroduction(env: rig.env, store: rig.store)
        let entry = MealPhotoPickerPresentation()
        for enabled in [false, true] {
            if enabled { flags.overrides[.nutritionRecognition] = true }
            #expect(entry.availability(env: rig.env, user: user, introduction: introduction) == (enabled ? .ready : .hidden))
            #expect(FeatureRoute.photo.isAvailable(in: flags) == enabled)
        }
    }

    @Test func plusEntryPointsGoneWithTheFlagOff() throws {
        let rig = try PlusRig(kit: MockStoreKitClient(), purchaseEnabled: false)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides.removeValue(forKey: .plusEnabled)
        rig.seed(rig.active)
        for enabled in [false, true] {
            if enabled { flags.overrides[.plusEnabled] = true }
            let on = flags.newest(.plusEnabled)
            #expect(ProfileRoute.plus.isAvailable(in: flags) == enabled)
            #expect(PlusProfilePresentation.showsSlot(state: rig.store.state, canPresentOffer: false, canRestore: false,
                                                      isSignedIn: true, isDemo: false, plusEnabled: on) == enabled)
            #expect(PlusProfilePresentation.showsDeletionNote(plusEnabled: on, state: rig.store.state, isDemo: false))
            #expect(PlusProfilePresentation.showsDeletionNote(plusEnabled: on, state: .none, isDemo: false) == enabled)
            #expect(PlusProfilePresentation.showsDeletionNote(plusEnabled: on, state: rig.store.state, isDemo: true))
        }
    }

    @Test func diaryEntryPointsGoneWithTheFlagOff() throws {
        let env = AppEnvironment.test()
        let flags = try #require(env.flags as? StaticFlags)
        for enabled in [false, true] {
            if enabled { flags.overrides[.nutritionDiaryEnabled] = true }
            let rows = QuickLogRoute.available(nutrition: env.showsNutritionEntry, train: true, myDay: true,
                                               canAddActivity: false, journal: true, sleep: nil)
            #expect(rows.contains(.meal) == enabled)
            #expect(rows.contains(.barcode) == enabled)
            #expect(AppTab.tabs(structureV2: true, nutrition: env.showsNutritionTab).contains(.nutrition) == enabled)
        }
    }

    @Test func hydrationEntryPointsGoneWithTheFlagOff() async throws {
        let health = HealthKitHydrationSyncTests.Health()
        let rig = HydrationRig(online: false, healthStore: health)
        let sync = try #require(rig.healthSync)
        let flags = try #require(rig.env.flags as? StaticFlags)
        flags.overrides.removeValue(forKey: .hydrationEnabled)
        let sticker = AppRoute.hydrationTag(UUID())
        for enabled in [false, true] {
            if enabled { flags.overrides[.hydrationEnabled] = true }
            #expect(rig.store.scanAvailable == enabled)
            #expect(AppTab.tabs(structureV2: true, nutrition: rig.env.showsNutritionTab).contains(.nutrition) == enabled)
            #expect(QuickLogAction.available([], hydration: rig.env.hydrationEnabled).contains(.water) == enabled)
            #expect(sticker.available(hydration: rig.env.hydrationEnabled) == (enabled ? sticker : .closedFeature))
            await sync.setWritesEnabled(true)
            #expect(health.requests == (enabled ? 1 : 0))
        }
    }

    @Test func manualActivitiesEntryPointsGoneWithTheFlagOff() throws {
        let h = UploadHarness(online: false)
        h.clock.set(MockData.today)
        let flags = try #require(h.env.flags as? StaticFlags)
        flags.overrides.removeValue(forKey: .activitiesManual)
        let id = try #require(h.save())
        let day = try #require(h.store.snapshot(id: id)).start
        let model = MyDayViewModel(state: AppState(env: h.env), store: TrainStore(inMemory: true))
        let item = try #require(model.items(for: day).first { $0.kind == .activity(id) })
        for enabled in [false, true] {
            if enabled { flags.overrides[.activitiesManual] = true }
            let add = model.canAdd(on: day)
            #expect(add == enabled)
            #expect(model.addSleepModel(on: day).enabled == enabled)
            #expect((model.editActivity(item, on: day) != nil) == enabled)
            #expect(QuickLogRoute.available(nutrition: false, train: true, myDay: true, canAddActivity: add,
                                            journal: true, sleep: nil).contains(.activity) == enabled)
        }
        flags.overrides[.activitiesManual] = false
        model.delete(item, on: day)
        #expect(h.store.snapshot(id: id) == nil)
        let night = h.night()
        _ = try #require(h.store.saveSleep(day: night.day, bed: night.bed, wake: night.wake))
        let items = model.items(for: night.wake)
        let sleep = try #require(items.first { $0.isManualSleep })
        #expect(model.editSleep(sleep) == nil)
        model.delete(sleep, on: night.wake)
        #expect(h.store.manualSleep(onDay: night.day) == nil)
    }

    @Test func importEntryPointsGoneWithTheFlagOff() async throws {
        let env = AppEnvironment.test()
        let flags = try #require(env.flags as? StaticFlags)
        let harness = ImportCoordinatorTests()
        let importer = harness.coordinator(env)
        let profile = ProfileImportMappingTests().model(env)
        let state = AppState(env: env)
        let router = DeepLinkRouter(state: state, sleep: SleepViewModel(state: state),
                                    strain: StrainViewModel(state: state, store: TrainStore(inMemory: true)),
                                    insights: InsightsViewModel(state: state))
        for enabled in [false, true] {
            if enabled { flags.overrides[.trainImport] = true }
            var facts = ProfileRowFacts(journalLive: true)
            facts.showsImport = profile.showsImport
            #expect(ProfilePage.sections(.training, facts).flatMap(\.rows).contains(.importTraining) == enabled)
            #expect(importer.isEnabled == enabled)
            state.selectedTab = .sleep
            await importer.openFile(try harness.csv(), router: router)
            #expect((state.selectedTab == .today) == !enabled)
            #expect((importer.flow != nil) == enabled)
        }
    }

    @Test func strainTargetHeadingUsesMatchingPunctuationInEnglishAndGerman() {
        for (locale, title) in [("en", "Why this target"), ("de", "Warum dieser Zielbereich")] {
            let bundle = Bundle.strings(for: Locale(identifier: locale))
            #expect(bundle.localizedString(forKey: "Why this target", value: nil, table: nil) == title)
        }
    }

    @Test func glassEntryPointsGoneWithTheFlagOff() {
        let flags = StaticFlags()
        #expect(!flags.usesGlass(designRyft: false))
        flags.overrides[.appGlass] = true
        #expect(flags.usesGlass(designRyft: false))
        #expect(!flags.usesGlass(designRyft: true))
    }

    @Test func recordingLiveHREntryPointsGoneWithTheFlagOff() {
        let flags = StaticFlags()
        #expect(MockPlatformAPI.demoFlags == ["devices.setup": true, "today.my_day": true])
        for flag: FeatureFlag in [.activitiesRecording, .activityLiveHR] {
            #expect(!FeatureRoute.flag(flag).isAvailable(in: flags))
            flags.overrides[flag] = true
            #expect(FeatureRoute.flag(flag).isAvailable(in: flags))
        }
    }

    @Test func directGarminEntryPointsGoneWithTheFlagOff() async {
        let provider = DirectConnectionProvider(provider: "garmin", availability: "available")
        let api = DirectConnectionTestAPI(response: .init(connections: [], available: [], providers: [provider]))
        let model = DirectConnectionsModel()
        model.setAccount("athlete")
        await model.refresh(api)
        #expect(model.providers.isEmpty)
        let connection = DirectConnection(provider: "garmin", status: "connected", connectedAt: TestClock().now(),
                                          lastDataAt: nil, provides: ["sleep"], history: "none")
        api.response = .init(connections: [connection], available: [], providers: [provider])
        await model.refresh(api)
        #expect(model.providers.first?.canDisconnect == true)
        api.response = .init(connections: [], available: [.init(provider: "garmin", provides: ["sleep"], history: "none", accepting: true)],
                             providers: [provider])
        await model.refresh(api)
        #expect(model.providers.first?.canConnect == true)
    }

    @Test func erasuresAndExportStayAvailableWhileDataWritesAreHeld() throws {
        let flags = StaticFlags()
        for path in ["/v1/hydration/logs/id", "/v1/nutrition/recognition/id"] {
            #expect(FeatureRoute.required(method: "DELETE", path: path, origin: .photo) == nil)
            #expect(try #require(FeatureRoute.required(method: "POST", path: path)).isAvailable(in: flags) == false)
        }
        #expect(FeatureRoute.required(method: "GET", path: "/v1/me/nutrition-export?cursor=two") == nil)
    }

    @Test func manualActivityReplaysAutomaticallyWhenTheNewestFlagOpens() async throws {
        let h = UploadHarness()
        let flags = try #require(h.env.flags as? StaticFlags)
        let imports = TrainImportUploader(env: h.env)
        ScreenModels.observeRollouts(in: h.env, importUploader: imports, importClosed: {}, updated: {})
        flags.overrides = [:]
        let id = try #require(h.save())
        await h.uploader.flush()
        #expect(h.puts() == 0)
        flags.overrides[.activitiesManual] = true
        #expect(await eventually { h.store.snapshot(id: id)?.confirmedRevision == 1 })
        #expect(h.puts() == 1)
    }

    @Test func aManualNightTombstoneReplaysWithBothActivityFlagsOff() async throws {
        let h = UploadHarness()
        let night = h.night()
        _ = try #require(h.store.saveSleep(day: night.day, bed: night.bed, wake: night.wake))
        await h.uploader.flush()
        h.env.connectivityMonitor.update(false)
        h.uploader.sleepDeleted(day: night.day)
        try #require(h.store.manualSleep(onDay: night.day)?.isTombstone == true)
        let flags = try #require(h.env.flags as? StaticFlags)
        flags.overrides = [:]
        h.env.connectivityMonitor.update(true)
        await h.uploader.flush()
        #expect(h.api.count("deleteManualSleep") == 1)
        #expect(h.store.manualSleep(onDay: night.day) == nil)
    }

    @Test func disabledActivityUploadsEraseAndLaterSendTheHeldEdit() async throws {
        let h = UploadHarness()
        let erased = try #require(h.save())
        await h.uploader.flush()
        h.env.connectivityMonitor.update(false)
        let held = try #require(h.save(minutesAgo: 200))
        h.uploader.deleted(erased)
        let flags = try #require(h.env.flags as? StaticFlags)
        flags.overrides = [:]
        h.env.connectivityMonitor.update(true)
        await h.uploader.flush()
        #expect(h.deletes() == 1 && h.puts() == 1)
        #expect(h.store.snapshot(id: held)?.confirmedRevision == 0)
        flags.overrides[.activitiesManual] = true
        await h.uploader.flush()
        #expect(h.deletes() == 1 && h.puts() == 2)
    }
}
