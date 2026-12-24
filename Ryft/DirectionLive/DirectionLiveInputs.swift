import Foundation

/// Precedence: signed out, restoring, busy, offline, refresh issue, loading, no device, calibration, empty, ready.
enum DirectionLiveScenario: Equatable {
    case signedOut
    case tabs(DirectionScreenState)

    struct Availability {
        var hasTracker: Bool
        var calibrating: Bool
        var empty: Bool

        init(hasTracker: Bool = true, calibrating: Bool = false, empty: Bool = false) {
            self.hasTracker = hasTracker
            self.calibrating = calibrating
            self.empty = empty
        }
    }

    static func derive(session: AuthService.State, busySeconds: Int, online: Bool, issue: DirectionScreenState?,
                       loading: Bool, availability: Availability) -> Self {
        if session == .signedOut { return .signedOut }
        if session == .restoring { return .tabs(.loading) }
        if busySeconds > 0 { return .tabs(.busy) }
        if !online { return .tabs(.offline) }
        if let issue { return .tabs(issue) }
        if loading { return .tabs(.loading) }
        if !availability.hasTracker { return .tabs(.noDevice) }
        if availability.calibrating { return .tabs(.calibrating) }
        return .tabs(availability.empty ? .empty : .device)
    }
}

/// Rebuilt from the current models every time the live shell renders.
struct DirectionLiveInputs {
    let scenario: DirectionLiveScenario
    let hasDataSource: Bool
    let content: DirectionUnwiredContent
    let busySeconds: Int
    let retryAt: Date?
    let todayPending: DirectionTodayPending?
    let hasImportWork: Bool

    @MainActor
    init(state: AppState, screens: ScreenModels, online: Bool) {
        self.init(state: state, trackers: screens.devices.directionTrackerIDs, online: online,
                  sync: screens.sync, syncState: screens.homeSync.actualState, connections: screens.onboarding.directionWearConnections,
                  importProgress: screens.today.importRow)
    }

    @MainActor
    init(state: AppState, trackers: [String], online: Bool, dayBoundary: PickerDayBoundary? = nil,
         sync: SyncService? = nil, syncState: SyncIndicatorState? = nil, connections: DirectConnectionsModel? = nil,
         importProgress: @autoclosure () -> ImportProgress? = nil) {
        let now = state.env.clock.now()
        let ownsReadRecord = state.env.reads.ownsRecord
        let issue = ownsReadRecord ? state.refreshIssue : nil
        // Reads keep the header with the failure after retries. A successful read clears its failure count.
        let backoff = [ReadResource.today, .history].compactMap { resource -> (Date, String?)? in
            guard ownsReadRecord, let read = state.refreshInputs[resource], read.consecutiveFailures > 0,
                  let error = read.lastError, error.status == 429 || error.status == 503,
                  let seconds = error.retryAfter, seconds > 0 else { return nil }
            let deadline = error.at.addingTimeInterval(min(TimeInterval(seconds), ReadScheduler.maxHoldBack))
            return deadline > now ? (deadline, error.requestID) : nil
        }.max { $0.0 < $1.0 }
        busySeconds = backoff.map { Int(ceil($0.0.timeIntervalSince(now))) } ?? 0
        retryAt = backoff?.0
        let issueState: DirectionScreenState? = issue.map { $0.resource == .today || $0.resource == .history ? .syncError : .pageError }
        let source = Self.source(state: state, trackers: trackers, sync: sync, connections: connections)
        hasDataSource = source.available
        let empty = ownsReadRecord && source.available && !source.received && state.hasNoHealthData
        let availability = DirectionLiveScenario.Availability(hasTracker: source.available,
                                                              calibrating: ownsReadRecord && state.today?.score.calibrating == true,
                                                              empty: empty)
        scenario = DirectionLiveScenario.derive(session: state.env.isDemo ? .signedIn : state.env.auth.state,
                                                busySeconds: busySeconds, online: state.env.isDemo || online,
                                                issue: issueState, loading: !ownsReadRecord || state.isLoading, availability: availability)
        let boundary = dayBoundary ?? state.pickerDayBoundary
        let key = DayFormat.string(from: now)
        let lastUpdate = [state.repository.detailFetchedAt(key), state.repository.scoreFetchedAt(key)].compactMap { $0 }.max()
        let offline = !state.env.isDemo && !online
        let staleSince = ownsReadRecord && (offline || issue != nil || backoff != nil || state.staleSince != nil)
            ? state.staleSince ?? lastUpdate : nil
        let auth = state.env.auth
        // The default engine snapshot also says backfillDone == false. Only live work or a
        // persisted backlog can keep the import visible after a confirmed sync.
        let hasImportWork = sync.map { service in
            let engine = service.engineState
            return !engine.backfillDone && (service.isSyncing || service.hasBacklog || engine.phase == .backfill || engine.backlogBytes > 0)
        } ?? false
        self.hasImportWork = hasImportWork
        let settled = syncState == .upToDate || syncState == .stale(.old)
        let firstImport = sync?.engineState.backfillDone == false && (!settled || hasImportWork) && state.hasDataSource
            && state.env.health.isAvailable && !state.env.settings.healthIntroDeclined
        let catchUp: DirectionCatchUpData?
        if ownsReadRecord, !state.env.isDemo, auth.isSignedIn, !auth.isLeaving, !auth.isDeletingAccount, case .tabs(let screen) = scenario {
            catchUp = DirectionLiveCatchUp.derive(screen: screen, firstImport: firstImport, status: state.syncStatus,
                                                 importProgress: firstImport ? importProgress() : nil)
            switch screen {
            case .device, .empty, .calibrating, .loading:
                todayPending = availability.hasTracker ? Self.pendingToday(key, state: state, word: sync?.scoringLedger[key]) : nil
            default:
                todayPending = nil
            }
        } else {
            catchUp = nil
            todayPending = nil
        }
        content = DirectionUnwiredContent(day: boundary.today, calendar: boundary.phoneCalendar,
                                          staleSince: staleSince,
                                          requestID: backoff == nil ? issue?.error.requestID : backoff?.1, offline: offline,
                                          catchUp: catchUp)
    }

