import Foundation
import Observation

typealias SyncTriggerSource = AnalyticsSyncTrigger

@MainActor
@Observable
final class HomeSyncModel {
    private let app: AppState
    private let upload: SyncService
    private let coordinator: SyncCoordinator
    private var clock: AppClock { app.env.clock }

    private var healthAccess: HealthAccess = .unknown
    private var clockRevision = 0
    @ObservationIgnored private var foregroundBinding: AccountBinding?
    @ObservationIgnored private var foregroundCheck: Task<Void, Never>?
    @ObservationIgnored private var foregroundAllowed = true
    @ObservationIgnored private var foregroundRevision = 0
    @ObservationIgnored private var starvedRetries = 0
    @ObservationIgnored private var lastStarvedRetry: Date?

    private struct Run {
        let spinner: Task<(Task<SyncCoordinator.Outcome, Never>?, Bool), Never>
        let completion: Task<AnalyticsSyncStatus, Never>
    }

    @ObservationIgnored private var active: Run?
    @ObservationIgnored private var generation = 0
    /// A sync of this model is running, from the trigger to the end of its run (its scoring wait included). Observed: the
    /// button spins for the whole run, not only while a page is being POSTed (device test of #151: a pass with nothing
    /// new never POSTs, so the button went from the tap straight to green).
    private(set) var runInFlight = false
    /// A person's trigger shows syncing at least until then (`minimumSyncingTime`), however fast the run is.
    private var syncingShownUntil: Date?
    /// Long enough that a tap always reads as "it did something".
    nonisolated static let minimumSyncingTime: TimeInterval = 0.8
    nonisolated static let starvedFloor: TimeInterval = 30

    init(state: AppState, sync: SyncService, coordinator: SyncCoordinator) {
        app = state
        upload = sync
        self.coordinator = coordinator
        state.forgetsAccountState { [weak self] in self?.reset() }
    }

    var state: SyncIndicatorState { indicatorState(holdingManualFeedback: true) }

    /// The live line applies its own timing to the actual sync state.
    var actualState: SyncIndicatorState { indicatorState(holdingManualFeedback: false) }

    private func indicatorState(holdingManualFeedback: Bool) -> SyncIndicatorState {
        let now = now
        let localUpload = app.isDemo ? app.demoSyncAt : app.env.settings.lastSync
        let shown = holdingManualFeedback && (syncingShownUntil.map { now < $0 } ?? false)
        let posting = app.isDemo ? app.demoSyncInFlight : upload.isPostingPage
        return .resolve(.init(uploading: runInFlight || shown || posting,
                              lastUpload: localUpload,
                              uploadFailure: app.isDemo ? nil : upload.uploadFailure,
                              healthAccessMissing: healthAccessMissing, status: app.syncStatus,
                              scoringWaitStartedAt: scoringWaitStartedAt,
                              todayReloaded: app.todayReloaded(sinceUpload: upload.lastUploadReceipt?.at),
                              online: app.isDemo || app.env.connectivity.isOnline, now: now))
    }

    var lastSync: Date? { app.appleHealthLastSync }
    var canSync: Bool { app.hasDataSource }

    var now: Date {
        _ = clockRevision
        return clock.now()
    }

    /// Not after "Not now" on Connect Apple Health: that's a choice, and Today's connect card is its way back.
    private var healthAccessMissing: Bool {
        !app.isDemo && !app.env.settings.healthIntroDeclined && (healthAccess == .notAsked || healthAccess == .unavailable || upload.healthAccessDenied)
    }

    /// A status asked for inside the platform's cache window cannot answer a page that queued scores.
    var hasUnconfirmedUpload: Bool { scoringWaitStartedAt != nil }

    private var scoringWaitStartedAt: Date? {
        app.isDemo ? nil : upload.pendingUploadReceipt?.at
    }

    var nextStateChange: Date? {
        let now = now
        let hasSyncTime = lastSync != nil || app.syncStatus?.sources?.contains(where: { $0.lastSyncAt != nil }) == true
        let nextMinute = hasSyncTime ? now.addingTimeInterval(60 - now.timeIntervalSince1970.truncatingRemainder(dividingBy: 60)) : nil
        let dates = [scoringWaitStartedAt?.addingTimeInterval(SyncIndicatorState.scoringLimit),
                     app.syncStatus?.scoresPendingSince?.addingTimeInterval(SyncIndicatorState.scoringLimit),
                     lastSync?.addingTimeInterval(SyncIndicatorState.freshnessLimit), nextMinute, syncingShownUntil]
        return dates.compactMap { $0 }.filter { $0 > now }.min()
    }

    func updateState(at deadline: Date?) async {
        guard let deadline else { return }
        do {
            try await clock.sleep(for: .seconds(deadline.timeIntervalSince(now)))
            try Task.checkCancellation()
            clockRevision += 1
        } catch {}
    }

