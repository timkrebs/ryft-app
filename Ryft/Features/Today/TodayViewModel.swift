import Foundation
import Observation

/// The morning briefing: greeting and state sentence, readiness against the days
/// before, the three tiles, the 7-day trend and one status line. While data is on its
/// way the gauge's place goes to what's true right now (`TodayStates`): the first
/// import, a night being scored, the baseline being learned.
@MainActor
@Observable
final class TodayViewModel {
    private let state: AppState
    private let sync: SyncService
    private let coordinator: SyncCoordinator
    private let homeSync: HomeSyncModel?
    private let apiStatus: APIStatus
    private let push: PushRegistrar?
    private let onboarding: OnboardingCoordinator?

    /// The one message under the cards, in priority order.
    enum Status: Equatable {
        /// Something only the user can do: agree to the policy, enter the invite code.
        case actionNeeded(OnboardingCoordinator.Step, message: String, action: String)
        /// The platform asked to wait (503 / 429), and the app is retrying.
        case retrying(String)
        /// A read kept failing past its threshold, or one the user can act on (`RefreshPolicy`).
        case refreshIssue(RefreshIssue)
        /// HealthKit couldn't be uploaded; the screens still show the platform's data.
        case syncPaused(message: String, details: String?)
    }

    /// First-run coach marks: gauge → physiology → trends.
    let coachMarks: CoachMarks

    /// Last night as Apple Health has it (`loadHealthFacts`), kept on `AppState` so Sleep's pending night shows the same.
    var lastNightRaw: RawNight? { state.lastNight }
    /// The newest record per source (`loadHealthFacts`).
    private(set) var freshness: [SourceFreshness] = []

    init(state: AppState, sync: SyncService, coordinator: SyncCoordinator, push: PushRegistrar? = nil,
         onboarding: OnboardingCoordinator? = nil, devices: TrackerSelectionStore? = nil, apiStatus: APIStatus? = nil,
         homeSync: HomeSyncModel? = nil) {
        coachMarks = CoachMarks(defaults: state.env.defaults)
        self.state = state
        self.sync = sync
        self.coordinator = coordinator
        self.homeSync = homeSync
        self.push = push
        self.onboarding = onboarding
        self.devices = devices
        self.apiStatus = apiStatus ?? .shared
    }

    /// What the user wears (`devices.setup`): the night hint looks only at those trackers' sources.
    private let devices: TrackerSelectionStore?

    private var env: AppEnvironment { state.env }
    /// Today's row, any standing (a demo scenario's in demo mode).
    private var score: DailyScore? { facts.today }

    var hasDataSource: Bool { state.hasDataSource }
    /// The first word of the account's name (`User.name`, `full_name`); nil when the sign-in gave none (R-N2).
    var firstName: String? { ReadinessCopy.firstName(state.user?.name) }
    /// "Good evening, Alex", or "Good evening" without a name.
    var greeting: String { ReadinessCopy.greeting(at: env.clock.now(), name: firstName) }
    /// Says what the gauge shows, about the same day (ui.md §1.5).
    var sentence: String { content.sentence }
    var isOffline: Bool { !env.connectivity.isOnline }
    /// "No Health data yet", or, after "Not now" on Connect Apple Health, the way back (its "connect" variant).
    var showsHealthHint: Bool {
        if !env.isDemo, env.settings.healthIntroDeclined { return true }
        return state.hasNoHealthData
    }

    /// The gauge's number: the readiness of the day it shows (rows A and D), else nil.
    var readiness: Double? { content.readiness }

    /// Only once there's a score to point at.
    var showsCoachMarks: Bool {
        hasDataSource && score.map { $0.standing != .unscored } == true && coachMarks.step != nil
    }
    var readinessWeek: [TrendPoint] { state.readinessWeek?.points ?? [] }
    /// Only for today's settled score (row A): a calibrating or borrowed number has no fair comparison.
    var readinessDelta: MetricDelta? { content.readinessDelta }
    /// "Recalculating your baselines" (row D) or why the baselines can't fill (row B), under the gauge.
    var gaugeNote: TodayPresentation.Note? { content.gaugeNote }
    /// What VoiceOver adds to the readiness gauge's value: the note, and the day when it isn't today.
    var gaugeSpokenNote: String? { content.gaugeSpokenNote }

    // MARK: tiles: one day for all three (ui.md §1)

    /// Hidden while nothing was ever scored (row E), like during the first import.
    var showsTiles: Bool { content.showsTiles }
    var sleepText: String { content.sleepText }
    var recovery: Int? { content.recovery }
    var recoveryText: String { content.recoveryText }
    /// The band word: only for today's score, not for a dimmed or calibrating one.
    var recoveryBand: String? { content.recoveryBand }
    var strainText: String { content.strainText }
    /// Not today's values (the night is being scored, or row D from an earlier day): dimmed and dated.
    var tilesDimmed: Bool { content.tilesDimmed }
    /// Under every tile: the shown day ("Yesterday", "Tue 20 Oct") while dimmed, "calibrating" in row B.
    var tileCaption: String? { content.tileCaption }
    /// Recovery's caption: the day or "calibrating" when there is one, else the band word.
    var recoveryCaption: String? { content.recoveryCaption }
    /// The recovery tile's HRV series: the 7 days ending on the tiles' day, oldest first, nil for a day without one.
    var hrvWeek: [Double?] { content.hrvWeek }
    /// The sleep tile's 7 nights, the last the tiles' day (`.today`).
    var sleepNights: [DotRow.Mark] { content.sleepWeek.marks }
    /// The strain tile's band word ("of 21 · moderate"); nil without a strain.
    var strainBand: TodayStrainBand? { content.strainBand }

    var status: Status? {
        if let step = gate { return Self.actionNeeded(step) }
        if let notice = apiStatus.retryNotice { return .retrying(notice) }
        if let issue = state.refreshIssue { return .refreshIssue(issue) }
        if !state.isDemo, let syncError = sync.lastError, env.settings.isConfigured {
            return .syncPaused(message: String(localized: "Health sync paused: \(syncError)"),
                               details: sync.lastErrorDetails)
        }
        return nil
    }

    /// The calm error card is on screen: the status line then points to it instead of offering its
    /// own "Try again".
    var showsRefreshIssue: Bool { refreshIssueResource != nil }

    /// The resource the card is about, while it's on screen.
    var refreshIssueResource: ReadResource? {
        if case .refreshIssue(let issue) = status { return issue.resource }
        return nil
    }

    /// Bumped when the line's "Couldn't load today · Details" is tapped: Today scrolls to the card.
    private(set) var scrollToIssue = 0

    /// Sync details as a sheet from Today (the status line's tap).
    var showsSyncDetails = false

    // MARK: the gauge's launch entrance (design.md §10, architecture.md §4)

    /// The hero gauge assembles (`OrbitGauge.Entrance.assemble`) until the user has seen it once in this process.
    /// No UserDefaults: `ScreenModels` builds this model once per process (background launches included), so a
    /// foreground return, a tab switch back, a pull-to-refresh or a sign-out and sign-in find it consumed.
    private(set) var assemblesGauge = true

    /// A gauge has appeared on screen while the scene is active (Reduce Motion and Low Power Mode included: the
    /// wrapper fades instead). The playing instance has latched its entrance, so this cannot cut it short.
    func gaugeDidAssemble() {
        guard assemblesGauge else { return }
        assemblesGauge = false
    }

    /// The signed-out card's action: back to Welcome to sign in again.
    func signIn() async {
        await state.signInAgain()
    }

    /// With onboarding, its facts decide (a sync paused only until the account is known
    /// isn't the user's to fix); without it, a sync the platform refused at a gate.
    private var gate: OnboardingCoordinator.Step? {
        onboarding.map { $0.pendingGate } ?? sync.pausedFor.flatMap { hold in
            // Only a gate the user can pass is a step; a policy not known yet isn't.
            if case .gate(let code) = hold { return Self.step(for: code) }
            return nil
        }
    }

    var lastUpdated: Date? { state.lastUpdated }
    /// When today's score was last written, by its detail or a history read (`AppState.scoresUpdatedAt`).
    var scoresUpdatedAt: Date? { state.scoresUpdatedAt }
    var isRefreshing: Bool { state.isLoading || sync.isSyncing }
    var isDemo: Bool { state.isDemo }
    var scoredAt: Date? { score?.computedAt }

    // MARK: in-between states

    /// What the states below are decided from: live, or a demo scenario's (`-RyftScenario`).
    var facts: TodaySyncFacts {
        let now = env.clock.now()
        let todayKey = DayFormat.string(from: now)
        let history = state.history
        var f = TodaySyncFacts(now: now)
        f.engine = sync.engineState
        f.phase = sync.phase
        f.activity = sync.activity
        f.waitingForUnlock = sync.waitingForUnlock
        f.online = env.connectivity.isOnline
        f.gate = gate
        f.syncFailed = !state.isDemo && sync.lastError != nil && env.settings.isConfigured
        f.loadIssue = state.refreshIssue?.reason
        f.isLoading = state.isLoading
        f.isDemo = state.isDemo
        f.syncs = !state.isDemo && env.auth.isSignedIn && env.settings.isConfigured && env.health.isAvailable
        f.status = state.syncStatus
        // The day's newest score between the opened detail and the range row, the one the widget shows too.
        f.today = state.repository.latestScore(todayKey)
        f.prior = history.filter { $0.day < todayKey }
        f.hasScoredDay = (history + [f.today].compactMap { $0 }).contains(where: TodayStates.isScored)
        f.lastUpdated = state.lastUpdated
        f.expectedScoringSec = sync.lastScoring?.expectedWithinSec
        f.lastNight = lastNightRaw
        f.freshness = devices?.worn(freshness) ?? freshness
        f.scoringSince = sync.scoringSince(pendingDays: state.syncStatus?.pendingDays ?? [])
        f.statusReadAt = sync.statusReadAt
        f.scoringWord = sync.scoringLedger[todayKey]
        // What the calibration note may say about the tracker (design.md §7 rev. 2 §2): only with the flag on, and
        // only for a row whose note may name it (`no_*`, a `short_history` row with an absent signal). `facts` runs
        // several times per body and on every tick, and the
        // catalog's first read may decode the bundled copy: nothing else here should pay for it.
        f.devicesSetup = env.flags.isOn(.devicesSetup)
        if f.devicesSetup, let devices, f.today?.calibrationNamesTracker == true {
            let ids = devices.trackers
            if !ids.isEmpty {
                let catalog = env.trackerCatalog
                f.trackers = ids.compactMap(catalog.tracker)
            }
        }
        if let scenario = state.todayScenario { f = scenario.apply(to: f) }
        // Names for the sources on screen (§5), resolved once per set of sources and catalog version; nothing
        // to name before HealthKit answered (the first frame).
        let refs = f.sourceRefs
        if !refs.isEmpty {
            let catalog = env.trackerCatalog
            if sourceApps.refs != refs || sourceApps.version != catalog.version {
                sourceApps = (refs, catalog.version, SourceApp.resolve(refs, in: catalog))
            }
            f.sourceApps = sourceApps.apps
        }
        return f
    }

