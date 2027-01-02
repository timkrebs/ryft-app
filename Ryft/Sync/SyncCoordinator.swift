import Foundation
import os

struct SyncUploadReceipt: Sendable {
    let at: Date
    let uptime: Duration
}

extension SyncStatus {
    var daysAwaitingScores: Set<String> {
        var days = Set(pendingDays)
        if today.state == .pending { days.insert(today.day) }
        return days
    }

    func confirmsCurrentScores(now: Date) -> Bool {
        today.state != .pending && effectiveFreshness(now: now) == .current
    }
}

enum SyncDayCheck: Sendable { case verified, retry, stopped }

/// The stages of one sync, each a seam so the coordinator can be tested on the
/// `TestClock` with fakes. `LiveSyncSteps` runs them against HealthKit, the
/// platform and the Repository.
@MainActor
protocol SyncSteps: AnyObject, Sendable {
    /// Reads new HealthKit records page by page and uploads them; returns `days_touched`.
    func upload() async throws -> [String]
    func uploadForHome() async throws -> [String]
    var lastUploadReceipt: SyncUploadReceipt? { get }
    var queuedUploadDays: [String] { get }
    var readsHomeSyncStatus: Bool { get }
    func homeSyncStatus(since: Date?, deadline: Duration?) async throws -> SyncStatus
    func reloadTodayAfterCurrent() async
    func dayCheck(for status: SyncStatus, binding: AccountBinding) -> SyncDayCheck
    func refreshHomeDays(_ days: [String]) async throws
    /// The last upload stopped early on purpose (the first score's window went first,
    /// or the app went to the background); another run follows.
    var hasBacklog: Bool { get }
    /// The last upload found HealthKit locked (protected data): it resumes after the unlock.
    var isWaitingForUnlock: Bool { get }
    /// Reading or uploading right now.
    var isUploading: Bool { get }
    /// Ends the upload after the page in flight (the app went to the background).
    func stopAfterCurrentPage() async
    /// How long scoring has recently taken (`SyncResponse.scoring.expected_within_sec` of the
    /// last upload); `nil` before an upload said.
    var expectedScoringSeconds: Int? { get }
    /// `GET /v1/me/sync`: the days scoring hasn't finished, today's state, any gate.
    func syncStatus() async throws -> SyncStatus
    /// The same, asked for by the person (pull to refresh): it doesn't wait out a `Retry-After`.
    func syncStatus(userInitiated: Bool) async throws -> SyncStatus
    /// Fetches the touched days (and today) regardless of their TTL.
    func refreshDays(_ days: [String]) async throws
    func refreshTrends() async throws
    func refreshInsights() async throws
    /// Nothing new was uploaded: only what's stale is refreshed.
    func refreshStale() async
    /// The pipeline moved on (`SyncMachine`): awaiting scores, refreshing, done, failed, idle (cancelled).
    func report(_ phase: SyncPhase)
    /// The platform accepted a write that touches `days` (an upload's `days_touched`, a `daysChanged`): Today and
    /// the widget show them as being scored until the platform's word (`ScoringWord`). In the background too.
    /// `generation`: `ledgerGeneration` when the run began. A word from an earlier one is dropped: its account or
    /// demo side has gone, and the ledger it belonged to with it.
    func awaiting(_ days: [String], generation: Int)
    /// A silent push named `days`: scored, whatever an earlier status read said. Before the refresh. Dropped for
    /// anyone but an account that can read the status: the push isn't demo data's, nor a signed-out phone's.
    func scored(_ days: [String], binding: AccountBinding) -> Bool
    var currentBinding: AccountBinding { get }
    /// The platform took a `.daysChanged` write to `days` (an upload's pages report themselves): a push before this
    /// isn't about it, and one after it keeps its word, however long the run that says the word waits behind another.
    func accepted(_ days: [String])
    /// A run that sent nothing may ask `GET /v1/me/sync` for days the platform still scores (signed in, configured,
    /// not demo data).
    var readsScoringStatus: Bool { get }
    /// A push can bring the day up to date while the sync indicator still awaits an authoritative status.
    var needsScoreConfirmation: Bool { get }
    var isOnline: Bool { get }
    /// Days this phone's word still holds as pending (`SyncService.scoringLedger`): no status read late enough has
    /// answered them yet.
    var awaitedDays: [String] { get }
    /// Days the last upload's accepted pages touched, also when it failed or was cancelled afterwards; none once the
    /// account is gone, and none when the last `upload()` started no upload (demo data, signed out, no platform).
    var touchedSoFar: [String] { get }
    /// The latest `GET /v1/me/sync` answer and when it arrived, on this phone's clock.
    var lastStatus: (status: SyncStatus, readAt: Date)? { get }
    /// The gate `status` reports as the scoring wait counts it, by the status door's rule (R2,
    /// `ConsentState.statusSpeaksForConsent`; code review N2): a `consent_required` asked for within the platform's cache
    /// time of this phone's consent `204` may be from before it, and isn't one.
    func scoringGate(of status: SyncStatus) -> APIErrorCode?
    /// Changes whenever this phone's word is forgotten (an account change, the demo switch): the days a wait gave up
    /// on before (`ScoringSignal.waitedOut`) are forgotten with it.
    var ledgerGeneration: Int { get }
}

extension SyncSteps {
    func uploadForHome() async throws -> [String] { try await upload() }
    var lastUploadReceipt: SyncUploadReceipt? { nil }
    var queuedUploadDays: [String] { [] }
    var readsHomeSyncStatus: Bool { readsScoringStatus }
    func homeSyncStatus(since: Date?, deadline: Duration?) async throws -> SyncStatus { try await syncStatus() }
    func reloadTodayAfterCurrent() async {}
    func dayCheck(for status: SyncStatus, binding: AccountBinding) -> SyncDayCheck { .verified }
    func refreshHomeDays(_ days: [String]) async throws { try await refreshDays(days) }
    /// Steps without a user-initiated path (test fakes) ask the ordinary way.
    func syncStatus(userInitiated: Bool) async throws -> SyncStatus { try await syncStatus() }
    /// Fakes that don't record the scoring words.
    func awaiting(_ days: [String], generation: Int) {}
    func scored(_ days: [String], binding: AccountBinding) -> Bool { isCurrent(binding) }
    func isCurrent(_ binding: AccountBinding) -> Bool { binding == currentBinding }
    func accepted(_ days: [String]) {}
    /// Fakes that don't say: a run that sent nothing asks nothing.
    var readsScoringStatus: Bool { false }
    var needsScoreConfirmation: Bool { false }
    var isOnline: Bool { true }
    var awaitedDays: [String] { [] }
    var touchedSoFar: [String] { [] }
    var lastStatus: (status: SyncStatus, readAt: Date)? { nil }
    var ledgerGeneration: Int { 0 }
    /// Fakes without a consent: the status's own gate.
    func scoringGate(of status: SyncStatus) -> APIErrorCode? { status.gate }
}

