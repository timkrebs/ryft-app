// The read side, as the screens see it: what the platform says, served from
// SwiftData through the Repository (offline-first). Views and view models read
// these properties, which never wait for the network; loads only revalidate.
// SyncService writes HealthKit → platform; this reads platform → UI.
// Each read succeeds or fails on its own (`ReadScheduler`): a failure keeps the cached
// data, and only `RefreshPolicy` decides whether staleness or an error is shown. The
// phone never computes scores itself.
import Foundation
import Observation
import os

enum AppTab: String, CaseIterable, Hashable {
    case today, sleep, strain, insights, profile, nutrition

    static func tabs(structureV2: Bool, nutrition: Bool = false) -> [AppTab] {
        guard structureV2 else { return [.today, .sleep, .strain, .insights, .profile] }
        return nutrition ? [.today, .sleep, .strain, .nutrition, .insights] : [.today, .sleep, .strain, .insights]
    }

    static func visible(_ tab: AppTab, structureV2: Bool, nutrition: Bool = false) -> AppTab {
        tabs(structureV2: structureV2, nutrition: nutrition).contains(tab) ? tab : .today
    }

    /// The tab's name in the tab bar and for VoiceOver (`RyftTabBar`).
    var title: LocalizedStringResource { title(structureV2: false) }

    func title(structureV2: Bool) -> LocalizedStringResource {
        switch self {
        case .today: return LocalizedStringResource("Today", comment: "Tab bar: the Today tab.")
        case .sleep: return LocalizedStringResource("Sleep", comment: "Tab bar: the Sleep tab.")
        case .strain where structureV2: return LocalizedStringResource("Fitness", comment: "Title of the Fitness tab and screen.")
        case .strain: return LocalizedStringResource("Strain", comment: "Tab bar: the Strain tab.")
        case .insights: return LocalizedStringResource("Insights", comment: "Tab bar: the Insights tab.")
        case .profile: return LocalizedStringResource("Profile", comment: "Tab bar: the Profile tab.")
        case .nutrition: return LocalizedStringResource("Nutrition", comment: "Title of the Nutrition diary and its tab.")
        }
    }

    /// The tab bar item's handle for UI tests: `tab.today`, `tab.sleep`, …
    var identifier: String { "tab.\(rawValue)" }
}

@MainActor
@Observable
final class AppState {
    /// The tab on screen; the single source for the tab bar, deep links and `-RyftTab`.
    var selectedTab: AppTab {
        get { AppTab.visible(tabSelection, structureV2: structureV2, nutrition: env.showsNutritionTab) }
        set { tabSelection = AppTab.visible(newValue, structureV2: structureV2, nutrition: env.showsNutritionTab) }
    }
    private var tabSelection: AppTab {
        didSet { if oldValue == .profile, tabSelection != .profile, !showsProfile { profileBirthYearOwner = nil } }
    }
    var structureV2: Bool { env.flags.isOn(.structureV2) }
    var showsProfile = false {
        didSet { if !showsProfile { profileBirthYearOwner = nil } }
    }
    private var profileBirthYearOwner: AccountBinding?
    var opensProfileAtBirthYear: Bool {
        (showsProfile || selectedTab == .profile) && profileBirthYearOwner?.isCurrent(in: env) == true
    }
    var showsQuickLog = false
    var quickLogDestination: QuickLogDestination?
    #if DEBUG
    private var openedDebugProfileSheet = false
    #endif
    /// Each tab's stack identity (`RootTabs` puts it on the tab's root as `.id`). `reselect` bumps one: that tab's stack
    /// is rebuilt at its root with its scroll at the top, which is what tapping the selected tab did in the system bar.
    private(set) var tabStackIDs: [AppTab: Int] = [:]
    /// The platform's latest `GET /v1/me/sync`: what it has, what scoring is doing (pending
    /// days, today's state). Asked at launch and while a sync waits for scores.
    var syncStatus: SyncStatus? {
        didSet {
            repository.todayStatus = syncStatus?.today
            syncStatusAskedAt = nil
            if syncStatus?.effectiveFreshness(now: now) != .current
                || oldValue?.effectiveFreshness(now: now) != .current
                || oldValue?.lastSyncAt != syncStatus?.lastSyncAt
                // A direct receipt can change without advancing Apple Health's upload timestamp.
                || oldValue?.sources != syncStatus?.sources
                || oldValue?.today != syncStatus?.today
                || oldValue?.gate != syncStatus?.gate {
                syncStatusRevision += 1
                syncTodayReloadedAt = nil
            }
        }
    }
    private var syncStatusRevision = 0
    private(set) var syncTodayReloadedAt: Date?
    private(set) var demoSyncAt: Date?
    private(set) var demoSyncInFlight = false
    @ObservationIgnored var activeNutritionBriefing: (id: UUID, reload: @MainActor () async -> Bool)?
    private var recognitionMemoryErasure: (owner: AccountBinding, id: UUID, outcome: RecognitionMemoryErasure)?
    /// When `syncStatus`'s flight was asked for, when the one who stored it said (`setSyncStatus(_:askedAt:)`): the
    /// scoring wait reads its gate by then (R2, `LiveSyncSteps.scoringGate`; code review round 2, 9). Nil otherwise.
    private(set) var syncStatusAskedAt: Date?

    /// `status`, with when its flight was asked for (nil: not known).
    @discardableResult
    func setSyncStatus(_ status: SyncStatus, askedAt: Date?) -> Bool {
        // Onboarding can finish applying an earlier flight after the sync poll has stored a newer one.
        if let current = syncStatusAskedAt, askedAt.map({ $0 >= current }) != true { return false }
        syncStatus = status
        syncStatusAskedAt = askedAt
        return true
    }

    func simulateDemoSync() async throws {
        let binding = AccountBinding(env)
        demoSyncInFlight = true
        defer { if binding.isCurrent(in: env) { demoSyncInFlight = false } }
        #if DEBUG
        // Give XCUITest time to observe the real demo flight even on a busy simulator.
        if ProcessInfo.processInfo.arguments.contains("-RyftHoldDemoSync") {
            try await env.clock.sleep(for: .seconds(4))
        }
        #endif
        try await env.clock.sleep(for: .seconds(1))
        guard binding.isCurrent(in: env) else { throw CancellationError() }
        demoSyncAt = now
    }

