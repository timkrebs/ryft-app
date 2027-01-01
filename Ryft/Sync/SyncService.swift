// Drains HealthKit into the backend. `SyncEngine` (an actor) does the work off the
// main actor: it reads a page, maps and encodes it, uploads it, and persists its
// anchor only after the page was accepted, reading the next page while this one
// uploads. `SyncService` is its observable face for the screens and the
// coordinator. Safe to call from foreground, background delivery and a
// BGAppRefreshTask alike; concurrent calls coalesce. Needs a signed-in caller: the
// SDK restores the session from the Keychain without UI, so background runs work too.
import Foundation
import GameplayKit
import HealthKit
import Observation
import UIKit
import os

/// Intervals for Instruments (os_signpost; "Points of Interest" shows them): a sync's
/// stages (read, map, screen, encode, upload, score-wait, refresh), the platform reads (a try's budget
/// wait and fetch; a pull's spinner and its phases) and the launch.
enum Signposts {
    static let sync = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "sync")
    static let reads = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "reads")
    static let launch = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "launch")
}

/// What a sync run is doing, for the status line and Profile.
enum SyncActivity: Equatable, Sendable {
    case reading(HealthStream)
    /// A page of `records` going up.
    case uploading(HealthStream, records: Int)

    var text: String {
        switch self {
        case .reading(let stream): return String(localized: "Syncing · \(stream.displayName)")
        case .uploading(_, let records): return String(localized: "Uploading \(records.formatted()) readings")
        }
    }
}

@MainActor
@Observable
final class SyncService {
    /// Migration shim: the live graph's instance (`docs/ARCHITECTURE.md`).
    static let shared = SyncService(env: .live)

    /// Where the pipeline is (`SyncMachine`); `SyncCoordinator` drives the phases after the upload.
    private(set) var phase: SyncPhase = .idle
    @ObservationIgnored private var machine: GKTableMachine<SyncPhase>!
    /// Reading or uploading HealthKit data.
    var isSyncing: Bool { phase == .reading || phase == .uploading }
    private(set) var isPostingPage = false
    private(set) var uploadFailure: SyncIndicatorState.UploadFailure?
    private(set) var healthAccessDenied = false
    private(set) var lastUploadReceipt: SyncUploadReceipt?
    private(set) var pendingUploadReceipt: SyncUploadReceipt?
    /// What the run is doing right now, for the status line; `nil` between runs.
    private(set) var activity: SyncActivity?
    /// `activity` in words ("Syncing · sleep"), for Profile.
    var progress: String { activity?.text ?? "" }
    private(set) var lastError: String?
    /// Status and request ID of `lastError`, for the inline message's Details.
    private(set) var lastErrorDetails: String?
    private(set) var lastUploaded = 0
    /// Only a completed pass can say that the account has yet to return sleep or quantities.
    private(set) var lastRunFoundNoHealthData = false
    /// Days the last sync queued for rescoring (`days_touched`).
    private(set) var lastDaysTouched: [String] = []
    /// The engine's persisted state (phase, per-stream progress, last error).
    private(set) var engineState: SyncEngineState
    /// The last run stopped early on purpose (the first score came first, or the app went
    /// to the background); another follows.
    private(set) var hasBacklog = false
    /// HealthKit was locked (the phone is locked): the sync resumes after the unlock.
    private(set) var waitingForUnlock = false
    /// What the last upload's responses said about scoring: the days queued, how long it
    /// has recently taken (`SyncResponse.scoring`).
    private(set) var lastScoring: SyncScoring?
    /// When scoring began, on this phone's clock (design.md §6.1, `scoringSince`): the pipeline entering
    /// `awaitingScores`, or the first GET /v1/me/sync listing pending days nobody here waits for (after a
    /// relaunch, another device's upload). Kept after a wait the coordinator gave up on
    /// (`SyncCoordinator.maximumScoringWait`) while the platform still lists pending days; cleared by its word
    /// that they're scored, and by a wait that ended early.
    private(set) var scoringWaitStart: Date?
    /// When the latest GET /v1/me/sync answered, on this phone's clock (`receive`). "Taking longer than usual"
    /// needs one after the threshold that still lists the days (`TodayStates.scoringSlow`).
    private(set) var statusReadAt: Date?
    /// Days being scored or just scored by this phone's word, newer than any status read that could answer it
    /// (`ScoringWord`). Written only through the coordinator's steps (`awaiting`, `scored`); a status read requested
    /// late enough drops an entry (`receive`). In memory only: a relaunch starts from the platform's word. The one
    /// store: the widget reads it through `Repository.scoringLedger` and is republished on every change.
    private(set) var scoringLedger: [String: ScoringWord] = [:] {
        didSet { if scoringLedger != oldValue { ledgerChanged?() } }
    }
    /// Days a push named since the platform last accepted a write touching them: the private ordering input of
    /// `awaiting`, never an answer (`scoringLedger` is the only one). Not read from the ledger: a late status read can
    /// drop the push's word there (`receive`) before the run that wrote it says its own. In the order of the calls, so
    /// no clock can reorder a push and a write.
    @ObservationIgnored private var heardSinceWrite: Set<String> = []
    /// Called when `scoringLedger` changed (`LiveSyncSteps` connects the widget's republish).
    @ObservationIgnored var ledgerChanged: (@MainActor () -> Void)?
    /// Counts the times the ledger was forgotten (`accountChanged`, `forgetScoringWords`): what the coordinator
    /// remembers beside it (`ScoringSignal.waitedOut`) belongs to one generation (`SyncSteps.ledgerGeneration`).
    @ObservationIgnored private(set) var ledgerGeneration = 0
    /// A write since `scoringWaitStart` was set: the next wait times from its own start. Without one (a wait for days
    /// the platform already listed), a start a status read set first stays. A flag, not derived: the ledger's pending
    /// words are dropped by the first late status read (often before the wait starts), and `scoringWaitStart` is set by
    /// writes and status reads alike, so neither says which came last.
    @ObservationIgnored private var writtenSinceStart = true
    /// When the pipeline entered the current wait, for the cut-off below (`scoringWaitStart` can be earlier).
    @ObservationIgnored private var waitEnteredAt: Date?
    /// The last run held at this gate (no consent to the policy in force, no beta access, the policy not known),
    /// until it's passed. Not an error: the user's action, or a policy read the next run makes (ADR 0008).
    private(set) var pausedFor: UploadGate?
    /// Asked before the first HealthKit read and before every page (ScreenModels wires
    /// `OnboardingCoordinator.uploadGate(for: .healthKit)`). Nothing syncs before consent to the policy in force.
    /// **Closed until the app connects it**, like the two outboxes' gates; tests open it explicitly.
    @ObservationIgnored var gate: @MainActor () -> UploadGate? = { .gate(.consentRequired) }
    /// Scoring usually finishes within a few seconds of an upload or recompute.
    static let rescoreDelay: Duration = .seconds(3)

    private let env: AppEnvironment
    private let engine: SyncEngine
    private var health: HealthStore { env.health }
    private var settings: Settings { env.settings }
    private var auth: AuthService { env.auth }
    private var inFlight: Task<[String], Error>?

    init(env: AppEnvironment) {
        self.env = env
        // Always the account's platform: demo mode never syncs.
        engine = SyncEngine(health: env.health, api: env.liveAPI, defaults: env.defaults)
        engineState = SyncEngineState.load(account: env.auth.accountID, defaults: env.defaults)
        machine = SyncMachine.make { [weak self] to, from in self?.entered(to, from: from) }
    }