    var sources: [SyncSource] {
        let sources = app.syncStatus?.sources ?? []
        let apple = sources.first { $0.source == "healthkit" }
        let failed = healthAccessMissing || (!app.isDemo && upload.uploadFailure == .server)
        let health = SyncSource(source: "healthkit", lastSyncAt: lastSync,
                                status: failed ? .error : apple?.status ?? .ok,
                                reason: apple?.reason)
        return [health] + sources.filter { $0.source == "garmin" || $0.source == "suunto" }
    }

    var scoresTakingLonger: Bool {
        let start = app.syncStatus?.scoresPendingSince ?? scoringWaitStartedAt ?? upload.scoringWaitStart
        return start.map { now.timeIntervalSince($0) >= SyncIndicatorState.scoringLimit } ?? false
    }

    /// Record the scene transition synchronously, before scheduling any asynchronous foreground work.
    func sceneBecameActive() {
        foregroundAllowed = true
    }

    /// The foreground eligibility check may be waiting on HealthKit or a status read. Do not let that check
    /// start a new home run after the scene has left. An admitted upload is still settled by windDown.
    func sceneEnteredBackground() {
        foregroundAllowed = false
        foregroundRevision += 1
        foregroundCheck?.cancel()
        foregroundCheck = nil
    }

    /// The scene became active (or bootstrap made the account eligible after it did, `checkedSince`: when its onboarding
    /// check began, whose status read this one may reuse). More than 5 minutes since the last sync, or none: the quiet
    /// `auto_foreground` sync. After the Health prompt, retry sooner while sleep or vitals are missing.
    /// A recent upload gets one status read and a home run if scoring is still pending.
    func enterForeground(eligible: Bool = true, checkedSince: Date? = nil) async {
        guard foregroundAllowed else { return }
        let revision = foregroundRevision
        await coordinator.enterForeground()
        guard foregroundAllowed, revision == foregroundRevision, eligible, app.hasDataSource, !app.isDemo else { return }
        if let foregroundCheck { return await foregroundCheck.value }
        guard active == nil else { return }
        let binding = AccountBinding(app.env)
        if checkedSince != nil, foregroundBinding == binding { return }
        if foregroundBinding != binding { resetStarvedRetries() }
        foregroundBinding = binding
        let generation = generation
        let check = Task {
            SyncLog.start(.foregroundCheck)
            let result = await checkForeground(binding: binding, started: checkedSince ?? now)
            SyncLog.end(.foregroundCheck, result)
            guard !Task.isCancelled, foregroundAllowed, revision == foregroundRevision,
                  generation == self.generation, binding.isCurrent(in: app.env) else { return }
            if result == .foregroundPendingRerun || result == .foregroundDue {
                await sync(trigger: .autoForeground)
            }
        }
        foregroundCheck = check
        await check.value
        if generation == self.generation, revision == foregroundRevision { foregroundCheck = nil }
    }

    private func resetStarvedRetries() {
        starvedRetries = 0
        lastStarvedRetry = nil
    }

    private func checkForeground(binding: AccountBinding, started: Date) async -> SyncLog.Result {
        let access = await app.env.health.accessStatus()
        guard !Task.isCancelled, binding.isCurrent(in: app.env) else { return .skipped }
        healthAccess = access
        let awaiting = upload.awaitsFirstHealthData
        if !awaiting { resetStarvedRetries() }
        guard app.env.connectivity.isOnline else { return .offline }
        let retrying = access == .asked && awaiting
        // A gate can hold the upload without moving lastSync, even past the normal interval.
        let latest = [lastSync, retrying ? lastStarvedRetry : nil].compactMap { $0 }.max()
        let age = latest.map { now.timeIntervalSince($0) }
        let floor = Self.starvedFloor * pow(2, Double(starvedRetries))
        if retrying, floor < SyncIndicatorState.foregroundInterval, let age, age > floor {
            starvedRetries += 1
            lastStarvedRetry = now
            return .foregroundDue
        }
        let alreadyRead = app.syncStatusAskedAt.map { $0 >= started } ?? false
        let recent = age.map { $0 <= SyncIndicatorState.foregroundInterval } ?? false
        let previousWaitExpired = scoringWaitStartedAt.map {
            now.timeIntervalSince($0) >= SyncIndicatorState.scoringLimit
        } ?? false
        if recent || previousWaitExpired {
            await coordinator.refreshHomeStatus(alreadyRead: alreadyRead, binding: binding)
        }
        guard !Task.isCancelled, binding.isCurrent(in: app.env) else { return .skipped }
        guard app.env.connectivity.isOnline else { return .offline }
        if recent {
            let pending = app.syncStatus.map { !$0.daysAwaitingScores.isEmpty } == true
                || upload.scoringLedger.values.contains { $0.kind == .pending }
            return pending ? .foregroundPendingRerun : .foregroundRecent
        }
        if lastSync.map({ now.timeIntervalSince($0) > SyncIndicatorState.foregroundInterval }) ?? true {
            if retrying { lastStarvedRetry = now }
            return .foregroundDue
        }
        return .foregroundRecent
    }

