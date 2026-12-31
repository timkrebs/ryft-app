import SwiftUI
#if canImport(Sentry) && !DEBUG
import StoreKit
#endif

/// Every external dependency, in one place, injected into services and view
/// models instead of reached through singletons. Three graphs:
///
/// - `.live`: HealthKit, the platform over HTTPS, Supabase, the on-disk store, the
///   system clock and notification centre.
/// - `.preview`: mock data, a fake signed-in session, an in-memory store. No network.
/// - `.test(…)`: the same mocks, with a `TestClock` and handles to script them.
///
/// Migration (`docs/ARCHITECTURE.md`): the old `.shared` singletons still exist,
/// but they are the members of `.live`, so old and new code see the same instances
/// while call sites move over.
@MainActor
final class AppEnvironment {
    let settings: Settings
    let health: HealthStore
    /// The platform, and the in-memory one served in demo mode. `api` picks per call.
    let liveAPI: PlatformAPI
    let storeKit: StoreKitClient
    let demoAPI: PlatformAPI
    let auth: AuthService
    let persistence: Persistence
    let clock: AppClock
    let notifier: Notifier
    let background: BackgroundAvailability
    let flags: FeatureFlagProvider
    /// Small per-install preferences (dismissed insights, UI state). Tests get their own suite.
    let defaults: UserDefaults
    let tabPresentations = TabPresentations()
    /// Concrete so SwiftUI can observe it; services read it as `Connectivity`.
    let connectivityMonitor: ConnectivityMonitor
    let mealOutbox = NutritionMealOutbox()
    lazy var mealPhotoPendingDeletion = MealPhotoPendingDeletion(connectivity: connectivityMonitor, clock: clock)
    /// ryftlab.de's static files (the tracker catalog): no auth, outside the read pipeline (ADR 0002).
    /// Only the live graph reaches the web; every other graph answers like a phone without a connection.
    let content: ContentSource
    /// Small files of the content above (the catalog's crash marker); a fresh directory for each test graph.
    let contentDirectory: URL

    var connectivity: Connectivity { connectivityMonitor }
    /// The read pipeline (ADR 0001): every scheduled read of the platform shares its coalescing,
    /// retries, budget and per-resource record, whoever asks (Repository, journal, flags, Train,
    /// onboarding).
    lazy var reads = ReadScheduler(env: self)
    /// The tracker catalog: bundled, or the newest valid copy from ryftlab.de (`trackerCatalog`).
    lazy var catalogStore = TrackerCatalogStore(env: self)
    /// Activities and manual sleep on this iPhone until the platform confirms them, scoped to the account
    /// (`persistence`'s store; demo data's own in memory).
    lazy var activities = ActivityStore(env: self)
    /// Sends those activities and nights to the platform, and their deletes (`activities`' rows are its queue).
    lazy var uploader = ActivityUploader(env: self, store: activities)
    /// The account's consent standing on this phone: the policy in force as last heard, and the platform's last
    /// refusal (ADR 0008). Every upload of health data decides from it.
    lazy var consent = ConsentState(env: self)
    /// What sends opted-in usage analytics: the SDK in the live graph on a device (phase 2), a no-op in every other.
    private let analyticsSink: AnalyticsSink
    /// Opt-in usage analytics: the answer, the gate and the only door to the sink (analytics design.md).
    lazy var analytics = Analytics(sink: analyticsSink, flags: flags, defaults: defaults,
                                   isDemo: { [weak self] in self?.isDemo ?? false },
                                   accountID: { [weak self] in
                                       guard let auth = self?.auth, !auth.isLeaving else { return nil }
                                       return auth.session?.user.id.uuidString
                                   },
                                   policy: { [weak self] in self?.analyticsPolicy ?? .unknown }, clock: clock)
    private let crashReportingSDK: CrashReportingSDK
    private let initialCrashReportingConfiguration: CrashReportingConfiguration?
    private let crashReportingCacheDirectory: URL?
    lazy var crashReporting = CrashReporting(sdk: crashReportingSDK, defaults: defaults,
                                             configuration: initialCrashReportingConfiguration,
                                             cacheDirectory: crashReportingCacheDirectory,
                                             accountID: { [weak self] in
                                                 guard let auth = self?.auth, !auth.isLeaving else { return nil }
                                                 return auth.session?.user.id.uuidString
                                             },
                                             isDemo: { [weak self] in self?.isDemo ?? true },
                                             isRestoringAccount: { [weak self] in self?.auth.isRestoring ?? false },
                                             confirmedConsent: { [weak self] in
                                                 guard let self, !isDemo else { return nil }
                                                 return confirmedConsent()
                                             },
                                             consentWithdrawn: { [weak self] in self?.consentWithdrawn ?? true })
    /// The latest `GET /v1/me` → `consent` (RYFT's word on the account's grant, a withdrawal on another device included;
    /// `Repository.confirmedConsent`, never a `PATCH` answer's): set by `AppState`, which owns the `Repository`. Nil (none
    /// known) until then. Observable through the Repository's user revision, so a watch on it sees a new answer.
    var confirmedConsent: @MainActor () -> Consent? = { nil }
    /// The stored `GET /v1/me` → `consent.policy_version`: set by `AppState`, which owns the `Repository`. Nil (none
    /// known) until then, which drops the policy-named events.
    var consentedPolicyVersion: @MainActor () -> String? = { nil }