    private func entered(_ to: SyncPhase, from: SyncPhase) {
        phase = to
        switch (from, to) {
        case (_, .awaitingScores):
            waitEnteredAt = env.clock.now()
            // A write starts the clock. A wait for days the platform already listed (nothing new sent) keeps the
            // first sighting's start, so "Taking longer than usual" doesn't start over.
            if writtenSinceStart || scoringWaitStart == nil { scoringWaitStart = env.clock.now() }
            writtenSinceStart = false
        case (.awaitingScores, _):
            // The wait ended. Only at the cut-off did the coordinator give up on days still pending: that start
            // stays for "Taking longer than usual". Earlier it ended on the platform's word (a silent push, or a
            // GET /v1/me/sync without the days), or was cancelled (background, sign-out) or failed: the start
            // goes, and the next status read decides again (`receive`).
            if let entered = waitEnteredAt,
               env.clock.now().timeIntervalSince(entered) < SyncCoordinator.maximumScoringWait.timeInterval {
                scoringWaitStart = nil
            }
            waitEnteredAt = nil
        case (.idle, .refreshing), (.done, .refreshing), (.failed, .refreshing):
            // A refresh that didn't read HealthKit first: a silent push's (the platform scored a day), or a run
            // that sent nothing at all (behind a gate, demo mode). No wait runs for the start either way: it
            // goes, and the next status read decides again (`receive`).
            scoringWaitStart = nil
        default:
            break
        }
    }

    /// When scoring began, for "Taking longer than usual" (design.md §6.1): the current wait's start while
    /// the pipeline awaits scores; after the wait, the same start while the platform's latest
    /// `pending_days` still holds days. No poll of its own: the next GET /v1/me/sync answers.
    func scoringSince(pendingDays: [String]) -> Date? {
        guard let start = scoringWaitStart, phase == .awaitingScores || !pendingDays.isEmpty else { return nil }
        return start
    }

    /// Moves the pipeline on (refused transitions are ignored: the table guards them).
    func advance(to next: SyncPhase) {
        machine.enter(next)
    }

    /// Another account: its own engine state. The previous account's upload is cancelled,
    /// and what it still reports is ignored (it can't restore wiped state either:
    /// `SyncEngineState.wipe`).
    func accountChanged() {
        inFlight?.cancel()
        lastRunFoundNoHealthData = false
        engineState = SyncEngineState.load(account: auth.accountID, defaults: env.defaults)
        hasBacklog = false
        pausedFor = nil
        waitingForUnlock = false
        scoringWaitStart = nil
        statusReadAt = nil
        lastDaysTouched = []
        isPostingPage = false
        uploadFailure = nil
        healthAccessDenied = false
        lastError = nil
        lastErrorDetails = nil
        lastUploadReceipt = nil
        forgetScoringWords()
    }

    /// Demo data switched on or off (and every account change): neither side's word is the other's, nor the days a
    /// wait gave up on.
    func forgetScoringWords() {
        pendingUploadReceipt = nil
        scoringLedger = [:]
        heardSinceWrite = []
        ledgerGeneration += 1
    }

    /// The app went to the background: the page being uploaded finishes (its anchor
    /// committed), then the upload stops with a backlog.
    func stopAfterCurrentPage() async {
        await engine.requestStop()
    }

    // Account consent and the local Apple Health choice are independent.
    // Deliveries and background refresh can run before the first-run UI.
    private var healthPaused: Bool { !settings.healthIntroDone || settings.healthIntroDeclined }

    var awaitsFirstHealthData: Bool {
        !env.isDemo && !healthPaused && engineState.awaitsSleepOrVitals(in: health.streams)
    }

    /// What's left of the backfill, estimated (`BGProcessingTask` wants power above 10 MB);
    /// `nil` when nothing is left, signed out or in demo mode.
    var backlogBytes: Int? {
        // Declined Apple Health: no backfill to schedule (`run()` would skip it).
        guard auth.isSignedIn, !env.isDemo, !healthPaused else { return nil }
        // Cancellation can leave a late import checkpointed without a backlog estimate.
        let remaining = health.streams.map(\.anchorID).filter { engineState.streams[$0]?.backfilled != true }
        guard hasBacklog || !engineState.backfillDone || !remaining.isEmpty else { return nil }
        if engineState.backlogBytes > 0 { return engineState.backlogBytes }
        return SyncEngineState.backlogEstimate(engineState.streams, remaining: remaining)
    }

    /// Uploads and keeps any error for the screens (Profile → Re-sync, tests).
    func syncNow() async {
        _ = try? await upload()
    }

    /// Uploads what HealthKit has that the platform hasn't and returns the days
    /// queued for rescoring. Concurrent calls share one upload. `SyncCoordinator`
    /// waits for scoring and refreshes afterwards.
    func upload() async throws -> [String] {
        // The coordinator's cancel (sign-out, background time over) reaches the upload.
        if let t = inFlight { return try await withTaskCancellationHandler { try await t.value } onCancel: { t.cancel() } }
        let t = Task { try await run() }
        inFlight = t
        defer { inFlight = nil }
        return try await withTaskCancellationHandler { try await t.value } onCancel: { t.cancel() }
    }