    @MainActor private static func pendingToday(_ key: String, state: AppState, word: ScoringWord?) -> DirectionTodayPending? {
        let status = state.syncStatus
        let scoring = ScoringWord.state(day: key, word: word, status: status?.today, row: state.repository.latestScore(key))
        switch scoring {
        case .pending: return .scoring
        case .waitingForSleep: return .waitingForSleep
        default: return word == nil && status?.pendingDays.contains(key) == true ? .scoring : nil
        }
    }

    /// An unanswered Wear question doesn't rule out a tracker. Only "Just my iPhone" does.
    static func hasTracker(_ trackers: [String]) -> Bool {
        trackers.isEmpty || trackers.contains { $0 != TrackerSelectionStore.iPhone }
    }

    static func hasDataSource(trackers: [String], healthDeclined: Bool, backfillDone: Bool, receivedHealthData: Bool,
                              confirmedDirect: Bool = false) -> Bool {
        guard hasTracker(trackers) else { return false }
        if receivedHealthData || confirmedDirect { return true }
        guard !healthDeclined else { return false }
        // Keep the accepted Health import path, including a maker whose data may arrive after an empty backfill.
        return !backfillDone || DirectionWearable.directProviders.contains { trackers.contains($0.rawValue) }
    }

    @MainActor static func hasDataSource(state: AppState, screens: ScreenModels) -> Bool {
        source(state: state, trackers: screens.devices.directionTrackerIDs, sync: screens.sync,
               connections: screens.onboarding.directionWearConnections).available
    }

    /// Wear can confirm before /me/sync catches up. After a relaunch only the account's sync sources survive.
    static func confirmedDirect(trackers: [String], connections: [DirectConnection], sources: [SyncSource]) -> Bool {
        DirectionWearable.directProviders.contains { choice in
            let id = choice.rawValue
            guard trackers.contains(id) else { return false }
            if let connection = connections.first(where: { $0.provider == id }) {
                return connection.status == "connected"
            }
            return sources.contains { $0.source == id && $0.status != .error }
        }
    }

    @MainActor private static func source(state: AppState, trackers: [String], sync: SyncService?,
                                         connections: DirectConnectionsModel?) -> (available: Bool, received: Bool) {
        let env = state.env
        // The scene reloads the account's engine alongside its read record. Ignore the outgoing snapshot until then.
        guard !env.isDemo, env.reads.ownsRecord, env.auth.isSignedIn, !env.auth.isLeaving, !env.auth.isDeletingAccount else {
            return (hasTracker(trackers), false)
        }
        let declined = env.settings.healthIntroDeclined
        // A saved maker is a preference. Not now needs platform confirmation or measured history.
        let engine = declined ? nil : sync?.engineState
        let completed = engine?.backfillDone == true
        // A successful POST can precede both the status read and scoring. Sent counts include the recent pass
        // and survive empty incremental runs and relaunches, even when the POST touched no new days.
        let uploaded = completed && engine?.streams.values.contains { $0.sent > 0 } == true
        let received = uploaded || ((declined || completed) && receivedHealthData(in: state))
        let held = connections?.account == env.auth.accountID ? connections?.current?.connections : nil
        let confirmed = declined && confirmedDirect(trackers: trackers, connections: held ?? [], sources: state.syncStatus?.sources ?? [])
        return (hasDataSource(trackers: trackers, healthDeclined: declined, backfillDone: completed,
                              receivedHealthData: received, confirmedDirect: confirmed), received)
    }

    /// The account's sync status lists records delivered by sources, excluding workouts created by Train.
    /// Status can be missing or cached while measured days, nights or trends have already arrived.
    @MainActor private static func receivedHealthData(in state: AppState) -> Bool {
        let env = state.env
        if state.syncStatus?.latest.isEmpty == false { return true }
        let now = env.clock.now()
        let from = DayFormat.shift(now, days: -(AppState.historyDays - 1))
        if state.repository.hasHealthMeasurements(from: from, to: now) { return true }
        let days = DayFormat.string(from: from)...DayFormat.string(from: now)
        // The sleep range omits missing nights. A trend can include a day with a null value.
        if state.cachedSleepRange(.week)?.days.contains(where: { days.contains($0.day) }) == true { return true }
        return [TrendMetric.hrv, .rhr].contains { metric in
            state.cachedTrend(metric, range: .week)?.points.contains { days.contains($0.day) && $0.value != nil } == true
        }
    }
}

extension DirectionTab {
    init(appTab: AppTab) {
        switch appTab {
        case .today, .sleep, .profile: self = .today
        case .strain: self = .train
        case .nutrition: self = .fuel
        case .insights: self = .health
        }
    }

    var appTab: AppTab {
        switch self {
        case .today: .today
        case .train: .strain
        case .fuel: .nutrition
        case .health: .insights
        }
    }
}
