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
    let content: DirectionUnwiredContent
    let busySeconds: Int
    let retryAt: Date?
    let todayPending: DirectionTodayPending?

    @MainActor
    init(state: AppState, trackers: [String], online: Bool, dayBoundary: PickerDayBoundary? = nil,
         sync: SyncService? = nil, importProgress: @autoclosure () -> ImportProgress? = nil) {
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
        let availability = DirectionLiveScenario.Availability(hasTracker: Self.hasTracker(trackers),
                                                              calibrating: ownsReadRecord && state.today?.score.calibrating == true,
                                                              empty: ownsReadRecord && state.hasNoHealthData)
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
        let firstImport = sync?.engineState.backfillDone == false && state.hasDataSource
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

    /// No device only when the person chose "Just my iPhone". No selection yet (an account from before the tracker
    /// question, or one not loaded) says nothing about the wrist, so it keeps the device screens.
    static func hasTracker(_ trackers: [String]) -> Bool {
        trackers.isEmpty || trackers.contains { $0 != TrackerSelectionStore.iPhone }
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