/// Runs syncs as one pipeline with explicit dependencies:
///
///     upload ──▶ awaitScoring(days_touched) ──▶ refreshDays ──┬─▶ refreshTrends
///                                                             └─▶ refreshInsights
///
/// - **Scoring, from the server.** After an upload the pipeline waits the platform's
///   own estimate (`expected_within_sec`), then asks `GET /v1/me/sync` until
///   `pending_days` no longer holds the touched days (doubling waits up to a minute, five
///   minutes at most). The silent push for a scored day ends the wait at once and joins
///   the run instead of queuing another refresh. A gate ends it too. The first ask is never sooner
///   than the platform's status cache allows (`ScoringWord.statusCacheTime`), and a day the phone's
///   word still holds (an ask that joined an earlier flight) stays awaited, so no answer from
///   before the write ends a wait. A foreground run that sent nothing refreshes what's stale, asks
///   once whether the platform still scores days (a background upload, another device, a relaunch)
///   and waits for those the same way, except days an earlier wait already gave up on.
/// - **Being scored, one owner.** The pipeline tells `SyncSteps.awaiting` which days a write touched
///   and `SyncSteps.scored` which days a push named; Today and the widget read both (`ScoringWord`).
/// - **One in flight.** A trigger while a sync runs queues a single rerun; more
///   triggers join that rerun (coalesced).
/// - **Priorities.** User-initiated work (pull to refresh, app active, back
///   online) runs above background work (BG refresh, HealthKit delivery, silent push).
/// - **Cancellation.** `cancel()` stops the running pipeline (sign-out, or a
///   background task's time running out); waits are `clock.sleep` and throw
///   `CancellationError`.
/// - **Background.** Going to the background doesn't cancel: `windDown()` lets the
///   page in flight finish (anchor committed) and ends the upload there. While the app
///   is in the background (its lifecycle, not the trigger) a run uploads and skips the
///   scoring wait (the silent push refreshes), requests use the background session
///   (`APIClient.runsInBackground`), and a backlog goes to `BGProcessingTask`.
/// - **HealthKit delivery.** `run(_:afterUpload:)` calls the delivery's completion right
///   after the upload step, not after scoring waits and refreshes.
/// - **Backoff.** Transient upload failures (transport, 5xx after `APIClient`'s own
///   retries) retry with exponential backoff (2 s, 4 s); 4xx don't. Reads after the upload
///   go through `ReadScheduler` (its own retries, per resource) and never fail the run.
actor SyncCoordinator {
    enum Trigger: Equatable, Sendable {
        /// Reads Apple Health and uploads (every trigger but a push's and an activity's days).
        var uploads: Bool {
            switch self {
            case .silentPush, .daysChanged: return false
            default: return true
            }
        }

        case userInitiated, appActive, reconnect, healthKit, background
        /// The rest of an upload that stopped early (the first score came first).
        case backlog
        /// `BGProcessingTask`: the backfill, with minutes to spare.
        case processing
        /// A silent push: refresh these days, no upload.
        case silentPush(days: [String], binding: AccountBinding)
        /// The platform took a change to these days that didn't come from HealthKit (an activity or a night the
        /// user added, edited or deleted; a training import): no upload, the scoring wait, then the refresh.
        /// Coalesces with a push into one wait for all the days; behind an upload trigger its days ride along.
        case daysChanged(days: [String])

        var priority: TaskPriority {
            switch self {
            case .userInitiated, .appActive, .reconnect: return .userInitiated
            case .healthKit, .background, .silentPush, .daysChanged, .backlog, .processing: return .utility
            }
        }

        var logTrigger: SyncLog.Trigger {
            switch self {
            case .appActive: .foreground
            case .userInitiated: .manual
            case .reconnect: .reconnect
            case .healthKit: .healthKit
            case .background: .backgroundRefresh
            case .backlog: .backlog
            case .processing: .backgroundProcessing
            case .silentPush: .silentPush
            case .daysChanged: .daysChanged
            }
        }
    }

    private struct PushDays: Sendable {
        var days: [AccountBinding: Set<String>] = [:]

        mutating func add(_ trigger: Trigger) {
            guard case .silentPush(let pushed, let binding) = trigger else { return }
            days[binding, default: []].formUnion(pushed)
        }

        @MainActor
        func current(in steps: SyncSteps) -> (key: AccountBinding, value: Set<String>)? {
            days.first { steps.isCurrent($0.key) }
        }
    }

    struct Outcome: Equatable, Sendable {
        var touched: [String] = []
        var polls = 0
        var attempts = 0
        var cancelled = false
        var error: String?
        /// The upload left a backlog; a `.backlog` run follows.
        var backlog = false
        /// HealthKit was locked; nothing is lost, the rest follows the unlock.
        var waitingForUnlock = false
        var scoringTimedOut = false
        var scoringCutOff = false
        var uploaded = false

        func logResult(online: Bool) -> SyncLog.Result {
            if !online { return .offline }
            if cancelled || error != nil { return .failed }
            if scoringCutOff { return .scoringCutoff }
            if waitingForUnlock { return .deferred }
            if uploaded { return .uploaded }
            return touched.isEmpty ? .nothingNew : .scored
        }
    }

    /// API.md: `expected_within_sec` is 30 until the platform has measured scoring.
    static let defaultExpectedScoring = 30
    static let minimumPollDelay: Duration = .seconds(2)
    static let maximumPollDelay: Duration = .seconds(60)
    /// After this long the days are refreshed anyway (their scores may still be pending).
    static let maximumScoringWait: Duration = .seconds(300)
    static let maxUploadAttempts = 3
    /// A silent push's refresh (the days, then trends and insights) gives up after this: iOS allows
    /// about 30 s. The reads it started finish on their own; their callers stop waiting at once.
    static let silentPushRefreshDeadline: Duration = .seconds(20)
    static let firstBackoff: Duration = .seconds(2)

    private let steps: SyncSteps
    private let clock: AppClock
    /// The silent push's "scored" for a pipeline that waits for it.
    private let scoring = ScoringSignal()
    /// Only the coordinator mutates a run. A queued run keeps its callers when its pipeline starts.
    private final class Run {
        var task: Task<Outcome, Never>
        var hasOtherCaller = false
        var pushes: [UUID: AsyncStream<Outcome>.Continuation] = [:]
        var outcome: Outcome?

        init(_ task: Task<Outcome, Never>) { self.task = task }

        func finish(_ outcome: Outcome) {
            self.outcome = outcome
            for push in pushes.values {
                push.yield(outcome)
                push.finish()
            }
            pushes.removeAll()
        }
    }

    private var running: Run?
    private var runningID: UUID?
    /// What `running` runs: a sync button joins only a run that uploads (`runHomeSync`).
    private var runningTrigger: Trigger?
    private var runningPushOwners: Set<AccountBinding> = []
    private var queued: Run?
    private var queuedTrigger: Trigger?
    /// `.daysChanged` days that joined the queued rerun: awaited and refreshed even when an upload trigger won the
    /// merge (`merge` keeps one trigger).
    private var queuedDays: Set<String> = []
    /// A push's days keep their owner even when an upload or local write wins the merge.
    private var queuedPushDays = PushDays()
    /// HealthKit deliveries waiting for the queued rerun's upload.
    private var queuedAfterUpload: [@Sendable () -> Void] = []
    /// Where the app is, from its lifecycle (RyftApp: the scene phase, and the launch state
    /// for a launch straight into the background), not from what triggered a run: HealthKit
    /// also delivers while the user looks at Today.
    private(set) var inBackground: Bool
    private var followUp: (run: UUID, binding: AccountBinding, task: Task<Void, Never>)? {
        didSet {
            for observer in followUpObservers.values { observer.yield(followUp?.binding) }
        }
    }
    private var followUpObservers: [UUID: AsyncStream<AccountBinding?>.Continuation] = [:]
    /// A run in the background left a backlog: `BGProcessingTask` takes it (RyftApp
    /// schedules the backfill task).
    private let backlogInBackground: (@MainActor @Sendable () -> Void)?

    init(steps: SyncSteps, clock: AppClock, inBackground: Bool = false,
         backlogInBackground: (@MainActor @Sendable () -> Void)? = nil) {
        self.steps = steps
        self.clock = clock
        self.inBackground = inBackground
        self.backlogInBackground = backlogInBackground
    }

    deinit { followUp?.task.cancel() }

    /// The app became active.
    func enterForeground() {
        inBackground = false
    }

    var isRunning: Bool { running != nil }
    var hasWork: Bool { running != nil || queued != nil }
    var hasScoringFollowUp: Bool { followUp != nil }

    /// Direction observes the current follow-up and its owner, including cancellation in the background.
    func scoringFollowUps() -> AsyncStream<AccountBinding?> {
        let id = UUID()
        let (stream, observer) = AsyncStream<AccountBinding?>.makeStream(bufferingPolicy: .bufferingNewest(1))
        followUpObservers[id] = observer
        observer.onTermination = { [weak self] _ in
            Task { await self?.removeFollowUpObserver(id) }
        }
        observer.yield(followUp?.binding)
        return stream
    }

    private func removeFollowUpObserver(_ id: UUID) {
        followUpObservers[id] = nil
    }
    /// A rerun waits behind the running sync.
    var hasQueuedRun: Bool { queued != nil }
    /// What that rerun will run, the triggers merged so far.
    var queuedRunTrigger: Trigger? {
        switch queuedTrigger {
        case .daysChanged(let changed):
            return .daysChanged(days: Set(changed).union(queuedPushDays.days.values.flatMap { $0 }).sorted())
        case .silentPush(_, let binding):
            return .silentPush(days: (queuedPushDays.days[binding] ?? []).sorted(), binding: binding)
        default:
            return queuedTrigger
        }
    }

    /// Manual and foreground requests share the current run and never queue a second upload.
    func runHomeSync(_ trigger: Trigger, afterUpload: @escaping @Sendable () -> Void) async -> Outcome {
        if trigger == .appActive, inBackground {
            afterUpload()
            return Outcome(cancelled: true)
        }
        if let running, let runningTrigger, runningTrigger.uploads {
            // The pull's other reads should go on when the upload ends or its head start expires.
            defer { afterUpload() }
            return await result(of: running, until: nil)
        }
        // A run that sends nothing (a push, an activity's days) or one already queued: Apple Health still has to be
        // read, so this is the one rerun after it, as on every other trigger.
        if running != nil || queued != nil { return await requestRun(trigger, afterUpload: afterUpload) }
        let run = start(trigger, afterUpload: [afterUpload], home: true)
        return await result(of: run, until: nil)
    }

    /// A tap after a scoring timeout requests one status, never another HealthKit pass.
    /// The normal read pipeline owns coalescing, rate limits and the post-upload cache boundary.
    func recheckScores(binding: AccountBinding) async throws {
        guard !hasWork, !inBackground, !binding.demo, await steps.isCurrent(binding),
              await steps.readsScoringStatus, await steps.isOnline else { throw CancellationError() }
        try await ReadScheduler.$requiredBinding.withValue(binding) {
            let status = try await Self.within(clock.uptime() + .seconds(8), clock) { [steps] in
                try await steps.homeSyncStatus(since: nil, deadline: nil)
            }
            guard !Task.isCancelled, !inBackground, await steps.isCurrent(binding),
                  await steps.scoringGate(of: status) == nil else { throw CancellationError() }
            if status.confirmsCurrentScores(now: clock.now()) {
                _ = await Self.verifyDay(after: status, binding: binding, steps: steps, clock: clock) { [weak self] in
                    await self?.canFinishCheck == true
                }
            }
        }
    }

    private var canFinishCheck: Bool { !hasWork && !inBackground }

    /// A current status can precede a failed day or briefing read. Retry that read once
    /// through the existing scheduler. Never poll for another status or repeat an upload here.
    private static func verifyDay(after status: SyncStatus, binding: AccountBinding, steps: SyncSteps,
                                  clock: AppClock, active: @Sendable () async -> Bool = { true }) async -> Bool {
        await steps.reloadTodayAfterCurrent()
        let check = await steps.dayCheck(for: status, binding: binding)
        guard check == .retry else { return check == .verified }
        do { try await clock.sleep(untilUptime: clock.uptime() + .seconds(2)) } catch { return false }
        guard !Task.isCancelled, await active() else { return false }
        let next = await steps.dayCheck(for: status, binding: binding)
        guard next == .retry else { return next == .verified }
        await steps.reloadTodayAfterCurrent()
        return await steps.dayCheck(for: status, binding: binding) == .verified
    }

    /// One foreground check when no upload is due. The successful status read may unblock the indicator.
    func refreshHomeStatus(alreadyRead: Bool = false, binding: AccountBinding? = nil) async {
        guard !hasWork, !inBackground else { return }
        await ReadScheduler.$requiredBinding.withValue(binding) {
            if alreadyRead {
                await steps.reloadTodayAfterCurrent()
            } else {
                await Self.refreshHomeStatus(steps)
            }
        }
    }

    private static func refreshHomeStatus(_ steps: SyncSteps, recentOn clock: AppClock? = nil) async {
        guard await steps.readsHomeSyncStatus else { return }
        if let clock, let last = await steps.lastStatus,
           clock.now().timeIntervalSince(last.readAt) < ScoringWord.statusCacheTime {
            await steps.reloadTodayAfterCurrent()
            return
        }
        guard (try? await steps.homeSyncStatus(since: nil, deadline: nil)) != nil else { return }
        await steps.reloadTodayAfterCurrent()
    }

    /// Runs (or joins) a sync for `trigger` and returns how it ended. `afterUpload` (a
    /// HealthKit delivery's completion) is called as soon as the upload step is over,
    /// however it ended; a joined rerun calls it after its own upload.
    @discardableResult
    func run(_ trigger: Trigger, pushBudget: Duration? = nil, afterUpload: (@Sendable () -> Void)? = nil) async -> Outcome {
        SyncLog.start(trigger.logTrigger)
        let outcome = await requestRun(trigger, pushBudget: pushBudget, afterUpload: afterUpload)
        SyncLog.end(trigger.logTrigger, outcome.logResult(online: await steps.isOnline))
        return outcome
    }

    private func requestRun(_ trigger: Trigger, pushBudget: Duration? = nil, afterUpload: (@Sendable () -> Void)?) async -> Outcome {
        let pushDeadline = pushBudget.map { clock.uptime() + $0 }
        if case .daysChanged(let days) = trigger { await steps.accepted(days) }
        if case .silentPush(let days, let binding) = trigger {
            // The platform's word that these days are scored, before any refresh: the waiting run's, or its own.
            guard !Task.isCancelled, await steps.scored(days, binding: binding), !Task.isCancelled else {
                return Outcome(cancelled: true)
            }
            // The push a waiting pipeline was waiting for: it refreshes those days now; nothing to queue.
            if let current = running {
                switch await scoring.signal(Set(days), binding: binding) {
                case .join: return await result(of: current, until: pushDeadline)
                // The sync button asks for a current status now. The push can complete while that run continues.
                case .pollStatus: return Outcome()
                case nil: break
                }
            }
        }
        if pushBudget != nil, Task.isCancelled { return Outcome(cancelled: true) }
        guard let current = running ?? queued else {
            var pushes = PushDays()
            pushes.add(trigger)
            let run = start(trigger, afterUpload: afterUpload.map { [$0] } ?? [], pushes: pushes)
            return await result(of: run, until: pushDeadline)
        }
        // Busy: one rerun after the current one, shared by every trigger meanwhile.
        if let afterUpload { queuedAfterUpload.append(afterUpload) }
        if case .daysChanged(let days) = trigger { queuedDays.formUnion(days) }
        queuedPushDays.add(trigger)
        if let queued {
            queuedTrigger = merge(queuedTrigger, trigger)
            return await result(of: queued, until: pushDeadline)
        }
        queuedTrigger = trigger
        let next = Task(priority: trigger.priority) { [weak self, previous = current.task] () -> Outcome in
            _ = await previous.value
            guard let self else { return Outcome(cancelled: true) }
            return await self.startQueued()
        }
        let run = Run(next)
        queued = run
        return await result(of: run, until: pushDeadline)
    }

    /// Each receipt stops waiting at its own deadline. The last push can cancel a run it owns exclusively.
    private func result(of run: Run, until deadline: Duration?) async -> Outcome {
        guard let deadline else {
            run.hasOtherCaller = true
            return await run.task.value
        }
        let id = UUID()
        let (results, waiter) = AsyncStream<Outcome>.makeStream()
        // The run can finish while a push is signalling a scoring wait.
        if let outcome = run.outcome {
            waiter.yield(outcome)
        } else {
            run.pushes[id] = waiter
        }
        let timer = Task {
            do { try await clock.sleep(untilUptime: deadline) } catch { return }
            waiter.finish()
        }
        var iterator = results.makeAsyncIterator()
        let outcome = await iterator.next()
        timer.cancel()
        run.pushes.removeValue(forKey: id)
        if let outcome, !Task.isCancelled, clock.uptime() < deadline { return outcome }
        if run.outcome == nil, !run.hasOtherCaller, run.pushes.isEmpty {
            if queued === run { dropQueued() } else { run.task.cancel() }
        }
        return Outcome(cancelled: true)
    }

    /// Runs `trigger` only when no sync is running or queued (checked and started in one step); nil otherwise. For a
    /// release edge (`ScreenModels.gateChanged`): a sync already on its way reads the gate itself, and a rerun after it
    /// would be an extra pass.
    @discardableResult
    func runIfIdle(_ trigger: Trigger) async -> Outcome? {
        guard running == nil, queued == nil else { return nil }
        return await run(trigger)
    }

    /// `GET /v1/me/sync` now, outside a run (pull to refresh's phase 2): through the read pipeline,
    /// so a scoring poll in flight is joined, with the step's effects (the screens' state, gates,
    /// an operator's re-sync request). A failure is recorded there, not here.
    func refreshStatus() async {
        _ = try? await steps.syncStatus(userInitiated: true)
    }

    /// On an account switch a push for the incoming session may already be running or queued behind the old one.
    /// Background expiry cancels all work.
    func cancel(preservingPushesFor binding: AccountBinding? = nil) {
        if binding == nil || followUp?.binding != binding { stopFollowUp(.account) }
        if binding.map(runningPushOwners.contains) != true { running?.task.cancel() }
        if let binding, let days = queuedPushDays.days[binding] {
            queuedTrigger = .silentPush(days: days.sorted(), binding: binding)
            queuedDays = []
            queuedPushDays.days = [binding: days]
        } else {
            dropQueued()
        }
    }

    /// The app went to the background: the page being uploaded finishes and the upload
    /// stops there (a backlog stays); a scoring wait or refresh is abandoned. Returns when
    /// the run has ended, so the caller can end its background task.
    func windDown() async {
        inBackground = true
        stopFollowUp(.background)
        dropQueued()
        guard let running else { return }
        if await steps.isUploading {
            await steps.stopAfterCurrentPage()
        } else {
            running.task.cancel()
        }
        _ = await running.task.value
    }

    private func dropQueued() {
        queued?.task.cancel()
        queued?.finish(Outcome(cancelled: true))
        queued = nil
        queuedTrigger = nil
        queuedDays = []
        queuedPushDays = PushDays()
        let waiting = queuedAfterUpload
        queuedAfterUpload = []
        waiting.forEach { $0() }
    }

    private func startQueued() async -> Outcome {
        // Cancelled (dropQueued completed its deliveries): the queue may already hold a
        // replacement, which isn't this task's to take.
        guard !Task.isCancelled, let queuedRun = queued else { return Outcome(cancelled: true) }
        let trigger = queuedTrigger ?? .background
        let afterUpload = queuedAfterUpload
        let days = queuedDays.sorted()
        let pushes = queuedPushDays
        queued = nil
        queuedTrigger = nil
        queuedAfterUpload = []
        queuedDays = []
        queuedPushDays = PushDays()
        let task = start(trigger, afterUpload: afterUpload, alsoAwaiting: days, pushes: pushes, promoting: queuedRun).task
        return await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    /// `alsoAwaiting`: `.daysChanged` days merged into an upload trigger's run.
    private func start(_ trigger: Trigger, afterUpload: [@Sendable () -> Void],
                       alsoAwaiting extraDays: [String] = [], pushes: PushDays = PushDays(), home: Bool = false,
                       promoting queuedRun: Run? = nil) -> Run {
        let id = UUID()
        stopFollowUp(.newRun)
        // A BG task only ever runs in the background; everything else follows the app.
        let background = inBackground || trigger == .processing
        // The run clears itself before its outcome is returned, so `isRunning` is
        // false as soon as anyone has the outcome.
        let task = Task(priority: trigger.priority) { [weak self, steps, clock, scoring] in
            let outcome = await APIClient.$runsInBackground.withValue(background) {
                // Asked after the upload: a foreground run can end up in the background.
                await Self.pipeline(trigger, steps: steps, clock: clock, scoring: scoring,
                                    inBackground: { [weak self] in
                                        if background { return true }
                                        return await self?.inBackground ?? true
                                    },
                                    onScoringCutOff: { [weak self] binding, cutOff in
                                        await self?.startFollowUp(after: cutOff, binding: binding, run: id)
                                    },
                                    afterUpload: afterUpload, alsoAwaiting: extraDays, pushes: pushes, home: home)
            }
            // Starting a standalone push cancels the previous timeout checks. The day refresh above
            // cannot confirm freshness. Ask once outside the status cache without delaying APNs completion.
            if case .silentPush = trigger, !background, !outcome.cancelled, outcome.error == nil,
               let owner = await pushes.current(in: steps), !owner.value.isEmpty {
                await self?.startFollowUp(after: clock.uptime(), binding: owner.key, run: id, afterPush: true)
            }
            await self?.finished(id, outcome: outcome, trigger: trigger, background: background, home: home)
            return outcome
        }
        let run = queuedRun ?? Run(task)
        run.task = task
        running = run
        runningID = id
        runningTrigger = trigger
        if case .silentPush = trigger { runningPushOwners = Set(pushes.days.keys) }
        return run
    }

    func cancelStaleFollowUp() async {
        guard let followUp, await !steps.isCurrent(followUp.binding) else { return }
        finishFollowUp(.account, run: followUp.run)
    }

    private func stopFollowUp(_ reason: SyncLog.FollowUpStop) {
        guard let followUp else { return }
        self.followUp = nil
        followUp.task.cancel()
        SyncLog.followUpStop(reason)
    }

    private func finishFollowUp(_ reason: SyncLog.FollowUpStop, run id: UUID) {
        guard followUp?.run == id else { return }
        stopFollowUp(reason)
    }

    private func startFollowUp(after cutOff: Duration, binding: AccountBinding, run id: UUID, afterPush: Bool = false) async {
        let eligible = await MainActor.run {
            !binding.demo && steps.readsScoringStatus && steps.isCurrent(binding) && (!afterPush || steps.needsScoreConfirmation)
        }
        guard eligible, !Task.isCancelled, !inBackground, runningID == id, followUp == nil else { return }
        let task = Task { [weak self, steps, clock] in
            let reason = await ReadScheduler.$requiredBinding.withValue(binding) {
                await Self.followScoring(after: cutOff, binding: binding, steps: steps, clock: clock, afterPush: afterPush)
            }
            guard !Task.isCancelled, let reason else { return }
            await self?.finishFollowUp(reason, run: id)
        }
        followUp = (id, binding, task)
    }

    private static func followScoring(after cutOff: Duration, binding: AccountBinding, steps: SyncSteps,
                                      clock: AppClock, afterPush: Bool) async -> SyncLog.FollowUpStop? {
        let intervals = afterPush ? [Int(ScoringWord.statusCacheTime)] : [5, 15, 45]
        for (index, seconds) in intervals.enumerated() {
            let due = cutOff + .seconds(seconds)
            do { try await clock.sleep(untilUptime: due) } catch { return nil }
            guard await steps.isCurrent(binding) else { return .account }
            guard !Task.isCancelled else { return nil }
            if afterPush, await !steps.needsScoreConfirmation { return .current }
            SyncLog.followUpRead(index + 1)
            // A slow read or a request-budget hold can't keep the next scheduled check from running.
            let earliest = afterPush ? clock.now() : nil
            let status = try? await within(due + .seconds(8), clock) {
                try await steps.homeSyncStatus(since: earliest, deadline: nil)
            }
            guard await steps.isCurrent(binding) else { return .account }
            guard !Task.isCancelled else { return nil }
            guard let status, status.confirmsCurrentScores(now: clock.now()) else { continue }
            guard await steps.scoringGate(of: status) == nil else { return .exhausted }
            let verified = await verifyDay(after: status, binding: binding, steps: steps, clock: clock)
            return verified ? .current : .exhausted
        }
        return .exhausted
    }

    private func finished(_ id: UUID, outcome: Outcome, trigger: Trigger, background: Bool, home: Bool) {
        guard runningID == id else { return }
        running?.finish(outcome)
        running = nil
        runningID = nil
        runningTrigger = nil
        runningPushOwners = []
        guard outcome.backlog, !outcome.cancelled, outcome.error == nil else { return }
        // In the background the backfill task takes the rest (it loops by itself when it's
        // the one running).
        if background || inBackground {
            if trigger != .processing, let backlogInBackground { Task { @MainActor in backlogInBackground() } }
            return
        }
        // The first score is on screen; the rest of the upload follows.
        if let queued {
            queued.hasOtherCaller = true
            // The queued rerun uploads it, even if all that was queued is a push's refresh.
            queuedTrigger = merge(queuedTrigger, .backlog)
        } else {
            // Started (and registered) now, so a cancel() right after finds it.
            start(.backlog, afterUpload: [], home: home).hasOtherCaller = true
        }
    }

    /// An upload wins over local writes, and local writes win over pushes. Bound days travel in `queuedPushDays`.
    private func merge(_ a: Trigger?, _ b: Trigger) -> Trigger {
        switch (a, b) {
        case (.daysChanged(let x)?, .daysChanged(let y)): return .daysChanged(days: Array(Set(x + y)).sorted())
        case (.daysChanged(let days)?, .silentPush): return .daysChanged(days: days)
        case (.silentPush?, _), (.daysChanged?, _): return b
        case (let a?, _): return a.priority >= b.priority ? a : b
        case (nil, _): return b
        }
    }

    // MARK: the pipeline

    /// `body`, or `CancellationError` once `deadline` passed on the clock (the body is cancelled then;
    /// its scheduled reads let their callers go at once).
    private static func within<T: Sendable>(_ deadline: Duration, _ clock: AppClock,
                                            _ body: @escaping @Sendable () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T?.self) { group in
            group.addTask {
                guard clock.uptime() < deadline else { throw CancellationError() }
                return try await body()
            }
            group.addTask {
                try await clock.sleep(untilUptime: deadline)
                return nil
            }
            let finished = try await group.next()
            group.cancelAll()
            guard let finished, let result = finished else { throw CancellationError() }
            return result
        }
    }

    // Static, so it holds no actor state: every seam comes in as an argument.
    // swiftlint:disable:next function_parameter_count
    private static func pipeline(_ trigger: Trigger, steps: SyncSteps, clock: AppClock, scoring: ScoringSignal,
                                 inBackground: @Sendable () async -> Bool,
                                 onScoringCutOff: @Sendable (AccountBinding, Duration) async -> Void,
                                 afterUpload: [@Sendable () -> Void], alsoAwaiting extraDays: [String],
                                 pushes: PushDays, home: Bool) async -> Outcome {
        var outcome = Outcome()
        // A HealthKit delivery's completion follows the upload step, however it ended.
        var uploadReported = false
        func uploadDone() {
            guard !uploadReported else { return }
            uploadReported = true
            afterUpload.forEach { $0() }
        }
        defer { uploadDone() }
        // Whose words this run says: an account change or the demo switch during it forgets them (`awaiting`).
        let owner = await MainActor.run { (binding: steps.currentBinding, generation: steps.ledgerGeneration) }
        func waitForScoring(_ days: [String], expected: Int? = nil, homeUpload: SyncUploadReceipt? = nil) async throws
            -> (polls: Int, cutOff: Bool) {
            let wait = try await awaitScoring(days, steps, clock, scoring, owner: owner, expected: expected,
                                             homeUpload: homeUpload)
            if let cutOff = wait.cutOff {
                await onScoringCutOff(owner.binding, cutOff)
            }
            return (wait.polls, wait.cutOff != nil)
        }
        // An upload that ended early (failed, cancelled) after the platform accepted pages: those days are being
        // scored all the same (`touchedSoFar` is empty once the account is gone). Owed only once this run entered an
        // upload: before that, `touchedSoFar` is an earlier run's.
        var wordOwed = false
        var acceptedBefore = Set<String>() // by upload attempts a transient failure ended
        func sayTouchedSoFar() async {
            guard wordOwed else { return }
            wordOwed = false
            let days = acceptedBefore.union(await steps.touchedSoFar).sorted()
            guard !days.isEmpty else { return }
            await scoring.written(days)
            await steps.awaiting(days, generation: owner.generation)
        }
        do {
            // Select the current account at run start. Only these pushed days can participate in the wait or refresh.
            let admitted = await pushes.current(in: steps)
            let pushed = admitted?.value ?? []
            var independentlyTouched: Set<String> = []
            let touched: [String]
            switch trigger {
            case .silentPush:
                uploadDone()
                guard !pushed.isEmpty else { return outcome }
                touched = pushed.sorted()
            case .daysChanged(let changed):
                uploadDone()
                independentlyTouched = Set(changed)
                let days = pushed.isEmpty ? changed : pushed.union(changed).sorted()
                touched = days
                outcome.touched = days
                try Task.checkCancellation()
                await scoring.written(days)
                await steps.awaiting(days, generation: owner.generation)
                if await inBackground() {
                    // As after an upload in the background: the silent push refreshes once scoring is done.
                    try Task.checkCancellation()
                    await steps.report(.done)
                    return outcome
                }
                await steps.report(.awaitingScores)
                (outcome.polls, outcome.scoringCutOff) = try await waitForScoring(days)
            default:
                let uploaded: [String]
                (uploaded, outcome.attempts) = try await uploadWithBackoff(steps, clock, home: home,
                                                                           accepted: &acceptedBefore, entered: &wordOwed)
                // The upload answered with its days: those are the word, cancelled or not (an upload that sent
                // nothing owes none, whatever an earlier one touched).
                wordOwed = false
                outcome.uploaded = !uploaded.isEmpty
                uploadDone()
                // Days a `.daysChanged` brought into this run are awaited and refreshed with the uploaded ones.
                var written = uploaded + Set(extraDays).subtracting(uploaded).sorted()
                if home {
                    written += await Set(steps.queuedUploadDays).subtracting(written).sorted()
                }
                independentlyTouched = Set(written)
                written += pushed.subtracting(written).sorted()
                outcome.touched = written
                // Only an upload that sent something leaves a backlog to continue (offline,
                // gated or demo uploads send nothing).
                outcome.backlog = uploaded.isEmpty ? false : await steps.hasBacklog
                outcome.waitingForUnlock = await steps.isWaitingForUnlock
                if !written.isEmpty {
                    await scoring.written(written)
                    await steps.awaiting(written, generation: owner.generation)
                }
                try Task.checkCancellation()
                if await inBackground() {
                    // The system's time is short: the silent push refreshes once scoring is done.
                    try Task.checkCancellation()
                    await steps.report(.done)
                    return outcome
                }
                if home, !written.isEmpty {
                    // The sync button's wait (API.md → The sync button): a fixed interval from the upload's 200, for
                    // three minutes, ended only by a `current` status (a push alone does not turn it green).
                    touched = written
                    let receipt = await steps.lastUploadReceipt ?? SyncUploadReceipt(at: clock.now(), uptime: clock.uptime())
                    await steps.report(.awaitingScores)
                    (outcome.polls, outcome.scoringCutOff) = try await waitForScoring(touched, homeUpload: receipt)
                    outcome.scoringTimedOut = outcome.scoringCutOff
                } else if written.isEmpty {
                    // Nothing sent: the days the platform still scores (uploaded in the background, by another device,
                    // before a relaunch) are waited for like our own; what's stale doesn't wait behind them. A home
                    // run waits the same way; with nothing pending, its status read (reused when recent) reloads today.
                    let listed = try await stillScoring(steps, clock, scoring)
                    guard !listed.days.isEmpty else {
                        await steps.report(.refreshing)
                        if home { await refreshHomeStatus(steps, recentOn: clock) }
                        await steps.refreshStale()
                        await steps.report(.done)
                        return outcome
                    }
                    touched = listed.days
                    async let stale: Void = steps.refreshStale()
                    await steps.report(.awaitingScores)
                    (outcome.polls, outcome.scoringCutOff) = try await waitForScoring(touched, expected: listed.expected)
                    await stale
                } else {
                    touched = written
                    await steps.report(.awaitingScores)
                    (outcome.polls, outcome.scoringCutOff) = try await waitForScoring(touched)
                }
            }
            outcome.touched = touched
            try Task.checkCancellation()
            await steps.report(.refreshing)
            let refresh = Signposts.sync.beginInterval("refresh", id: Signposts.sync.makeSignpostID())
            defer { Signposts.sync.endInterval("refresh", refresh) }
            let scoringTimedOut = outcome.scoringTimedOut
            // In the foreground every run's refresh reads today as the sync button needs it (after a `current`
            // status, so the button can turn green after a HealthKit delivery's run too); the other days as before.
            let backgrounded = await inBackground()
            let confirmsToday = home || !backgrounded
            let independent = independentlyTouched
            let refreshing: @Sendable () async throws -> Void = {
                try await refreshAfterScoring(steps, touched: touched, independent: independent, binding: admitted?.key,
                                              confirmsToday: confirmsToday, reloadToday: !scoringTimedOut)
            }
            if case .silentPush = trigger {
                let end = clock.uptime() + silentPushRefreshDeadline
                try await within(end, clock, refreshing)
            } else {
                try await refreshing()
            }
            await steps.report(.done)
        } catch is CancellationError {
            await sayTouchedSoFar()
            outcome.cancelled = true
            await steps.report(.idle)
        } catch {
            await sayTouchedSoFar()
            outcome.error = error.localizedDescription
            await steps.report(.failed)
        }
        return outcome
    }

    @MainActor
    private static func refreshAfterScoring(_ steps: SyncSteps, touched: [String], independent: Set<String>,
                                            binding: AccountBinding?, confirmsToday: Bool, reloadToday: Bool) async throws {
        let owner = binding.flatMap { steps.isCurrent($0) ? $0 : nil }
        let days = owner == nil && binding != nil ? touched.filter(independent.contains) : touched
        guard binding == nil || !days.isEmpty else { return }
        // The individual reads can wait again for a request slot. Carry the owner to the actual fetch as well.
        try await ReadScheduler.$requiredBinding.withValue(owner ?? ReadScheduler.requiredBinding) {
            if confirmsToday, reloadToday { await steps.reloadTodayAfterCurrent() }
            if let owner, !steps.isCurrent(owner) { return }
            if confirmsToday {
                try await steps.refreshHomeDays(days)
            } else {
                try await steps.refreshDays(days)
            }
            if let owner, !steps.isCurrent(owner) { return }
            async let trends: Void = steps.refreshTrends()
            async let insights: Void = steps.refreshInsights()
            _ = try await (trends, insights)
        }
    }

    /// The upload, retried on transient failures with exponential backoff. The days an attempt touched before it
    /// failed (`accepted`) are the run's too: the retry starts after the pages the platform accepted. `entered`: an
    /// attempt was started (from then on `touchedSoFar` is this run's).
    private static func uploadWithBackoff(_ steps: SyncSteps, _ clock: AppClock, home: Bool, accepted: inout Set<String>,
                                          entered: inout Bool) async throws -> ([String], Int) {
        var delay = firstBackoff
        for attempt in 1...maxUploadAttempts {
            try Task.checkCancellation()
            entered = true
            do {
                let touched = home ? try await steps.uploadForHome() : try await steps.upload()
                return (touched + accepted.subtracting(touched).sorted(), attempt)
            } catch let error where isTransient(error) && attempt < maxUploadAttempts {
                accepted.formUnion(await steps.touchedSoFar)
                try await clock.sleep(for: delay)
                delay *= 2
            }
        }
        throw CancellationError() // unreachable: the last attempt returns or throws
    }

    /// For a foreground run that sent nothing: the days `GET /v1/me/sync` lists as pending plus those this phone's
    /// word still holds (a background upload under the cache time ago), less the days an earlier wait gave up on, and
    /// that answer's `expected_within_sec`. A status read under the cache time ago is used as it is (the platform
    /// would answer from its cache). None for an account that can't read it, when the read failed, or behind a gate the
    /// platform reports (nothing is scored behind it; a local hold isn't one: the platform scores what it has).
    private static func stillScoring(_ steps: SyncSteps, _ clock: AppClock,
                                     _ scoring: ScoringSignal) async throws -> (days: [String], expected: Int?) {
        guard await steps.readsScoringStatus else {
            try Task.checkCancellation()
            return ([], nil)
        }
        let status: SyncStatus?
        if let last = await steps.lastStatus,
           clock.now().timeIntervalSince(last.readAt) < ScoringWord.statusCacheTime {
            status = last.status
        } else {
            let signpost = Signposts.sync.beginInterval("pending-check", id: Signposts.sync.makeSignpostID())
            status = try? await steps.syncStatus()
            Signposts.sync.endInterval("pending-check", signpost, "\(status?.pendingDays.count ?? -1) pending")
        }
        try Task.checkCancellation()
        guard let status, await steps.scoringGate(of: status) == nil else { return ([], nil) }
        // After the read: the words it answered are gone.
        let listed = status.daysAwaitingScores.union(await steps.awaitedDays)
        let generation = await steps.ledgerGeneration
        let days = listed.subtracting(await scoring.waitedOut(generation: generation)).sorted()
        return (days, status.expectedWithinSec)
    }

    /// Until scoring has finished the touched days, by the platform's word: a silent push
    /// for one of them, or `GET /v1/me/sync` no longer listing them as pending. The first
    /// wait is the platform's estimate; after each wait the status is asked while the next
    /// wait runs (doubling up to a minute), and an answer that says "scored" (or names a
    /// gate, behind which nothing is scored) ends that wait at once. Five minutes on the
    /// clock in all; an ask still running then is cancelled. Gives up quietly: the days
    /// are refreshed either way. Home waits for a current status at a fixed interval, for three minutes
    /// from the last accepted page. A push still updates the ledger during that wait.
    private static func awaitScoring(_ days: [String], _ steps: SyncSteps, _ clock: AppClock,
                                     _ scoring: ScoringSignal, owner: (binding: AccountBinding, generation: Int), expected override: Int? = nil,
                                     homeUpload: SyncUploadReceipt? = nil) async throws -> (polls: Int, cutOff: Duration?) {
        await scoring.begin(Set(days), owner: owner.binding, requiresStatus: homeUpload != nil)
        let signpost = Signposts.sync.beginInterval("score-wait", id: Signposts.sync.makeSignpostID(),
                                                    "\(days.count) days")
        var polls = 0
        defer { Signposts.sync.endInterval("score-wait", signpost, "\(polls) polls") }
        var expected = override
        if expected == nil { expected = await steps.expectedScoringSeconds }
        // Never sooner than the platform's status cache allows: an earlier answer may be from before the write.
        let begun = homeUpload?.uptime ?? clock.uptime()
        let minDelay = homeUpload == nil ? minimumPollDelay : .seconds(SyncIndicatorState.minimumPollInterval)
        var delay = max(minDelay, .seconds(expected ?? defaultExpectedScoring),
                        .seconds(Int(ScoringWord.statusCacheTime)))
        let limit = homeUpload == nil ? maximumScoringWait : .seconds(SyncIndicatorState.scoringLimit)
        let deadline = begun + limit
        var nextPoll = begun + delay
        var cutOff = false
        var asking: Task<Void, Never>?
        defer { asking?.cancel() }
        do {
            while true {
                let left = deadline - clock.uptime()
                guard left > .zero else {
                    cutOff = true
                    break
                }
                let untilPoll = nextPoll - clock.uptime()
                if untilPoll > .zero, try await scoring.wait(timeout: min(untilPoll, left), clock: clock) { break }
                guard deadline > clock.uptime() else {
                    cutOff = true
                    break
                }
                polls += 1
                asking?.cancel()
                asking = Task {
                    // A failed ask is one more wait, not the end.
                    if let homeUpload {
                        let earliest = homeUpload.at.addingTimeInterval(SyncIndicatorState.minimumPollInterval)
                        guard let status = try? await steps.homeSyncStatus(since: earliest, deadline: deadline),
                              !Task.isCancelled, clock.uptime() < deadline else { return }
                        let gated = await steps.scoringGate(of: status) != nil
                        if gated || status.confirmsCurrentScores(now: clock.now()) {
                            await scoring.confirmCurrentStatus()
                        }
                        return
                    }
                    guard let status = try? await steps.syncStatus(), !Task.isCancelled,
                          clock.uptime() < deadline else { return }
                    // The ledger decides what this answer may end: an ask that joined a flight asked under the cache
                    // time after the write (a pull's) leaves the word, so its days stay pending (F3's rule).
                    let pending = status.daysAwaitingScores.union(await steps.awaitedDays)
                    let gated = await steps.scoringGate(of: status) != nil
                    guard !Task.isCancelled else { return }
                    await scoring.answer(pending: pending, gated: gated)
                }
                if homeUpload == nil { delay = min(delay * 2, maximumPollDelay) }
                nextPoll = clock.uptime() + delay
            }
        } catch {
            await scoring.end(cutOff: false, generation: owner.generation)
            throw error
        }
        await scoring.end(cutOff: cutOff, generation: owner.generation)
        return (polls, cutOff ? deadline : nil)
    }

    /// Worth retrying: no answer, or a server error that `APIClient` gave up on. Not 4xx.
    static func isTransient(_ error: Error) -> Bool {
        guard let api = error as? APIError else { return false }
        switch api {
        case .transport: return true
        case .http(let code, _, _, _, _): return code >= 500
        case .notConfigured, .signedOut: return false
        }
    }
}