    /// Today was reloaded after a `current` status, today, and not before `upload` (the last page the platform accepted,
    /// `SyncService.lastUploadReceipt`; demo data's simulated sync): the sync button may be green, and a sync's refresh
    /// needn't read today again. A pass that sent nothing moves "Last sync" but changes nothing to reload.
    func todayReloaded(sinceUpload upload: Date?) -> Bool {
        guard let reloaded = syncTodayReloadedAt, Calendar.current.isDate(reloaded, inSameDayAs: now) else { return false }
        let lastUpload = isDemo ? demoSyncAt : upload
        return lastUpload.map { reloaded >= $0 } ?? true
    }

    /// Called when a status read confirms scoring is current. A cached day cannot satisfy this reload.
    func reloadTodayAfterCurrent(uploadedAt: Date?, lastUpload: Date? = nil) async {
        let date = now
        guard let syncStatus, syncStatus.confirmsCurrentScores(now: date) else { return }
        if let uploadedAt {
            guard let asked = syncStatusAskedAt,
                  asked.timeIntervalSince(uploadedAt) >= SyncIndicatorState.minimumPollInterval else { return }
        }
        if todayReloaded(sinceUpload: lastUpload) { return }
        let revision = syncStatusRevision
        let binding = AccountBinding(env)
        guard (try? await repository.refreshDay(date, mode: .changed(since: date), requireNetworkResult: true)) != nil,
              binding.isCurrent(in: env), !Task.isCancelled else { return }
        if let briefing = activeNutritionBriefing {
            let loaded = await briefing.reload()
            guard loaded || activeNutritionBriefing?.id != briefing.id else { return }
        }
        guard binding.isCurrent(in: env), !Task.isCancelled, revision == syncStatusRevision else { return }
        syncTodayReloadedAt = date
    }
    /// Today in one in-between state on mock data (previews; `-RyftScenario` in demo mode).
    var todayScenario: TodayScenario?
    /// Last night as Apple Health has it (`RawNight`), which Today reads after each sync (`TodayViewModel.loadHealthFacts`):
    /// Today's raw-night card and Sleep's night being scored (`scoring_state: pending`, design.md §P4-5) show the same
    /// night; neither shows it while the platform waits for sleep (`waiting_for_sleep`, `stale`). Unscored, so wherever
    /// it shows it says so. Not stored: the next launch reads it again.
    var lastNight: RawNight?
    private(set) var dismissedInsightIDs: Set<String> = []

    static let historyDays = 90

    let env: AppEnvironment
    let repository: Repository
    /// The day boundary shared by Fitness and Sleep, including when their models are built directly in tests.
    @ObservationIgnored private(set) lazy var pickerDayBoundary = PickerDayBoundary(state: self)
    /// RYFT's local notifications (ADR 0024): bedtime's wind-down, the journal reminder and "not syncing". The one writer
    /// of the account's local requests; it forgets with the other account-state forgetters.
    @ObservationIgnored private(set) lazy var reminders: ReminderScheduler = {
        let scheduler = ReminderScheduler(env: env, inputs: ReminderInputs(user: { [weak self] in self?.repository.user() },
                                                                           journal: { nil },
                                                                           observeUser: { [weak self] in
                                                                               _ = self?.repository.userRevision
                                                                           }))
        forgetsAccountState { [weak scheduler] in scheduler?.forget() }
        return scheduler
    }()
    private var settings: Settings { env.settings }
    private var auth: AuthService { env.auth }
    private var defaults: UserDefaults { env.defaults }

    init(env: AppEnvironment, repository: Repository? = nil) {
        self.env = env
        self.repository = repository ?? Repository(env: env)
        // Analytics reads the policy version on the stored user.
        env.consentedPolicyVersion = { [weak repository = self.repository] in repository?.user()?.consent?.policyVersion }
        // The coach brief binds to the grant the latest `GET /v1/me` showed, never to a `PATCH /v1/me` answer's (Codex r2, 1).
        env.confirmedConsent = { [weak repository = self.repository] in repository?.confirmedConsent() }
        // `-RyftTab sleep` selects the initial tab (handy for screenshots).
        let requestedTab = UserDefaults.standard.string(forKey: "RyftTab").flatMap(AppTab.init(rawValue:)) ?? .today
        tabSelection = AppTab.visible(requestedTab, structureV2: env.flags.isOn(.structureV2), nutrition: env.showsNutritionTab)
        #if DEBUG
        // `-RyftScenario import` (or pending, calibrating, watch): screenshots and UI tests, demo mode only.
        if env.isDemo { todayScenario = UserDefaults.standard.string(forKey: "RyftScenario").flatMap(TodayScenario.init) }
        #endif
        dismissedInsightIDs = loadDismissed()
        // Today's inputs follow the read record and the days in the store, not every read.
        env.reads.onChange = { [weak self] change in self?.readsChanged(change) }
        self.repository.onDaysChanged = { [weak self] in self?.readsChanged(.record) }
        readsChanged(.record)
    }

    // MARK: tabs

    func normalizeTabSelection() {
        let visibleTab = selectedTab
        if tabSelection != visibleTab { tabSelection = visibleTab }
    }

    func openProfile() { openProfile(editBirthYear: false) }

    func openProfile(editBirthYear: Bool) {
        profileBirthYearOwner = editBirthYear ? AccountBinding(env) : nil
        if structureV2 { showsProfile = true } else { selectedTab = .profile }
    }

    #if DEBUG
    /// `-RyftProfileSheet YES` opens Profile once when the new tabs are shown.
    func openDebugProfileSheet() {
        guard structureV2, !openedDebugProfileSheet, UserDefaults.standard.bool(forKey: "RyftProfileSheet") else { return }
        openedDebugProfileSheet = true
        openProfile()
    }
    #endif

    /// `tab`'s stack identity: 0 until its first `reselect`.
    func stackID(for tab: AppTab) -> Int { tabStackIDs[tab, default: 0] }

    /// The selected tab tapped again (design.md §P5-2): its stack goes back to the root and its scroll to the top. Only
    /// `tab`'s identity changes, so the other tabs keep their stacks and scroll positions. The models live in
    /// `ScreenModels`, so the rebuild drops nothing but the views' own state (a pushed path, an open dialog's flag).
    func reselect(_ tab: AppTab) {
        tabStackIDs[tab, default: 0] += 1
    }

    private var now: Date { env.clock.now() }
    private var todayKey: String { DayFormat.string(from: now) }

    // MARK: what the screens read (SwiftData)
    //
    // The setters are for previews and tests: they `seed` the store at once on the main actor. The app's own writes go
    // through `repository.store…`, off the main actor (ADR 0018).

    /// Today's detail. Setting it seeds the store (previews, tests).
    var today: DayDetail? {
        get { repository.day(todayKey) }
        set { if let newValue { seed("today", .detail(newValue)) } }
    }