    /// The last names resolved (`facts`), and for which sources and catalog.
    @ObservationIgnored private var sourceApps: (refs: Set<SourceRef>, version: String, apps: [SourceRef: SourceApp]) = ([], "", [:])

    var hero: TodayHero { TodayStates.hero(facts) }
    /// Gauge, tiles and note, decided once from the same facts (`TodayPresentation.decide`).
    var presentation: TodayPresentation { TodayPresentation.decide(facts.scores) }
    /// Everything Today shows about the day from one `facts` build and one `decide`: `TodayView`
    /// takes it once per body (each accessor above builds both again).
    var content: TodayContent { content(recovery: nil) }

    func content(recovery: RecoveryCheckinStore?) -> TodayContent {
        let f = facts
        let ring = recovery.map {
            RecoveryRing.resolve(todayScore: f.today, status: $0.status, accountDay: $0.ringDay, shownDay: f.scores.day,
                                 flag: $0.enabled && $0.availability != .notLive)
        } ?? .none
        let p = TodayPresentation.decide(f.scores, recovery: ring)
        // The opened detail's night belongs to its own row: only the day the detail was opened for, and never under a
        // demo scenario, whose row stands for the whole day (a row without a night shows "–", not demo data's night).
        let ownDetail = state.todayScenario == nil && state.today?.score.day == f.today?.day
        return TodayContent(facts: f, presentation: p, hero: TodayStates.hero(f, presentation: p),
                            hasDataSource: hasDataSource, readinessWeek: readinessWeek,
                            detailSleepMin: ownDetail ? state.today?.sleep?.totalMin : nil)
    }
    /// The import's slim row under the header, once a day is scored and the backfill goes on.
    var importRow: ImportProgress? { TodayStates.importRow(facts) }
    var syncLine: SyncLine {
        var signedOut = false
        if case .refreshIssue(let issue) = status { signedOut = issue.reason == .signedOut }
        return TodayStates.line(facts, staleSince: state.staleSince, card: refreshIssueResource, signedOut: signedOut)
    }
    var watchHint: WatchSyncHint? { TodayStates.watchHint(facts) }
    /// Last night from Apple Health beside the pending gauge (raw totals, not a score); not while
    /// waiting for sleep, when no night has arrived.
    var rawNight: RawNight? { content.rawNight }

    /// When nothing else will ask the platform after the slow threshold (a start from a status read, after a
    /// relaunch or another device's upload; a wait that gave up before it), one GET /v1/me/sync at the
    /// threshold decides between "Scoring…" and "Taking longer than usual". A one-shot per start, not a loop:
    /// Today runs it per start (`.task(id:)`), so a new start, its end or another account cancels it.
    func confirmSlowScoring() async {
        let f = facts
        guard let since = f.scoringSince, f.phase != .awaitingScores, homeSync?.hasUnconfirmedUpload != true else { return }
        let due = since.addingTimeInterval(TodayStates.slowThreshold(f.status?.expectedWithinSec ?? f.expectedScoringSec))
        if let read = f.statusReadAt, read >= due { return }
        let wait = due.timeIntervalSince(env.clock.now())
        if wait > 0 {
            do { try await env.clock.sleep(for: .milliseconds(Int((wait * 1000).rounded(.up)))) } catch { return }
        }
        guard !Task.isCancelled, homeSync?.hasUnconfirmedUpload != true,
              sync.scoringSince(pendingDays: state.syncStatus?.pendingDays ?? []) == since else { return }
        await coordinator.refreshStatus()
    }

    /// What `confirmSlowScoring` is scheduled for: the start, and whether a waiting coordinator asks instead.
    var slowScoringCheck: [Double] {
        [sync.scoringWaitStart?.timeIntervalSince1970 ?? -1, sync.phase == .awaitingScores ? 1 : 0]
    }

    /// Reloads `lastNightRaw` and `freshness` when a sync ends or the day is fetched again.
    var healthFactsKey: Date? { sync.engineState.updatedAt ?? state.lastUpdated }

    /// Last night from Apple Health and the newest record per source: HealthKit only (cheap
    /// queries), off the main actor. Locked phone or no access: nothing, quietly. After "Not now" on Connect Apple
    /// Health no read at all, as for the sync (`SyncService`).
    func loadHealthFacts() async {
        guard !state.isDemo, env.auth.isSignedIn, env.health.isAvailable, !env.settings.healthIntroDeclined else { return }
        let health = env.health
        let now = env.clock.now()
        let night = try? await health.lastNight(before: now)
        let sources = (try? await health.newestRecords(since: now.addingTimeInterval(-TodayStates.freshnessWindow))) ?? []
        // The catalog's first parse off the main actor, before the facts name these sources.
        if night != nil || !sources.isEmpty { _ = await TrackerCatalog.loadBundled() }
        state.lastNight = night
        freshness = sources
    }

    /// The status line's tap: the gate's screen, else Sync details (nothing while waiting for the unlock).
    func resolveLine() {
        switch syncLine {
        case .actionNeeded(let step): resolve(step)
        case .waitingForUnlock: break
        case .issue: scrollToIssue += 1
        default: showsSyncDetails = true
        }
    }

    /// Try again (the line and the card), like pull to refresh: the upload starts, today and the sync
    /// status load at once, the rest after the upload (`AppState.pullToRefresh`).
    func refresh() async {
        if let homeSync {
            await homeSync.sync(trigger: .homescreenPullToRefresh)
        } else {
            await state.pullToRefresh(coordinator: coordinator)
        }
    }

    func open(_ tab: AppTab) {
        if tab == .profile { state.openProfile() } else { state.selectedTab = tab }
    }

    /// "Review" / "Enter code": the gate's screen, again.
    func resolve(_ step: OnboardingCoordinator.Step) { onboarding?.show(step) }

    private static func step(for gate: APIErrorCode) -> OnboardingCoordinator.Step {
        gate == .inviteRequired ? .invite : .consent
    }

    private static func actionNeeded(_ step: OnboardingCoordinator.Step) -> Status {
        switch step {
        case .invite:
            return .actionNeeded(.invite, message: String(localized: "Action needed: enter your invite code to use RYFT."),
                                 action: String(localized: "Enter code"))
        case .consent, .aboutYou, .wear:
            return .actionNeeded(.consent,
                                 message: String(localized: "Action needed: agree to the privacy policy. Nothing syncs until you do."),
                                 action: String(localized: "Review"))
        }
    }

    // MARK: feature flags

    var showsTrain: Bool { env.flags.isOn(.trainEnabled) }

    // `today.redesign` (last night's hypnogram under the tiles) stays in `Seams`, unused: Nocturne's Sleep tile and the
    // Sleep tab show the night (L22).
    // TODO(physiology.card): reserved by the platform; read in Debug → Feature flags, no card yet.

    // MARK: push pre-prompt

    /// After the first sync, before iOS asked; never on top of the coach marks.
    var showsPushPrompt: Bool { (push?.showsPrePrompt ?? false) && !showsCoachMarks }
}

/// What Today shows about the day, from one read of its facts and one decision. A value: `TodayView`
/// takes it once per body and its sections read from it.
struct TodayContent {
    let facts: TodaySyncFacts
    let presentation: TodayPresentation
    let hero: TodayHero
    let hasDataSource: Bool
    /// The 7-day readiness trend, for row A's delta and the Trends card.
    let readinessWeek: [TrendPoint]
    /// Today's opened night, for a row from before `sleep_actual_min`.
    let detailSleepMin: Int?

    private var tiles: TodayPresentation.Tiles { presentation.tiles }

    private var presentedReadiness: Int? {
        switch presentation.gauge {
        case .readiness(let value): value
        case .pending: tiles.source?.readiness
        case .baselines, .firstImport: nil
        }
    }

    var coachScoreGuideDisplay: CoachScoreGuideDisplay {
        guard showsTiles, let source = tiles.source else { return .unavailable }
        return CoachScoreGuideDisplay(day: source.day, readiness: presentedReadiness,
                                      recovery: recovery, recoveryConfidence: recoveryConfidence,
                                      sleep: .init(minutes: sleepMinutes, need: source.sleepNeedMin,
                                                   performance: source.sleepPerformance), strain: source.strain)
    }

    var scoreGuide: ScoreGuideContent {
        let blocker: CalibrationBlocker?
        if case .blocked(let resolved) = presentation.note {
            blocker = resolved
        } else {
            blocker = nil
        }
        // The gauge and tiles supply the shown values and day.
        let shown = ScoreGuideContent.Shown(readiness: presentedReadiness, recovery: recovery,
                                            recoveryConfidence: recoveryConfidence,
                                            sleepMinutes: sleepMinutes, day: tilesDimmed ? tileCaption : nil)
        return ScoreGuideContent(score: tiles.source, blocker: blocker, shown: shown)
    }

    /// Says what the gauge shows, about the same day (ui.md §1.5). Empty when today couldn't load and nothing is cached:
    /// the status row and the error card say why, and nothing has been shown to describe (VN2).
    var sentence: String {
        guard hasDataSource else { return String(localized: "Let's get you set up.") }
        if hero.isImporting { return String(localized: "Your history is on its way.") }
        let p = presentation
        switch p.gauge {
        case .pending(let night):
            // The gauge and the line say what's happening to the night (the hint card where it is); this says
            // what the dimmed number is, and from which day.
            guard night.previousReadiness != nil else {
                return night.waitingForSleep ? String(localized: "Last night hasn't reached RYFT yet.")
                    : String(localized: "Your night is being scored.")
            }
            if let day = night.previousDay,
               !Calendar.current.isDate(day, inSameDayAs: DayFormat.shift(facts.now, days: -1)) {
                // A gap day before last night (a night without the watch): its date, as the gauge and tiles have it.
                let date = day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
                return String(localized: "Readiness from \(date), until last night is scored.")
            }
            return String(localized: "Yesterday's readiness, until last night is scored.")
        case .baselines:
            return String(localized: "Your baselines are still forming.")
        case .readiness where p.note?.isBlocked == true:
            // N1 / N2, whatever the row's reason (a `short_history` row is N1 early when the setup knows).
            return ReadinessCopy.blockedSentence(readiness: facts.today?.readiness)
        case .readiness where p.note == .needsVitals || p.note.map(Self.isLearning) == true:
            // The platform's readiness while its baselines fill (S2) or can't (L); the note under the gauge says
            // which.
            return String(localized: "Your baselines are still forming.")
        case .readiness where p.row == .recalculating:
            guard p.tiles.isEarlierDay, let day = p.tiles.source?.date else {
                return String(localized: "Your baselines are being recalculated.")
            }
            // A date, never "Yesterday": the sentence reads "Readiness from Tue 20 Oct, …" in both languages.
            let date = day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            return String(localized: "Readiness from \(date), while your baselines are recalculated.")
        case .readiness, .firstImport:
            // Nothing to show because the day couldn't load: no sentence. "Your scores appear after the first synced
            // night" is what a failed load can't know, and the status row and the card already say why (VN2).
            if facts.today == nil, facts.loadIssue != nil { return "" }
            return ReadinessCopy.sentence(score: facts.today)
        }
    }