/// "Scoring finished these days", for a pipeline waiting on them (`awaitScoring`): from the
/// silent push, or from a `GET /v1/me/sync` answer. A word that comes between two waits
/// is kept, so the next wait returns at once.
actor ScoringSignal {
    /// The run's account and the days it still waits for.
    private var awaited: (owner: AccountBinding, days: Set<String>)?
    /// Days a wait gave up on at the cut-off while the platform still listed them: a run that sent nothing doesn't
    /// wait for them again, until a write touches them or this phone's word is forgotten (`waitedOutGeneration`).
    private var waitedOut: Set<String> = []
    /// The `SyncSteps.ledgerGeneration` those days were given up on in.
    private var waitedOutGeneration = 0
    private var done = false
    private var requiresStatus = false
    private var waiting: CheckedContinuation<Bool, Never>?
    /// The wait that's open; a parked half that arrives after it closed returns at once.
    private var open: UUID?

    func begin(_ days: Set<String>, owner: AccountBinding, requiresStatus: Bool = false) {
        awaited = (owner, days)
        done = false
        self.requiresStatus = requiresStatus
    }

    /// `cutOff`: the wait ran out of time; the days still awaited are waited out, in the ledger generation the wait
    /// began in.
    func end(cutOff: Bool, generation: Int) {
        if cutOff, let awaited {
            forget(unless: generation)
            waitedOut.formUnion(awaited.days)
        }
        awaited = nil
        done = false
    }

    /// The days given up on in `generation`; none from an earlier one (an account change, the demo switch).
    func waitedOut(generation: Int) -> Set<String> {
        forget(unless: generation)
        return waitedOut
    }

    private func forget(unless generation: Int) {
        guard generation != waitedOutGeneration else { return }
        waitedOut = []
        waitedOutGeneration = generation
    }

    /// A write touched `days`: they're worth a wait again.
    func written(_ days: [String]) {
        waitedOut.subtract(days)
    }

    /// `true` when the days were scored (or are known to be) before `timeout` ended.
    func wait(timeout: Duration, clock: AppClock) async throws -> Bool {
        if done { return true }
        let id = UUID()
        open = id
        return try await withThrowingTaskGroup(of: Bool.self) { group in
            group.addTask {
                try await clock.sleep(for: timeout)
                return false
            }
            group.addTask { await self.park(id) }
            let first: Bool
            do {
                first = try await group.next() ?? false
            } catch {
                // Cancelled (sign-out, background): the parked half must end too.
                group.cancelAll()
                close(id)
                throw error
            }
            group.cancelAll()
            close(id)
            return first
        }
    }

    enum Match: Sendable {
        case join, pollStatus
    }

    /// Only the owner's push for an awaited day can wake this run. Return how it matched before the wait can end.
    func signal(_ days: Set<String>, binding: AccountBinding) -> Match? {
        guard let awaited, awaited.owner == binding, !awaited.days.isDisjoint(with: days) else { return nil }
        if requiresStatus {
            waiting?.resume(returning: false)
            waiting = nil
            return .pollStatus
        }
        finish()
        return .join
    }

    func confirmCurrentStatus() {
        guard awaited != nil, requiresStatus, !Task.isCancelled else { return }
        finish()
    }

    /// `GET /v1/me/sync` answered: the awaited days still pending, and whether a gate stands.
    func answer(pending: Set<String>, gated: Bool) {
        guard let current = awaited, !requiresStatus, !Task.isCancelled else { return }
        let left = current.days.intersection(pending)
        awaited = (current.owner, left)
        if gated || left.isEmpty { finish() }
    }

    private func finish() {
        done = true
        waiting?.resume(returning: true)
        waiting = nil
    }

    private func park(_ id: UUID) async -> Bool {
        await withCheckedContinuation { c in
            if open == id, !done { waiting = c } else { c.resume(returning: done) }
        }
    }

    private func close(_ id: UUID) {
        guard open == id else { return }
        open = nil
        waiting?.resume(returning: false)
        waiting = nil
    }
}