    /// The last 90 days, oldest first. Setting it replaces the cached scores (previews, tests).
    var history: [DailyScore] {
        get { repository.history(from: DayFormat.shift(now, days: -(Self.historyDays - 1)), to: now) }
        set { seed("history", .replaceScores(newValue)) }
    }

    /// Setting it seeds the store (previews, tests); the app writes `repository.store(user:)`, which the upload gate
    /// reads back in the same step.
    var user: User? {
        get { repository.user() }
        set { if let newValue { seed("user", .user(newValue)) } }
    }

    var insights: [Insight] {
        get { repository.insights() }
        set { seed("insights", .insights(newValue)) }
    }

    /// Today's "Trends" card: `GET /v1/trends?metric=readiness&range=7d`.
    var readinessWeek: TrendSeries? {
        get { repository.trend(.readiness, .week) }
        set {
            if let newValue { seed("readinessWeek", .trend(newValue, key: Repository.trendKey(.readiness, .week))) }
        }
    }

    private func seed(_ setter: String, _ op: ReadModelWrite) {
        if env.isLive { repository.onMisuse("AppState.\(setter) is for previews and tests: write through repository.store") }
        repository.seed(op)
    }

    /// When today was last fetched ("Updated 07:15"); survives relaunches.
    var lastUpdated: Date? { repository.detailFetchedAt(todayKey) }

    /// When today's score was last written, by its detail or a history read (`GET /v1/days`), whichever Today's tiles
    /// then show (`Repository.latestScore`): what the coach brief's trigger and freshness follow (`TodayView`, Codex r2, 5).
    var scoresUpdatedAt: Date? {
        let detail = repository.detailFetchedAt(todayKey), score = repository.scoreFetchedAt(todayKey)
        guard let detail, let score else { return detail ?? score }
        return max(detail, score)
    }

    // MARK: source

    var source: PlatformAPI { env.api }

    /// There's something to load from: a signed-in caller and a server URL, or demo data.
    var hasDataSource: Bool {
        !previewUnconfigured && (env.isDemo || (auth.isSignedIn && settings.isConfigured))
    }

    /// Previews of the empty/unconfigured state.
    private var previewUnconfigured = false

    var isDemo: Bool { env.isDemo }

    var appleHealthLastSync: Date? {
        if isDemo { return demoSyncAt }
        return [settings.lastSync, syncStatus?.lastSyncAt].compactMap { $0 }.max()
    }

    // MARK: loading

    /// The reads behind Today's numbers; one of them in flight is "Updating…".
    private static let loadingResources: Set<ReadResource> = [.today, .history, .me, .syncStatus, .trends, .insights]

    /// A read of today, history, me, sync status, trends or insights is in flight. Stored, and set only
    /// when it changes: a journal's, config's or Train's read doesn't touch Today.
    private(set) var isLoading = false
    private(set) var isLoadingProfile = false

    /// What Today's card and stale line depend on (`RefreshPolicy.inputs`): today's and history's
    /// states with their store times, and a final "signed out". Stored, replaced only when different;
    /// `refreshIssue` and `staleSince` evaluate it against the time, without SwiftData in `body`.
    private(set) var refreshInputs: [ReadResource: ResourceState] = [:]

    /// My Day's stale caption: which of the day reads (today, a past day, activities) failed last. Stored and
    /// replaced only when different, like `refreshInputs`: a journal's, config's or Train's read doesn't
    /// re-render the card.
    private(set) var failingDayReads: Set<ReadResource> = []
    private static let dayReads: [ReadResource] = [.today, .day, .activities]

    /// The read record or the days changed: recompute what Today shows from them, once, and publish
    /// only what differs (a read that started changes only the loading state).
    private func readsChanged(_ change: ReadScheduler.Change) {
        let loading = env.reads.inFlight.contains { Self.loadingResources.contains($0.resource) }
        if loading != isLoading { isLoading = loading }
        let loadingProfile = env.reads.inFlight.contains(ReadKey(.me))
        if loadingProfile != isLoadingProfile { isLoadingProfile = loadingProfile }
        guard change == .record else { return }
        let inputs = RefreshPolicy.inputs(resourceStates)
        if inputs != refreshInputs { refreshInputs = inputs }
        let states = env.reads.states
        let failing = Set(Self.dayReads.filter { (states[$0]?.consecutiveFailures ?? 0) > 0 })
        if failing != failingDayReads { failingDayReads = failing }
    }

    /// Pull to refresh: phases 2 and 3 of the last pull (tests await them).
    @ObservationIgnored private(set) var pullPhases: Task<Void, Never>?
    /// The last pull's phase 2; `reset()` cancels it with the phases.
    @ObservationIgnored private var pullNow: Task<Void, Never>?
    /// Ends when the last pull's upload has (or after `uploadWaitCap`): Sync details' "Send
    /// recent days again" reloads its queue then. Nil when the pull sent nothing.
    @ObservationIgnored private(set) var pullUploaded: Task<Void, Never>?
    static let uploadWaitCap: Duration = .seconds(60)

    /// How long the pull's spinner may last, and how long phase 3 waits for the upload.
    static let spinnerCap: Duration = .seconds(3)
    static let uploadHeadStart: Duration = .seconds(2)

    /// Pull to refresh, Try again, Sync now. In order instead of a fan-out:
    /// 1. the upload starts (the coordinator's run; never awaited here);
    /// 2. at once, at high priority: today and `GET /v1/me/sync`;
    /// 3. when the upload ended or after 2 s, whichever is first: history, me, the readiness week
    ///    and insights. The journal, config and Train revalidate on their own triggers.
    /// Returns when phase 2 has settled or after 3 s; the status line carries the rest. Phases 2
    /// and 3 belong to this object, so a cancelled `.refreshable` cancels neither. Offline, or
    /// without a data source, nothing is sent.
    func pullToRefresh(coordinator: SyncCoordinator) async {
        await pullToRefreshRun(coordinator: coordinator)
    }