    /// Analytics' privacy-version gate (platform D322): the account's current consent, void after a withdrawal on this
    /// phone, and the policy in force as last heard. A withdrawal, answered or not yet, closes analytics altogether, and
    /// so does one whose `DELETE` is still out, whatever a `GET /v1/me` stored meanwhile shows.
    var analyticsPolicy: Analytics.PolicyStanding {
        let withdrawn = consentWithdrawn
        let answer = consent.analyticsConfigPolicy
        let validity = answer?.validity.flatMap { $0.contains(clock) ? $0 : nil }
        return .init(consented: withdrawn ? nil : consentedPolicyVersion(),
                     inForce: validity == nil ? nil : answer?.version,
                     consentWithdrawn: withdrawn, validity: validity)
    }

    var consentWithdrawn: Bool {
        consent.withdrawnAt != nil || consent.analyticsWithdrawalHoldSince != nil || consent.withdrawalInFlight
    }
    /// Previews and tests pin Demo data by default; live follows the switch.
    private let demoOverride: Bool?

    /// Demo mode serves the realistic sample history instead of the account.
    var isDemo: Bool { demoOverride ?? settings.demoMode }

    /// Day selection follows the demo's history even when the phone has moved to another day.
    func daySelectionNow(in calendar: Calendar, liveNow: Date? = nil) -> Date {
        guard isDemo else { return liveNow ?? clock.now() }
        let window = (demoAPI as? MockPlatformAPI)?.demoWindow ?? MockData.window
        let day = DayFormat.string(from: window.lastDay, calendar: window.calendar)
        return DayFormat.date(from: day, calendar: calendar) ?? window.lastDay
    }

    var mealPhotoEnabled: Bool { flags.newest(.nutritionRecognition) && flags.nutritionAccess != .unavailable }

    var diaryAccess: NutritionAccess {
        // Tab selection runs during cold start. A disabled feature must not prime the consent cache.
        let access = flags.nutritionAccess
        guard access != .unavailable, !isDemo else { return access }
        return consent.purposes?.foodDiary.read == false ? .unavailable : access
    }

    var showsNutritionTab: Bool { diaryAccess != .unavailable || hydrationEnabled }

    var showsNutritionEntry: Bool {
        !isDemo && auth.accountID != nil && diaryAccess != .unavailable
    }
    /// The live graph (previews and tests pin demo mode): only it writes what the widget reads.
    var sharesWithWidget: Bool { demoOverride == nil }
    /// `.live` itself, not a graph built like it (tests of the demo switch): previews' and tests' shortcuts check it.
    private(set) var isLive = false
    var api: PlatformAPI { isDemo ? demoAPI : liveAPI }
    /// Recovery follows the shown flags and honors a newer remote off value immediately.
    var recoveryCheckinEnabled: Bool {
        flags.isOn(.recoveryCheckin) && flags.newest(.recoveryCheckin) && (isDemo || auth.isSignedIn)
    }
    /// D440 explicitly excludes both purposes. This is a local veto, never an authorization.
    /// Keep the normal account, grant, freshness and remote checks for every other version.
    var fuelWritesPaused: Bool {
        guard !isDemo else { return false }
        return consent.latestPolicyVersion == "2026-12-17" || confirmedConsent()?.policyVersion == "2026-12-17"
    }

    func purposeWrite(water: Bool) -> PurposeWrite? {
        guard !isDemo, let purposes = consent.purposes else { return nil }
        let state = water ? purposes.hydration : purposes.foodDiary
        guard state.read else { return .off }
        if consent.purposeNeedsRefresh(water: water) { return .unknown }
        return state.write
    }