/// The stages against the real app: SyncService uploads, the Repository refreshes.
@MainActor
final class LiveSyncSteps: SyncSteps {
    private let state: AppState
    private let sync: SyncService
    private let apiStatus: APIStatus

    init(state: AppState, sync: SyncService, apiStatus: APIStatus? = nil) {
        self.state = state
        self.sync = sync
        self.apiStatus = apiStatus ?? .shared
        // The widget reads the one ledger, and is republished when it changes.
        let repository = state.repository
        repository.scoringLedger = { [weak sync] in sync?.scoringLedger ?? [:] }
        sync.ledgerChanged = { [weak repository] in repository?.publishWidget() }
    }

    /// The last `upload()` started `SyncService`'s upload: only then is `sync.lastDaysTouched` its days.
    private var startedUpload = false

    /// The last status this door stored, with when its flight was asked for (`scoringGate`).
    private var asked: (status: SyncStatus, at: Date)?

    func upload() async throws -> [String] {
        startedUpload = false
        guard !state.isDemo, state.env.auth.isSignedIn, state.env.settings.isConfigured else { return [] }
        if let binding = ReadScheduler.requiredBinding, !binding.isCurrent(in: state.env) { throw CancellationError() }
        startedUpload = true
        return try await sync.upload()
    }

    func uploadForHome() async throws -> [String] {
        if state.isDemo {
            startedUpload = false
            try await state.simulateDemoSync()
            return []
        }
        return try await upload()
    }