    /// `pullToRefresh`, returning the coordinator's run (phase 1) it started or joined: its `Outcome` is how the
    /// sync ended (Profile's Sync now reports it as `sync_completed`). nil when nothing started (offline, no data
    /// source). Returns at the same moment as `pullToRefresh`; the run goes on.
    @discardableResult
    func pullToRefreshRun(coordinator: SyncCoordinator, homeTrigger: SyncCoordinator.Trigger? = nil) async
        -> Task<SyncCoordinator.Outcome, Never>? {
        pullUploaded = nil
        guard hasDataSource, isDemo || env.connectivity.isOnline else { return nil }
        let signposts = Signposts.reads
        let spinner = signposts.beginInterval("pull", id: signposts.makeSignpostID())
        let clock = env.clock, account = env.auth.accountID
        let (uploaded, upload) = AsyncStream<Void>.makeStream()
        let (uploadEnded, endUpload) = AsyncStream<Void>.makeStream()
        let run = Task { () -> SyncCoordinator.Outcome in
            let finished: @Sendable () -> Void = {
                upload.yield()
                upload.finish()
                endUpload.finish()
            }
            if let homeTrigger { return await coordinator.runHomeSync(homeTrigger, afterUpload: finished) }
            return await coordinator.run(.userInitiated, afterUpload: finished)
        }
        pullUploaded = Task {
            await Self.firstOf({ for await _ in uploadEnded {} }, { try? await clock.sleep(for: Self.uploadWaitCap) })
        }
        let now = now
        // Phase 2's end as a stream: iterating it stops on cancellation, `Task.value` would not,
        // and the spinner cap below must be able to stop waiting.
        let (settled, settle) = AsyncStream<Void>.makeStream()
        let phase2 = Task { [self] in
            let interval = signposts.beginInterval("pull-now", id: signposts.makeSignpostID())
            async let today: Void = refreshToday(now)
            // Home's status is owned by the coordinator: its first post-upload read waits for scoring.
            async let status: Void = homeTrigger == nil ? coordinator.refreshStatus() : ()
            _ = await (today, status)
            signposts.endInterval("pull-now", interval)
            settle.finish()
        }
        let phases = Task { [self] in
            // Instruments: the whole pull (the spinner's `pull` ends at 3 s at most), and phase 3's gate.
            let total = signposts.beginInterval("pull-total", id: signposts.makeSignpostID())
            defer { signposts.endInterval("pull-total", total) }
            let gate = signposts.beginInterval("pull-gate", id: signposts.makeSignpostID())
            await Self.firstOf({ for await _ in uploaded { break } }, { try? await clock.sleep(for: Self.uploadHeadStart) })
            signposts.endInterval("pull-gate", gate)
            // Reset (sign-out, another account, demo switched) meanwhile: the rest isn't this pull's.
            guard !Task.isCancelled, hasDataSource, isDemo || env.auth.accountID == account else {
                await phase2.value
                return
            }
            let interval = signposts.beginInterval("pull-rest", id: signposts.makeSignpostID())
            await withTaskGroup(of: Void.self) { group in
                let from = DayFormat.shift(now, days: -(Self.historyDays - 1))
                group.addTask { try? await self.repository.refreshHistory(from: from, to: now, mode: .latest, userInitiated: true) }
                group.addTask { try? await self.repository.refreshUser(mode: .latest, userInitiated: true) }
                group.addTask { try? await self.repository.refreshTrend(.readiness, .week, mode: .latest, userInitiated: true) }
                group.addTask { try? await self.repository.refreshInsights(mode: .latest, userInitiated: true) }
            }
            signposts.endInterval("pull-rest", interval)
            await phase2.value
        }
        pullNow = phase2
        pullPhases = phases
        await Self.firstOf({ for await _ in settled {} }, { try? await clock.sleep(for: Self.spinnerCap) })
        signposts.endInterval("pull", spinner)
        return run
    }

    private func refreshToday(_ now: Date) async {
        _ = try? await repository.refreshDay(now, mode: .latest, userInitiated: true)
    }