    // A previous grant can veto a write, but must not prevent review of the new text.
    func canReviewFuelConsent(water: Bool) -> Bool {
        guard let version = consent.latestPolicyVersion, version != "2026-12-17" else { return false }
        return purposeWrite(water: water) == .consentRequired
    }

    // A PATCH 404 alone distinguishes neither a rollout change nor a missing meal.
    var mealPatchTargetMissing: Bool {
        guard !isDemo, let state = consent.purposes?.foodDiary,
              !consent.purposeNeedsRefresh(water: false) else { return false }
        return state.read && state.write != .off
    }

    var diaryWritesPaused: Bool { fuelWritesPaused || (purposeWrite(water: false) ?? .open) != .open }
    var waterWritesPaused: Bool { fuelWritesPaused || (purposeWrite(water: true) ?? .open) != .open }

    var hydrationEnabled: Bool {
        flags.newest(.hydrationEnabled) && (isDemo || (auth.isSignedIn && consent.purposes?.hydration.read != false))
    }
    var knownHydrationFlag: Bool? {
        if let flags = flags as? FlagStore, flags.account != auth.accountID || flags.demo != isDemo { return nil }
        return flags.known(.hydrationEnabled)
    }
    var ageEnabled: Bool {
        flags.isOn(.ageEnabled) && flags.newest(.ageEnabled) && (isDemo || auth.isSignedIn)
    }
    /// The coach brief on Today (`today.recommendation`): the shown flag, so it appears on the next appearance and never
    /// mid-scroll, and the newest answer, so a remote off hides it at once (the kill switch). Off, nothing is requested.
    var coachBriefEnabled: Bool {
        flags.isOn(.todayRecommendation) && flags.newest(.todayRecommendation) && (isDemo || auth.isSignedIn)
    }
    /// What a recovery write (a check-in, a session effort) waits for: the shared upload gate (ADR 0008,
    /// `OnboardingCoordinator.uploadGate(for: .recovery)`), wired by `ScreenModels`, so a `204` to Agree opens it only
    /// once RYFT's word is stored, like every other upload. Closed until wired.
    var recoveryGate: @MainActor (UploadWrite) -> UploadGate? = { _ in .gate(.consentRequired) }
    /// The shared gate for hydration writes and erasures. Closed until `ScreenModels` wires it.
    var hydrationGate: @MainActor (UploadWrite) -> UploadGate? = { _ in .gate(.consentRequired) }

    func hydrationWriteHold(_ write: UploadWrite) -> UploadGate? {
        let gate = hydrationGate(write)
        if write == .data, gate == nil, waterWritesPaused {
            return consent.purposeNeedsRefresh(water: true) ? .policyUnknown : .gate(.consentRequired)
        }
        if write == .data, (gate == nil || gate == .policyUnknown), consent.refusals.contains(.consentRequired) {
            return .gate(.consentRequired)
        }
        return gate
    }

    var hydrationDataGrant: Consent? {
        guard hydrationWriteHold(.data) == nil else { return nil }
        return confirmedConsent()
    }

    /// The shared health-data upload gate for meal photos. Closed until `ScreenModels` wires it.
    var nutritionDiaryGate: @MainActor () -> UploadGate? = { .gate(.consentRequired) }
    var mealPhotoGate: @MainActor () -> UploadGate? = { .gate(.consentRequired) }
    /// Where a feature keeps its small cached documents (`CachedDocument`: the journal, tonight's plan): the account's
    /// store, or `nil` with Demo data on, whose documents live in that feature's memory only. Demo data never reads the
    /// account's documents and never writes any (`docs/APP_STORE.md`: never mixed with an account's data); `Repository`
    /// keeps its own demo store for the same reason.
    var accountDocuments: Persistence? { isDemo ? nil : persistence }