    private static func isLearning(_ note: TodayPresentation.Note) -> Bool {
        if case .learning = note { return true }
        return false
    }

    /// The gauge's number: the readiness of the day it shows, else nil.
    var readiness: Double? {
        guard case .readiness(let value) = presentation.gauge else { return nil }
        return value.map(Double.init)
    }

    /// The orbit Today draws for the `.score`, `.calibrating` and `.pending` heroes, and the widget from the snapshot:
    /// `OrbitGaugeMode(p)`.
    var orbit: OrbitGaugeMode { OrbitGaugeMode(presentation) }

    /// The band word under the readiness gauge: not where a calibration note takes its line (S2, N1); row A's,
    /// and path L's rows as before.
    var showsReadinessBand: Bool { presentation.note?.isCalibration != true }

    /// Only for today's settled score (row A): a calibrating or borrowed number has no fair comparison.
    var readinessDelta: MetricDelta? { presentation.showsDelta ? .vsSevenDayMean(readinessWeek) : nil }

    /// "Recalculating your baselines" (row D) or why the baselines can't fill (row B), under the gauge.
    var gaugeNote: TodayPresentation.Note? { hero.isImporting ? nil : presentation.note }

    /// What VoiceOver adds to the readiness gauge's value (rows D and B with a readiness): the note, and the
    /// day when it isn't today. Under the baselines gauge the note is read on its own.
    var gaugeSpokenNote: String? {
        let p = presentation
        guard case .readiness = p.gauge, let note = gaugeNote else { return nil }
        guard p.tiles.isEarlierDay, let day = p.tiles.source?.date else { return note.text }
        let date = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return note.text + ". " + String(localized: "From \(date)")
    }

    /// Hidden while nothing was ever scored (row E), like during the first import, and beside a night being scored
    /// with no scored day before it: there is no day for them to show (design.md §P4-5, "Pending, nothing scored").
    var showsTiles: Bool {
        guard !hero.isImporting, presentation.row != .firstImport else { return false }
        if case .pending = presentation.gauge, tiles.source == nil { return false }
        return true
    }
    /// The night the Sleep tile shows, in minutes asleep; nil: "–".
    var sleepMinutes: Int? {
        guard let day = tiles.source else { return nil }
        // Today's detail has the night when the row predates `sleep_actual_min`; an earlier day stands alone.
        return day.sleepActualMin ?? (tiles.isEarlierDay ? nil : detailSleepMin)
    }
    /// "7:48" (`Fmt.clock`), the unit "h" beside it; "–" without a night.
    var sleepText: String { Fmt.clock(minutes: sleepMinutes) }
    /// Not beside the baselines counter (`Tiles.withholdsRecovery`): "—" there.
    var recovery: Int? { tiles.recovery }
    var recoveryConfidence: RecoveryConfidence? { tiles.estimateConfidence }
    var recoveryText: String { Fmt.percent(recovery) }
    /// The band word: only for today's score, not for a dimmed or calibrating one. It stays under a calibration
    /// note (S2, N1): the tile's tint shows the band anyway, and a Garmin account would otherwise never see it.
    var recoveryBand: String? {
        guard tiles.estimateConfidence == nil, !tiles.isEarlierDay, !tiles.calibrating else { return nil }
        return recovery.map { MetricSpec.scoreBand(Double($0)).label }
    }
    var strainText: String { Fmt.strain(tiles.source?.strain) }
    /// The coach brief's Train needle (plan §13.6): Today's own strain from the score read, never the brief's, with the
    /// day it is for. The model draws it only against a brief of that same day (`CoachBriefModel.presentation`): an
    /// earlier day's strain against today's range, or today's against yesterday's, would be a false comparison.
    var strainSoFar: CoachBriefModel.DayStrain? {
        guard let source = tiles.source, let strain = source.strain else { return nil }
        return CoachBriefModel.DayStrain(day: source.day, value: strain)
    }
    /// Not today's values (the night is being scored, or row D from an earlier day): dimmed and dated.
    var tilesDimmed: Bool { tiles.source != nil && tiles.isEarlierDay }
    /// Under every tile: the shown day ("Yesterday", "Tue 20 Oct") while dimmed, "calibrating" in row B.
    var tileCaption: String? {
        guard let day = tiles.source else { return nil }
        if tiles.isEarlierDay { return Fmt.dayTitle(day.date, today: facts.now) }
        if tiles.calibrating { return Self.calibratingCaption }
        return nil
    }
    /// Recovery's caption: the day or "calibrating" when there is one, else the band word; "calibrating" beside
    /// the counter, where the tile shows "—" (F3).
    var recoveryCaption: String? {
        if recoveryConfidence != nil { return RecoveryRing.estimatedCaption }
        return tileCaption ?? (tiles.withholdsRecovery && tiles.source != nil ? Self.calibratingCaption : recoveryBand)
    }

    private static var calibratingCaption: String {
        String(localized: "today.tile.calibrating", defaultValue: "calibrating",
               comment: "Under each of Today's tiles while the baselines fill (still calibrating, not done).")
    }

    // MARK: Nocturne: label row, ruler, the tiles' week (design.md §P4-1, §P4-4)

    /// Under the gauge: "Readiness · High" for a readiness in a band; "Readiness" alone while a calibration note owns the
    /// line (`showsReadinessBand` false) or without a number; "Baselines" beside the baselines counter.
    var readinessLabel: String {
        if case .calibrating = hero { return String(localized: "Baselines") }
        guard showsReadinessBand, let readiness else { return String(localized: "Readiness") }
        let band = MetricSpec.scoreBand(readiness).label
        return String(localized: "Readiness · \(band)",
                      comment: "Under Today's gauge: \"Readiness\", then the band word (High, Moderate, Low).")
    }

    /// The readiness ruler's zone: the high band (`MetricSpec.scoreBand`, ≥ 67), always marked, not "the current band".
    /// None where a number is not placed in a band: beside the baselines counter or under a calibration note.
    var rulerZone: ClosedRange<Double>? {
        guard showsReadinessBand else { return nil }
        if case .calibrating = hero { return nil }
        return RulerScale.zone(lo: TodayLayout.highBand, hi: 100)
    }

    /// The ruler's needle: the gauge's readiness; none while pending, calibrating or empty.
    var rulerValue: Double? { readiness }

    /// Under the ruler: "0 · low · moderate · high · 100" beside its zone, "0 · 100" without one.
    var rulerLabels: [String] {
        guard rulerZone != nil else { return ["0", "100"] }
        return ["0", Self.rulerWord(.low), Self.rulerWord(.moderate), Self.rulerWord(.high), "100"]
    }

    /// The ruler's VoiceOver value (§P4-8 row 6): "84, high, on a scale from 0 to 100"; without a band "84, on a scale
    /// from 0 to 100"; without a number "No readiness yet, on a scale from 0 to 100".
    var rulerSpoken: String {
        guard let readiness else {
            return String(localized: "No readiness yet, on a scale from 0 to 100",
                          comment: "VoiceOver value of Today's readiness ruler while there is no readiness (pending, calibrating, nothing scored).")
        }
        let value = Int(readiness.rounded(Rounding.rule))
        guard rulerZone != nil else {
            return String(localized: "\(value), on a scale from 0 to 100",
                          comment: "VoiceOver value of Today's readiness ruler when the number is not placed in a band (calibrating).")
        }
        let word = Self.rulerWord(TodayContent.band(readiness))
        return String(localized: "\(value), \(word), on a scale from 0 to 100",
                      comment: "VoiceOver value of Today's readiness ruler: the readiness, its band in lower case (low, moderate, high).")
    }

    /// `MetricSpec.scoreBand`'s thresholds (≥ 67 high, ≥ 34 moderate, else low), as the ruler names them.
    enum Band: Equatable { case low, moderate, high }

    static func band(_ readiness: Double) -> Band {
        switch Int(readiness.rounded(Rounding.rule)) {
        case 67...: return .high
        case 34...: return .moderate
        default: return .low
        }
    }

    /// The ruler's scale words, lower case (the band words, as a scale).
    static func rulerWord(_ band: Band) -> String {
        switch band {
        case .low:
            return String(localized: "today.ruler.low", defaultValue: "low",
                          comment: "Scale word under Today's readiness ruler, lower case: the low band (under 34).")
        case .moderate:
            return String(localized: "today.ruler.moderate", defaultValue: "moderate",
                          comment: "Scale word under Today's readiness ruler, lower case: the moderate band (34 to 66).")
        case .high:
            return String(localized: "today.ruler.high", defaultValue: "high",
                          comment: "Scale word under Today's readiness ruler, lower case: the high band (67 and up).")
        }
    }

    /// The 7 days the tiles' series cover, oldest first, ending on the tiles' day (the same day for all three, ui.md §1):
    /// today's, or the latest scored day while today's isn't. A day the cache has no row for is nil.
    var week: [DailyScore?] {
        let end = tiles.source.flatMap { DayFormat.date(from: $0.day) } ?? facts.now
        var byDay: [String: DailyScore] = [:]
        for score in facts.prior + [facts.today].compactMap({ $0 }) { byDay[score.day] = score }
        if let source = tiles.source { byDay[source.day] = source }
        return DayFormat.days(endingAt: end, count: TodayLayout.weekDays).map { byDay[$0] }
    }

    /// The recovery tile's sparkline (§P4-4 T10): each day's `hrv_ms`, the last the tiles' day; a gap is nil, never
    /// interpolated. Fewer than two values draw the pending line (`Sparkline.isPending`).
    var hrvWeek: [Double?] { week.map { $0?.hrvMs } }

    /// The sleep tile's dots (§P4-4 T12, L24).
    var sleepWeek: TodaySleepWeek { TodaySleepWeek(week) }

    /// The tiles' day's strain, and its band word.
    var strain: Double? { tiles.source?.strain }
    var strainBand: TodayStrainBand? { strain.map(TodayStrainBand.init) }

    /// The visible date in the sub-line: "Sunday, Nov 15" (`EEEE, MMM d`) in the screen's locale.
    static func subLineDate(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        date.formatted(Date.FormatStyle(locale: locale).weekday(.wide).month(.abbreviated).day())
    }

    /// The same date for VoiceOver: "Sunday, November 15".
    static func spokenDate(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        date.formatted(Date.FormatStyle(locale: locale).weekday(.wide).month(.wide).day())
    }

    /// "Sunday, Nov 15 · Your health is in balance." (§P4-1 row 3); the date alone without a sentence.
    func subLine(locale: Locale = .autoupdatingCurrent) -> String {
        let date = Self.subLineDate(facts.now, locale: locale)
        let sentence = sentence
        return sentence.isEmpty ? date : "\(date) · \(sentence)"
    }

