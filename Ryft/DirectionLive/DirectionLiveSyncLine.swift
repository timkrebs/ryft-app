import Foundation

enum DirectionLiveSyncLine {
    @MainActor
    static func current(state: AppState, screens: ScreenModels, online: Bool, working: Bool, refreshing: Bool = false) -> DirectionSyncLine? {
        let env = state.env
        guard env.reads.ownsRecord, state.hasDataSource, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return nil }
        let home = screens.homeSync
        let phase = screens.sync.phase
        let isOnline = env.isDemo || online
        let actual = home.actualState
        // The follow-up stream and phase can settle after the verified Today reload.
        let following = working || (!env.isDemo && (phase == .awaitingScores || phase == .refreshing))
        let isWorking = home.runInFlight || (!env.isDemo && screens.sync.isSyncing)
            || (following && actual != .upToDate && actual != .stale(.scoresPending))
        // An unconfirmed upload stops holding "Updating" once the scoring limit passes.
        let unconfirmed = home.hasUnconfirmedUpload && !home.scoresTakingLonger
        let readFailed = (state.refreshInputs[.today]?.consecutiveFailures ?? 0) > 0
        func line(for indicator: SyncIndicatorState) -> DirectionSyncLine? {
            derive(state: indicator, lastSync: home.lastSync, online: isOnline, working: isWorking,
                   unconfirmedUpload: unconfirmed, readFailed: readFailed, refreshing: refreshing)
        }
        // A pull or failed Today read can precede the first status response. Only suppress idle freshness.
        if !isOnline || refreshing || isWorking || unconfirmed || readFailed { return line(for: actual) }
        let todayReading = env.reads.inFlight.contains { $0.resource == .today }
        guard let indicator = liveState(actual, isDemo: env.isDemo, healthDeclined: env.settings.healthIntroDeclined,
                                        statusRead: freshnessKnown(statusRead: state.syncStatus != nil || env.reads.hasFailedSyncStatusRead,
                                                                   todayReading: todayReading)) else { return nil }
        let result = line(for: indicator)
        guard !env.isDemo else { return result }
        if indicator == .error(.source), let source = state.syncStatus?.sources?.first(where: { $0.status == .error }),
           source.source == "garmin" {
            return .garmin(source.reason == "needs_reauth" ? .reconnect : .problem, lastSynced: home.lastSync)
        }
        return includingGarmin(result, sources: state.syncStatus?.sources)
    }

    /// A successful HealthKit upload cannot confirm a direct delivery. The API does not expose parser failures.
    static func includingGarmin(_ line: DirectionSyncLine?, sources: [SyncSource]?) -> DirectionSyncLine? {
        guard let source = sources?.first(where: { $0.source == "garmin" }) else { return line }
        switch line {
        case .synced, .upToDate: break
        default: return line
        }
        let notice: DirectionSyncLine.GarminNotice
        switch source.status {
        case .error: notice = source.reason == "needs_reauth" ? .reconnect : .problem
        case .pending: notice = .processing
        case .ok:
            guard source.lastSyncAt == nil else { return line }
            notice = .waiting
        }
        return .garmin(notice, lastSynced: line?.syncedTo)
    }

    /// Freshness is known once this launch's first status read has finished and the Today read that follows
    /// is no longer running. A failed Today read is shown through `readFailed`.
    static func freshnessKnown(statusRead: Bool, todayReading: Bool) -> Bool { statusRead && !todayReading }

    /// Demo has no real upload or reload. A nil line keeps the banner and VoiceOver quiet until freshness is known
    /// or while Today's connect card offers a way back after declining Apple Health.
    static func liveState(_ state: SyncIndicatorState, isDemo: Bool, healthDeclined: Bool = false, statusRead: Bool = true) -> SyncIndicatorState? {
        switch state {
        case .stale(.awaitingReload), .stale(.old):
            if isDemo { return .upToDate }
            return statusRead ? state : nil
        case .stale(.neverSynced):
            if isDemo { return .upToDate }
            return statusRead && !healthDeclined ? state : nil
        case .stale(.scoresPending), .stale(.offline), .syncing, .upToDate, .error: return state
        }
    }

    struct PullHideKey: Equatable {
        /// The page whose system spinner shows (`DirectionLiveRefresh.pullTarget`).
        let pulling: DirectionRefreshTarget?
        /// The merged line the presenter is fed.
        let raw: DirectionSyncLine.Kind?
        /// The line the presenter shows (it holds a state at least 0.6 s).
        let shown: DirectionSyncLine.Kind?
    }

    /// Which page's banner leaves out its routine "Updating", because that page's pull spinner shows it. While a pull
    /// runs, its page; a banner already up goes when the spinner starts. After the pull, only while the presenter
    /// still holds an "Updating" the sync has already left, so it doesn't flash in after the spinner; if the sync goes
    /// on (scoring), the banner returns at once. Every other page keeps its banner.
    static func pullHide(current: DirectionRefreshTarget?, key: PullHideKey) -> DirectionRefreshTarget? {
        if let pulling = key.pulling { return pulling }
        guard let current, key.shown == .updating, key.raw != .updating else { return nil }
        return current
    }

    /// A snapshot alone cannot supersede completion. Recent days can be current while history still drains.
    static func merge(_ line: DirectionSyncLine?, catchUp: DirectionCatchUpData?, hasImportWork: Bool = false) -> DirectionSyncLine? {
        guard let catchUp else { return line }
        switch line?.kind {
        case .offline, .error, .scoresPending: return line
        case .garmin, .synced, .upToDate, .stale:
            guard hasImportWork || line == .stale(lastSynced: nil) else { return line }
        case .updating, .catchingUp, nil: break
        }
        return .catchingUp(syncedTo: catchUp.syncedTo ?? line?.syncedTo, fraction: catchUp.fraction)
    }

    /// After connectivity, active work and failures, only a current day can report a completed sync.
    static func derive(state: SyncIndicatorState, lastSync: Date?, online: Bool, working: Bool,
                       unconfirmedUpload: Bool, readFailed: Bool, refreshing: Bool = false) -> DirectionSyncLine? {
        guard online, state != .stale(.offline) else { return .offline(lastSynced: lastSync) }
        if refreshing { return .updating(lastSynced: lastSync) }
        if case .error = state { return .error(lastSynced: lastSync) }
        if state == .syncing || working || unconfirmedUpload { return .updating(lastSynced: lastSync) }
        if readFailed { return .error(lastSynced: lastSync) }
        switch state {
        case .upToDate: return lastSync.map(DirectionSyncLine.synced) ?? .upToDate
        case .stale(.scoresPending): return .scoresPending(lastSynced: lastSync)
        case .stale(.old), .stale(.awaitingReload): return .stale(lastSynced: lastSync)
        case .stale(.neverSynced): return .stale(lastSynced: nil)
        case .syncing: return .updating(lastSynced: lastSync)
        case .stale(.offline): return .offline(lastSynced: lastSync)
        case .error: return .error(lastSynced: lastSync)
        }
    }
}