    /// Whichever ends first; the other is cancelled.
    private static func firstOf(_ a: @escaping @Sendable () async -> Void, _ b: @escaping @Sendable () async -> Void) async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await a() }
            group.addTask { await b() }
            await group.next()
            group.cancelAll()
        }
    }

    /// Revalidates Today: the day, 90 days of scores, the user, the readiness week and the
    /// insights, each only when stale and each on its own (one failing leaves the others updated).
    /// `force` fetches regardless; `touched` (days a sync queued for rescoring) asks for data newer
    /// than now. Bootstrap, app active, the demo toggle, a rescore. Shows no error itself.
    func refresh(force: Bool = false, touched: [String] = []) async {
        guard hasDataSource else { return }
        // Offline: keep what's on screen (the cache); no request, no error.
        guard isDemo || env.connectivity.isOnline else { return }
        let now = now
        let todayKey = DayFormat.string(from: now)
        let days: ReadMode = !touched.isEmpty ? .changed(since: now) : force ? .latest : .ifStale
        let other: ReadMode = force ? .latest : .ifStale
        let from = DayFormat.shift(now, days: -(Self.historyDays - 1))
        await withTaskGroup(of: Void.self) { group in
            group.addTask { _ = try? await self.repository.refreshDay(now, mode: days) }
            group.addTask { try? await self.repository.refreshHistory(from: from, to: now, mode: days) }
            group.addTask { try? await self.repository.refreshUser(mode: other) }
            group.addTask { try? await self.repository.refreshTrend(.readiness, .week, mode: days) }
            group.addTask { try? await self.repository.refreshInsights(mode: days) }
            for key in Set(touched) where key != todayKey {
                guard let date = DayFormat.date(from: key) else { continue }
                group.addTask { _ = try? await self.repository.refreshDay(date, mode: .changed(since: now)) }
            }
        }
    }

    /// After a sync (or a silent push): today, the touched days and the 90-day scores, newer than
    /// now, each on its own. A failed read is recorded per resource and never thrown; only a
    /// cancellation is (the coordinator then reports idle).
    func refreshDays(_ touched: [String], includeToday: Bool = true) async throws {
        guard hasDataSource else { return }
        let now = now
        let since = ReadMode.changed(since: now)
        let todayKey = DayFormat.string(from: now)
        let from = DayFormat.shift(now, days: -(Self.historyDays - 1))
        await withTaskGroup(of: Void.self) { group in
            if includeToday { group.addTask { _ = try? await self.repository.refreshDay(now, mode: since) } }
            for key in Set(touched) where key != todayKey {
                guard let date = DayFormat.date(from: key) else { continue }
                group.addTask { _ = try? await self.repository.refreshDay(date, mode: since) }
            }
            group.addTask { try? await self.repository.refreshHistory(from: from, to: now, mode: since) }
            // My Day: the touched days' activities too (a tracker's workout arriving can merge with one), only
            // the strip's week: a resync can touch 90 days.
            if env.flags.isOn(.todayMyDay) {
                let week = Set(DayFormat.days(endingAt: now, count: DateStrip.length))
                for key in Set(touched) where week.contains(key) {
                    group.addTask { _ = try? await self.repository.refreshActivities(key, mode: since) }
                }
            }
        }
        try Task.checkCancellation()
    }

    // MARK: staleness and the error card

    /// What the read pipeline knows per resource. Today's `fetchedAt` is the current day's row's
    /// (exact across midnight and relaunches); history's is the later of the record's and the
    /// store's newest past score, so a cache from before the record isn't "never loaded".
    /// Two SwiftData fetches: for Sync details and `readsChanged`, never in Today's `body`.
    var resourceStates: [ReadResource: ResourceState] {
        _ = env.reads.revision                  // Sync details re-renders when the record changes
        var states = env.reads.states
        states[.today, default: ResourceState()].fetchedAt = repository.detailFetchedAt(todayKey)
        if let stored = repository.newestPastScoreFetchedAt(before: todayKey) {
            let recorded = states[.history]?.fetchedAt
            states[.history, default: ResourceState()].fetchedAt = max(recorded ?? stored, stored)
        }
        return states
    }

    private var readsOnline: Bool { isDemo || env.connectivity.isOnline }

    /// The calm card on Today, or nil (`RefreshPolicy.issue`).
    var refreshIssue: RefreshIssue? {
        guard hasDataSource else { return nil }
        return RefreshPolicy.issue(for: refreshInputs, now: now, online: readsOnline)
    }

    /// "Showing data from 14:05" on the status line, or nil (`RefreshPolicy.staleSince`).
    var staleSince: Date? {
        guard hasDataSource else { return nil }
        return RefreshPolicy.staleSince(for: refreshInputs, now: now, online: readsOnline)
    }

    /// A signed-out error's "Sign in" (Today's card, Sleep's failed night): back to Welcome to sign in again.
    func signInAgain() async {
        await env.auth.signOut(reason: .sessionExpired)
    }

    /// Forget what's shown (account changed, demo mode switched): reads in flight stop, their
    /// record goes. Sign-out wipes the account's store; demo data's starts over here, empty at once.
    func reset() {
        env.mealPhotoPendingDeletion.forget()
        recognitionMemoryErasure = nil
        pullNow?.cancel()
        pullPhases?.cancel()
        env.reads.reset()
        repository.reset()
        lastNight = nil
        syncTodayReloadedAt = nil
        syncStatusRevision += 1
        demoSyncAt = nil
        demoSyncInFlight = false
        activeNutritionBriefing = nil
        // The body-setting editors' words and the value on its way are the account's, or demo data's: on the other side of
        // the switch they go, and nothing waits for an answer meant for this side (C3 review 2, item 1).
        for forget in accountStateForgetters { forget() }
        // Activities typed in demo mode, on the phone and on the demo platform, go with the account or the switch,
        // and so does an upload of them (or of the account's) in flight.
        env.uploader.accountChanged()
        env.activities.accountChanged()
        (env.demoAPI as? MockPlatformAPI)?.activitySource.reset()
        // And what demo's training import put on the demo platform, and the workouts logged on it (ADR 0019): one the
        // exit discarded doesn't come back with Demo data on again.
        (env.demoAPI as? MockPlatformAPI)?.trainImportSource.reset()
        (env.demoAPI as? MockPlatformAPI)?.trainSource?.reset()
        (env.demoAPI as? MockPlatformAPI)?.resetRecovery()
        readsChanged(.record)
    }

    /// Signed out, signed in, or another account (`auth.accountID` changed from `old`). Leaving an
    /// account forgets its screens; every change, a sign-in after an expired session included,
    /// gives the read record to the account now signed in (never what failed while signed out).
    func accountChanged(from old: String?) {
        if old != nil {
            reset()
        } else if !env.reads.ownsRecord {
            // A cold restore's config read may already have loaded this account's record.
            env.reads.reset()
        }
    }

    // MARK: accounts: activities (design.md §8.4)

    /// The previous account's export (shown, failed): ScreenModels connects the profile's `forgetExport()`.
    @ObservationIgnored var onForgetAccountState: (@MainActor () -> Void)?
    /// Others that forget the previous account's state at the same moment, each adding itself (the body-setting editors:
    /// their words and the value on its way).
    @ObservationIgnored private var accountStateForgetters: [@MainActor () -> Void] = []

    func forgetsAccountState(_ forget: @escaping @MainActor () -> Void) {
        accountStateForgetters.append(forget)
    }

    /// RyftApp: `auth`'s account hooks run these, inside the sign-in, sign-out, deletion or wipe itself. Signed in
    /// at launch, the store is put right once (privacy review N1): a kill between the SDK saving another account's
    /// session and the purge's save leaves the other account's rows (and journal reminder settings), and a kill after an unpark leaves none parked.
    /// `apiStatus`: whose requests the wipe forgets (`APIStatus.forgetRequests`; the app's shared one by default).
    func bindAccountHooks(_ auth: AuthService, apiStatus: APIStatus? = nil) {
        let apiStatus = apiStatus ?? .shared
        auth.onAccountWillChange = { [weak self] from, to, reason in
            self?.accountWillChange(from: from, to: to, reason: reason)
        }
        auth.onWipe = { [weak self] wipe in
            // The leaving account's requests are forgotten before the next session is published: a late answer
            // for them (a 403's gate, a 503) is never recorded as the next account's (its consent record included).
            apiStatus.forgetRequests()
            self?.wiped(wipe)
        }
        // Nothing more goes up for an account being deleted, and an answer in flight is dropped.
        auth.onAccountDeletionStart = { [weak self] in self?.env.uploader.accountChanged() }
        auth.onAccountDeleted = { [weak self] account in
            (self?.env.persistence as? TrainStore)?.purgeErasures(forDeletedAccount: account)
        }
        // Diagnostics and analytics close (`isLeaving` is already true) before push deregistration is awaited.
        auth.onLeaveStart = { [weak self] in
            self?.env.crashReporting.accountWillLeave()
            self?.env.analytics.reevaluate()
            self?.env.mealPhotoPendingDeletion.forget()
        }
        if let account = auth.accountID {
            env.activities.purge(notBelongingTo: account)
            env.activities.unpark(account: account)
            (env.persistence as? TrainStore)?.unpark(account: account)
            JournalReminderStore.wipe(defaults: env.defaults, keeping: account)
        }
    }

    /// Before the new session (or none) is published, so before the first upload and My Day's first read: another
    /// account's activities, nights and chunks go, parked or not, purged by the incoming id (never
    /// `activities.account`, which is demo data's while it's on); the same account's parked rows come back; and
    /// nothing in flight or cached of the previous account survives (`forgetActivityState`). The journal reminder's
    /// setting a session expiry parked goes the same way: only the incoming account's stays (review N-4). Train's
    /// unowned workouts it parked come back for the same account only, quarantined, to claim in Sync details (RFT-124);
    /// another account's stay hidden and unsent.
    func accountWillChange(from old: String?, to new: String?, reason: AuthService.SignOutReason?) {
        if old != nil {
            env.crashReporting.accountWillLeave()
            // The local pass timestamp belongs to the outgoing account, just like the status snapshot below.
            if old != new { settings.lastSync = nil }
        }
        if let new {
            env.activities.purge(notBelongingTo: new)
            env.activities.unpark(account: new)
            (env.persistence as? TrainStore)?.unpark(account: new)
            JournalReminderStore.wipe(defaults: env.defaults, keeping: new)
        }
        forgetActivityState()
    }

    /// Inside every wipe (sign-out, expiry, deletion, another account), a runloop before `accountChanged(from:)`.
    func wiped(_ wipe: AuthService.Wipe) {
        env.crashReporting.accountWillLeave()
        // Drop the analytics queue and ID before notifying the rest of the app.
        env.analytics.accountLeft()
        forgetActivityState()
    }

    /// The uploader stops (answers in flight are dropped), decoded read models go (the wipe changed the store
    /// underneath), demo data's activities start over on the phone and on the demo platform (A1 review, N-3), and
    /// the previous account's export goes.
    private func forgetActivityState() {
        env.mealPhotoPendingDeletion.forget()
        recognitionMemoryErasure = nil
        env.uploader.accountChanged()
        repository.invalidate()
        // What the widget takes from the account besides the store: its sync status and tonight's bedtime. After the
        // invalidation, so a publish their change starts reads the wiped store, never a memo of the account. Bedtime
        // first, so every publish in between carries less, not more.
        repository.tonightBedtime = nil
        syncStatus = nil
        env.activities.accountChanged()
        (env.demoAPI as? MockPlatformAPI)?.activitySource.reset()
        // The export of what was just wiped (privacy review 3).
        onForgetAccountState?()
        for forget in accountStateForgetters { forget() }
    }

    /// A value for sex or weight that no consent on this phone covers (`ConsentState.coversBodyDetails`): nothing was sent,
    /// and the caller holds it (#170).
    struct BodyDetailsHeld: Error {}

    /// `PATCH /v1/me`; a failure is the caller's to show (the setting's form, inline). An answer that arrives after a
    /// sign-out (another account, the Demo data switch) is dropped unwritten, as is one a change of the user begun
    /// meanwhile may have overtaken. Returns `false` in those cases, when a learning change needs a fresh read and
    /// the cache accepts none, and when the read after it shows other values than it sent (`Repository.PatchedUser`).
    @discardableResult
    func patchUser(_ patch: UserPatch) async throws -> Bool {
        try await patchUser(patch, begun: repository.userChange(), via: source)
    }

    /// The same, begun at `change` and sent to `source`, both taken by the caller in the step the change began: one that
    /// sends it from a task of its own (`BodySettingsEditor`) sends it for that moment's account and platform, not the
    /// task's first turn's (the Demo data switch can come in between).
    func patchUser(_ patch: UserPatch, begun change: Repository.UserChange, via source: PlatformAPI) async throws -> Bool {
        try await patchUserAnswer(patch, begun: change, via: source) == .stored
    }

    /// The same, saying what became of the answer: `differs` when a read of the user after it was accepted and doesn't
    /// hold what it sent (`UserPatch.isHeld(by:)`), so the editor says so instead of "Saved." (PR #255 review, 1).
    func patchUserAnswer(_ patch: UserPatch, begun change: Repository.UserChange,
                         via source: PlatformAPI) async throws -> Repository.PatchedUser {
        // Sex and weight go only for the account and store they were asked for: one begun before a sign-out, another
        // account or the Demo data switch isn't sent. Other settings keep going to the platform they were begun on.
        if patch.carriesBodyDetails, !repository.isCurrent(change) { throw CancellationError() }
        if patch.goalDetail != nil {
            guard repository.isCurrent(change), user?.servesGoalDetail == true else { throw CancellationError() }
        }
        var patch = patch
        // Sex and weight need this process's own word that the server takes them (#170): a cached user is display only,
        // so RYFT is asked once first. Without it they're dropped from the body, as on a server without them.
        if patch.carriesBodyDetails, !isDemo, user?.servesBodyFields == true, !repository.takesBodyFields {
            _ = try? await repository.readUserBack(since: env.clock.now())
            if !repository.isCurrent(change) { throw CancellationError() }
        }
        let takesBodyFields = isDemo ? user?.servesBodyFields == true : repository.takesBodyFields
        if user?.servesBodyFields != true || !takesBodyFields, patch.goal != nil || patch.carriesBodyDetails {
            if user?.servesBodyFields != true { patch.goal = nil }
            patch.sex = nil
            patch.weightKg = nil
            guard !patch.isEmpty else { return .dropped }
        }
        // A value for sex or weight leaves only under a consent that covers it (#170, `ConsentState.coversBodyDetails`);
        // a clear always goes (D316).
        if patch.setsBodyDetails, !isDemo, !env.consent.coversBodyDetails(of: user) { throw BodyDetailsHeld() }
        let fetchRevision = repository.userFetchRevision
        let patched: User
        if patch.setsBodyDetails || patch.goalDetail != nil, !isDemo {
            // The same check again at the transport boundary, right before each attempt leaves (after the bearer and App
            // Attest awaits, and every retry's wait): binding, capability and consent can change while it waits (#170,
            // Codex round 2). The clear-only path below never asks.
            // Another account or store, or a server that stopped taking them: not sent, and no consent can help.
            // Consent no longer covering them: held for it.
            let setsBody = patch.setsBodyDetails
            let setsGoalDetail = patch.goalDetail != nil
            let check: @MainActor @Sendable () throws -> Void = { [weak self] in
                guard let self, self.repository.isCurrent(change), !self.auth.isLeaving, !self.auth.isDeletingAccount else {
                    throw CancellationError()
                }
                if setsGoalDetail, self.user?.servesGoalDetail != true { throw CancellationError() }
                if setsBody {
                    guard self.user?.servesBodyFields == true, self.repository.takesBodyFields else { throw CancellationError() }
                    guard self.env.consent.coversBodyDetails(of: self.user) else { throw BodyDetailsHeld() }
                }
            }
            patched = try await APIClient.$userPatchCheck.withValue(check) {
                try await env.auth.withBoundAccount(AccountBinding(env)) { try await source.patchMe(patch) }
            }
        } else if patch.carriesBodyDetails, !isDemo {
            patched = try await env.auth.withBoundAccount(AccountBinding(env)) { try await source.patchMe(patch) }
        } else if patch.recognitionMemory?.enabled == true {
            guard env.mealPhotoEnabled else { throw CancellationError() }
            patched = try await APIClient.$uploadFeature.withValue(.photo) { try await source.patchMe(patch) }
        } else {
            patched = try await source.patchMe(patch)
        }
        return await repository.storePatchedUser(patched, asOf: change, sentAtFetchRevision: fetchRevision,
                                                 changesRecognitionMemory: patch.recognitionMemory != nil,
                                                 changesGoalDetail: patch.goalDetail != nil, holds: patch.isHeld(by:))
    }

    enum RecognitionMemoryErasure: Equatable {
        case erasing, erased, failed(SettingsWriteFailure, details: String?)
    }

    /// Privacy can be reopened while the erasure is out or after its answer.
    func recognitionMemoryErasure(for owner: AccountBinding) -> RecognitionMemoryErasure? {
        guard owner.isCurrent(in: env), recognitionMemoryErasure?.owner == owner,
              !auth.isLeaving, !auth.isDeletingAccount else { return nil }
        return recognitionMemoryErasure?.outcome
    }

    func eraseRecognitionMemory(confirmedFor owner: AccountBinding) async {
        guard owner.demo || owner.account != nil, owner.isCurrent(in: env), !auth.isLeaving, !auth.isDeletingAccount,
              recognitionMemoryErasure(for: owner) != .erasing else { return }
        let id = UUID()
        guard owner.demo || env.connectivity.isOnline else {
            recognitionMemoryErasure = (owner, id, .failed(.offline, details: nil))
            return
        }
        let source = self.source
        recognitionMemoryErasure = (owner, id, .erasing)
        func isCurrent() -> Bool { owner.isCurrent(in: env) && recognitionMemoryErasure?.id == id }
        do {
            try await SettingsWrite.answer(in: env) {
                guard isCurrent(), !self.auth.isLeaving, !self.auth.isDeletingAccount else { throw CancellationError() }
                if owner.demo { try await source.deleteRecognitionMemory() }
                else { try await self.auth.withBoundAccount(owner) { try await source.deleteRecognitionMemory() } }
            }
            guard isCurrent() else { return }
            recognitionMemoryErasure?.outcome = .erased
        } catch {
            guard isCurrent() else { return }
            recognitionMemoryErasure?.outcome = .failed(SettingsWriteFailure(error), details: error.diagnosticDetails)
        }
    }

    // MARK: per-screen data (cache-first, revalidated)

    /// The day's detail: the cached copy when fresh, else the platform's. Offline
    /// with a cached copy it returns the copy; without one it throws.
    func dayDetail(for date: Date) async throws -> DayDetail {
        if let d = try await repository.refreshDay(date) { return d }
        throw APIError.transport(URLError(.notConnectedToInternet))
    }

    /// The cached detail (stale or not), without the network.
    func cachedDayDetail(for date: Date) -> DayDetail? {
        repository.day(DayFormat.string(from: date))
    }

    func cachedSleepRange(_ kind: SleepRangeKind) -> SleepRange? { repository.sleepRange(kind) }

    /// Revalidates a sleep range; `nil` when there's none cached and the platform couldn't be reached.
    func sleepRange(_ kind: SleepRangeKind) async -> SleepRange? {
        try? await repository.refreshSleepRange(kind)
        return repository.sleepRange(kind)
    }

    /// Revalidates a series; an empty one when there's none cached and the platform couldn't be reached.
    func trend(_ metric: TrendMetric, range: TrendRange) async -> TrendSeries {
        try? await repository.refreshTrend(metric, range)
        return repository.trend(metric, range)
            ?? TrendSeries(metric: metric.rawValue, range: range.rawValue, points: [],
                           avg: nil, min: nil, max: nil, baseline: nil)
    }

    /// The cached series, for instant paint.
    func cachedTrend(_ metric: TrendMetric, range: TrendRange) -> TrendSeries? {
        repository.trend(metric, range)
    }

    /// The workout's curve and zones as cached (`WorkoutDetailViewModel` revalidates them itself).
    func cachedWorkoutDetail(_ w: Workout) -> WorkoutDetail? { repository.workout(w.id) }

    /// Loaded, and nothing in the history came from Apple Health: access may be
    /// off or the watch isn't writing to Health (HealthKit never says which).
    var hasNoHealthData: Bool {
        guard !isDemo, lastUpdated != nil, !isLoading else { return false }
        return history.allSatisfy { $0.sleepActualMin == nil && $0.steps == nil && $0.hrvMs == nil && $0.strain == nil }
            && (today?.workouts.isEmpty ?? true)
    }

    func score(for date: Date) -> DailyScore? {
        repository.score(DayFormat.string(from: date))
    }

    /// The day's newest score, from a range refresh or the detail, whichever came last (`Repository.newestScore`).
    func newestScore(for date: Date) -> DailyScore? {
        repository.newestScore(DayFormat.string(from: date))
    }

    // MARK: insights

    var visibleInsights: [Insight] {
        insights.filter { !dismissedInsightIDs.contains($0.id) }
    }

    /// Hides an insight for the rest of the day.
    func dismiss(_ insight: Insight) {
        dismissedInsightIDs.insert(insight.id)
        defaults.set(["day": DayFormat.string(from: env.clock.now()), "ids": Array(dismissedInsightIDs)] as [String: Any],
                     forKey: Self.dismissedKey)
    }

    /// Keeps the previous cards if the call fails.
    private func loadInsights(from src: PlatformAPI) async {
        if let fresh = try? await src.insights() { insights = fresh }
    }

    private func loadDismissed() -> Set<String> {
        guard let stored = defaults.dictionary(forKey: Self.dismissedKey),
              stored["day"] as? String == DayFormat.string(from: env.clock.now()),
              let ids = stored["ids"] as? [String] else { return [] }
        return Set(ids)
    }

    // MARK: private

    private static let dismissedKey = "insights.dismissed"
}