    private func run() async throws -> [String] {
        if let binding = ReadScheduler.requiredBinding, !binding.isCurrent(in: env) { throw CancellationError() }
        // Only this run's outcome counts: an early return (offline, gated) leaves no backlog, and touched nothing.
        lastRunFoundNoHealthData = false
        hasBacklog = false
        lastDaysTouched = []
        lastScoring = nil
        // Demo data never opens the HealthKit path: the engine's client is the platform's whatever the switch says
        // (privacy review S1). Profile's re-sync and `syncNow` come through here too.
        guard !env.isDemo else { return [] }
        guard auth.isSignedIn, let account = auth.accountID else {
            lastError = APIError.signedOut.localizedDescription
            throw APIError.signedOut
        }
        let owner = AccountBinding(env)
        // The policy read may span a withdrawal and a new agreement. Only a new run may use the latter.
        let withdrawal = env.consent.withdrawalRevision
        let anchorScope = health.anchorScope
        guard settings.isConfigured else {
            lastError = APIError.notConfigured.localizedDescription
            throw APIError.notConfigured
        }
        // Offline: nothing to send; the anchors stay and the next reconnect resumes.
        guard env.connectivity.isOnline else {
            advance(to: .offline)
            return []
        }
        // "Not now" on Connect Apple Health (`Settings.healthIntroDeclined`): no HealthKit at all, however the run was
        // triggered (pull, reconnect, BGTasks, a delivery, a push's sync). Not an error and not "access denied": the
        // anchors stay and the rest of the coordinator's run (status read, refreshes) goes on. Every HealthKit upload
        // passes here; Today's or Profile's request clears the flag and the next run reads.
        if healthPaused {
            Signposts.sync.emitEvent("health paused")
            return []
        }
        // Behind a gate nothing goes out; the anchors stay, so the pages follow once it's passed. A policy this
        // phone doesn't know right now is asked for first, before any HealthKit read (ADR 0008). Its failure is the
        // run's error, with its request ID.
        var hold = gate()
        // (Not before the first unlock: nothing could be stored, so the run holds.)
        if hold == .policyUnknown, env.consent.isRecordReadable {
            // The run starts here, with that read (shown as reading).
            advance(to: .reading)
            do {
                try await env.consent.revalidate()
            } catch is CancellationError {
                advance(to: .idle)
                throw CancellationError()
            } catch {
                guard owner.isCurrent(in: env), !Task.isCancelled else {
                    advance(to: .idle)
                    throw CancellationError()
                }
                // Not now tapped while the policy was read: as declined at the start, nothing to hold or show.
                if healthPaused { return declinedMidRun() }
                lastError = error.localizedDescription
                lastErrorDetails = error.diagnosticDetails
                // Held as well as failed: when the policy arrives another way (the flags' refresh, a check), the
                // release edge runs the sync again (`ScreenModels.gateChanged`).
                pausedFor = .policyUnknown
                advance(to: .failed)
                throw error
            }
            guard owner.isCurrent(in: env), !Task.isCancelled else {
                advance(to: .idle)
                throw CancellationError()
            }
            // Not now tapped while the policy was read: as declined at the start, before any HealthKit read.
            if healthPaused { return declinedMidRun() }
            hold = gate()
            if hold != nil { advance(to: .idle) }
        }
        if let hold {
            pausedFor = hold
            return []
        }
        guard consentStillApplies(withdrawal) else {
            pausedFor = .gate(.consentRequired)
            advance(to: .idle)
            return []
        }
        pausedFor = nil
        health.migrateLegacyAnchors()
        // The operator asked for one (`resync_requested_at`): this upload re-reads everything.
        if engineState.fullResyncRequested { resetForFullResync() }
        advance(to: .reading)
        lastError = nil
        lastErrorDetails = nil
        lastUploaded = 0
        hasBacklog = false
        waitingForUnlock = false
        defer {
            activity = nil
            isPostingPage = false
        }
        let context = SyncEngine.Context(account: account, anchorScope: anchorScope, deviceID: settings.deviceId,
                                         deviceName: UIDevice.current.name, appVersion: AppInfo.version,
                                         osVersion: AppInfo.osVersion, now: env.clock.now(),
                                         gzip: env.flags.isOn(.syncGzip))
        do {
            // Asked before every page. A service that's gone holds (nothing can show or release it).
            let gate: @Sendable () async -> UploadGate? = { [weak self] in
                guard let self else { return .gate(.consentRequired) }
                return await self.gate()
            }
            // Reads check the account and Apple Health choice. Each send rechecks the gate and the consent
            // under which its page was prepared, including after a withdrawal that has already settled.
            let grant = env.confirmedConsent()
            let declined: @Sendable (HealthStream?) async throws -> Bool = { @MainActor [weak self] stream in
                guard let self, owner.isCurrent(in: self.env) else { throw CancellationError() }
                if self.healthPaused { return true }
                // A nil stream checks a HealthKit read, including the read ahead and the start of backfill.
                if stream != nil, let hold = self.gate() { throw SyncEngine.HeldAtGate(gate: hold) }
                let isBodyMass = stream == .quantity(.bodyMass)
                guard self.consentStillApplies(withdrawal), env.confirmedConsent() == grant,
                      !isBodyMass || grant != nil else {
                    throw SyncEngine.HeldAtGate(gate: .gate(.consentRequired))
                }
                return isBodyMass && (env.flags.nutritionAccess != .full || !health.allowsBodyMassUpload(for: account))
            }
            let result = try await engine.run(context, gate: gate, declined: declined) { [weak self] event in
                await self?.apply(event, for: owner)
            }
            // The previous account's run: its days aren't the next account's (as on the error and cancel paths).
            guard owner.isCurrent(in: env) else { throw CancellationError() }
            lastRunFoundNoHealthData = result.firstHealthDataMissing
            lastDaysTouched = result.touched
            hasBacklog = result.backlog
            lastScoring = result.scoring
            if result.declined {
                // Not now on Connect Apple Health mid-run: as at the start, not an error, no gate, and not a sync
                // (`lastSync` stays the accepted pages'). Their days still go to the coordinator's scoring wait, so
                // the phase stays for it then (`idle → awaitingScores` isn't an edge).
                Signposts.sync.emitEvent("health declined")
                if result.touched.isEmpty { advance(to: .idle) }
                return result.touched
            }
            if result.waitingForUnlock {
                // Locked phone: not a failure. Unlock (or the next app start) resumes it.
                waitingForUnlock = true
                advance(to: .idle)
                return result.touched
            }
            if let gate = result.pausedFor {
                // The platform refused at a gate (consent withdrawn, policy updated, access
                // revoked): pause, keep the uncommitted page's anchor, and let the gate prompt.
                pausedFor = gate
                advance(to: .idle)
                return result.touched
            }
            if auth.accountID == account {
                // A whole pass is a sync, also one with nothing new to send (Profile's "Last sync" and the button's
                // age, as before the button): the accepted pages moved it already, an empty pass moves it here.
                settings.lastSync = env.clock.now()
                healthAccessDenied = false
                uploadFailure = nil
            }
            return result.touched
        } catch is CancellationError {
            // Stopped from outside (sign-out, background time over): nothing to show. The pages accepted so far are
            // the account's, unless it's gone meanwhile (the coordinator says they're being scored).
            let soFar = await engine.touchedSoFar
            if owner.isCurrent(in: env) { lastDaysTouched = soFar }
            advance(to: .idle)
            throw CancellationError()
        } catch {
            let soFar = await engine.touchedSoFar
            guard owner.isCurrent(in: env) else {
                advance(to: .idle)
                throw error
            }
            lastError = error.localizedDescription
            lastErrorDetails = error.diagnosticDetails
            lastDaysTouched = soFar
            if let healthError = error as? HKError,
               healthError.code == .errorAuthorizationDenied || healthError.code == .errorAuthorizationNotDetermined {
                healthAccessDenied = true
            }
            advance(to: .failed)
            throw error
        }
    }

    private func consentStillApplies(_ revision: Int) -> Bool {
        env.consent.withdrawalRevision == revision && env.consent.withdrawalUnresolvedSince == nil &&
            !env.consent.withdrawalInFlight && env.consent.withdrawnAt == nil
    }

    /// Not now on Connect Apple Health came during the policy read: the run ends before HealthKit, as at its start.
    private func declinedMidRun() -> [String] {
        Signposts.sync.emitEvent("health declined")
        advance(to: .idle)
        return []
    }

    private func apply(_ event: SyncEngine.Event, for owner: AccountBinding) {
        // A run of the previous account: its news isn't this account's.
        guard owner.isCurrent(in: env) else { return }
        switch event {
        case .reading(let stream):
            // A page read ahead while another uploads: the upload is what's happening.
            if phase != .uploading {
                advance(to: .reading)
                activity = .reading(stream)
            }
        case .uploading(let stream, let records):
            advance(to: .uploading)
            activity = .uploading(stream, records: records)
            isPostingPage = true
        case .postEnded(let failure):
            isPostingPage = false
            if let failure { uploadFailure = failure }
        case .accepted(_, let response):
            isPostingPage = false
            uploadFailure = nil
            let at = env.clock.now()
            let receipt = SyncUploadReceipt(at: at, uptime: env.clock.uptime())
            lastUploadReceipt = receipt
            settings.lastSync = at
            if pendingUploadReceipt != nil || !response.scoring.queuedDays.isEmpty || !response.daysTouched.isEmpty {
                pendingUploadReceipt = receipt
            }
            lastUploaded += response.samples + response.sleep + response.workouts
            accepted(response.daysTouched)
        case .state(let state):
            engineState = state
        }
    }

    /// "Sync last 3 days again" (Sync details): the first score's window once more,
    /// date-bounded (the platform counts what it already has as duplicates), then what's new.
    /// The caller runs the sync.
    func resendRecent() {
        // Demo data: the account's engine state isn't demo's to change (privacy review S1).
        guard !env.isDemo, let account = auth.accountID else { return }
        var state = SyncEngineState.load(account: account, defaults: env.defaults)
        state.recentDone = false
        state.recentRequested = true
        state.save(account: account, defaults: env.defaults)
        engineState = state
    }