    var lastUploadReceipt: SyncUploadReceipt? { startedUpload ? sync.lastUploadReceipt : nil }
    var queuedUploadDays: [String] { startedUpload ? sync.lastScoring?.queuedDays ?? [] : [] }
    var readsHomeSyncStatus: Bool { state.isDemo || readsScoringStatus }

    var hasBacklog: Bool { sync.hasBacklog }
    var isWaitingForUnlock: Bool { sync.waitingForUnlock }
    var isUploading: Bool { sync.isSyncing }
    func stopAfterCurrentPage() async { await sync.stopAfterCurrentPage() }

    var expectedScoringSeconds: Int? { sync.lastScoring?.expectedWithinSec }

    func syncStatus() async throws -> SyncStatus {
        try await syncStatus(userInitiated: false)
    }

    /// `GET /v1/me/sync`, kept for the screens (Today's pending and scored states). A gate
    /// goes to onboarding; an operator's re-sync request to the next upload. Scheduled
    /// (`ReadKey(.syncStatus)`): a pull's ask joins a poll in flight, and the other way round.
    /// The effects run inside the flight, so they happen even if this caller stops waiting.
    /// A `consent_required` asked within the platform's cache time of this phone's consent `204` may be from before it,
    /// and isn't reported (R2, `ConsentState.statusSpeaksForConsent`; onboarding's `check()` applies the same rule).
    func syncStatus(userInitiated: Bool) async throws -> SyncStatus {
        try await readStatus(userInitiated: userInitiated)
    }