    init(settings: Settings, health: HealthStore, liveAPI: PlatformAPI, demoAPI: PlatformAPI, auth: AuthService,
         persistence: Persistence, clock: AppClock, notifier: Notifier, flags: FeatureFlagProvider,
         connectivity: ConnectivityMonitor, defaults: UserDefaults = .standard, demoOverride: Bool? = nil,
         content: ContentSource = MockContentSource(), contentDirectory: URL? = nil,
         analyticsSink: AnalyticsSink = NoopAnalyticsSink(), background: BackgroundAvailability? = nil,
         storeKit: StoreKitClient = MockStoreKitClient(), crashReportingSDK: CrashReportingSDK = NoopCrashReportingSDK(),
         crashReportingConfiguration: CrashReportingConfiguration? = .current(), crashReportingCacheDirectory: URL? = nil) {
        self.demoOverride = demoOverride
        self.analyticsSink = analyticsSink
        self.crashReportingSDK = crashReportingSDK
        initialCrashReportingConfiguration = crashReportingConfiguration
        self.crashReportingCacheDirectory = crashReportingCacheDirectory
        self.content = content
        self.contentDirectory = contentDirectory ?? Self.temporaryContentDirectory()
        self.defaults = defaults
        self.settings = settings
        self.health = health
        self.liveAPI = liveAPI
        self.storeKit = storeKit
        self.demoAPI = demoAPI
        self.auth = auth
        self.persistence = persistence
        self.clock = clock
        self.notifier = notifier
        self.background = background ?? .fixed()
        self.flags = flags
        self.connectivityMonitor = connectivity
    }

    #if DEBUG
    static let demoWithoutWearableKey = "RyftDemoWithoutWearable"
    /// Debug toggle (Feature flags): demo data on a morning without a night, read at the next launch.
    static let demoNoNightKey = "RyftDemoNoNight"
    #endif

    /// The app's graph, built once at launch.
    static let live: AppEnvironment = {
        #if canImport(Sentry)
        let crashSDK = SentryCrashReportingSDK()
        #else
        let crashSDK = NoopCrashReportingSDK()
        #endif
        #if canImport(Sentry) && !DEBUG
        let crashConfiguration: CrashReportingConfiguration? = nil
        #else
        let crashConfiguration = CrashReportingConfiguration.current()
        #endif
        #if DEBUG
        // The check-in walkthrough starts on a morning without a wearable night; the Debug toggle also drops the night.
        let recoveryDemo: MockPlatformAPI.RecoveryDemo = if UserDefaults.standard.bool(forKey: demoNoNightKey) {
            .noNight
        } else if UserDefaults.standard.bool(forKey: demoWithoutWearableKey) {
            .checkin
        } else {
            .wearable
        }
        #else
        let recoveryDemo: MockPlatformAPI.RecoveryDemo = .wearable
        #endif
        var demoFlags = MockPlatformAPI.demoFlags
        #if DEBUG
        // The simulated server serves a feature explicitly requested for a UI test, including guardrail preferences.
        // Parsed directly: `FlagStore.shared` mustn't open the store before `AuthService.shared` below.
        for flag in FlagStore.launchValues(FlagStore.launchFlagsKey, in: .standard) { demoFlags[flag.rawValue] = true }
        #endif
        let env = AppEnvironment(
            settings: .shared, health: HealthKitManager.shared, liveAPI: APIClient.shared,
            demoAPI: MockPlatformAPI(activities: .demoSource(), recognitionMemory: .init(enabled: true, applies: true),
                                     recoveryDemo: recoveryDemo, flags: demoFlags),
            auth: .shared, persistence: TrainStore.shared, clock: SystemClock(), notifier: SystemNotifier(),
            flags: FlagStore.shared, connectivity: .shared, content: WebContentSource(),
            contentDirectory: URL.applicationSupportDirectory.appendingPathComponent("Content", isDirectory: true),
            analyticsSink: AnalyticsSinks.live(), background: .live(), storeKit: LiveStoreKitClient(),
            crashReportingSDK: crashSDK, crashReportingConfiguration: crashConfiguration,
            crashReportingCacheDirectory: URL.cachesDirectory.appendingPathComponent("ryft-crash-reporting", isDirectory: true))
        // The consent record counts only on disk: `TrainStore`'s in-memory fallback (a launch before the first
        // unlock) holds every upload instead (ADR 0008).
        env.consent.requiresDurableStore = true
        env.isLive = true
        return env
    }()

    #if canImport(Sentry) && !DEBUG
    func resolveCrashReportingConfiguration() async {
        let result = try? await AppTransaction.shared
        let isTestFlight: Bool
        if case .some(.verified(let transaction)) = result {
            isTestFlight = transaction.environment == .sandbox
        } else {
            isTestFlight = false
        }
        guard !Task.isCancelled else { return }
        crashReporting.setConfiguration(.current(isTestFlight: isTestFlight))
    }
    #endif