    /// Forget anchors and re-upload the backfill window. Use after changing
    /// `backfillDays` or if the backend database was recreated. The engine counts it as a
    /// backfill again (the platform answers the overlap as duplicates).
    func fullResync() async {
        // Demo data: the account's anchors and engine state stay as they are, and nothing is sent (`run()`).
        // Declined Apple Health: the anchors stay too (`run()` reads nothing).
        guard !env.isDemo, !healthPaused else { return }
        resetForFullResync()
        await syncNow()
    }

    /// A write that touches `days` reached this side: an upload's page, as the platform accepted it, or a `.daysChanged`
    /// on arrival, which for an import comes after its last request. A push named before it can't be about it.
    func accepted(_ days: [String]) {
        heardSinceWrite.subtract(days)
    }

    /// The platform accepted a write that touches `days` (the coordinator's `awaiting` step): they're being scored
    /// from now on (`ScoringWord`), except a day a push named since its last accepted write. A push names a day, not a
    /// write, so the phone takes that write as answered; with no poll in the background nothing would answer the word.
    ///
    /// Relies on `accepted` having run for every written day first. It has on both paths: a page reports it before
    /// the upload moves on or returns, and a `.daysChanged` on arrival in `SyncCoordinator.run`. The one day here
    /// without it is a push's merged into a `.daysChanged` (`SyncCoordinator.merge`): no write touched it, so it stays
    /// out, unless the admission refused that push (demo data) and it never got here.
    func awaiting(_ days: [String]) {
        let word = ScoringWord(kind: .pending, at: env.clock.now())
        // Built aside and stored once: one widget publish (`ledgerChanged`) for a resync's 90 days.
        var ledger = scoringLedger
        for day in days where !heardSinceWrite.contains(day) { ledger[day] = word }
        scoringLedger = ledger
        writtenSinceStart = true
    }

    /// A silent push named `days` (the coordinator's `scored` step): scored, whatever an earlier status said.
    func scored(_ days: [String]) {
        let word = ScoringWord(kind: .scored, at: env.clock.now())
        var ledger = scoringLedger
        for day in days { ledger[day] = word }
        scoringLedger = ledger
        heardSinceWrite.formUnion(days)
    }

    /// A `GET /v1/me/sync` answer, wherever it was asked (the launch check, a scoring
    /// wait): what the sync acts on. `requestedAt`: when that read was asked for, on this phone's clock
    /// (`ReadScheduler`'s flight start); a word in `scoringLedger` at least the status cache's time older is
    /// answered by it. Unknown (`nil`): the ledger stays.
    func receive(_ status: SyncStatus, requestedAt: Date? = nil) {
        if let requestedAt {
            if let receipt = pendingUploadReceipt,
               requestedAt.timeIntervalSince(receipt.at) >= SyncIndicatorState.minimumPollInterval,
               status.confirmsCurrentScores(now: env.clock.now()) {
                pendingUploadReceipt = nil
            }
            let open = scoringLedger.filter { !$0.value.isAnswered(byStatusRequestedAt: requestedAt) }
            if open.count != scoringLedger.count { scoringLedger = open }
        }
        if let requested = status.resyncRequestedAt { fullResyncRequested(at: requested) }
        statusReadAt = env.clock.now()
        if status.daysAwaitingScores.isEmpty {
            // Nothing pending: no wait is slow any more. Not mid-wait, where a read can predate the upload; the
            // wait ends on its own.
            if phase != .awaitingScores { scoringWaitStart = nil }
        } else if scoringWaitStart == nil {
            // Pending days this app isn't timing (a relaunch, another device): from now, on this phone's clock.
            // The platform's `last_sync_at` isn't compared with it: the two clocks needn't agree.
            scoringWaitStart = env.clock.now()
            writtenSinceStart = false
        }
    }

    /// `resync_requested_at`: the operator found data missing. A request this account
    /// hasn't handled yet (compared as the server sent it, never with the phone's
    /// clock) makes the next upload a full re-sync.
    func fullResyncRequested(at requested: Date) {
        guard let account = auth.accountID,
              requested > (engineState.handledResyncRequest ?? .distantPast) else { return }
        engineState.handledResyncRequest = requested
        engineState.fullResyncRequested = true
        engineState.save(account: account, defaults: env.defaults)
    }

    private func resetForFullResync() {
        health.resetAnchors()
        guard let account = auth.accountID else { return }
        var state = SyncEngineState.load(account: account, defaults: env.defaults)
        // The whole window in one go: no first-score window that would leave a backlog.
        state.recentDone = true
        state.backfillDone = false
        state.streams = [:]
        state.fullResyncRequested = false
        state.lastFullResyncAt = env.clock.now()
        state.save(account: account, defaults: env.defaults)
        engineState = state
    }
}

// MARK: - engine

/// What the engine knows about an account's sync, persisted per account (UserDefaults,
/// like the anchors) so the screens and a relaunch see the same truth.
struct SyncEngineState: Codable, Equatable, Sendable {
    enum Phase: String, Codable, Sendable {
        case idle
        /// The first sync's last `SyncEngine.recentDays` days, for a first score within a minute.
        case recent
        /// The backfill window, the first time through.
        case backfill
        /// Anchored: only what's new.
        case incremental
    }

    struct StreamProgress: Codable, Equatable, Sendable {
        /// Records sent and their encoded size.
        var records = 0
        var bytes = 0
        /// The oldest and newest record sent (anchored reads come in insertion order, not by date).
        var oldest: Date?
        var newest: Date?
        /// Drained once in the backfill.
        var backfilled = false
        var lastAccepted = 0
        var lastIgnored: IgnoredCounts?
        /// Records sent in the first score's window; the backfill sends them again, so the
        /// stream's count is the larger of the two, never their sum.
        var recentRecords = 0
        /// The days its records fall on (a night by its wake), newest `maxDays`.
        var days: Set<String> = []
        var lastUploadAt: Date?
        /// Records never sent because the platform would refuse their page for them (`SyncScreen`), counted once, by
        /// the anchored reads (the first score's window reads them again there). Diagnostics only.
        var invalid = 0

        static let maxDays = 120

        /// Records the stream has sent, each counted once.
        var sent: Int { max(records, recentRecords) }

        /// Even a record screened out before upload proves that HealthKit returned data.
        var hasAnchoredRecords: Bool { records > 0 || invalid > 0 }

        /// A recent window shows access but says nothing about an anchored read.
        var hasReturned: Bool { hasAnchoredRecords || recentRecords > 0 }