    /// Last night from Apple Health beside the pending gauge (raw totals, not a score); not while
    /// waiting for sleep, when no night has arrived.
    var rawNight: RawNight? {
        guard case .pending = hero else { return nil }
        return presentation.rawNight
    }
    /// The import's slim row under the header, once a day is scored and the backfill goes on.
    var importRow: ImportProgress? { TodayStates.importRow(facts) }
    var watchHint: WatchSyncHint? { TodayStates.watchHint(facts) }

    /// Last night's source by its display name ("Garmin Connect", not "Connect").
    var rawNightSource: String? {
        rawNight.map { facts.sourceApps[$0.ref]?.name ?? $0.source }
    }

    /// The pending gauge's title: "Still scoring your night" once scoring is slow (the line says "Taking
    /// longer than usual"; ui.md §6.4, review).
    var pendingTitle: String {
        guard case .pending(let night) = hero else { return "" }
        if pendingIsStatic { return String(localized: "Still scoring your night") }
        return night.title
    }

    /// The pending gauge's line: reassurance once scoring is slow, else the shipped one; none while the
    /// night hint is on screen, which says where the night is (one statement, not three).
    var pendingDetail: String {
        guard case .pending(let night) = hero else { return "" }
        if night.waitingForSleep, TodayStates.nightGap(facts) != nil { return "" }
        if pendingIsStatic { return String(localized: "Your data is safe. RYFT will keep trying.") }
        return night.detail
    }

    /// Under the pending orbit: the day its dimmed scores are from ("Last scored: Yesterday"); nil without one.
    var pendingScoredDay: String? {
        guard case .pending(let night) = hero, let day = night.previousDay else { return nil }
        return String(localized: "Last scored: \(Fmt.dayTitle(day, today: facts.now))")
    }

    /// What VoiceOver adds to the pending orbit's value after the previous day's scores: the title, and the day they
    /// are from ("Scoring your night…. From Wednesday 28 October").
    var pendingSpokenNote: String {
        guard case .pending(let night) = hero else { return "" }
        guard let day = night.previousDay else { return pendingTitle }
        let date = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
        return pendingTitle + ". " + String(localized: "From \(date)")
    }

    /// Slow scoring: the dimmed orbit stops breathing, nothing implies progress.
    var pendingIsStatic: Bool {
        guard case .pending(let night) = hero, !night.waitingForSleep else { return false }
        return TodayStates.scoringSlow(facts)
    }
}

// MARK: - in-between states (what's true while data is on its way)

/// What Today's in-between states are decided from: the sync engine, the platform's
/// `GET /v1/me/sync`, the cache and Apple Health. Live it's gathered by
/// `TodayViewModel.facts`; tests and demo scenarios build it directly.
struct TodaySyncFacts: Equatable {
    var now: Date
    var engine = SyncEngineState()
    var phase: SyncPhase = .idle
    var activity: SyncActivity?
    var waitingForUnlock = false
    var online = true
    /// The gate the account is behind (onboarding's word, or a refused upload's).
    var gate: OnboardingCoordinator.Step?
    var syncFailed = false
    /// Why a read failed past `RefreshPolicy`'s threshold (`AppState.refreshIssue`: the status line's "Couldn't load
    /// today" and the error card), or nil. With nothing to show, the sub-line is the date alone (VN2).
    var loadIssue: RefreshIssue.Reason?
    var isLoading = false
    var isDemo = false
    /// A signed-in account on a configured platform with Apple Health: its data syncs.
    var syncs = true
    var status: SyncStatus?
    var today: DailyScore?
    /// The cached days before today, oldest first (`AppState.history`), any standing:
    /// `TodayPresentation.decide` filters them.
    var prior: [DailyScore] = []
    /// Some day was scored already (the first import is over for the gauge).
    var hasScoredDay = false
    var lastUpdated: Date?
    /// The last upload's `scoring.expected_within_sec`, until `GET /v1/me/sync` says.
    var expectedScoringSec: Int?
    var lastNight: RawNight?
    var freshness: [SourceFreshness] = []
    /// The display names of the sources above (design.md §5), resolved by the facts builder from the
    /// tracker catalog; tests set them directly. A source without an entry keeps HealthKit's name.
    var sourceApps: [SourceRef: SourceApp] = [:]
    /// When scoring began: the current wait's start (`SyncService.scoringWaitStart`) while `.awaitingScores`;
    /// after the wait gave up, the same start while the platform's latest `pending_days` still holds days; else nil.
    var scoringSince: Date?
    /// When the latest GET /v1/me/sync answered (`SyncService.statusReadAt`): slow needs one after the threshold.
    var statusReadAt: Date?
    /// This phone's word about today since its last write or push (`SyncService.scoringLedger`).
    var scoringWord: ScoringWord?
    /// The chosen trackers' catalog entries while `devices.setup` is on, else none (the blocked note's names).
    var trackers: [Tracker] = []
    /// `devices.setup`: the blocked note may name the tracker and link to a fix.
    var devicesSetup = false

    /// The sources Today names: the freshest per source and last night's.
    var sourceRefs: Set<SourceRef> {
        Set(freshness.map(\.ref) + [lastNight?.ref].compactMap { $0 })
    }

    /// What the day's numbers are decided from (`TodayPresentation.decide`).
    var scores: TodayScoreFacts {
        TodayScoreFacts(day: DayFormat.string(from: now), today: today, scoringState: TodayStates.todayState(self),
                        prior: prior, expectedWithinSec: status?.expectedWithinSec ?? expectedScoringSec,
                        lastNight: lastNight, trackers: trackers, devicesSetup: devicesSetup)
    }
}

/// What takes the readiness gauge's place.
enum TodayHero: Equatable {
    /// The first import, before any day was scored: the "Setting up RYFT" card.
    case importing(ImportProgress)
    /// Today's night isn't scored yet: the orbit of the latest scored day, dimmed.
    case pending(PendingNight)
    /// Fewer than 7 nights behind the baselines: the outer orbit, a segment per night.
    case calibrating(nights: Int)
    case score
}

/// The first import, in real counts: no percent it can't back.
struct ImportProgress: Equatable {
    enum Step: Int, CaseIterable, Comparable {
        case reading, uploading, scoring

        static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }

        var title: String {
            switch self {
            case .reading: return String(localized: "Reading Apple Health")
            case .uploading: return String(localized: "Uploading")
            case .scoring: return String(localized: "Scoring")
            }
        }
    }

    var step: Step
    /// Nights of sleep sent (by their wake day).
    var nights = 0
    var heartRateReadings = 0
    var workouts = 0
    /// Days of the window with any record sent, and the oldest of them.
    var coveredDays = 0
    var oldestDay: Date?

    /// `AppState.historyDays`: the 90 days the backfill reads.
    static let windowDays = 90

    /// "Imported through 14 Sep · 61 of 90 days".
    var coverageText: String {
        guard let oldestDay, coveredDays > 0 else { return String(localized: "Starting with your last few days") }
        let day = oldestDay.formatted(.dateTime.day().month(.abbreviated))
        return String(localized: "Imported through \(day) · \(coveredDays) of \(Self.windowDays)\u{00A0}days")
    }

    var fraction: Double { min(1, Double(coveredDays) / Double(Self.windowDays)) }
}

/// The night that isn't scored yet.
struct PendingNight: Equatable, Sendable {
    /// `waiting_for_sleep`: no night has arrived; otherwise it's being scored.
    var waitingForSleep: Bool
    /// When to expect it (`expected_within_sec`), while scoring.
    var expectedWithinSec: Int?
    /// The latest readiness before today, dimmed in the gauge, and its day.
    var previousReadiness: Double?
    var previousDay: Date?

    var title: String {
        waitingForSleep ? String(localized: "Waiting for last night's sleep") : String(localized: "Scoring your night…")
    }

    var detail: String {
        if waitingForSleep { return String(localized: "It's scored as soon as Apple Health has it.") }
        guard let seconds = expectedWithinSec, seconds > 0 else { return String(localized: "Usually ready within a minute.") }
        if seconds < 90 { return String(localized: "Usually ready within \(seconds)\u{00A0}s.") }
        return String(localized: "Usually ready within \((seconds + 59) / 60)\u{00A0}min.")
    }
}

/// The one line under the greeting: what the sync is doing, in a few words.
enum SyncLine: Equatable {
    case actionNeeded(OnboardingCoordinator.Step)
    case offline
    case waitingForUnlock
    case reading(HealthStream)
    case uploading(records: Int)
    /// Waiting for the platform: last night (`night`) or newer data.
    case scoring(night: Bool)
    /// Scoring has taken over max(60 s, 3 × `expected_within_sec`): "Taking longer than usual · Details"
    /// (state 5b). Not progress, so no pulse; the tap opens Sync details.
    case scoringSlow
    case updating
    /// Idle, and what's on screen is older than its threshold after a refresh that didn't succeed
    /// (`RefreshPolicy.staleSince`): "Showing data from 14:05 · Try again".
    case stale(since: Date)
    /// The error card is on screen, last on Today: "Couldn't load today · Details" points to it
    /// (tapping scrolls there); "You're signed out · Details" when that's the card's reason.
    case issue(ReadResource, signedOut: Bool = false)
    /// The upload failed; the message under the cards says why.
    case paused
    case upToDate(Date?, demo: Bool)

    var systemImage: String {
        switch self {
        case .actionNeeded: return "hand.raised"
        case .offline: return "wifi.slash"
        case .waitingForUnlock: return "lock"
        case .reading: return "heart.text.square"
        case .uploading: return "arrow.up.circle"
        case .scoring: return "waveform.path.ecg"
        case .scoringSlow: return "clock"
        case .updating: return "arrow.triangle.2.circlepath"
        case .stale: return "clock"
        case .issue: return "exclamationmark.circle"
        case .paused: return "exclamationmark.circle"
        case .upToDate: return "checkmark.circle"
        }
    }

    /// Something happening right now (the icon pulses unless motion is reduced).
    var isActive: Bool {
        switch self {
        case .reading, .uploading, .scoring, .updating: return true
        default: return false
        }
    }

    func text(now: Date) -> String {
        switch self {
        case .actionNeeded(.invite): return String(localized: "Action needed: enter your invite code")
        case .actionNeeded: return String(localized: "Action needed: agree to the privacy policy")
        case .offline: return String(localized: "Offline — will sync when back")
        case .waitingForUnlock: return String(localized: "Waiting for you to unlock your iPhone")
        case .reading(let stream): return SyncActivity.reading(stream).text
        case .uploading(let records): return String(localized: "Uploading \(records.formatted()) readings")
        case .scoring(night: true): return String(localized: "Scoring your night")
        case .scoring(night: false): return String(localized: "Scoring your latest data")
        case .scoringSlow: return String(localized: "Taking longer than usual · Details")
        case .updating: return String(localized: "Updating…")
        case .stale(let since): return String(localized: "Showing data from \(Self.dataTime(since, now: now))")
        case .issue(_, signedOut: true): return String(localized: "You're signed out · Details")
        case .issue(.today, _): return String(localized: "Couldn't load today · Details")
        case .issue(.history, _): return String(localized: "Couldn't load your history · Details")
        case .issue: return String(localized: "Couldn't load your data · Details")
        case .paused: return String(localized: "Health sync paused")
        case .upToDate(let date, let demo):
            let prefix = demo ? String(localized: "Demo data · ") : ""
            guard let date else { return prefix + String(localized: "Not updated yet") }
            if now.timeIntervalSince(date) < 60 { return prefix + String(localized: "Up to date · just now") }
            let ago = date.formatted(.relative(presentation: .named, unitsStyle: .abbreviated))
            return prefix + String(localized: "Up to date · \(ago)")
        }
    }