/// Compare the measurements on the displayed day, independently of read timestamps and formatting.
struct DirectionDayRevision: Equatable {
    let day: Date
    let recovery: Int?
    let strain: Double?
    let hrv: Int?
    let hrvMetric: String?
    let respiratoryRate: Double?
    let oxygenPercent: Int?
    let restingHeartRate: Int?
    let sleepScore: Int?
    let sleepCoverage: Int?
    let sleepNeed: DirectionSleepNeed?
    let sleepEstimated: Bool
    let provisional: Bool
    let sleepSource: String?
    let directSleep: Bool?
    let sleepDuration: Duration?
    let sleepStages: [DirectionStageStart]

    init(_ pages: DirectionDayPages) {
        day = pages.recovery.day
        recovery = pages.today.recovery
        strain = pages.today.strain
        hrv = pages.today.hrv
        hrvMetric = pages.today.hrvMetric
        respiratoryRate = pages.sleep.respiratoryRate
        oxygenPercent = pages.sleep.oxygenPercent
        restingHeartRate = pages.recovery.restingHeartRate
        sleepScore = pages.today.night.score
        sleepCoverage = pages.today.night.coverage
        sleepNeed = pages.today.night.need
        sleepEstimated = pages.today.night.estimated
        provisional = pages.sleep.provisional
        sleepSource = pages.sleep.sleepSource
        directSleep = pages.sleep.directSleep
        sleepDuration = pages.today.night.duration
        sleepStages = pages.today.night.stages
    }
}

struct DirectionLiveSyncPresentation {
    struct Input: Equatable {
        let line: DirectionSyncLine?
        let key: String
        let day: DirectionDayRevision?
    }

    private var presenter = DirectionSyncLinePresenter()
    private var previous: Input?
    private var runStart: Input?
    private var announcesCompletion = false
    private(set) var completedRevision: Date?
    private(set) var line: DirectionSyncLine?
    private(set) var nextChange: Date?

    mutating func tick(at now: Date) -> DirectionSyncLine? {
        guard let previous else { return nil }
        return update(previous, at: now)
    }

    mutating func update(_ input: Input, at now: Date) -> DirectionSyncLine? {
        if input.line?.kind == .updating, previous?.line?.kind != .updating {
            runStart = previous?.key == input.key ? previous : input
            announcesCompletion = false
        } else if previous?.line?.kind == .updating, input.line?.kind != .updating {
            announcesCompletion = input.line?.kind == .synced && runStart?.key == input.key
                && input.day != nil && runStart?.day != input.day
            runStart = nil
        } else if input.line?.kind != .synced {
            announcesCompletion = false
        }
        if previous?.key != input.key { announcesCompletion = false; completedRevision = nil }
        previous = input
        let old = line
        let output = presenter.update(input.line, at: now)
        line = output.line
        if line?.kind != .synced { completedRevision = nil }
        nextChange = output.nextChange
        // The banner is read once per state it settles in; a fraction or time change within a state stays quiet.
        if let banner = line?.banner, old?.kind != banner.kind { return banner }
        guard old?.kind == .updating, line?.kind == .synced, announcesCompletion else { return nil }
        announcesCompletion = false
        completedRevision = .now
        return line
    }
}

extension SyncSignal.Phase {
    static func live(_ phase: SyncPhase) -> Self? {
        switch phase {
        case .reading: .read
        case .uploading: .upload
        case .awaitingScores: .score
        case .refreshing: .refresh
        case .idle, .done, .failed, .offline: nil
        }
    }
}