    /// Previews and tests: a directory of their own that nothing else reads.
    private static func temporaryContentDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ryft-content-\(UUID().uuidString)", isDirectory: true)
    }

    /// Previews: signed in, mock data, nothing leaves the process. `demo` (on by default) pins Demo data; off, the same
    /// mock graph reads as the signed-in account, for pages that differ there (Notifications' iOS permission).
    static func preview(online: Bool = true, auth: AuthService? = nil,
                        flags: [FeatureFlag: Bool] = [:], coachMarks: Bool = false,
                        notifier: MockNotifier? = nil, background: BackgroundAvailability? = nil,
                        defaults: UserDefaults? = nil, demo: Bool = true) -> AppEnvironment {
        var demoFlags = MockPlatformAPI.demoFlags
        for (flag, enabled) in flags { demoFlags[flag.rawValue] = enabled }
        let api = MockPlatformAPI(activities: .demoSource(), flags: demoFlags)
        let defaults = defaults ?? UserDefaults(suiteName: "ryft.preview") ?? .standard
        // Coach marks only in the preview that asks for them.
        defaults.set(!coachMarks, forKey: CoachMarks.doneKey)
        let env = AppEnvironment(
            settings: .shared, health: MockHealthStore(), liveAPI: api, demoAPI: api, auth: auth ?? .preview(),
            persistence: TrainStore(inMemory: true), clock: SystemClock(), notifier: notifier ?? MockNotifier(),
            flags: StaticFlags(flags), connectivity: .preview(online: online),
            defaults: defaults, demoOverride: demo, background: background)
        // Uploads as the app shows them once the gate is known to be open (ScreenModels connects the real one); a
        // gated preview closes it again.
        env.uploader.gate = { _ in nil }
        env.nutritionDiaryGate = { nil }
        env.recoveryGate = { _ in nil }
        env.hydrationGate = { _ in nil }
        return env
    }

    /// Unit tests: every dependency a mock the test can script and inspect.
    static func test(api: MockPlatformAPI = MockPlatformAPI(), health: MockHealthStore = MockHealthStore(),
                     clock: TestClock = TestClock(), notifier: MockNotifier? = nil,
                     auth: AuthService? = nil, flags: [FeatureFlag: Bool] = [:],
                     online: Bool = true, content: MockContentSource = MockContentSource(),
                     analyticsSink: AnalyticsSink = NoopAnalyticsSink(),
                     persistence: Persistence? = nil, background: BackgroundAvailability? = nil,
                     defaults: UserDefaults? = nil, storeKit: StoreKitClient = MockStoreKitClient(),
                     demo: Bool? = false) -> AppEnvironment {
        api.now = { clock.now() }
        // Settings of its own: `Settings.shared` is process-wide, and parallel suites (every sync,
        // every sign-out) write `lastSync` and `healthIntroDone` there. A test of a relaunch passes the first graph's.
        let defaults = defaults ?? UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard
        let env = AppEnvironment(
            settings: Settings(defaults: defaults), health: health, liveAPI: api, demoAPI: api, auth: auth ?? .preview(),
            persistence: persistence ?? TrainStore(inMemory: true), clock: clock, notifier: notifier ?? MockNotifier(),
            flags: StaticFlags(flags), connectivity: .preview(online: online),
            defaults: defaults, demoOverride: demo,
            content: content, analyticsSink: analyticsSink, background: background, storeKit: storeKit)
        // The recovery writes' gate open, as previews' (`ScreenModels` wires the real one): suites about the gate close it.
        env.nutritionDiaryGate = { nil }
        env.recoveryGate = { _ in nil }
        env.hydrationGate = { _ in nil }
        // Time moves only when a test advances it: retries wait no jitter, and the starts-per-second
        // window doesn't hold back reads issued at one instant. Suites about retry timing and the
        // budget set their own (`reads.random`, `reads.budget`).
        env.reads.random = { $0.lowerBound }
        env.reads.budget = RequestBudget(clock: clock, maxStarts: .max)
        return env
    }
}

private struct AppEnvironmentKey: EnvironmentKey {
    // Previews and tests set their own; the live graph is the fallback.
    static var defaultValue: AppEnvironment { MainActor.assumeIsolated { .live } }
}

extension EnvironmentValues {
    var appEnvironment: AppEnvironment {
        get { self[AppEnvironmentKey.self] }
        set { self[AppEnvironmentKey.self] = newValue }
    }
}