// MARK: - refresh issues

/// Why Today shows the calm error card (ui.md §3): one resource, what failed, since when.
struct RefreshIssue: Equatable, Sendable {
    /// ui.md §3.3 classes. busy: 429/5xx/408 after retries; unreachable: no response; unexpected: `other`.
    enum Reason: Equatable, Sendable { case busy, unreachable, unexpected, signedOut, appTooOld }
    let reason: Reason
    let resource: ReadResource
    /// "Showing data from 14:05"; nil: nothing cached.
    let dataFrom: Date?
    let failures: Int
    let error: ResourceError

    static func reason(for error: ResourceError) -> Reason {
        switch error.kind {
        case .signedOut: return .signedOut
        case .appTooOld: return .appTooOld
        case .transient: return error.status == nil ? .unreachable : .busy
        case .gate, .cancelled, .other: return .unexpected
        }
    }

    /// "Today", "History": what failed, as the Details sheet names it.
    var resourceName: String { resource.displayName ?? resource.rawValue }

    /// "503", or nil without a response.
    var statusText: String? { error.status.map(String.init) }

    /// The Details sheet's rows as plain text (Copy details): what failed, status, code, request ID,
    /// time, data from, failed in a row. No health values.
    @MainActor var copyText: String {
        let none = "—"
        var rows = [
            String(localized: "What failed") + ": " + resourceName,
            String(localized: "HTTP status") + ": " + (statusText ?? "\(none) (\(error.transport ?? String(localized: "No response")))"),
            String(localized: "Code") + ": " + (error.code ?? none),
            String(localized: "Request ID") + ": " + (error.requestID ?? String(localized: "Not available")),
            String(localized: "Time") + ": " + error.at.ISO8601Format(),
            String(localized: "Showing data from") + ": " + (dataFrom?.ISO8601Format() ?? none),
            String(localized: "Failed in a row") + ": " + failures.formatted(),
        ]
        rows.append("RYFT \(AppInfo.version) · \(AppInfo.osVersion)")
        return rows.joined(separator: "\n")
    }
}