    /// When the data on screen was loaded, never relative: "14:05", "Yesterday 14:05", "Tue 14:05",
    /// then the date. In the user's locale and time zone; a test passes its own (`calendar.timeZone` is the one shown).
    static func dataTime(_ date: Date, now: Date, calendar: Calendar = .current,
                         locale: Locale = .autoupdatingCurrent) -> String {
        let time = Fmt.time(date, locale: locale, timeZone: calendar.timeZone)
        if calendar.isDate(date, inSameDayAs: now) { return time }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "Yesterday \(time)")
        }
        var style = now.timeIntervalSince(date) < 6 * 86_400
            ? Date.FormatStyle.dateTime.weekday(.abbreviated).hour().minute()
            : Date.FormatStyle.dateTime.day().month(.abbreviated).hour().minute()
        style.locale = locale
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return date.formatted(style)
    }
}

/// "Nothing new from Garmin Connect since 23:40" (a quiet source), or in the morning "Your night hasn't
/// reached Apple Health yet" (`TodayStates.nightGap`). Never both. The source by its display name (§5).
struct WatchSyncHint: Equatable {
    enum Kind: Equatable { case quiet, night(NightGap) }

    let source: String
    let since: Date
    /// An app that syncs to Apple Health only while it runs (open it); else an Apple device.
    let isApp: Bool
    var kind: Kind = .quiet
    /// The app's App Store page ("Garmin Connect in the App Store"), which shows Open when it's installed.
    var storeURL: URL?
    /// The app itself ("garminconnect://", `Tracker.appURL`): opened when `canOpenURL` accepts it.
    var appURL: URL?
    /// The catalog's sentence on how the app syncs ("Garmin Connect passes data to Apple Health only while it's open."):
    /// replaces the quiet sentence's "Open the … app" tail, since the card's verb now says "Open".
    var sync: Localized<String>?

    /// What tapping the card does (design.md §D3.3).
    enum Action: Equatable {
        /// "Open Garmin Connect"; the App Store page when the app doesn't open after all.
        case openApp(URL, fallback: URL?)
        /// "Garmin Connect in the App Store".
        case store(URL)

        /// The app itself, not its store page ("Open …", `arrow.up.forward.app`, "Leaves RYFT.").
        var opensApp: Bool { if case .openApp = self { return true } else { return false } }

        /// Where to go once `open` has answered: the store page when the app didn't open; nothing when it did, or for the
        /// store page itself (no error either way, design.md §D3.3 state 2).
        func fallback(accepted: Bool) -> URL? {
            guard !accepted, case .openApp(_, let store) = self else { return nil }
            return store
        }
    }

    var isNight: Bool { if case .night = kind { return true } else { return false } }

    /// The sentence, its time in the screen's locale ("23:24" in German, the user's 12/24-hour setting in the app).
    func text(now: Date, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .current) -> String {
        if case .night(let gap) = kind {
            switch gap.kind {
            case .app:
                return String(localized: "Your night hasn't reached Apple Health yet. Open \(gap.name) to sync it.")
            case .appleDevice:
                return String(localized: "Your night hasn't reached Apple Health yet. Keep your Apple Watch near your iPhone so it syncs.")
            case .unknown:
                return String(localized: "Your night hasn't reached Apple Health yet.")
            }
        }
        let time = calendar.isDate(since, inSameDayAs: now) ? Fmt.time(since, locale: locale) : Self.dayAndTime(since, locale: locale)
        if isApp, let sync = sync?.value(in: locale) {
            // The catalog's sentence on a line of its own, verbatim (plain text, `TrackerCatalog.decode`).
            return String(localized: "Nothing new from \(source) since \(time).") + "\n" + sync
        }
        if isApp {
            return String(localized: "Nothing new from \(source) since \(time). Open the \(source) app to sync it to Apple Health.")
        }
        return String(localized: "Nothing new from \(source) since \(time). Wear it and keep it near your iPhone so it syncs.")
    }

    /// The night's data age, a real time with its day: "Last data from Garmin Connect: Wed 23:24".
    func caption(locale: Locale = .autoupdatingCurrent) -> String? {
        guard isNight else { return nil }
        return String(localized: "Last data from \(source): \(Self.dayAndTime(since, locale: locale))")
    }

    /// "Wed 23:24", in `locale`.
    static func dayAndTime(_ date: Date, locale: Locale) -> String {
        date.formatted(Date.FormatStyle(locale: locale).weekday(.abbreviated).hour().minute())
    }

    /// "Garmin Connect in the App Store": true whether or not the app is installed (the page shows Open).
    var storeTitle: String { String(localized: "\(source) in the App Store") }

    /// "Open Garmin Connect".
    var openTitle: String { String(localized: "Open \(source)") }

    /// The card's action: the app when its scheme is known and `canOpen` accepts it, else its App Store page, else none
    /// (an Apple device, or an app with neither). Pure: `canOpen` is `\.appInstalled` in the view.
    func action(canOpen: (URL) -> Bool) -> Action? {
        guard isApp else { return nil }
        if let appURL, canOpen(appURL) { return .openApp(appURL, fallback: storeURL) }
        return storeURL.map(Action.store)
    }

    func title(_ action: Action) -> String {
        if case .openApp = action { return openTitle }
        return storeTitle
    }

    /// The night's moon; for a quiet source a generic one, the watch glyph only for an Apple device (Apple's
    /// product glyphs are for Apple's products).
    var systemImage: String {
        if isNight { return "moon.zzz" }
        return isApp ? "antenna.radiowaves.left.and.right" : "applewatch.radiowaves.left.and.right"
    }
}

extension WatchSyncHint {
    init(night gap: NightGap) {
        self.init(source: gap.name, since: gap.newest, isApp: gap.kind == .app, kind: .night(gap), storeURL: gap.storeURL,
                  appURL: gap.appURL)
    }
}

/// A source as Today names it (design.md §5): the tracker catalog's display name, what kind of source it
/// is, and the app's store page.
struct SourceApp: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// A vendor app that writes to Apple Health while it runs ("Open Garmin Connect").
        case app
        /// An Apple device (the watch): nothing to open.
        case appleDevice
        /// A source the catalog doesn't know: HealthKit's name.
        case unknown
    }

    let name: String
    let kind: Kind
    let appStoreURL: URL?
    /// The app's bare `<scheme>://` from the build's table (`Tracker.appURL`, ADR 0012), only for an app.
    var appURL: URL?
    /// The catalog's "how it syncs" sentence, only for an app.
    var sync: Localized<String>?

    static func resolve(_ source: SourceRef, in catalog: TrackerCatalog) -> SourceApp {
        let tracker = catalog.match(source)
        let kind: Kind
        switch tracker?.integration {
        case .vendorApp?: kind = .app
        case .appleBuiltin?: kind = .appleDevice
        default: kind = .unknown
        }
        guard kind == .app else { return SourceApp(name: catalog.displayName(source), kind: kind, appStoreURL: nil) }
        return SourceApp(name: catalog.displayName(source), kind: kind, appStoreURL: tracker?.appStoreURL,
                         appURL: tracker?.appURL, sync: tracker?.sync)
    }

    static func resolve(_ sources: Set<SourceRef>, in catalog: TrackerCatalog) -> [SourceRef: SourceApp] {
        Dictionary(uniqueKeysWithValues: sources.map { ($0, resolve($0, in: catalog)) })
    }
}

/// The night hasn't reached Apple Health (`TodayStates.nightGap`): the quiet source with the newest record,
/// by its display name.
struct NightGap: Equatable, Sendable {
    let name: String
    let kind: SourceApp.Kind
    let storeURL: URL?
    let newest: Date
    /// The app's URL (`Tracker.appURL`): the night card opens it like the quiet one. The night's sentence keeps
    /// its own wording, so the catalog's `sync` isn't carried here.
    var appURL: URL?
}

/// Which in-between state wins, from the facts alone (tested in `TodayStatesTests`).
enum TodayStates {
    /// Sources quiet for longer than this aren't the user's current watch.
    static let freshnessWindow: TimeInterval = 14 * 86_400

    /// The platform scored the day (readiness, or a `computed_at` past `0001-01-01`).
    static func isScored(_ score: DailyScore) -> Bool { score.standing != .unscored }

    /// The account's first pass over the backfill window is still going.
    static func isImporting(_ f: TodaySyncFacts) -> Bool { f.syncs && !f.engine.backfillDone }

    /// Today's scoring state (`ScoringWord.state`, as on the widget): this phone's word since its last write or push,
    /// else the platform's latest (`GET /v1/me/sync`) when it's about today, else the cached score's.
    static func todayState(_ f: TodaySyncFacts) -> ScoringState? {
        ScoringWord.state(day: DayFormat.string(from: f.now), word: f.scoringWord, status: f.status?.today, row: f.today)
    }

    /// The import before anything is scored; otherwise the gauge `TodayPresentation.decide`
    /// picks: a night not scored yet, the baselines being learned, or the score.
    static func hero(_ f: TodaySyncFacts) -> TodayHero {
        hero(f, presentation: .decide(f.scores))
    }

    /// The same, from `f`'s decision already made (`TodayContent`).
    static func hero(_ f: TodaySyncFacts, presentation p: TodayPresentation) -> TodayHero {
        if isImporting(f), !f.hasScoredDay { return .importing(progress(f)) }
        switch p.gauge {
        case .pending(let night): return .pending(night)
        case .baselines(let nights): return .calibrating(nights: nights)
        // Nothing scored and no import running: the empty gauge, "Your scores appear after the first synced night".
        case .readiness, .firstImport: return .score
        }
    }

    static func importRow(_ f: TodaySyncFacts) -> ImportProgress? {
        guard isImporting(f), f.hasScoredDay else { return nil }
        return progress(f)
    }