        init() {}

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            records = try c.decodeIfPresent(Int.self, forKey: .records) ?? 0
            bytes = try c.decodeIfPresent(Int.self, forKey: .bytes) ?? 0
            oldest = try c.decodeIfPresent(Date.self, forKey: .oldest)
            newest = try c.decodeIfPresent(Date.self, forKey: .newest)
            backfilled = try c.decodeIfPresent(Bool.self, forKey: .backfilled) ?? false
            lastAccepted = try c.decodeIfPresent(Int.self, forKey: .lastAccepted) ?? 0
            lastIgnored = try c.decodeIfPresent(IgnoredCounts.self, forKey: .lastIgnored)
            recentRecords = try c.decodeIfPresent(Int.self, forKey: .recentRecords) ?? 0
            days = try c.decodeIfPresent(Set<String>.self, forKey: .days) ?? []
            lastUploadAt = try c.decodeIfPresent(Date.self, forKey: .lastUploadAt)
            invalid = try c.decodeIfPresent(Int.self, forKey: .invalid) ?? 0
        }
    }

    var phase: Phase = .idle
    /// The stream being read (`HealthStream.anchorID`).
    var stream: String?
    var recentDone = false
    var backfillDone = false
    var blindAnchorsChecked: Set<String> = []
    /// Per `HealthStream.anchorID`.
    var streams: [String: StreamProgress] = [:]
    /// Over the wire (gzipped when it was); `StreamProgress.bytes` counts the JSON.
    var bytesUploaded = 0
    /// What's left of the backfill, estimated; 0 once it's done.
    var backlogBytes = 0
    /// HealthKit deletions kept for the platform (`PendingDeletions`), counted.
    var pendingDeletions = 0
    /// The last full re-sync (Profile, or the operator's request), phone time.
    var lastFullResyncAt: Date?
    /// The operator's latest `resync_requested_at` acted on, as the server sent it.
    var handledResyncRequest: Date?
    /// `resync_requested_at` asked for one; the next upload does it.
    var fullResyncRequested = false
    /// "Sync last 3 days again": the next upload sends the first score's window again.
    var recentRequested = false
    var lastError: String?
    var lastRequestID: String?
    var updatedAt: Date?

    init() {}

    // A state saved by an older build decodes with the new fields at their defaults.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        phase = (try? c.decodeIfPresent(Phase.self, forKey: .phase)) ?? .idle
        stream = try c.decodeIfPresent(String.self, forKey: .stream)
        recentDone = try c.decodeIfPresent(Bool.self, forKey: .recentDone) ?? false
        backfillDone = try c.decodeIfPresent(Bool.self, forKey: .backfillDone) ?? false
        blindAnchorsChecked = try c.decodeIfPresent(Set<String>.self, forKey: .blindAnchorsChecked) ?? []
        streams = try c.decodeIfPresent([String: StreamProgress].self, forKey: .streams) ?? [:]
        bytesUploaded = try c.decodeIfPresent(Int.self, forKey: .bytesUploaded) ?? 0
        backlogBytes = try c.decodeIfPresent(Int.self, forKey: .backlogBytes) ?? 0
        pendingDeletions = try c.decodeIfPresent(Int.self, forKey: .pendingDeletions) ?? 0
        lastFullResyncAt = try c.decodeIfPresent(Date.self, forKey: .lastFullResyncAt)
        handledResyncRequest = try c.decodeIfPresent(Date.self, forKey: .handledResyncRequest)
        fullResyncRequested = try c.decodeIfPresent(Bool.self, forKey: .fullResyncRequested) ?? false
        recentRequested = try c.decodeIfPresent(Bool.self, forKey: .recentRequested) ?? false
        lastError = try c.decodeIfPresent(String.self, forKey: .lastError)
        lastRequestID = try c.decodeIfPresent(String.self, forKey: .lastRequestID)
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt)
    }

    /// The days any stream has sent records for.
    var coveredDays: Set<String> { streams.values.reduce(into: Set<String>()) { $0.formUnion($1.days) } }

    func firstHealthDataMissing(in active: [HealthStream]) -> Bool {
        active.allSatisfy { $0 == .workouts || !(streams[$0.anchorID]?.hasReturned ?? false) }
    }

    func awaitsSleepOrVitals(in active: [HealthStream]) -> Bool {
        if active.contains(.sleep), streams[HealthStream.sleep.anchorID]?.hasReturned != true { return true }
        return !active.contains { stream in
            guard case .quantity = stream else { return false }
            return streams[stream.anchorID]?.hasReturned == true
        }
    }

    /// Before a stream's backfill measured it, a 90-day stream is assumed this big (an
    /// Apple Watch's heart rate alone is ~25 MB of JSON): enough to wait for power.
    static let unmeasuredStreamBytes = 10_000_000

    /// The backfill still to go: each stream not yet drained, at the average size of the
    /// drained ones that measured something (or `unmeasuredStreamBytes` before any did: a
    /// stream that read empty says nothing about the size of the others).
    static func backlogEstimate(_ streams: [String: StreamProgress], remaining: [String]) -> Int {
        let done = streams.values.filter { $0.backfilled && $0.bytes > 0 }
        let average = done.isEmpty ? unmeasuredStreamBytes : done.map(\.bytes).reduce(0, +) / done.count
        let estimate = remaining.reduce(0) { total, id in total + max(0, average - (streams[id]?.bytes ?? 0)) }
        // A partial stream can already exceed the average. Reserve zero for a drained backlog.
        return remaining.isEmpty ? 0 : max(1, estimate)
    }

    static let keyPrefix = "sync.engine."

    /// How many wipes happened (kept beside the state, outside its prefix); a run saves
    /// only while it's the count it started with.
    static func wipes(_ defaults: UserDefaults) -> Int { defaults.integer(forKey: wipesKey) }
    private static let wipesKey = "syncEngineWipes"

    static func load(account: String?, defaults: UserDefaults) -> SyncEngineState {
        guard let account, let data = defaults.data(forKey: keyPrefix + account),
              let state = try? JSONDecoder().decode(SyncEngineState.self, from: data) else { return SyncEngineState() }
        return state
    }

    func save(account: String, defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.keyPrefix + account) }
    }

    /// Log out, account deletion: every account's state goes with the anchors. A run still
    /// going (of the account that ended) can't save over it afterwards (`wipes`).
    static func wipe(defaults: UserDefaults) {
        defaults.set(wipes(defaults) + 1, forKey: wipesKey)
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix(keyPrefix) || key.hasPrefix(PendingDeletions.keyPrefix) {
            defaults.removeObject(forKey: key)
        }
    }
}

/// HealthKit UUIDs deleted in Apple Health (`deletedObjects` of the anchored reads), per
/// account and stream. The platform can't take them yet (samples go up without their
/// UUID; `docs/API_REQUESTS.md`), so they're kept, bounded, until it can.
enum PendingDeletions {
    static let keyPrefix = "sync.deleted."
    /// Per stream; the oldest go first beyond it.
    static let limitPerStream = 2_000

    static func load(account: String, defaults: UserDefaults) -> [String: [String]] {
        (defaults.dictionary(forKey: keyPrefix + account) as? [String: [String]]) ?? [:]
    }

    /// Adds `ids` to the stream's list; returns the total kept for the account.
    @discardableResult
    static func add(_ ids: [UUID], stream: HealthStream, account: String, defaults: UserDefaults) -> Int {
        var all = load(account: account, defaults: defaults)
        let list = (all[stream.anchorID] ?? []) + ids.map { $0.uuidString.lowercased() }
        all[stream.anchorID] = Array(list.suffix(limitPerStream))
        defaults.set(all, forKey: keyPrefix + account)
        return all.values.reduce(0) { $0 + $1.count }
    }
}

