import Foundation

enum DirectionLiveSyncLine {
    @MainActor
    static func current(state: AppState, screens: ScreenModels, online: Bool, working: Bool) -> DirectionSyncLine? {
        let env = state.env
        guard env.reads.ownsRecord, state.hasDataSource, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return nil }
        let home = screens.homeSync
        let phase = screens.sync.phase
        return derive(state: home.actualState, lastSync: home.lastSync, online: env.isDemo || online,
                      working: working || home.runInFlight || (!env.isDemo && (screens.sync.isSyncing
                          || phase == .awaitingScores || phase == .refreshing)),
                      // Past the scoring limit an unconfirmed upload is the catch-up banner's, not "Updating" forever.
                      unconfirmedUpload: home.hasUnconfirmedUpload && !home.scoresTakingLonger,
                      readFailed: (state.refreshInputs[.today]?.consecutiveFailures ?? 0) > 0)
    }

    /// The system pull control already shows routine progress. Value preservation still uses the raw line.
    static func bannerInput(_ raw: DirectionSyncLine?, pulling: Bool) -> DirectionSyncLine? {
        pulling && raw?.kind == .updating ? nil : raw
    }

    /// One indicator (owner, 2026-12-15): offline and an error win, then a real catch-up, then a routine update.
    static func merge(_ line: DirectionSyncLine?, catchUp: DirectionCatchUpData?) -> DirectionSyncLine? {
        switch line?.kind {
        case .offline, .error: return line
        default:
            guard let catchUp else { return line }
            return .catchingUp(syncedTo: catchUp.syncedTo ?? line?.syncedTo, fraction: catchUp.fraction)
        }
    }

    static func derive(state: SyncIndicatorState, lastSync: Date?, online: Bool, working: Bool,
                       unconfirmedUpload: Bool, readFailed: Bool) -> DirectionSyncLine? {
        guard online, state != .stale(.offline) else { return .offline(lastSynced: lastSync) }
        if case .error = state { return .error(lastSynced: lastSync) }
        if state == .syncing || working || unconfirmedUpload { return .updating(lastSynced: lastSync) }
        if readFailed { return .error(lastSynced: lastSync) }
        if let lastSync { return .synced(lastSync) }
        return state == .upToDate ? .upToDate : nil
    }
}

/// Compare the measurements on the displayed day, independently of read timestamps and formatting.
struct DirectionDayRevision: Equatable {
    let day: Date
    let recovery: Int?
    let strain: Double?
    let hrv: Int?
    let restingHeartRate: Int?
    let sleepScore: Int?
    let sleepDuration: Duration?
    let sleepStages: [DirectionStageStart]

    init(_ pages: DirectionDayPages) {
        day = pages.recovery.day
        recovery = pages.today.recovery
        strain = pages.today.strain
        hrv = pages.today.hrv
        restingHeartRate = pages.recovery.restingHeartRate
        sleepScore = pages.today.night.score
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
        if previous?.key != input.key { announcesCompletion = false }
        previous = input
        let old = line
        let output = presenter.update(input.line, at: now)
        line = output.line
        nextChange = output.nextChange
        // The banner is read once per state it settles in; a fraction or time change within a state stays quiet.
        if let banner = line?.banner, old?.kind != banner.kind { return banner }
        guard old?.kind == .updating, line?.kind == .synced, announcesCompletion else { return nil }
        announcesCompletion = false
        return line
    }
}