    static func progress(_ f: TodaySyncFacts) -> ImportProgress {
        let step: ImportProgress.Step
        switch f.phase {
        case .reading: step = .reading
        case .uploading: step = .uploading
        case .awaitingScores, .refreshing: step = .scoring
        default:
            if !(f.status?.pendingDays.isEmpty ?? true) { step = .scoring }
            else { step = f.engine.streams.isEmpty ? .reading : .uploading }
        }
        let first = DayFormat.string(from: DayFormat.shift(f.now, days: -(ImportProgress.windowDays - 1)))
        let today = DayFormat.string(from: f.now)
        let covered = f.engine.coveredDays.filter { $0 >= first && $0 <= today }
        let streams = f.engine.streams
        return ImportProgress(step: step,
                              nights: streams[HealthStream.sleep.anchorID]?.days.count ?? 0,
                              heartRateReadings: streams[HealthStream.quantity(.heartRate).anchorID]?.sent ?? 0,
                              workouts: streams[HealthStream.workouts.anchorID]?.sent ?? 0,
                              coveredDays: covered.count,
                              oldestDay: covered.min().flatMap(DayFormat.date(from:)))
    }

    /// What the line says, most urgent first: the user's to do, then why nothing moves,
    /// then what moves, then how fresh it is. `staleSince` (`RefreshPolicy`) only shows when
    /// idle; while the error card is on screen (`card`), the line points to it instead.
    static func line(_ f: TodaySyncFacts, staleSince: Date? = nil, card: ReadResource? = nil,
                     signedOut: Bool = false) -> SyncLine {
        if let gate = f.gate { return .actionNeeded(gate) }
        if !f.online { return .offline }
        if f.waitingForUnlock { return .waitingForUnlock }
        switch f.activity {
        case .reading(let stream): return .reading(stream)
        case .uploading(_, let records): return .uploading(records: records)
        case nil: break
        }
        // "Scoring your night" only for a night the platform has; a gauge waiting for it isn't being scored.
        let night: Bool
        if case .pending(let p) = hero(f), !p.waitingForSleep { night = true } else { night = false }
        // "Scoring" is about data RYFT uploaded: never beside a night that hasn't reached Apple Health.
        let gap = nightGap(f)
        if f.phase == .awaitingScores, gap == nil { return scoringSlow(f) ? .scoringSlow : .scoring(night: night) }
        if f.phase == .refreshing || f.isLoading { return .updating }
        if let card { return .issue(card, signedOut: signedOut) }
        if let since = staleSince { return .stale(since: since) }
        if f.syncFailed { return .paused }
        if case .pending(let p) = hero(f), !p.waitingForSleep { return scoringSlow(f) ? .scoringSlow : .scoring(night: true) }
        // The wait gave up while the platform still lists pending days: never a silent "Up to date".
        if gap == nil, scoringSlow(f) { return .scoringSlow }
        return .upToDate(f.lastUpdated, demo: f.isDemo)
    }

    /// In the morning, the night that hasn't reached Apple Health (`nightGap`); otherwise the freshest
    /// source of heart rate or sleep quiet for over 6 h in the morning (05–12) or 12 h otherwise. By the
    /// source's display name.
    static func watchHint(_ f: TodaySyncFacts, calendar: Calendar = .current) -> WatchSyncHint? {
        if let gap = nightGap(f, calendar: calendar) { return WatchSyncHint(night: gap) }
        // Offline a stale-source hint is noise; the iPhone is never "your watch" (its in-bed sleep is listed too).
        guard f.syncs, f.online, !f.waitingForUnlock, !isImporting(f),
              let newest = f.freshness.filter({ !$0.isPhone }).max(by: { $0.newest < $1.newest }) else { return nil }
        let morning = (5..<12).contains(calendar.component(.hour, from: f.now))
        let quiet: TimeInterval = (morning ? 6 : 12) * 3_600
        guard f.now.timeIntervalSince(newest.newest) > quiet else { return nil }
        let app = f.sourceApps[newest.ref]
        return WatchSyncHint(source: app?.name ?? newest.source, since: newest.newest, isApp: newest.isApp,
                             storeURL: app?.appStoreURL, appURL: app?.appURL, sync: app?.sync)
    }

    /// The morning window for the night hint (the brief's example; Bedtime & wake's time is a follow-up).
    enum NightCheck {
        /// A record after 04:00 is the night's evidence.
        static let cutoff = 4
        /// The hint shows from 08:00 until 15:00.
        static let from = 8
        static let until = 15
    }

    /// The night hasn't reached Apple Health (design.md §6.2, ui.md §6.1 T1): in the morning, while the
    /// platform waits for sleep (row C, nothing uploaded), no watch or tracker app has written anything after
    /// 04:00 and the platform's newest sleep isn't after it either. The iPhone's own in-bed sleep isn't the
    /// night. Names the quiet source with the newest record. Online only: offline it's noise.
    static func nightGap(_ f: TodaySyncFacts, calendar: Calendar = .current) -> NightGap? {
        guard f.syncs, f.online, !isImporting(f), !f.waitingForUnlock else { return nil }
        guard (NightCheck.from..<NightCheck.until).contains(calendar.component(.hour, from: f.now)),
              let cutoff = calendar.date(bySettingHour: NightCheck.cutoff, minute: 0, second: 0, of: f.now) else { return nil }
        // Exclusive with scoring: once a night is uploaded (pending) or scored, the gauge says so.
        guard case .pending(let night) = hero(f), night.waitingForSleep else { return nil }
        guard let newest = f.freshness.filter({ !$0.isPhone }).max(by: { $0.newest < $1.newest }),
              newest.newest <= cutoff else { return nil }
        // The platform's newest sleep, unless it's this iPhone's in-bed record (the platform takes the newest of
        // every source): within a minute of the phone's own newest record, or older than it.
        if let sleep = f.status?.latest["sleep"], sleep > cutoff,
           !f.freshness.contains(where: { $0.isPhone && $0.newest >= sleep.addingTimeInterval(-60) }) { return nil }
        let app = f.sourceApps[newest.ref] ?? SourceApp(name: newest.source, kind: .unknown, appStoreURL: nil)
        return NightGap(name: app.name, kind: app.kind, storeURL: app.appStoreURL, newest: newest.newest, appURL: app.appURL)
    }

    /// Scoring has taken longer than max(60 s, 3 × `expected_within_sec`) since it began (design.md §6.3), on
    /// the platform's word: a status read after that threshold still lists the days. Until it lands the line
    /// says "Scoring…" (by 3 × a waiting coordinator has asked twice; otherwise Today asks once,
    /// `TodayViewModel.confirmSlowScoring`). The floor keeps a tiny estimate from flipping the line.
    static func scoringSlow(_ f: TodaySyncFacts) -> Bool {
        let listed = f.status.map { !$0.pendingDays.isEmpty } ?? false
        return scoringSlow(since: f.scoringSince, expected: f.status?.expectedWithinSec ?? f.expectedScoringSec, now: f.now,
                           checkedAt: listed ? f.statusReadAt : nil)
    }

    /// `checkedAt`: a status read that still lists the pending days, if there was one.
    static func scoringSlow(since: Date?, expected: Int?, now: Date, checkedAt: Date?) -> Bool {
        guard let since, let checkedAt else { return false }
        let due = since.addingTimeInterval(slowThreshold(expected))
        return now > due && checkedAt >= due
    }

    /// max(60 s, 3 × the estimate; API.md's 30 s without one).
    static func slowThreshold(_ expected: Int?) -> TimeInterval {
        max(minimumSlowScoring, 3 * Double(expected ?? SyncCoordinator.defaultExpectedScoring))
    }

    /// The floor under "Taking longer than usual".
    static let minimumSlowScoring: TimeInterval = 60
}

// MARK: - one decision for gauge, tiles and note

/// What the day's numbers are decided from: a subset of `TodaySyncFacts`, also built by the
/// widget snapshot (`Repository.publishWidget`), so the two can't disagree.
struct TodayScoreFacts: Equatable, Sendable {
    /// Today, `yyyy-MM-dd`.
    var day: String
    /// Today's row (detail score, else list), any standing.
    var today: DailyScore?
    /// `GET /v1/me/sync`'s today when it's about `day`, else the row's.
    var scoringState: ScoringState?
    /// Days before `day`, oldest first, as cached; `decide` filters them.
    var prior: [DailyScore] = []
    var expectedWithinSec: Int?
    /// Last night from Apple Health, unscored (`RawNightCard`).
    var lastNight: RawNight?
    /// The chosen trackers' catalog entries while `devices.setup` is on, for a row whose note may name them
    /// (`DailyScore.calibrationNamesTracker`): the widget's too, so a `short_history` row is N1 early on both.
    var trackers: [Tracker] = []
    var devicesSetup = false
}

/// Gauge, tiles and note from one source (brief §2, ui.md §1), decided once; tested as the
/// decision table (design.md §7).
struct TodayPresentation: Equatable, Sendable {
    /// ui.md's rows: A scored, B calibrating, C pending, D recalculating, E first import.
    enum Row: Equatable, Sendable { case scored, calibrating, pending, recalculating, firstImport }

    enum Gauge: Equatable, Sendable {
        /// The source day's readiness (rows A, D; B when the platform computed one, with `needsVitals`).
        case readiness(Int?)
        /// Row B: today's `baseline_days`; with `needsVitals`, the nights with HRV and resting HR instead.
        case baselines(nights: Int)
        /// The outline, the latest readiness dimmed and dated (C).
        case pending(PendingNight)
        /// Nothing scored ever (E).
        case firstImport
    }

    struct Tiles: Equatable, Sendable {
        /// The one day all three tiles show; nil: placeholders ("–", no caption).
        var source: DailyScore?
        /// `source` isn't today: dimmed, caption = its date.
        var isEarlierDay = false
        /// Row B: "calibrating" under all three.
        var calibrating = false
        /// Beside the baselines counter: Recovery shows "—" and "calibrating", never the row's percentage (F3).
        var withholdsRecovery = false

        var recoveryRing: RecoveryRing = .none

        var estimateConfidence: RecoveryConfidence? {
            guard case .estimated(_, let confidence) = recoveryRing else { return nil }
            return confidence
        }

        var recovery: Int? {
            guard !withholdsRecovery else { return nil }
            if case .estimated(let score, _) = recoveryRing { return score }
            return source?.recovery
        }
    }

    /// The line under the gauge (`GaugeNote`), with its reason.
    enum Note: Equatable, Sendable {
        /// Row D: the platform says calibrating while the history has the nights a baseline needs.
        case recalculating
        /// Row B with a long history but under 7 nights with HRV and resting HR in it (lead decision 2,
        /// amended): under today's readiness, or under the baselines counting those nights. Rows without a
        /// `calibrating_reason` only (path L), like `.recalculating`.
        case needsVitals
        /// `short_history`: which baseline is still learning, n of 7, under the platform's readiness (S2); under
        /// the counter too when only one signal fills (S1, it says which and why).
        case learning(CalibrationProgress)
        /// N1 / N2, `no_hrv` / `no_rhr`: the signal that never arrived, never a count (design.md §7 rev. 2).
        case blocked(CalibrationBlocker)
    }

    var row: Row
    var gauge: Gauge
    var tiles: Tiles
    var note: Note?
    /// Row C while scoring (not waiting for sleep): last night from Apple Health for `RawNightCard`.
    var rawNight: RawNight?
    /// The latest scored day's readiness before today, whatever the row: the widget's dimmed number,
    /// and tomorrow's until it's scored (`ReadinessSnapshot.asOf`).
    var previousReadiness: Int?