/// Reads HealthKit, maps, encodes and uploads, off the main actor:
///
/// - **Order.** `HealthStore.streams`: the night and overnight vitals before the
///   high-volume day streams, so scoring has the night first.
/// - **First score first.** On an account's first sync (no anchors), the last
///   `recentDays` days of every stream go up first (date-bounded, anchors never
///   committed; the platform counts the later re-send as duplicates). The run then stops
///   with a backlog, so the coordinator refreshes, and the anchored backfill follows.
/// - **Pipelined.** While a page uploads, the next one is read (one page ahead, never
///   more). Its anchor is committed only after its own upload.
/// - **Pages by bytes.** A page holds as many records as fit `targetPageBytes` at the
///   bytes per record the last page of that stream measured; a `413` halves it for the
///   rest of the run. Workouts stay within `SyncScreen.maxWorkouts`.
/// - **Nothing the platform refuses.** A record ingest's `validate()` would answer the
///   whole page with `422` for is left out and counted (`SyncScreen`); the anchor moves on.
actor SyncEngine {
    struct Context: Sendable {
        let account: String
        var anchorScope: String?
        let deviceID: UUID
        let deviceName: String?
        let appVersion: String
        let osVersion: String
        let now: Date
        /// Bodies go up gzipped (`sync.gzip`, once the platform takes it).
        var gzip = false
    }

    /// The gate closed between pages: the run stops before the next one, uncommitted. A local hold, never a refusal.
    struct HeldAtGate: Error, Sendable {
        let gate: UploadGate
    }

    /// Apple Health was declined while the run went (`Settings.healthIntroDeclined`): it stops before the next read
    /// or send, uncommitted. A local hold like `HeldAtGate`, with no gate to show.
    struct HealthDeclined: Error, Sendable {}

    enum Event: Sendable {
        case reading(HealthStream)
        case uploading(HealthStream, records: Int)
        case postEnded(SyncIndicatorState.UploadFailure?)
        case accepted(HealthStream, SyncResponse)
        case state(SyncEngineState)
    }

    struct Result: Sendable {
        var touched: [String] = []
        var uploaded = 0
        var firstHealthDataMissing = false
        /// Stopped after the first score's window; the backfill follows.
        var backlog = false
        /// Held at a gate: the platform refused the page, or the gate closed between pages. The page's anchor isn't
        /// committed.
        var pausedFor: UploadGate?
        /// HealthKit was locked (protected data); nothing is lost, the rest follows the unlock.
        var waitingForUnlock = false
        /// Apple Health was declined mid-run: nothing more was read or sent. The pages accepted before keep their
        /// anchors; the rest stay uncommitted.
        var declined = false
        /// The responses' `scoring`, merged: every day queued, the longest expected wait.
        var scoring: SyncScoring?
    }

    /// The first score's window.
    static let recentDays = 3
    /// Uncompressed body per page (the platform takes 32 MiB; small pages fail cheaply).
    static let targetPageBytes = 2_000_000
    /// Smallest page a 413 can shrink to; below that the error is real.
    static let minimumPageSize = 250

    private let health: HealthStore
    private let api: PlatformAPI
    private let defaults: UserDefaults
    private var state = SyncEngineState()
    private var account = ""
    /// Only drain streams whose anchors were checked by the start of this run.
    private var streams: [HealthStream] = []
    private var touched = Set<String>()
    private var scoring: SyncScoring?
    /// Measured on the last page of each stream.
    private var bytesPerRecord: [HealthStream: Double] = [:]
    /// The most records per page this run; a 413 lowers it.
    private var maxRecords = 0
    /// The platform refused a gzipped body this run: plain JSON from then on.
    private var gzipRefused = false
    private var gate: @Sendable () async -> UploadGate? = { nil }
    /// Apple Health declined (`run`'s `declined`): asked before every read and right before every send.
    private var declined: @Sendable (HealthStream?) async throws -> Bool = { _ in false }
    /// `requestStop()`: end after the page being uploaded.
    private var stopRequested = false
    /// Draining the first score's window (its records are sent again in the backfill).
    private var drainingRecent = false
    private var stoppedEarly = false
    /// `SyncEngineState.wipes` when the run started: a wipe since then (sign-out) means
    /// this run's state isn't anyone's to keep.
    private var wipesAtStart = 0

    /// Ends the run after the page being uploaded (its anchor committed); the run then
    /// reports a backlog. For the app going to the background.
    func requestStop() {
        stopRequested = true
    }

    init(health: HealthStore, api: PlatformAPI, defaults: UserDefaults) {
        self.health = health
        self.api = api
        self.defaults = defaults
    }

    /// Days queued for rescoring by the pages accepted so far (after a failure, too).
    var touchedSoFar: [String] { touched.sorted() }

    /// `gate` is asked before every page: a gate that appears mid-run (consent withdrawn)
    /// stops the next page before it goes up, uncommitted. `declined` is asked before every
    /// HealthKit read (the read-ahead too) and right before every send: Not now on Apple Health
    /// stops the run there, uncommitted too.
    func run(_ context: Context, gate: @escaping @Sendable () async -> UploadGate?,
             declined: @escaping @Sendable (HealthStream?) async throws -> Bool = { _ in false },
             report: @escaping @Sendable (Event) async -> Void) async throws -> Result {
        self.gate = gate
        self.declined = declined
        account = context.account
        touched = []
        wipesAtStart = SyncEngineState.wipes(defaults)
        state = SyncEngineState.load(account: account, defaults: defaults)
        // Streams such as body mass may first be enabled long after the upgrade.
        streams = health.streams
        let unchecked = streams.filter { !state.blindAnchorsChecked.contains($0.anchorID) }
        if !unchecked.isEmpty {
            for stream in unchecked where state.streams[stream.anchorID]?.hasAnchoredRecords != true {
                health.dropAnchor(for: stream, scope: context.anchorScope)
                state.streams[stream.anchorID]?.backfilled = false
            }
            // A scope change can make the drops no-ops. Leave this account's migration for its next run.
            guard AccountScope.matches(health.anchorScope, context.anchorScope) else { throw CancellationError() }
            state.blindAnchorsChecked.formUnion(unchecked.map(\.anchorID))
            persist()
        }
        scoring = nil
        gzipRefused = false
        maxRecords = health.pageSize
        stopRequested = false
        stoppedEarly = false
        var result = Result()
        defer { persist() }
        do {
            state.lastError = nil
            state.lastRequestID = nil
            // An account that synced before has nothing to gain from the window, unless
            // it was asked for (Sync details).
            if !state.recentDone, health.hasAnchors, !state.recentRequested { state.recentDone = true }
            if !state.recentDone {
                let since = Calendar.current.date(byAdding: .day, value: -Self.recentDays, to: context.now) ?? context.now
                try await set(.recent, report)
                try await drain(.recent(since: since), context, report)
                if stoppedEarly { return await stopped(result, context, report) }
                state.recentDone = true
                state.recentRequested = false
                // Something to score: let the coordinator refresh before the long backfill.
                if !touched.isEmpty {
                    state.phase = state.backfillDone ? .incremental : .backfill
                    await finished(context, report)
                    result.backlog = true
                    return finish(result)
                }
            }
            try await set(state.backfillDone ? .incremental : .backfill, report)
            try await drain(.anchored, context, report)
            if stoppedEarly { return await stopped(result, context, report) }
            state.backfillDone = true
            state.backlogBytes = 0
            state.phase = .idle
            result.firstHealthDataMissing = state.firstHealthDataMissing(in: streams)
            await finished(context, report)
            return finish(result)
        } catch let error where ProtectedData.isLocked(error) {
            result.waitingForUnlock = true
            state.phase = .idle
            await finished(context, report)
            return finish(result)
        } catch let hold as HeldAtGate {
            // The gate closed between pages: nothing was sent, and nothing is recorded as a refusal.
            result.pausedFor = hold.gate
            state.phase = .idle
            await finished(context, report)
            return finish(result)
        } catch is HealthDeclined {
            // Not now on Apple Health meanwhile: nothing more read or sent, and nothing recorded as an error.
            result.declined = true
            state.phase = .idle
            await finished(context, report)
            return finish(result)
        } catch let error where error.gate != nil {
            // The platform refused the page (`APIStatus` kept the refusal for the account).
            result.pausedFor = error.gate.map(UploadGate.gate)
            state.phase = .idle
            await finished(context, report)
            return finish(result)
        } catch is CancellationError {
            // Stopped from outside (sign-out, background time over): not an error to show.
            state.phase = .idle
            await finished(context, report)
            throw CancellationError()
        } catch {
            state.lastError = error.localizedDescription
            state.lastRequestID = (error as? APIError)?.requestID
            state.phase = .idle
            await finished(context, report)
            throw error
        }
    }

    /// Stopped on request after a page: the rest is a backlog.
    private func stopped(_ result: Result, _ context: Context, _ report: @Sendable (Event) async -> Void) async -> Result {
        var r = result
        r.backlog = true
        let remaining = streams.map(\.anchorID).filter { state.streams[$0]?.backfilled != true }
        if !state.backfillDone || !remaining.isEmpty {
            state.backlogBytes = SyncEngineState.backlogEstimate(state.streams, remaining: remaining)
        }
        state.phase = .idle
        await finished(context, report)
        return finish(r)
    }

    /// The run's last word: no stream in progress, and when it ended.
    private func finished(_ context: Context, _ report: @Sendable (Event) async -> Void) async {
        state.stream = nil
        state.updatedAt = context.now
        await report(.state(state))
    }

    /// Saves the state, unless the account's state was wiped since the run began.
    private func persist() {
        guard SyncEngineState.wipes(defaults) == wipesAtStart else { return }
        state.save(account: account, defaults: defaults)
    }

    private func finish(_ result: Result) -> Result {
        var r = result
        r.touched = touched.sorted()
        r.scoring = scoring
        return r
    }

    private func set(_ phase: SyncEngineState.Phase, _ report: @Sendable (Event) async -> Void) async throws {
        try Task.checkCancellation()
        state.phase = phase
        await report(.state(state))
    }

    // MARK: draining

    enum Mode {
        /// Date-bounded, anchors kept in memory only.
        case recent(since: Date)
        /// From the committed anchor (the backfill window on the first query).
        case anchored
    }

    /// Where the next read starts: a stream, and the uncommitted anchor of the page before.
    private struct Cursor {
        let index: Int
        let after: Data?
    }

    /// Every stream, page by page, reading one page ahead while the current one uploads.
    private func drain(_ mode: Mode, _ context: Context, _ report: @escaping @Sendable (Event) async -> Void) async throws {
        let readDeclined: @Sendable () async throws -> Bool = { [declined] in try await declined(nil) }
        guard !streams.isEmpty else { return }
        if case .recent = mode { drainingRecent = true } else { drainingRecent = false }
        var cursor = Cursor(index: 0, after: nil)
        await report(.reading(streams[0]))
        guard var page = try await Self.read(health, mode, streams[0], after: nil, limit: limit(for: streams[0]),
                                             declined: readDeclined) else {
            return
        }
        while true {
            try Task.checkCancellation()
            // Declined meanwhile: nothing read ahead, and the page read before it stays unsent.
            try await Self.stopIfDeclined(readDeclined)
            let stream = streams[cursor.index]
            state.stream = stream.anchorID
            let next: Cursor? = page.more ? Cursor(index: cursor.index, after: page.anchor)
                : cursor.index + 1 < streams.count ? Cursor(index: cursor.index + 1, after: nil) : nil
            let nextStream = next.map { streams[$0.index] }
            let nextLimit = nextStream.map(limit(for:)) ?? 0
            if let nextStream { await report(.reading(nextStream)) }
            // One page ahead, never more: it reads (and maps) while this one uploads.
            async let ahead = Self.read(health, mode, nextStream, after: next?.after, limit: nextLimit,
                                        declined: readDeclined)
            let firstRecords = state.streams[stream.anchorID]?.hasAnchoredRecords != true
            let foreign = Self.withoutOwnWorkouts(page.delta)
            let screened = Self.screened(foreign, stream: stream)
            guard try await upload(screened.delta, stream: stream, context: context, report: report) else {
                // 413: drop what was read ahead and read this page again, smaller.
                _ = try? await ahead
                page = try await Self.read(health, mode, stream, after: cursor.after, limit: limit(for: stream),
                                           declined: readDeclined) ?? page
                continue
            }
            if case .anchored = mode {
                // Counted here only: the anchored reads hand out each record once, and the recent window's come again
                // in the backfill.
                if screened.invalid > 0 { state.streams[stream.anchorID, default: .init()].invalid += screened.invalid }
                // The deletions before the anchor: once the anchor moves, HealthKit won't
                // report them again.
                if !page.deleted.isEmpty {
                    state.pendingDeletions = PendingDeletions.add(page.deleted, stream: stream, account: account,
                                                                  defaults: defaults)
                }
                // Without read access HealthKit returns no error, only our own workouts or nothing and
                // an anchor at the end of the store. Keeping it would skip history when access arrives.
                let blind = firstRecords && foreign.isEmpty && page.deleted.isEmpty
                if !blind { health.commit(page, for: stream, scope: context.anchorScope) }
                if !page.more || firstRecords {
                    state.streams[stream.anchorID, default: .init()].backfilled = !page.more
                }
                // Checkpointed with its anchor: a run the system ends keeps its progress.
                persist()
            }
            // The app went to the background: this page is in, the rest waits.
            if stopRequested, page.more || next != nil {
                stoppedEarly = true
                _ = try? await ahead
                return
            }
            let read = try await ahead
            guard let next, let read else { return }
            cursor = next
            page = read
        }
    }

    /// The app's bundle: workouts RYFT wrote to Apple Health carry it as their source.
    static let ownBundleID = Bundle.main.bundleIdentifier

    /// Strength workouts RYFT itself wrote to Apple Health stay on the phone: the platform
    /// already attaches the session's load to a matching workout (or makes one), so sending ours
    /// would only list it twice. Our own workouts alone don't prove read access.
    static func withoutOwnWorkouts(_ delta: HealthDelta, own: String? = ownBundleID) -> HealthDelta {
        guard let own, delta.workouts.contains(where: { $0.sourceBundleId == own }) else { return delta }
        var d = delta
        d.workouts.removeAll { $0.sourceBundleId == own }
        return d
    }

    /// `delta` without what ingest's `validate()` would refuse (`SyncScreen`), timed for Instruments with its counts.
    private static func screened(_ delta: HealthDelta, stream: HealthStream) -> SyncScreen.Result {
        let signpost = Signposts.sync.beginInterval("screen", id: Signposts.sync.makeSignpostID(), "\(stream.anchorID)")
        let result = SyncScreen.screen(delta)
        Signposts.sync.endInterval("screen", signpost, "\(result.invalid) invalid, \(result.trimmed) trimmed")
        return result
    }

    /// A page of `stream` (`nil`: nothing to read). Nonisolated: when read ahead it runs on
    /// the global executor beside the upload, mapping included. Declined Apple Health: no query.
    private static func read(_ health: HealthStore, _ mode: Mode, _ stream: HealthStream?, after: Data?,
                             limit: Int, declined: @Sendable () async throws -> Bool) async throws -> HealthPage? {
        guard let stream else { return nil }
        try await stopIfDeclined(declined)
        let signpost = Signposts.sync.beginInterval("read", id: Signposts.sync.makeSignpostID(), "\(stream.anchorID)")
        defer { Signposts.sync.endInterval("read", signpost) }
        switch mode {
        case .recent(let since): return try await health.recentPage(stream, since: since, after: after, limit: limit)
        case .anchored: return try await health.nextPage(stream, after: after, limit: limit)
        }
    }

    /// Throws `HealthDeclined` once Apple Health was declined.
    private static func stopIfDeclined(_ declined: @Sendable () async throws -> Bool) async throws {
        if try await declined() { throw HealthDeclined() }
    }

    /// Records per page for `stream`: what fits `targetPageBytes` at its measured size.
    private func limit(for stream: HealthStream) -> Int {
        let perRecord = bytesPerRecord[stream] ?? Self.estimatedBytesPerRecord(stream)
        let fitting = Int(Double(Self.targetPageBytes) / max(perRecord, 1))
        let records = max(Self.minimumPageSize, min(maxRecords, fitting))
        // More workouts in one request are a `422` for all of them.
        return stream == .workouts ? min(records, SyncScreen.maxWorkouts) : records
    }

    /// Before a page measured it: a sample is ~200 bytes of JSON, a workout ~400.
    static func estimatedBytesPerRecord(_ stream: HealthStream) -> Double {
        switch stream {
        case .quantity: return 210
        case .sleep: return 190
        case .workouts: return 420
        }
    }

    // MARK: uploading

    /// `false` when the body was too large (413): pages shrink for the rest of the run
    /// and the caller reads the page again. 503/429 are retried inside APIClient.
    private func upload(_ delta: HealthDelta, stream: HealthStream, context: Context,
                        report: @Sendable (Event) async -> Void) async throws -> Bool {
        guard !delta.isEmpty else { return true }
        // Consent withdrawn, a gate reported or the policy gone stale meanwhile: this page stays (its anchor too).
        if let gate = await gate() { throw HeldAtGate(gate: gate) }
        let request = SyncRequest(deviceId: context.deviceID, deviceName: context.deviceName,
                                  appVersion: SyncScreen.version(context.appVersion),
                                  osVersion: SyncScreen.version(context.osVersion),
                                  samples: delta.samples, sleep: delta.sleep, workouts: delta.workouts)
        let body = try await Self.encode(request)
        bytesPerRecord[stream] = Double(body.count) / Double(delta.count)
        let response: SyncResponse
        let sent: Int
        let upload = Signposts.sync.beginInterval("upload", id: Signposts.sync.makeSignpostID(),
                                                  "\(delta.count) records, \(body.count) bytes")
        defer { Signposts.sync.endInterval("upload", upload) }
        await report(.uploading(stream, records: delta.count))
        do {
            (response, sent) = try await send(body, stream: stream, gzip: context.gzip && !gzipRefused)
        } catch let error as APIError where error.status == 413 && maxRecords > Self.minimumPageSize {
            await report(.postEnded(nil))
            maxRecords = max(Self.minimumPageSize, min(maxRecords, delta.count) / 2)
            return false
        } catch {
            let failure: SyncIndicatorState.UploadFailure?
            switch error {
            case APIError.transport, is URLError: failure = .offline
            // A gate's 403, a signed-out 401 and a 429 have their own surfaces (the gate card, sign-in, the retry);
            // the button's amber is for an upload the platform failed or refused outright.
            case APIError.http(let code, _, _, _, _) where code == 401 || code == 403 || code == 429: failure = nil
            case APIError.http: failure = .server
            default: failure = nil
            }
            await report(.postEnded(failure))
            throw error
        }
        touched.formUnion(response.daysTouched)
        scoring = SyncScoring(queuedDays: Set(scoring?.queuedDays ?? []).union(response.scoring.queuedDays).sorted(),
                              expectedWithinSec: max(scoring?.expectedWithinSec ?? 0, response.scoring.expectedWithinSec))
        record(delta, bytes: body.count, sent: sent, response: response, stream: stream)
        await report(.accepted(stream, response))
        await report(.state(state))
        return true
    }

    /// `bytes`: the page's JSON (page sizing and the backlog estimate work in it); `sent`:
    /// what went over the wire, gzipped or not.
    private func record(_ delta: HealthDelta, bytes: Int, sent: Int, response: SyncResponse, stream: HealthStream) {
        var p = state.streams[stream.anchorID, default: .init()]
        if drainingRecent { p.recentRecords += delta.count } else { p.records += delta.count }
        p.bytes += bytes
        p.lastUploadAt = Date()
        p.days.formUnion(Self.days(of: delta.samples.map(\.start) + delta.sleep.map(\.end) + delta.workouts.map(\.start)))
        if p.days.count > SyncEngineState.StreamProgress.maxDays {
            p.days = Set(p.days.sorted().suffix(SyncEngineState.StreamProgress.maxDays))
        }
        let starts = delta.samples.map(\.start) + delta.sleep.map(\.start) + delta.workouts.map(\.start)
        let ends = delta.samples.map(\.end) + delta.sleep.map(\.end) + delta.workouts.map(\.end)
        if let lo = starts.min() { p.oldest = min(p.oldest ?? lo, lo) }
        if let hi = ends.max() { p.newest = max(p.newest ?? hi, hi) }
        switch stream {
        case .quantity:
            p.lastAccepted = response.accepted.samples
            p.lastIgnored = response.ignored.samples
        case .sleep:
            p.lastAccepted = response.accepted.sleep
            p.lastIgnored = response.ignored.sleep
        case .workouts:
            p.lastAccepted = response.accepted.workouts
            p.lastIgnored = response.ignored.workouts
        }
        state.streams[stream.anchorID] = p
        state.bytesUploaded += sent
    }

    /// The body, gzipped when asked; a refusal of gzip (`400`, `415`) sends it again as
    /// plain JSON and keeps it plain for the rest of the run. `sent`: the bytes of the
    /// body that was accepted, as it went over the wire.
    /// Declined Apple Health is asked right before each request, after the encoding and compression awaits, and the
    /// client asks it again right before every attempt it makes (its auth wait, a `429`/`503` retry's wait).
    private func send(_ body: Data, stream: HealthStream, gzip: Bool) async throws -> (response: SyncResponse, sent: Int) {
        let attemptDeclined: @Sendable () async throws -> Bool = { [declined] in try await declined(stream) }
        guard gzip else {
            try await Self.stopIfDeclined(attemptDeclined)
            return (try await api.sync(encoded: body, contentEncoding: nil, declined: attemptDeclined), body.count)
        }
        do {
            let zipped = try await Self.compress(body)
            try await Self.stopIfDeclined(attemptDeclined)
            return (try await api.sync(encoded: zipped, contentEncoding: "gzip", declined: attemptDeclined), zipped.count)
        } catch let error as APIError where error.status == 415 || error.status == 400 {
            gzipRefused = true
            try await Self.stopIfDeclined(attemptDeclined)
            return (try await api.sync(encoded: body, contentEncoding: nil, declined: attemptDeclined), body.count)
        }
    }

    /// The local days `dates` fall on: a page's records mostly run in order, so a day is
    /// formatted once, not per record (20 000 in a page).
    static func days(of dates: [Date], calendar: Calendar = .current) -> Set<String> {
        var days = Set<String>()
        var current: DateInterval?
        for date in dates {
            if let current, date >= current.start, date < current.end { continue }
            current = calendar.dateInterval(of: .day, for: date)
            days.insert(DayFormat.string(from: date))
        }
        return days
    }

    /// JSON for a page: several MB for a full one, so never on the main actor.
    @concurrent
    private static func encode(_ request: SyncRequest) async throws -> Data {
        MainThread.assertOff("Encoding a sync page")
        let signpost = Signposts.sync.beginInterval("encode", id: Signposts.sync.makeSignpostID())
        defer { Signposts.sync.endInterval("encode", signpost) }
        return try APIClient.jsonEncoder.encode(request)
    }

    @concurrent
    private static func compress(_ body: Data) async throws -> Data {
        MainThread.assertOff("Compressing a sync page")
        let signpost = Signposts.sync.beginInterval("gzip", id: Signposts.sync.makeSignpostID())
        defer { Signposts.sync.endInterval("gzip", signpost) }
        return try Gzip.compress(body)
    }
}