    func homeSyncStatus(since: Date?, deadline: Duration?) async throws -> SyncStatus {
        try await ReadScheduler.$automaticRetries.withValue(false) {
            try await readStatus(mode: since.map { .changed(since: $0) } ?? .latest,
                                 userInitiated: false, deadline: deadline)
        }
    }

    private func readStatus(mode: ReadMode = .latest, userInitiated: Bool, deadline: Duration? = nil) async throws -> SyncStatus {
        let env = state.env, state = state, apiStatus = apiStatus, sync = sync
        // The button's poll past its 3 minutes asks nothing. Checked here, not inside the flight: a flight is shared,
        // and its other callers want the answer (the wait itself drops a late one, `awaitScoring`).
        if let deadline, env.clock.uptime() >= deadline { throw CancellationError() }
        let status = try await env.reads.run(ReadKey(.syncStatus), mode: mode, userInitiated: userInitiated,
                                             storeAsked: { [weak self] (status: SyncStatus, asked: Date) in
            guard state.setSyncStatus(status, askedAt: asked) else { return }
            self?.asked = (status, asked)
            guard !state.isDemo else { return }
            if let gate = status.gate, gate != .consentRequired || env.consent.statusSpeaksForConsent(askedAt: asked) {
                apiStatus.observe([gate], enforced: false)
            }
            // When the flight was asked for, not when this caller joined it: the ledger's "requested after".
            sync.receive(status, requestedAt: asked)
        }) { try await env.api.syncStatus() }
        guard let status else { throw ReadScheduler.NotSent() }
        return state.syncStatus ?? status
    }