/// Whether a failed read shows at all (ADR 0001 §5): pure functions over the recorded states.
/// Under the thresholds a failure changes nothing on screen; offline is never an error.
enum RefreshPolicy {
    static let failuresBeforeIssue = 3

    /// The part of the record `issue` and `staleSince` read: today, history, and any resource whose
    /// last answer says the person can act (signed out, an outdated app). Other resources' reads
    /// change nothing here, so Today doesn't re-render for them.
    static func inputs(_ states: [ReadResource: ResourceState]) -> [ReadResource: ResourceState] {
        states.filter { resource, state in
            resource == .today || resource == .history
                || (state.consecutiveFailures >= 1 && (state.lastError?.kind == .signedOut || state.lastError?.kind == .appTooOld))
        }
    }
    /// What's on screen counts as stale after this long without a successful fetch.
    static let staleAfter: [ReadResource: TimeInterval] = [.today: 2 * 3600, .history: 24 * 3600]

    /// ui.md §2.1 line 7: today's data time, when today (or history) is older than its threshold and
    /// its last fetch failed. nil when offline, fresh, nothing is cached, or the last fetch succeeded.
    static func staleSince(for states: [ReadResource: ResourceState], now: Date, online: Bool) -> Date? {
        guard online, let today = states[.today]?.fetchedAt else { return nil }
        if isStale(.today, states, now: now, minimumFailures: 1) || isStale(.history, states, now: now, minimumFailures: 1) {
            return today
        }
        return nil
    }