    func resumeHeldSync() async {
        guard foregroundAllowed, active == nil else { return }
        let revision = foregroundRevision
        guard !(await coordinator.hasWork), foregroundAllowed, revision == foregroundRevision else { return }
        await sync(trigger: .autoForeground)
    }

    /// Pulls stop at the spinner cap. Button and foreground callers can wait for the full shared outcome.
    @discardableResult
    func sync(trigger: SyncTriggerSource) async -> AnalyticsSyncStatus? {
        guard trigger != .autoForeground || foregroundAllowed else { return .skipped }
        let run = active ?? start(trigger)
        // After `start` read the state for `previous_state`. The quiet foreground sync spins for its run only.
        if trigger != .autoForeground { showSyncing() }
        if trigger == .homescreenPullToRefresh {
            _ = await run.spinner.value
            return nil
        }
        return await run.completion.value
    }

    /// The same sync, untracked and back when the spinner ends: Profile's status-row retry and its connection test
    /// (plan 2026-11-27, decision 10: only the Sync now row of Profile tracks).
    func syncUntracked() async {
        let run = active ?? start(nil)
        showSyncing()
        _ = await run.spinner.value
    }

    /// A person's trigger: syncing for at least `minimumSyncingTime` from now, also when it joins a running sync.
    private func showSyncing() {
        let until = clock.now().addingTimeInterval(Self.minimumSyncingTime)
        syncingShownUntil = max(syncingShownUntil ?? until, until)
    }

    /// `trigger` nil: not tracked (`syncUntracked`).
    private func start(_ trigger: SyncTriggerSource?) -> Run {
        let logTrigger: SyncLog.Trigger = switch trigger {
        case .autoForeground: .foreground
        case .homescreenPullToRefresh: .pull
        default: .manual
        }
        SyncLog.start(logTrigger)
        let previous = state
        let started = clock.uptime()
        let binding = AccountBinding(app.env)
        let generation = generation
        let revision = foregroundRevision
        let spinner = Task<(Task<SyncCoordinator.Outcome, Never>?, Bool), Never> {
            let joining = await coordinator.hasWork
            if trigger == .autoForeground {
                let background = await coordinator.inBackground
                guard foregroundAllowed, revision == foregroundRevision, !background else { return (nil, false) }
            }
            guard binding.isCurrent(in: app.env), !Task.isCancelled else {
                return (nil as Task<SyncCoordinator.Outcome, Never>?, false)
            }
            let tracks = !joining && trigger != nil
            if tracks, let trigger {
                let token: AnalyticsSyncPreviousState
                switch previous {
                case .upToDate: token = .upToDate
                case .error: token = .error
                case .stale, .syncing: token = .stale
                }
                app.env.analytics.track(.syncTriggered(trigger, previousState: token))
            }
            let run = await ReadScheduler.$requiredBinding.withValue(binding) {
                await app.pullToRefreshRun(coordinator: coordinator,
                                           homeTrigger: trigger == .autoForeground ? .appActive : .userInitiated)
            }
            return (run, tracks)
        }
        let completion = Task {
            let (run, track) = await spinner.value
            let outcome = await run?.value
            let online = app.isDemo || app.env.connectivity.isOnline
            SyncLog.end(logTrigger, outcome?.logResult(online: online) ?? (online ? .skipped : .offline))
            // Privacy 2026-11-28 §7: "how long the app showed the sync as running". The button spins for the whole run
            // (`runInFlight`, its scoring wait included), so the duration ends here, not when the pull spinner does.
            // A tap's `minimumSyncingTime` (0.8 s) stays inside `lt_1000`, so it never changes the bucket.
            let duration = AnalyticsSyncDuration(clock.uptime() - started)
            // The run is over for this model whatever follows; a reset (another account) already cleared it.
            if generation == self.generation {
                active = nil
                runInFlight = false
            }
            guard generation == self.generation, binding.isCurrent(in: app.env) else { return AnalyticsSyncStatus.failed }
            let status: AnalyticsSyncStatus
            if let outcome {
                if outcome.cancelled || outcome.error != nil {
                    status = .failed
                } else if outcome.waitingForUnlock {
                    status = .deferred
                } else if outcome.scoringTimedOut {
                    status = .partial
                } else {
                    status = .success
                }
            } else {
                status = .skipped
            }
            if track, let trigger {
                let count = app.syncStatus?.sources?.filter { $0.source != "healthkit" }.count ?? 0
                app.env.analytics.track(.syncCompleted(trigger, status: status, duration: duration,
                                                       connectedProviders: .init(count: count)))
            }
            return status
        }
        let run = Run(spinner: spinner, completion: completion)
        active = run
        runInFlight = true
        return run
    }

    private func reset() {
        generation += 1
        active?.spinner.cancel()
        active = nil
        runInFlight = false
        syncingShownUntil = nil
        foregroundCheck?.cancel()
        foregroundCheck = nil
        foregroundBinding = nil
        resetStarvedRetries()
        healthAccess = .unknown
        Task { await coordinator.cancelStaleFollowUp() }
    }
}