    func refreshDays(_ days: [String]) async throws {
        try await state.refreshDays(days)
    }

    func reloadTodayAfterCurrent() async {
        guard let status = state.syncStatus, scoringGate(of: status) == nil else { return }
        let uploadedAt = state.isDemo ? nil : sync.pendingUploadReceipt?.at
        await state.reloadTodayAfterCurrent(uploadedAt: uploadedAt, lastUpload: sync.lastUploadReceipt?.at)
    }

    func dayCheck(for status: SyncStatus, binding: AccountBinding) -> SyncDayCheck {
        let auth = state.env.auth
        guard isCurrent(binding), readsScoringStatus, isOnline, !isUploading,
              !state.env.consentWithdrawn, sync.gate() == nil,
              !auth.isLeaving, !auth.isDeletingAccount, auth.owedWipe == nil,
              state.syncStatus == status, scoringGate(of: status) == nil,
              status.confirmsCurrentScores(now: state.env.clock.now()), sync.pendingUploadReceipt == nil else { return .stopped }
        return state.todayReloaded(sinceUpload: sync.lastUploadReceipt?.at) ? .verified : .retry
    }

    /// Today too, unless the button's reload just read it (a wait that ran out, or a status not current, leaves it).
    func refreshHomeDays(_ days: [String]) async throws {
        try await state.refreshDays(days, includeToday: !state.todayReloaded(sinceUpload: sync.lastUploadReceipt?.at))
    }