    /// ui.md §3.1, in order: offline → nil; signed out (or an outdated app) → that; gates → nil (the
    /// "Action needed" line owns them); today, then history: 3 failures in a row and older than its
    /// threshold, or (nothing cached at all) 1 failure. Other resources never show the card.
    static func issue(for states: [ReadResource: ResourceState], now: Date, online: Bool) -> RefreshIssue? {
        guard online else { return nil }
        for resource in ReadResource.allCases {
            guard let s = states[resource], let error = s.lastError, s.consecutiveFailures >= 1,
                  error.kind == .signedOut || error.kind == .appTooOld else { continue }
            return make(resource, s, error)
        }
        let nothingCached = states[.today]?.fetchedAt == nil && states[.history]?.fetchedAt == nil
        for resource in [ReadResource.today, .history] {
            guard let s = states[resource], let error = s.lastError, error.kind != .gate, error.kind != .cancelled
            else { continue }
            if isStale(resource, states, now: now, minimumFailures: failuresBeforeIssue)
                || (nothingCached && s.consecutiveFailures >= 1) {
                return make(resource, s, error)
            }
        }
        return nil
    }

    /// `minimumFailures` in a row, and no data or data older than the resource's threshold.
    private static func isStale(_ resource: ReadResource, _ states: [ReadResource: ResourceState], now: Date,
                                minimumFailures: Int) -> Bool {
        guard let s = states[resource], s.consecutiveFailures >= minimumFailures,
              let threshold = staleAfter[resource] else { return false }
        guard let fetchedAt = s.fetchedAt else { return true }
        return now.timeIntervalSince(fetchedAt) > threshold
    }

    private static func make(_ resource: ReadResource, _ s: ResourceState, _ error: ResourceError) -> RefreshIssue {
        RefreshIssue(reason: RefreshIssue.reason(for: error), resource: resource, dataFrom: s.fetchedAt,
                     failures: s.consecutiveFailures, error: error)
    }
}

extension UserPatch {
    /// `user` holds every value this change sets that a read of the user echoes as sent: the maximum heart rate, birth
    /// year, baseline, sex and weight, and a manual value given up. Time zone, goal and learning aren't compared (the
    /// platform derives or merges them).
    func isHeld(by user: User) -> Bool {
        if let maxHr, user.maxHr != maxHr { return false }
        if maxHrManual == false, user.maxHrSource == .manual { return false }
        if let birthYear, user.birthYear != birthYear { return false }
        if let sleepBaseMin, user.sleepBaseMin != sleepBaseMin { return false }
        if sleepBaseManual == false, user.sleepBaseSource == .manual { return false }
        if let sex, user.sex != sex { return false }
        if let weightKg, user.weightKg != weightKg { return false }
        return true
    }
}

// MARK: - previews

extension AppState {
    /// Pre-filled with mock data so previews render without awaiting anything.
    static func preview(empty: Bool = false, calibrating: Bool = false, online: Bool = true,
                        auth: AuthService? = nil, coachMarks: Bool = false,
                        flags: [FeatureFlag: Bool] = [:], scenario: TodayScenario? = nil,
                        notifier: MockNotifier? = nil, background: BackgroundAvailability? = nil,
                        defaults: UserDefaults? = nil, demo: Bool = true) -> AppState {
        let s = AppState(env: .preview(online: online, auth: auth, flags: flags, coachMarks: coachMarks,
                                       notifier: notifier, background: background, defaults: defaults, demo: demo))
        s.todayScenario = scenario
        guard !empty else {
            s.previewUnconfigured = true
            return s
        }
        s.history = MockData.history
        s.user = MockData.user
        s.insights = MockData.insights
        s.readinessWeek = MockData.trend(.readiness, range: .week)
        var detail = MockData.todayDetail
        if calibrating {
            detail.score = MockData.calibratingScore
            s.history = Array(MockData.history.suffix(4))
        }
        s.today = detail
        return s
    }
}