    /// The gauge's "vs 7 d" delta: only beside today's settled readiness, row A with a number (ui.md §4).
    /// Never next to an empty gauge ("—", a scored day without a readiness), a night being scored, the
    /// baselines or the import; nor beside a calibrating or borrowed number (B, D), which has no fair comparison.
    var showsDelta: Bool {
        guard row == .scored, case .readiness(.some) = gauge else { return false }
        return true
    }

    /// Nights with HRV and resting HR among the 30 scored days before, as `baseline_days` counts them.
    static let vitalsWindow = 30

    /// First match wins (design.md §7's table, ui.md's letter in brackets):
    /// 1 (E) nothing scored, no night being scored · 2 (C) no readiness for today yet · 5 (A) not
    /// calibrating, whatever the reason says · then by `calibrating_reason` (§7 rev. 2 §1): none (L) runs
    /// 3 (D) the history has the nights, 4 (B) calibrating; `short_history` is S1 / S2; `no_*` is N1 / N2.
    static func decide(_ f: TodayScoreFacts, recovery: RecoveryRing = .none) -> TodayPresentation {
        let prior = f.prior.filter { $0.day < f.day && $0.standing != .unscored }
        let latestPrior = prior.last { $0.readiness != nil }
        var p = pick(f, prior: prior, latestPrior: latestPrior)
        p.previousReadiness = latestPrior?.readiness
        // One story (F3): no recovery percentage beside a counter that says readiness isn't there yet, on any path.
        if case .baselines = p.gauge { p.tiles.withholdsRecovery = true }
        // Only the app supplies a check-in estimate. C switches to the current day when status confirms the check-in path.
        // Not while the platform is still scoring a night (`.pending`): that night may be a wearable one, and
        // "Scoring your night" stays until it says otherwise (D1, no stale estimate).
        if case .estimated = recovery, p.row == .pending, f.scoringState != .pending {
            p.row = .scored
            p.gauge = .readiness(f.today?.readiness)
            p.tiles = Tiles(source: f.today)
            p.rawNight = nil
        }
        if case .estimated = recovery, case .readiness = p.gauge, !p.tiles.isEarlierDay {
            p.tiles.recoveryRing = recovery
        }
        return p
    }

    private static func pick(_ f: TodayScoreFacts, prior: [DailyScore], latestPrior: DailyScore?) -> TodayPresentation {
        let scoredToday = f.today.flatMap { $0.standing == .unscored ? nil : $0 }
        let scoring = f.scoringState == .pending || f.scoringState == .waitingForSleep

        // 1 (E): the platform isn't scoring a night either (else it's C with nothing to dim).
        if scoredToday == nil, prior.isEmpty, !scoring {
            return TodayPresentation(row: .firstImport, gauge: .firstImport, tiles: Tiles(), note: nil)
        }
        // 2 (C): never "0 of 7" from a day that isn't scored.
        if scoredToday?.readiness == nil, scoredToday == nil || scoring {
            // Scoring only on the platform's word (`pending`, or `scored` before the row is here). Without
            // it (`waiting_for_sleep`, `stale`, no word yet), nothing claims a night is being scored.
            let waiting = f.scoringState != .pending && f.scoringState != .scored
            let night = PendingNight(waitingForSleep: waiting, expectedWithinSec: waiting ? nil : f.expectedWithinSec,
                                     previousReadiness: latestPrior?.readiness.map(Double.init),
                                     previousDay: latestPrior.flatMap { DayFormat.date(from: $0.day) })
            return TodayPresentation(row: .pending, gauge: .pending(night),
                                     tiles: Tiles(source: latestPrior, isEarlierDay: true), note: nil,
                                     rawNight: waiting ? nil : f.lastNight)
        }
        guard let today = scoredToday else {
            return TodayPresentation(row: .firstImport, gauge: .firstImport, tiles: Tiles(), note: nil) // not reached
        }
        // 5 (A): not calibrating is settled, whatever `calibrating_reason` says.
        guard today.calibrating else {
            return TodayPresentation(row: .scored, gauge: .readiness(today.readiness), tiles: Tiles(source: today), note: nil)
        }
        switch today.calibratingReason {
        case nil:
            // L: no reason (a legacy row, a rollback, or a copy cached before the field): rows D and B as before.
            return legacy(today, prior: prior, latestPrior: latestPrior)
        case .shortHistory?:
            return shortHistory(today, f)
        case .noHrv?, .noRhr?:
            // N1 / N2: waiting won't end it, so no counter, in the app or the widget. The platform's readiness, or
            // the empty gauge when the day has none (no night: the sentence says so); the note names the signal.
            let blocker = CalibrationBlocker.resolve(today.missingSignals, trackers: f.trackers, devicesSetup: f.devicesSetup)
            return blocked(today, blocker)
        }
    }

    /// N1 / N2's presentation: the platform's readiness or the empty gauge, the note naming what's missing.
    private static func blocked(_ today: DailyScore, _ blocker: CalibrationBlocker) -> TodayPresentation {
        TodayPresentation(row: .calibrating, gauge: .readiness(today.readiness), tiles: Tiles(source: today),
                          note: .blocked(blocker))
    }

    /// `short_history` (F3): a counter only where it moves, and one story between gauge and tiles.
    /// - N1 early: a signal the window and the day lack, and the chosen tracker is known not to send it (or it's
    ///   just the iPhone): waiting won't fill it, so N1 now rather than after 7 days with data.
    /// - Only one signal fills (the other absent, this one on 1+ nights): it is what's counted, `baseline_days`
    ///   (= min, so 0) never moves; the note says which and why. Its count at 7 can't move either: N1.
    /// - S2: a readiness from the platform is the gauge, with the learning note; the tiles show the same day.
    /// - S1: no readiness: the counter, "calibrating" under the tiles and no recovery beside it.
    private static func shortHistory(_ today: DailyScore, _ f: TodayScoreFacts) -> TodayPresentation {
        let absent = today.absentSignals
        let blocker = absent.isEmpty ? nil
            : CalibrationBlocker.resolve(absent, trackers: f.trackers, devicesSetup: f.devicesSetup)
        if let blocker, blocker.source.isKnownNotToSend { return blocked(today, blocker) }
        let progress: CalibrationProgress
        if let filling = today.onlyFillingSignal {
            if filling.nights >= DailyScore.baselineNightsRequired, let blocker { return blocked(today, blocker) }
            progress = CalibrationProgress(nights: filling.nights, signals: [filling.signal], absent: blocker)
        } else {
            progress = CalibrationProgress(nights: today.baselineDays, signals: today.fillingSignals)
        }
        if let readiness = today.readiness {
            return TodayPresentation(row: .calibrating, gauge: .readiness(readiness), tiles: Tiles(source: today),
                                     note: .learning(progress))
        }
        // The baselines counting, with the note only when it counts one signal (it says which).
        return TodayPresentation(row: .calibrating, gauge: .baselines(nights: progress.nights),
                                 tiles: Tiles(source: today, calibrating: true),
                                 note: progress.absent == nil ? nil : .learning(progress))
    }

    /// Path L, rows D and B for a calibrating row without a reason, as they were before `calibrating_reason`.
    /// `vitals`, `.recalculating` and `.needsVitals` serve only this path (design.md §7 rev. 2, Lead's calls 4).
    private static func legacy(_ today: DailyScore, prior: [DailyScore], latestPrior: DailyScore?) -> TodayPresentation {
        let vitals = prior.suffix(vitalsWindow).count { $0.hrvMs != nil && $0.rhr != nil }
        // 3 (D): the platform's flag against its own history; the latest scored day stands in.
        if vitals >= DailyScore.baselineNightsRequired {
            let source = today.readiness != nil ? today : latestPrior
            return TodayPresentation(row: .recalculating, gauge: .readiness(source?.readiness),
                                     tiles: Tiles(source: source, isEarlierDay: today.readiness == nil),
                                     note: .recalculating)
        }
        // 4 (B), a long history without the heart-rate nights a baseline needs (a phone without a watch):
        // the platform's readiness when it computed one, else the baselines counting those nights. The
        // note says why, so the tiles don't add "calibrating" (lead decision 2, amended in review).
        if prior.count >= DailyScore.baselineNightsRequired {
            return TodayPresentation(row: .calibrating, gauge: today.readiness.map { .readiness($0) } ?? .baselines(nights: vitals),
                                     tiles: Tiles(source: today), note: .needsVitals)
        }
        // 4 (B), a short history: `baseline_days` of today, the latest scored day here.
        return TodayPresentation(row: .calibrating, gauge: .baselines(nights: today.baselineDays),
                                 tiles: Tiles(source: today, calibrating: true), note: nil)
    }
}

extension TodayPresentation.Note {
    var text: String {
        switch self {
        case .recalculating: return String(localized: "Recalculating your baselines")
        case .needsVitals:
            return String(localized: "Baselines need heart-rate variability and resting heart rate from nights with your watch.")
        case .learning(let progress): return progress.text
        case .blocked(let blocker): return blocker.text
        }
    }

    /// Static: none of them is progress.
    var systemImage: String {
        switch self {
        case .recalculating: return "arrow.triangle.2.circlepath"
        case .needsVitals, .learning, .blocked: return "info.circle"
        }
    }

    /// The blocked note's way to a fix (a sheet over Today), only while `devices.setup` is on; a learning note's
    /// for its absent signal; the others have none.
    var link: CalibrationLink? {
        switch self {
        case .blocked(let blocker): return blocker.link
        case .learning(let progress): return progress.absent?.link
        case .recalculating, .needsVitals: return nil
        }
    }

    /// The one signal a learning note counts while the other is absent (F3): the baselines gauge names it.
    var countedSignal: CalibrationSignal? {
        guard case .learning(let progress) = self, progress.absent != nil, progress.signals.count == 1 else { return nil }
        return progress.signals.first
    }

    /// N1 / N2: the sentence above says the readiness comes from the signals that arrived.
    var isBlocked: Bool {
        if case .blocked = self { return true }
        return false
    }

    /// S2 and N1/N2, decided by the row's `calibrating_reason`: the line under the gauge takes the gauge's band
    /// word's place (that band word and the delta stay in row A; path L's rows keep theirs, the Recovery tile too).
    var isCalibration: Bool {
        switch self {
        case .learning, .blocked: return true
        case .recalculating, .needsVitals: return false
        }
    }
}