    /// After scores landed: newer than now, or nothing. A failed read is recorded per resource, never thrown.
    func refreshTrends() async throws {
        let since = state.env.clock.now()
        do {
            try await state.repository.refreshTrend(.readiness, .week, mode: .changed(since: since))
        } catch is CancellationError {
            throw CancellationError()
        } catch {}
        // Other series refetch when Insights shows them; the stage ends with that written.
        await state.repository.markTrendsStale().committed()
    }

    func refreshInsights() async throws {
        let since = state.env.clock.now()
        do {
            try await state.repository.refreshInsights(mode: .changed(since: since))
        } catch is CancellationError {
            throw CancellationError()
        } catch {}
    }

    func refreshStale() async {
        await state.refresh()
    }

    func report(_ phase: SyncPhase) {
        sync.advance(to: phase)
    }

    /// Signed out meanwhile (a sign-out races the pipeline's cancel), or another account or side since the run began
    /// (an upload ends on its own, and the demo switch doesn't stop it): nobody's word.
    func awaiting(_ days: [String], generation: Int) {
        guard generation == sync.ledgerGeneration, state.env.auth.isSignedIn else { return }
        sync.awaiting(days)
    }

    var currentBinding: AccountBinding { AccountBinding(state.env) }

    /// The account check and the ledger write run in the same main-actor turn.
    @discardableResult
    func scored(_ days: [String], binding: AccountBinding) -> Bool {
        guard !Task.isCancelled, binding.isCurrent(in: state.env) else { return false }
        if readsScoringStatus { sync.scored(days) }
        return true
    }

    func accepted(_ days: [String]) {
        sync.accepted(days)
    }

    var readsScoringStatus: Bool {
        !state.isDemo && state.env.auth.isSignedIn && state.env.settings.isConfigured
    }

    var needsScoreConfirmation: Bool {
        sync.pendingUploadReceipt != nil || state.syncStatus?.effectiveFreshness(now: state.env.clock.now()) == .scoresPending
    }

    var isOnline: Bool { state.isDemo || state.env.connectivity.isOnline }

    var awaitedDays: [String] {
        sync.scoringLedger.filter { $0.value.kind == .pending }.keys.sorted()
    }

    var touchedSoFar: [String] { startedUpload ? sync.lastDaysTouched : [] }

    var ledgerGeneration: Int { sync.ledgerGeneration }

    var lastStatus: (status: SyncStatus, readAt: Date)? {
        guard let status = state.syncStatus, let read = sync.statusReadAt else { return nil }
        return (status, read)
    }

    /// The status door's R2 (`syncStatus(userInitiated:)`), for the scoring wait: the status it just read or the last one
    /// kept. Asked for when this door's flight started; one onboarding's check stored, when its flight started
    /// (`AppState.syncStatusAskedAt`, code review round 2, 9); any other counts from when it arrived
    /// (`SyncService.statusReadAt`), which is no earlier.
    func scoringGate(of status: SyncStatus) -> APIErrorCode? {
        guard status.gate == .consentRequired else { return status.gate }
        let stored = state.syncStatus == status ? state.syncStatusAskedAt : nil
        let at = asked.flatMap { $0.status == status ? $0.at : nil } ?? stored ?? sync.statusReadAt
        guard let at else { return status.gate }
        return state.env.consent.statusSpeaksForConsent(askedAt: at) ? status.gate : nil
    }
}