/// `-RyftScenario import` (or pending, calibrating, watch, recalculating, …) in demo mode, and
/// previews: one in-between state on mock data, for screenshots and UI tests. Each Today row
/// has one (ui.md §1.6).
enum TodayScenario: String, CaseIterable {
    case importing = "import", pending, calibrating, watch
    /// Row C without a night yet; row C with nothing scored before.
    case waitingForSleep, pendingNoPrevious
    /// Row D: the screenshot's row (80 · 75 % · 0.9, calibrating, 0 baseline days) over a full history;
    /// the same with today scored but without a readiness.
    case recalculating, recalculatingYesterday
    /// Row B with a long history that has no HRV or resting HR (a phone-only account): the platform's
    /// readiness with the note; the same without a readiness, the baselines counting heart-rate nights.
    case needsVitals, needsVitalsBaselines
    /// 09:12, Garmin Connect quiet since 23:24 and the platform waiting for sleep: the night hint (T1).
    /// The night being scored for 10 minutes against an estimate of 20 s: "Taking longer than usual" (5b).
    case nightGap, scoringSlow
    /// N1, API.md's example 3: Garmin chosen (`devices.setup` on), `no_hrv` with 24 resting-HR nights, readiness
    /// 74: the note names Garmin Connect and links its card. N2: the same day without a night, so no readiness.
    case blockedHRV, blockedNoNight
    /// N1 with both signals missing: Oura chosen, `no_hrv` with no resting-HR nights either (R 0), readiness 68
    /// from sleep: "Oura doesn't share HRV or resting heart rate with Apple Health."
    case blockedOura
    /// S2, example 4: the first morning with HRV after 30 days without, `short_history`, readiness 78.
    case learningHRV
    /// F3, a Garmin account's first week (`short_history`, H 0, R 3, no HRV on the day, 4 scored days): S1 counting
    /// resting heart rate with the note, the Recovery tile "—" beside it; with the platform's readiness 71, S2's
    /// gauge with the same note; and with Garmin chosen (`devices.setup` on), N1 now.
    case learningRestingHR, learningRestingHRScored, blockedEarly

    func apply(to base: TodaySyncFacts) -> TodaySyncFacts {
        var f = base
        f.isDemo = true
        let now = f.now
        let key = DayFormat.string(from: now)
        switch self {
        case .importing:
            f.syncs = true
            f.hasScoredDay = false
            f.today = nil
            f.engine = Self.importingEngine(now: now)
            f.phase = .uploading
            f.activity = .uploading(.quantity(.heartRate), records: 12_400)
        case .pending, .waitingForSleep, .pendingNoPrevious:
            let waiting = self == .waitingForSleep
            f.syncs = true
            f.engine.backfillDone = true
            f.hasScoredDay = self != .pendingNoPrevious
            f.today = nil
            f.prior = self == .pendingNoPrevious ? [] : Self.prior(now: now)
            f.status = Self.status(now: now, waiting ? .waitingForSleep : .pending)
            let wake = Calendar.current.date(bySettingHour: 6, minute: 52, second: 0, of: now) ?? now
            f.lastNight = waiting ? nil : RawNight(asleepMin: 437, bedtime: wake.addingTimeInterval(-8 * 3_600 + 25 * 60),
                                                   wake: wake, source: "Garmin Connect")
        case .calibrating:
            f.engine.backfillDone = true
            f.today = MockData.calibratingScore
            f.prior = Array(Self.prior(now: now).suffix(3)) // a new account: the history is short
            f.status = Self.status(now: now, .scored)
        case .watch:
            f.syncs = true
            f.engine.backfillDone = true
            // HealthKit's name for Garmin Connect is "Connect"; Today shows the catalog's.
            f.freshness = [SourceFreshness(source: "Connect", bundleID: "com.garmin.connect.mobile",
                                           newest: now.addingTimeInterval(-14 * 3_600))]
        case .nightGap:
            let morning = Calendar.current.date(bySettingHour: 9, minute: 12, second: 0, of: now) ?? now
            let yesterday = DayFormat.shift(morning, days: -1)
            f.now = morning
            f.syncs = true
            f.engine.backfillDone = true
            f.hasScoredDay = true
            f.today = nil
            f.prior = Self.prior(now: morning)
            f.status = Self.status(now: morning, .waitingForSleep)
            f.lastNight = nil
            f.freshness = [
                SourceFreshness(source: "Connect", bundleID: "com.garmin.connect.mobile",
                                newest: Calendar.current.date(bySettingHour: 23, minute: 24, second: 0, of: yesterday) ?? yesterday),
                // The iPhone's sleep schedule writes in-bed time: not the night.
                SourceFreshness(source: "Alex's iPhone", bundleID: "com.apple.health.3F0A9B8C", newest: morning.addingTimeInterval(-2 * 3_600),
                                deviceModel: "iPhone"),
            ]
        case .scoringSlow:
            f.syncs = true
            f.engine.backfillDone = true
            f.hasScoredDay = true
            f.today = nil
            f.prior = Self.prior(now: now)
            f.status = Self.status(now: now, .pending)
            f.phase = .awaitingScores
            f.scoringSince = now.addingTimeInterval(-10 * 60)
            f.statusReadAt = now.addingTimeInterval(-20) // the platform still listed the night 20 s ago
            let wake = Calendar.current.date(bySettingHour: 6, minute: 52, second: 0, of: now) ?? now
            f.lastNight = RawNight(asleepMin: 437, bedtime: wake.addingTimeInterval(-8 * 3_600 + 25 * 60), wake: wake,
                                   source: "Connect", bundleID: "com.garmin.connect.mobile")
        case .recalculating, .recalculatingYesterday, .needsVitals, .needsVitalsBaselines:
            f.engine.backfillDone = true
            f.hasScoredDay = true
            let withReadiness = self != .recalculatingYesterday && self != .needsVitalsBaselines
            f.today = DailyScore(day: key, readiness: withReadiness ? 80 : nil, state: withReadiness ? .balanced : .calibrating,
                                 recovery: withReadiness ? 75 : nil, strain: withReadiness ? 0.9 : nil,
                                 sleepActualMin: withReadiness ? 437 : nil, baselineDays: 0, calibrating: true,
                                 computedAt: now.addingTimeInterval(-3_600), scoringState: .scored)
            f.prior = Self.prior(now: now, vitals: self != .needsVitals && self != .needsVitalsBaselines)
            if self == .needsVitalsBaselines {
                // Two recent nights with the watch: "2 of 7 nights with heart-rate data".
                for i in f.prior.indices.suffix(2) { f.prior[i].hrvMs = 52; f.prior[i].rhr = 51 }
            }
            f.status = Self.status(now: now, .scored)
        case .blockedHRV, .blockedNoNight, .blockedOura, .learningHRV:
            f.engine.backfillDone = true
            f.hasScoredDay = true
            let night = self != .blockedNoNight
            let learning = self == .learningHRV
            let oura = self == .blockedOura
            f.today = DailyScore(day: key, readiness: night ? (learning ? 78 : oura ? 68 : 74) : nil, state: .calibrating,
                                 recovery: night ? (learning ? 74 : oura ? 66 : 72) : nil, strain: night ? 0.9 : 0.4,
                                 sleepActualMin: night ? 437 : nil, hrvMs: learning ? 48 : nil,
                                 rhr: night && !oura ? 52 : nil, baselineDays: 0, calibrating: true,
                                 computedAt: now.addingTimeInterval(-3_600), scoringState: .scored, baselineHrvDays: 0,
                                 baselineRhrDays: oura ? 0 : 24, calibratingReason: learning ? .shortHistory : .noHrv)
            // 30 scored days without HRV (what a Garmin account sends); without resting HR either for Oura.
            f.prior = Self.prior(now: now).suffix(30).map { d in
                var d = d
                d.hrvMs = nil
                if oura { d.rhr = nil }
                return d
            }
            f.status = Self.status(now: now, .scored)
            if !learning {
                f.devicesSetup = true
                f.trackers = [MockData.tracker(oura ? "oura" : "garmin")]
            }
        case .learningRestingHR, .learningRestingHRScored, .blockedEarly:
            f.engine.backfillDone = true
            f.hasScoredDay = true
            let scored = self != .learningRestingHR
            // The platform makes a recovery, and so a readiness, from any of HRV, resting HR, breathing and sleep:
            // a row without a readiness has none of them on the day.
            f.today = DailyScore(day: key, readiness: scored ? 71 : nil, state: .calibrating, recovery: scored ? 71 : nil,
                                 strain: 0.9,
                                 sleepActualMin: scored ? 410 : nil, hrvMs: nil, rhr: scored ? 54 : nil, baselineDays: 0,
                                 calibrating: true,
                                 computedAt: now.addingTimeInterval(-3_600), scoringState: .scored, baselineHrvDays: 0,
                                 baselineRhrDays: 3, calibratingReason: .shortHistory)
            // A new account: four scored days, resting HR on three of them, HRV on none.
            f.prior = Self.prior(now: now).suffix(4).enumerated().map { i, d in
                var d = d
                d.hrvMs = nil
                if i == 0 { d.rhr = nil }
                return d
            }
            f.status = Self.status(now: now, .scored)
            if self == .blockedEarly {
                f.devicesSetup = true
                f.trackers = [MockData.tracker("garmin")]
            }
        }
        return f
    }

    /// The demo history before today, with yesterday as ui.md §1.6 has it (76 · 75 % · 7h 10m · 0.9).
    /// `vitals: false`: the same days without HRV and resting HR, as a phone without a watch scores them.
    static func prior(now: Date, vitals: Bool = true) -> [DailyScore] {
        let key = DayFormat.string(from: now)
        let yesterday = DayFormat.string(from: DayFormat.shift(now, days: -1))
        return MockData.history.filter { $0.day < key }.map { d in
            var d = d
            if d.day == yesterday {
                d.readiness = 76
                d.recovery = 75
                d.sleepActualMin = 430
                d.strain = 0.9
            }
            if !vitals {
                d.hrvMs = nil
                d.rhr = nil
            }
            return d
        }
    }

    /// `GET /v1/me/sync` saying `state` about today.
    static func status(now: Date, _ state: ScoringState) -> SyncStatus {
        let key = DayFormat.string(from: now)
        return SyncStatus(gate: nil, lastSyncAt: now, lastSyncDevice: "iPhone", latest: [:],
                          today: TodayState(day: key, state: state, scoredAt: state == .scored ? now : nil,
                                            modelVersion: "2026.10.1"),
                          pendingDays: state == .pending ? [key] : [], expectedWithinSec: 20, resyncRequestedAt: nil)
    }

    /// 61 of 90 days in: nights, heart rate and workouts as a real import counts them.
    static func importingEngine(now: Date) -> SyncEngineState {
        func days(_ n: Int) -> Set<String> {
            Set((0..<n).map { DayFormat.string(from: DayFormat.shift(now, days: -$0)) })
        }
        var e = SyncEngineState()
        e.phase = .backfill
        e.recentDone = true
        var sleep = SyncEngineState.StreamProgress()
        sleep.records = 1_250
        sleep.days = days(58)
        var hr = SyncEngineState.StreamProgress()
        hr.records = 84_213
        hr.days = days(61)
        var workouts = SyncEngineState.StreamProgress()
        workouts.records = 41
        workouts.days = days(55)
        e.streams = ["sleep": sleep, "heart_rate": hr, "workouts": workouts]
        return e
    }
}
