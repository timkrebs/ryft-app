// Uploads logged sessions. Local-first: every change is saved to SwiftData
// and queued at once; the queue is replayed in order.
//
//   set change ──▶ outbox `put` (coalesced) ──2 s debounce──▶ PUT /v1/sessions/{id}
//   finish     ──▶ outbox `put` (still in_progress), `complete` ──now──▶ PUT, POST …/complete {ended_at}
//   409        ──▶ merge with the server copy by set id (later updated_at) ──▶ PUT again
//   offline    ──▶ ops stay queued; NWPathMonitor (and app active) replays them
//   gate       ──▶ sessions and custom exercises wait for current consent. DELETE goes without it (D338)
//   binding    ──▶ every op is its account's or demo's, and goes only through that binding's client
//   owner      ──▶ a session's owner is on record (`owner`) or it's on the demo list; nothing else says whose it is: where
//                  a copy went (`uploadedTo`) isn't (RFT-124)
//   legacy     ──▶ an older build's session with neither: adopted only from the demo list (as a PUT, then a COMPLETE, for
//                  demo); otherwise quarantined: kept, sent through no binding, counted in Sync details until the user
//                  claims it for the account. A match in the account's history is no evidence: an older build could have
//                  sent a demo workout's partial copy there (RFT-124, Codex round 2)
//   expiry     ──▶ a session expiry (another account after it too) keeps the leaving account's unsent workouts, claimed
//                  or quarantined, parked for it (`TrainStore.wipe`): no lookup finds them, nothing sends them; that
//                  account back, they're queued again: a claimed one goes, a quarantined one waits to be claimed
//   recovery  ──▶ O1b (a finished workout with no op left), an adoption, a claim: only for a known owner (O1b never
//                  takes an ownerless one: that's `legacy`'s). The session's PUTs and completions of any binding go and a
//                  PUT of the session as it is now, then its completion, are queued, all in one save (a completion never
//                  without that PUT ahead). On its own (O1b, the demo list) a custom exercise is re-created for an
//                  account only when its exercise list, read this launch (it lists archived ones too), lacks it: POST
//                  upserts and un-archives (T12). With no list read, or archived there, the workout is held
//                  (`exerciseUnconfirmed`) until a list read settles it, or Retry. What the user asks for (a claim, Retry)
//                  queues those POSTs ahead. The demo's in-memory platform still gets its POSTs
//   hold       ──▶ a session's PUT and complete wait while a replace can be undone (`hold`/`release`)
//   exercise   ──▶ outbox `exercise`, ahead of every op ──▶ POST /v1/exercises (by id: a resend updates it); no gate;
//                  a session that uses it waits while it's queued or refused (O1, ADR 0022 §7)
//   refusal    ──▶ any 4xx but 401, 403, 408, 426, 429 (409 after the merges; 404 only on complete), or a body this
//                  build can't encode: the op stays, with the attempt on its session (on the op for an exercise); that
//                  session's ops wait until Retry or an edit; other sessions' go. A 2xx the app can't read is delivered
//                  (O2, ADR 0022 §1)
//   hold       ──▶ that op backs off 30 s · 2 min · 10 min · 1 h … (403, 404 on PUT/POST, 408, 426, 429, 5xx); an edit
//                  or Retry clears that. A 429, or any Retry-After, also holds the whole binding until then, past edits,
//                  Retry and relaunches (`serverHolds`: on uptime within a launch, so setting the clock back doesn't
//                  stretch it; in defaults as binding → set at, until)
//   no answer  ──▶ offline: NWPathMonitor replays when the path is back; with the path up (a timeout), a timer replays
//                  at the same pace, and the session reads "retrying"
//   completed  ──▶ the answer is applied, but only what the platform owns while the session's PUT is refused or queued
//                  (its copy is older: ADR 0022 §5); otherwise merged by set id (the later updated_at), and a set here
//                  newer than the answer's, or missing from it, queues a PUT
//
// Nothing here touches HealthKit; sessions aren't written to Health in v1.
import Foundation
import Observation
import OSLog
import SwiftData

@MainActor
@Observable
final class TrainSyncService {
    static let shared = TrainSyncService()

    private(set) var isOnline = true
    private(set) var pendingCount = 0
    private(set) var isFlushing = false
    /// Ownerless workouts with work owed (`isQuarantined`). Sync details shows the count until the user claims them.
    private(set) var quarantinedCount = 0
    /// Workouts recovery queued again that wait for a custom exercise their owner's platform isn't known to have
    /// (`UploadAttempt.exerciseUnconfirmed`). Sync details shows the count. Only the binding in use's, as its read scope
    /// admits: the count is kept with the owner and scope it was made for (`refreshCount`), and reads 0 once either has
    /// changed, before the refresh after an account change or the Demo data switch runs (Codex on #164, privacy).
    var exerciseHeldCount: Int {
        exerciseHeld.owner == owner() && exerciseHeld.scope == store.readScope() ? exerciseHeld.count : 0
    }
    private struct HeldCount: Equatable {
        var count = 0
        var owner: String?
        var scope: TrainStore.ReadScope = .nothing
    }
    private var exerciseHeld = HeldCount()
    /// Moves whenever an op, a refusal or a backoff changes (`refreshCount`, the one place), so a view that asks
    /// `state(of:)` draws again. Not state: that's derived.
    private var outboxRevision = 0
    /// Edits per session (`enqueuePut`), in memory: a refusal of a `PUT` sent before the latest edit answered an older
    /// document, so it isn't kept (ADR 0022 §4).
    private var putEdits: [UUID: Int] = [:]
    /// When an attempt happened and when an op may go again.
    private let clock: AppClock
    private struct Backoff {
        let failures: Int
        /// When it may go, for what's shown and the timer.
        let due: Date
        /// The same on `clock.uptime()`: setting the clock back doesn't stretch a backoff (`drain` holds while both say so).
        let deadline: Duration
        let attempt: UploadAttempt?
        var readFailures = 0
        // The queue can reuse a seq after an op is deleted.
        let opID: PersistentIdentifier

        /// When it may go, as the clock reads now: `due`, or sooner once `deadline` comes first (the clock was set back,
        /// and `drain` lets it go when either is past), so the timer doesn't sleep out the step back (Copilot on #164).
        /// Within a second of `due` it's `due`: a timer already set for it keeps its turn.
        func goesAt(now: Date, uptime: Duration) -> Date {
            let byUptime = now.addingTimeInterval((deadline - uptime).timeInterval)
            return byUptime < due.addingTimeInterval(-1) ? byUptime : due
        }
    }
    @ObservationIgnored private var backoffs: [Int: Backoff] = [:]
    @ObservationIgnored private var retryTimer: (due: Date, task: Task<Void, Never>)?
    @ObservationIgnored var random: (ClosedRange<Double>) -> Double = { .random(in: $0) }
    /// One binding's server hold. Within a launch its end is `deadline` on `clock.uptime()`, so setting the clock back or
    /// forward doesn't move it; `setAt` and `until` (wall time) are what's stored for the next launch.
    private struct ServerHold: Equatable {
        let setAt: Date
        let until: Date
        let deadline: Duration
    }
    /// What the platform said to wait for, per binding (`holdKey`): a `Retry-After`, and every `429` (its backoff). Nothing
    /// of that binding's goes before it, an edit or Retry included; other bindings' ops aren't held. Kept in `defaults`
    /// (`serverHoldsKey`: binding → [set at, until], dates only), so a relaunch honours what's left of it. Account changes
    /// drop the bindings that ended, the end of the demo drops demo's (Codex round 1 on #164, findings 4 and S1).
    @ObservationIgnored private var serverHolds: [String: ServerHold] = [:]
    nonisolated static let serverHoldsKey = "train.serverHolds"
    /// The longest a server hold is kept: a `Retry-After` beyond it waits this long at most, and a stored one with more
    /// left (the clock was set back) goes at launch.
    static let maxServerHold: TimeInterval = 24 * 3_600
    /// After a transport failure while the path is up (a timeout, a reset): no path change will come to start the replay
    /// again, so it goes on the app clock, 30 s · 2 min · 10 min · 1 h (`RetrySchedule`). Any answer clears it; it holds no
    /// op back (Codex round 1 on #164, finding 5).
    @ObservationIgnored private var transportRetry: (failures: Int, due: Date)?
    /// Each binding's exercise list as the platform answered it this launch (`exercisesListed`): id → archived. The only
    /// evidence of whether a custom exercise is on that binding's platform (`exerciseNeeds`): read with
    /// `include_archived=true` (`APIClient.exercises`), so an id it lacks is missing there and one it lists archived is
    /// there. In memory: this launch's.
    @ObservationIgnored private var listedExercises: [String: [UUID: Bool]] = [:]

    /// When the outbox tries again by itself: the earliest op backing off, the binding's server hold, or the next try
    /// after a transport failure.
    var retryAt: Date? {
        let now = clock.now(), uptime = clock.uptime()
        let dues = backoffs.values.map { $0.goesAt(now: now, uptime: uptime) }
            + [serverHold(for: owner()), transportRetry?.due].compactMap { $0 }
        return dues.filter { $0 > now }.min()
    }
    /// The latest completion the server answered, for the summary sheet.
    private(set) var lastCompletion: TrainSession?
    /// The last replay's data writes waited at this gate (consent, invite, the policy not known); they
    /// stay queued, in order (ADR 0008). Nil when they went, or none waited.
    private(set) var heldAt: UploadGate?
    /// Training logs (sessions, sets, body weight) are health data: every op asks this for its kind before it goes,
    /// and waits, never dropped (`OnboardingCoordinator.uploadGate(for: .train, write:)`, wired by ScreenModels). A
    /// `delete` asks for `.erasure`, which goes without a current consent. **Closed until the app connects it**;
    /// tests open it explicitly. Plan writes also ask it. Reads do not.
    @ObservationIgnored var gate: @MainActor (UploadWrite) -> UploadGate? = { _ in .gate(.consentRequired) }
    /// Asks for the policy in force before a `PUT` waits for `policyUnknown` (`ConsentState.revalidate`).
    @ObservationIgnored var revalidatePolicy: (@MainActor () async throws -> Void)?
    /// `PendingTrainOp.account` for demo data's ops.
    nonisolated static let demoOwner = "demo"
    /// Whose ops the client in use now sends (`remote`): the signed-in account's ID, `demoOwner` with demo data,
    /// nil signed out. Read in the same main-actor step as `remote`, so an op only ever goes through its own
    /// binding's client.
    private let owner: @MainActor () -> String?

    let store: TrainStore
    private let remoteProvider: () -> TrainDataSource
    private let debounce: Duration
    private var debounceTask: Task<Void, Never>?
    /// The replay in flight. It belongs to this service, not to whoever asked: a new set or Finish
    /// cancels the 2 s wait, never a request in flight.
    private var replay: Task<Void, Never>?
    /// The running replay's identity: only it clears `replay` when it ends (not one an account
    /// change or a wipe left behind).
    private var replayID: UUID?
    /// The op being sent right now; a change meanwhile queues a fresh `put`.
    private var inFlightSeq: Int?
    /// Tracks an erasure that only this in-flight PUT could make necessary.
    @ObservationIgnored private var newPutAttempt: (id: UUID, account: String, generation: Generation, erasure: PendingTrainOp?)?
    /// Sessions whose uploads wait: a replace's undo window is open, so a quick Undo never reaches the server
    /// (ADR 0009, `SessionController.replace`). Their ops stay queued, in order; other sessions' go.
    private var holds: Set<UUID> = []
    private var flushAgain = false
    /// Which account (`accountChanged()`) and which store contents (`TrainStore.wipe()`) a replay works
    /// for: an answer that arrives after either moved is dropped. The wipe moves it at once, in the
    /// sign-out itself, before the app's account-change handler runs.
    struct Generation: Equatable {
        let account: Int
        let store: Int
    }

    private var accountCount = 0
    var generation: Generation { Generation(account: accountCount, store: store.epoch.current) }

    /// Whose requests go now: the generation and the binding (`owner`). A caller that waits between reading its client
    /// and sending (a plan save waiting for its exercises) compares this before and after, so nothing read for one
    /// account or for demo goes as another's.
    struct Binding: Equatable {
        let generation: Generation
        let owner: String?
    }

    var binding: Binding { Binding(generation: generation, owner: owner()) }

    /// D338. Check again after token lookup and attestation, including retries and conflict rounds.
    /// The outbox retains interrupted writes. A plan editor can retry from the same draft.
    func withWrite<T>(_ write: UploadWrite, for expected: Binding, _ operation: () async throws -> T) async throws -> T {
        guard write == .data else { return try await operation() }
        guard expected.owner != nil, binding == expected, gate(.data) == nil else { throw CancellationError() }
        let check: @Sendable () async throws -> Void = { @MainActor [weak self] in
            guard let self, self.binding == expected, self.gate(.data) == nil else { throw CancellationError() }
        }
        return try await APIClient.$trainWriteCheck.withValue(check) { try await operation() }
    }

    /// Finish waits this long for the replay, then says "will sync" (the replay goes on).
    private let finishWait: Duration
    /// Off in tests: they drive "offline" through the stub URLProtocol instead.
    private let monitorsNetwork: Bool
    private let connectivity: ConnectivityMonitor

    /// Conflict rounds per upload before the session is refused (O2).
    static let maxConflictRounds = 3

    /// What a `409` after the last merge round means (Details shows the request ID with it).
    static var conflictMessage: String {
        String(localized: "This workout changed on another device. Open it again to sync.")
    }

    /// The sessions started while the binding was demo's (`sessionStarting`), by id: what ending the demo discards
    /// (ADR 0019). Ids only, never a title, a time or a health value; pruned against the store. Kept in `defaults`;
    /// this copy is what's read, and it's observable (Profile's VoiceOver hint follows it with no fetch per render).
    private(set) var demoSessionIDs: [UUID] = []
    private let defaults: UserDefaults
    nonisolated static let demoSessionsKey = "train.demoSessions"
    /// Set once the first launch with the list has seeded it (`seedDemoSessions`), whatever it found.
    nonisolated static let demoSessionsSeededKey = "train.demoSessionsSeeded"
    /// Reads the store's sessions for the demo's list and orphan recovery; tests make it throw.
    @ObservationIgnored var fetchSessions: @MainActor (TrainStore, FetchDescriptor<LocalSession>) throws -> [LocalSession]
        = { try $0.context.fetch($1) }

    /// `owner` goes with `remote`. The live source follows the live binding. An injected source without an owner
    /// uses the unbound account queue.
    init(store: TrainStore? = nil, remote: (() -> TrainDataSource)? = nil, owner: (@MainActor () -> String?)? = nil,
         debounce: Duration = .seconds(2), finishWait: Duration = .seconds(10), monitorsNetwork: Bool = true,
         connectivity: ConnectivityMonitor? = nil, defaults: UserDefaults = .standard, clock: AppClock = SystemClock()) {
        self.defaults = defaults
        self.clock = clock
        demoSessionIDs = (defaults.stringArray(forKey: Self.demoSessionsKey) ?? []).compactMap(UUID.init(uuidString:))
        // What's left of the platform's holds, on this launch's uptime. One that ended goes, and so does one the clock was
        // set back past (set "later" than now, or more left than the longest hold).
        let now = clock.now(), uptime = clock.uptime()
        let stored = (defaults.dictionary(forKey: Self.serverHoldsKey) as? [String: [Date]]) ?? [:]
        serverHolds = stored.compactMapValues { dates in
            guard dates.count == 2, dates[0] <= now, dates[1] > now,
                  dates[1].timeIntervalSince(now) <= Self.maxServerHold else { return nil }
            return ServerHold(setAt: dates[0], until: dates[1],
                              deadline: uptime + .seconds(dates[1].timeIntervalSince(now)))
        }
        self.connectivity = connectivity ?? .shared
        self.finishWait = finishWait
        self.store = store ?? .shared
        self.remoteProvider = remote ?? { TrainSource.current }
        if let owner {
            self.owner = owner
        } else if remote != nil {
            self.owner = { nil }
        } else {
            self.owner = {
                let env = AppEnvironment.live
                return env.isDemo ? Self.demoOwner : env.auth.accountID
            }
        }
        self.debounce = debounce
        self.monitorsNetwork = monitorsNetwork
        // By binding from the next step on: the default owner reads `AppEnvironment.live`, which `shared` mustn't
        // touch while it's being built (the live graph's sign-in wipe calls back into `shared`). An older build's sessions
        // are adopted or quarantined first, so the first count is already right.
        Task { [weak self] in
            self?.adoptLegacySessions()
            self?.refreshCount()
        }
        if monitorsNetwork { startMonitoring() }
    }

    private var remote: TrainDataSource { remoteProvider() }

    // MARK: changes

    /// The session's `PUT`s and completion wait (queued ones from earlier edits too) until `release`.
    func hold(_ sessionID: UUID) { holds.insert(sessionID) }

    /// The undo window is over (committed, undone or dropped). The caller queues the upload it wants, if any.
    func release(_ sessionID: UUID) { holds.remove(sessionID) }

    func isHeld(_ sessionID: UUID) -> Bool { holds.contains(sessionID) }

    /// After every set change: persist now, upload after a quiet 2 s. An edit clears a refusal (O2).
    func sessionChanged(_ s: LocalSession) {
        s.updatedAt = .now
        enqueuePut(for: s)
        scheduleFlush()
    }

    /// A direct caller only needs the confirmed result. The UI distinguishes a failed enqueue from an offline finish.
    /// `bodyweightKg` goes on the session too, as the platform's completion stores it: Retry queues a `complete` with
    /// it when the first one is in flight or gone (`requeue`).
    @discardableResult
    func finish(_ s: LocalSession, bodyweightKg: Double? = nil) async -> TrainSession? {
        guard queueFinish(s, bodyweightKg: bodyweightKg) else { return nil }
        return await replayFinish(id: s.id)
    }

    /// Keep the local commit synchronous. Only a durable finish may stop the workout or start an export.
    func queueFinish(_ s: LocalSession, bodyweightKg: Double?, removingEmptySets: Bool = false) -> Bool {
        // The last set edit and both ops must reach disk in one save. A rollback of a dirty
        // context would also lose that edit and any unrelated pending writes.
        let wasDirty = store.context.hasChanges
        let previous = (s.statusRaw, s.endedAt, s.updatedAt, s.bodyweightKg, s.pendingCompletion, s.restEndsAt, s.lastAttemptData, s.deletedSetIDs)
        var removed: [(LocalSessionExercise, LocalSet)] = []
        if removingEmptySets {
            for exercise in s.exercises {
                for set in exercise.sets where !set.isCompleted && set.reps == nil && set.weightKg == nil {
                    removed.append((exercise, set))
                    s.deletedSetIDs.append(set.id)
                    exercise.sets.removeAll { $0.id == set.id }
                    store.context.delete(set)
                }
            }
        }
        let now = clock.now()
        s.status = .completed
        s.endedAt = now
        s.updatedAt = now
        if let bodyweightKg { s.bodyweightKg = bodyweightKg }
        s.pendingCompletion = true
        s.restEndsAt = nil
        // A kill between two saves could leave a finished session with a PUT but no completion.
        guard enqueuePut(for: s, finishing: true, bodyweightKg: bodyweightKg) else {
            guard wasDirty else {
                store.rollBack()
                return false
            }
            (s.statusRaw, s.endedAt, s.updatedAt, s.bodyweightKg, s.pendingCompletion, s.restEndsAt, s.lastAttemptData, s.deletedSetIDs) = previous
            for (exercise, set) in removed {
                store.context.insert(set)
                set.exercise = exercise
            }
            return false
        }
        return true
    }

    /// The finish is already in the outbox. A missing reply now means "will sync".
    func replayFinish(id: UUID) async -> TrainSession? {
        debounceTask?.cancel()
        let generation = generation
        guard let replay = startReplay() else { return nil }      // offline: "will sync"
        // At most `finishWait` (a request can wait minutes for a network): then "will sync", and the
        // replay goes on; its answer still lands on the session.
        _ = await wait(for: replay, upTo: finishWait)
        // Another account meanwhile: this session isn't theirs (and may be wiped).
        guard generation == self.generation, let s = store.storedSession(id: id), !s.pendingCompletion else { return nil }
        return s.wire
    }

    /// Signed out or another account: the replay and the 2 s wait stop, and nothing of the previous
    /// account's shows (summary, error). An answer still in flight for it is dropped (`generation`).
    func accountChanged() {
        stopReplay()
        pendingCount = 0
        holds = []
        lastCompletion = nil
        putEdits = [:]
        listedExercises = [:]
        // As in `init`: a launch wipe calls this while `AppEnvironment.live` is being built, and the default owner reads it.
        Task { [weak self] in
            guard let self else { return }
            // The bindings that ended lose their holds; the one in use now keeps its own (a session restored at launch).
            let bound = owner()
            let key = holdKey(bound)
            setServerHolds(serverHolds.filter { $0.key == key })
            store.bindLegacyErasures(for: bound)
            refreshCount()
            requeueOrphans()
            // Codex r2 on #197, finding 2. A returning account can erase a discarded workout even if data writes wait.
            if let bound, store.pendingOps().contains(where: { $0.isAccountErasure && $0.account == bound }) {
                _ = startReplay()
            }
        }
    }

    /// The replay and the 2 s wait stop, and the generation moves: an answer in flight is dropped before it touches a
    /// row. The ops stay queued and go at the next trigger.
    private func stopReplay() {
        accountCount += 1
        debounceTask?.cancel()
        debounceTask = nil
        replay?.cancel()
        replay = nil
        replayID = nil
        isFlushing = false
        flushAgain = false
        inFlightSeq = nil
        newPutAttempt = nil
        retryTimer?.task.cancel()
        retryTimer = nil
        backoffs.removeAll()
        transportRetry = nil
    }

    // MARK: the platform's holds (Retry-After)

    /// A binding's key in `serverHolds`: the account's id, `demoOwner`, or "-" signed out.
    private func holdKey(_ owner: String?) -> String { owner ?? "-" }

    /// Until when the platform holds `owner`'s binding, on the wall clock as it reads now; nil when it doesn't (any more).
    /// Decided on uptime; shown as the date it was set for while the clock hasn't moved under it.
    private func serverHold(for owner: String?) -> Date? {
        guard let hold = serverHolds[holdKey(owner)] else { return nil }
        let left = hold.deadline - clock.uptime()
        guard left > .zero else { return nil }
        let until = clock.now().addingTimeInterval(left.timeInterval)
        return abs(until.timeIntervalSince(hold.until)) < 1 ? hold.until : until
    }

    /// The platform said to wait: `owner`'s binding waits until `until` (the later of this and a hold already there),
    /// at most `maxServerHold`.
    private func holdBinding(_ owner: String?, until: Date, now: Date) {
        let wait = min(until.timeIntervalSince(now), Self.maxServerHold)
        guard wait > 0 else { return }
        let uptime = clock.uptime(), deadline = uptime + .seconds(wait)
        let key = holdKey(owner)
        guard deadline > serverHolds[key]?.deadline ?? .zero else { return }
        var holds = serverHolds.filter { $0.value.deadline > uptime }
        holds[key] = ServerHold(setAt: now, until: now.addingTimeInterval(wait), deadline: deadline)
        setServerHolds(holds)
    }

    private func setServerHolds(_ holds: [String: ServerHold]) {
        guard holds != serverHolds else { return }
        serverHolds = holds
        if holds.isEmpty {
            defaults.removeObject(forKey: Self.serverHoldsKey)
        } else {
            defaults.set(holds.mapValues { [$0.setAt, $0.until] }, forKey: Self.serverHoldsKey)
        }
    }

    // MARK: the demo's sessions (ADR 0019)

    private func setDemoSessionIDs(_ ids: [UUID]) {
        guard ids != demoSessionIDs else { return }
        demoSessionIDs = ids
        if ids.isEmpty {
            defaults.removeObject(forKey: Self.demoSessionsKey)
        } else {
            defaults.set(ids.map(\.uuidString), forKey: Self.demoSessionsKey)
        }
    }

    /// Capture the owner before the session's row is made. List demo ids first so a kill can't leave a saved demo
    /// session unlisted. The next discard prunes ids without a row.
    func sessionStarting(_ id: UUID) -> String? {
        let owner = owner()
        if owner == Self.demoOwner, !demoSessionIDs.contains(id) {
            setDemoSessionIDs(demoSessionIDs + [id])
        }
        return owner
    }

    /// Whether any session is on the list (the launch sweep asks before it fetches anything; Profile's hint).
    var hasDemoSessions: Bool { !demoSessionIDs.isEmpty }

    /// Whose session it is, from positive evidence only: the owner on record (`LocalSession.owner`, written when it
    /// started, or by an adoption or a claim), else the demo list. Nil: an older build's session that nothing vouches for.
    /// Where a copy went (`uploadedTo`) is never its owner: an older build sent an account's workout through demo's
    /// binding while Demo data was on (RFT-124, Codex round 1).
    func owner(of s: LocalSession) -> String? {
        s.owner ?? (demoSessionIDs.contains(s.id) ? Self.demoOwner : nil)
    }

    /// Both the op and its session must belong to this binding (review R15). A session's `PUT` and completion go only
    /// through its owner's binding: a quarantined one through none. A DELETE uses its own account.
    private func queues(_ op: PendingTrainOp, for binding: String?,
                        session: @autoclosure () throws -> LocalSession?) rethrows -> Bool {
        guard Self.belongs(op, to: binding) else { return false }
        switch op.kind {
        case .put?, .complete?:
            guard let s = try session() else { return true }
            guard let sessionOwner = owner(of: s) else { return false }
            return sessionOwner == binding
        case .delete?, .exercise?, nil:
            return true
        }
    }

    // MARK: an older build's sessions (RFT-124)

    /// Workouts with no owner on record and work owed. Parked workouts only come back when their account signs in again.
    private func legacySessions(in queue: [PendingTrainOp]) -> [LocalSession] {
        var seen = Set<UUID>(), found: [LocalSession] = []
        for op in queue where op.writesSession {
            guard seen.insert(op.sessionId).inserted, let s = store.storedSession(id: op.sessionId),
                  s.owner == nil, s.parkedFor == nil else { continue }
            found.append(s)
        }
        let owed = FetchDescriptor<LocalSession>(
            predicate: #Predicate { $0.owner == nil && $0.parkedFor == nil && $0.pendingCompletion == true })
        for s in (try? store.context.fetch(owed)) ?? [] where seen.insert(s.id).inserted {
            found.append(s)
        }
        return found
    }

    /// Codex r2 on #197, finding 1. Ownerless workouts with work owed wait for a claim so they have a binding to send to.
    private func isQuarantined(_ s: LocalSession, in queue: [PendingTrainOp]) -> Bool {
        guard owner(of: s) == nil, s.parkedFor == nil else { return false }
        return s.pendingCompletion || queue.contains { $0.sessionId == s.id && $0.writesSession }
    }

    /// An op Demo data off keeps although it's tagged demo's: a quarantined session's `PUT` or completion (an older build
    /// tagged an account workout's ops so while Demo data was on).
    private func isQuarantinedWrite(_ op: PendingTrainOp, in queue: [PendingTrainOp]) -> Bool {
        guard op.writesSession, let s = store.storedSession(id: op.sessionId) else { return false }
        return isQuarantined(s, in: queue)
    }

    /// The account a quarantined session may be claimed for: the one bound now; never demo's binding, never nobody.
    private var claimant: String? {
        guard let owner = owner(), owner != Self.demoOwner else { return nil }
        return owner
    }

    /// Whether `claimUnownedSessions` can do anything now (Sync details shows its button only then).
    var canClaimUnownedSessions: Bool { claimant != nil }

    /// An older build's sessions (`legacySessions`) on the demo list: adopted by demo (`adopt`). Nothing else is evidence
    /// enough to send one anywhere, a match in the account's session list (`train.sessions`) included: a build before P1b
    /// could upload a demo workout's partial copy to the account and queue its later writes for demo, so the account
    /// listing it says only that a copy went there (RFT-124, Codex round 2). The rest stay quarantined until the user
    /// claims them (`claimUnownedSessions`). Runs at launch, at the start of every replay pass, and before the demo's ops
    /// or sessions go.
    @discardableResult
    private func adoptLegacySessions() -> Bool {
        let listed = legacySessions(in: store.pendingOps()).filter { demoSessionIDs.contains($0.id) }
        guard !listed.isEmpty else { return false }
        adopt(listed.map { (session: $0, owner: Self.demoOwner) })
        return true
    }

    /// Sync details' "Send to my account": the user vouches that the quarantined workouts are the signed-in account's
    /// (the positive evidence nothing on this phone has). Only with an account bound, never demo's binding or nobody:
    /// then nothing changes. Each is adopted for the account (`adopt`), then the queue goes.
    func claimUnownedSessions() async {
        guard let account = claimant else { return }
        // Chosen before any is adopted: an adoption deletes ops this queue holds.
        let queue = store.pendingOps()
        let unowned = legacySessions(in: queue).filter { isQuarantined($0, in: queue) }
        // The user asked, as with Retry: the custom exercises the account's list doesn't show unarchived go ahead.
        if !unowned.isEmpty { adopt(unowned.map { ($0, account) }, userAsked: true) }
        refreshCount()
        await flush()
    }

    /// Older build's sessions adopted, each by its owner: written on it, and queued afresh for it (`recover`), all in one
    /// save (the owner, the old ops' removal and the whole new queue land together or not at all: RFT-124, Codex round 4).
    /// `userAsked`: a claim, not the demo list. Logs the count per side, never ids.
    private func adopt(_ adopted: [(session: LocalSession, owner: String)], userAsked: Bool = false) {
        for (s, owner) in adopted { s.owner = owner }
        recover(adopted, userAsked: userAsked, resolvingLegacyWrites: true)
        let demo = adopted.filter { $0.owner == Self.demoOwner }.count
        TrainStore.log.notice("Train: earlier build's sessions adopted: \(demo, privacy: .public) demo, \(adopted.count - demo, privacy: .public) account")
    }

    /// Recovery (O1b, an adoption, a claim): each session queued afresh for its owner (`requeue`), in one save. On its own
    /// (O1b, the demo list) its custom exercises are re-created for an account only when known missing there
    /// (`exerciseNeeds`): `POST /v1/exercises` upserts by id and un-archives (API_REQUESTS T12), and there's no
    /// create-if-absent call, so a `POST` could bring back one the user archived or edited elsewhere. One the list has,
    /// archived included, is there: never posted. One not known either way (no list read) holds the session
    /// (`UploadAttempt.exerciseUnconfirmed`) until a list read settles it, or Retry. `userAsked` (a claim, "Send to my
    /// account"): the user asked, as with Retry, so those go ahead too and
    /// nothing is held. The demo's platform is in memory and starts over with every launch and every demo, so what it may
    /// lack is queued for it, ahead, as before (Codex rounds 1 and 2 on #164, findings 3 and B1).
    @discardableResult
    private func recover(_ recovered: [(session: LocalSession, owner: String)], userAsked: Bool = false,
                         resolvingLegacyWrites: Bool = false) -> Bool {
        let queue = store.pendingOps()
        var posts: [TrainStore.QueuedOp] = []
        for (s, owner) in recovered {
            let needs = exerciseNeeds(of: s, for: owner, in: queue)
            let postsAll = userAsked || owner == Self.demoOwner
            let post = postsAll ? needs.post + needs.hold : needs.post
            for id in post where !posts.contains(where: { $0.subject == id && $0.account == owner }) {
                posts.append(TrainStore.QueuedOp(kind: .exercise, subject: id, account: owner))
            }
            if !postsAll, !needs.hold.isEmpty, s.lastAttempt?.isRefusal != true {
                s.lastAttempt = .exerciseUnconfirmed(at: clock.now())
            }
        }
        return requeue(recovered, ahead: posts, in: queue, resolvingLegacyWrites: resolvingLegacyWrites)
    }

    /// What `owner`'s platform needs for the custom exercises `s` uses that none of `owner`'s `exercise` ops is queued for
    /// (a row not cached isn't known to be custom; the catalog's are listed). `post`: missing from `owner`'s exercise list
    /// read this launch (`exercisesListed`, read with `include_archived=true`, so it lists archived ones too): it isn't
    /// there. `hold`: every one while no list was read this launch. One the list has, archived or not, is there and needs
    /// nothing: a session may name an archived exercise, and a `POST` of its id would un-archive it and overwrite the
    /// user's edits (API.md, `POST /v1/exercises`), so it's never re-posted.
    private func exerciseNeeds(of s: LocalSession, for owner: String,
                               in queue: [PendingTrainOp]) -> (post: [UUID], hold: [UUID]) {
        let listed = listedExercises[owner]
        var post: [UUID] = [], hold: [UUID] = []
        for id in Set(s.exercises.map(\.exerciseId)).sorted(by: { $0.uuidString < $1.uuidString }) {
            guard store.exercise(id: id)?.isCustom == true,
                  !queue.contains(where: { $0.kind == .exercise && $0.sessionId == id && Self.belongs($0, to: owner) })
            else { continue }
            // No list read: hold. Read without it: missing there. Listed, archived or not: there, nothing.
            switch listed.map({ $0[id] != nil }) {
            case .none: hold.append(id)
            case .some(false): post.append(id)
            case .some(true): break
            }
        }
        return (post, hold)
    }

    /// Each session's upload queued afresh for its owner, with `ahead` (custom exercises' `POST`s) ahead of every op, in one
    /// save (`TrainStore.rewriteQueue`: a kill can't leave the old ops deleted and the new ones missing). Its `PUT`s and
    /// completions queued for any binding go (not one in flight: it answers on its own): another binding's never go
    /// through this one and would hold its later ops up. Then a `PUT` of the session as it is now and, when a completion
    /// was queued or one is still owed, a completion with the body weight the last one had (else Finish's). Never a
    /// completion without that `PUT` ahead: an older build's queue may hold one whose `PUT` was dropped or carried an
    /// older revision, and its answer is the platform's copy as that `PUT` left it (Codex round 1 on #164, finding 2).
    @discardableResult
    private func requeue(_ sessions: [(session: LocalSession, owner: String)], ahead: [TrainStore.QueuedOp] = [],
                         in queue: [PendingTrainOp], resolvingLegacyWrites: Bool = false) -> Bool {
        var old: [PendingTrainOp] = [], behind: [TrainStore.QueuedOp] = []
        for (s, owner) in sessions {
            let mine = queue.filter {
                $0.sessionId == s.id && $0.writesSession && $0.seq != inFlightSeq
            }
            s.preserveLegacyWrites(in: mine, resolvedBy: resolvingLegacyWrites ? owner : nil)
            let lastComplete = mine.last { $0.kind == .complete }
            old += mine
            behind.append(TrainStore.QueuedOp(kind: .put, subject: s.id, account: owner))
            if lastComplete != nil || s.pendingCompletion {
                behind.append(TrainStore.QueuedOp(kind: .complete, subject: s.id,
                                                  bodyweightKg: lastComplete?.bodyweightKg ?? s.bodyweightKg, account: owner))
            }
        }
        return store.rewriteQueue(dropping: old, ahead: ahead, behind: behind)
    }

    /// The binding's exercise list as the platform answered it (`TrainLibrary.refresh`), for recovery's evidence: an answer
    /// for a binding that's over is dropped. A workout recovery held for a custom exercise (`exerciseUnconfirmed`) goes once
    /// this list settles every one: there (archived or not), or missing (then its `POST` is queued ahead, in the same
    /// save).
    func exercisesListed(_ list: [Exercise], by binding: Binding) {
        guard binding == self.binding, let owner = binding.owner else { return }
        listedExercises[owner] = Dictionary(list.map { ($0.id, $0.archived) }, uniquingKeysWith: { $0 && $1 })
        let queue = store.pendingOps()
        var released = 0, posts: [TrainStore.QueuedOp] = []
        for s in exerciseHeldSessions() where self.owner(of: s) == owner {
            let needs = exerciseNeeds(of: s, for: owner, in: queue)
            guard needs.hold.isEmpty else { continue }
            for id in needs.post where !posts.contains(where: { $0.subject == id }) {
                posts.append(TrainStore.QueuedOp(kind: .exercise, subject: id, account: owner))
            }
            s.lastAttemptData = nil
            released += 1
        }
        guard released > 0 else { return }
        store.rewriteQueue(dropping: [], ahead: posts)
        TrainStore.log.notice("Train workouts released, their exercises listed: \(released, privacy: .public)")
        refreshCount()
        _ = startReplay()
    }

    /// The sessions recovery holds for a custom exercise (`UploadAttempt.exerciseUnconfirmed`).
    private func exerciseHeldSessions() -> [LocalSession] {
        let marked = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.lastAttemptData != nil && $0.parkedFor == nil })
        return ((try? store.context.fetch(marked)) ?? []).filter { $0.lastAttempt?.isExerciseUnconfirmed == true }
    }

    /// The first launch of a build with the list, once (`demoSessionsSeededKey`). Workouts logged in the demo before it
    /// aren't on the list. With nobody signed in (`signedIn` also counts an account `auth.lastUserID` still names) the
    /// store holds no account's Train rows: sign-out and expiry wipe Train, and a failed wipe keeps the account's id. So
    /// every stored session is the demo's, Demo data on or not, and goes on the list; with Demo data off the same
    /// launch's sweep discards them without asking (ADR 0019's leftovers). Signed in, the account's are there too and
    /// can't be told apart: nothing is added (STATUS, Known issues). Done once whatever it found.
    ///
    /// That holds only while the defaults can be read: before the first unlock `auth.lastUserID` reads nil, and the
    /// Keychain session may be unreadable too, so "nobody signed in" could be an account whose rows are stored. Without
    /// protected data, or with memory in place of the store's file (what's in the file is out of reach), or a store that
    /// can't be read, nothing is seeded and the flag isn't set: a later launch decides (review R13).
    func seedDemoSessions(signedIn: Bool, protectedDataAvailable: Bool) {
        guard protectedDataAvailable, !store.lostItsFile, !defaults.bool(forKey: Self.demoSessionsSeededKey) else {
            return
        }
        if !signedIn {
            // Not what a session expiry parked: that's an account's (`TrainStore.wipe`).
            let unparked = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.parkedFor == nil })
            guard let stored = try? fetchSessions(store, unparked) else { return }
            let ids = demoSessionIDs
            setDemoSessionIDs(ids + stored.map(\.id).filter { !ids.contains($0) })
        }
        defaults.set(true, forKey: Self.demoSessionsSeededKey)
    }

    /// The sessions on the list that the store has, in progress or finished: the list is never trusted on its own.
    /// Nothing is fetched while it's empty. Throws when the store can't be read (the discard then changes nothing).
    func fetchDemoSessions() throws -> [LocalSession] {
        let ids = demoSessionIDs
        guard !ids.isEmpty else { return [] }
        return try fetchSessions(store, FetchDescriptor<LocalSession>(predicate: #Predicate { ids.contains($0.id) }))
    }

    /// The demo ends (`TrainCoordinator.discardDemoWorkouts`, which fetched `sessions` and closed what showed them, and
    /// then takes the ids out of Train's library caches): they go, with their ops, and nothing is sent, not even a
    /// `DELETE` (their only other copy was on the demo's in-memory platform, which `AppState.reset` starts over). The
    /// replay stops first, so a demo answer in flight never touches a deleted row. Then the list keeps only the ids a
    /// fresh context on the store still finds: the file decides, not the main context, so a delete the store refused is
    /// tried again at the next launch. A store in memory in place of its file only drops what it deleted: those rows were
    /// made in this process, and what it doesn't find may still be in the file.
    func discardDemoSessions(_ sessions: [LocalSession]) {
        let ids = demoSessionIDs
        guard !ids.isEmpty else { return }
        // An older build's sessions on the demo list first.
        adoptLegacySessions()
        stopReplay()
        store.bindLegacyErasures(for: owner())
        setServerHolds(serverHolds.filter { $0.key != Self.demoOwner })
        listedExercises[Self.demoOwner] = nil
        let listed = Set(ids)
        let gone = Set(sessions.map(\.id)).intersection(listed)
        // One by one, so ops only inserted are found too (a batch delete skips them).
        for op in store.pendingOps() where gone.contains(op.sessionId) && !op.isAccountErasure { store.context.delete(op) }
        for session in sessions where gone.contains(session.id) {
            // Read now: reading either list on a deleted row is a fatal error unless it was resolved before the delete.
            _ = (session.deletedSetIDs, session.deletedExerciseIDs)
            // Cascades to its exercises and sets.
            store.context.delete(session)
        }
        holds.subtract(gone)
        if let id = lastCompletion?.id, listed.contains(id) { lastCompletion = nil }
        store.save()
        if store.lostItsFile {
            setDemoSessionIDs(ids.filter { !gone.contains($0) })
        } else {
            let fresh = ModelContext(store.container)
            let kept = (try? fresh.fetch(FetchDescriptor<LocalSession>(predicate: #Predicate { ids.contains($0.id) })))
                .map { Set($0.map(\.id)) } ?? listed
            setDemoSessionIDs(ids.filter { kept.contains($0) })
        }
        refreshCount()
    }

    /// Discard queues a `DELETE` for each binding that may hold a copy. Replay waits for any active `PUT` to finish
    /// before sending the erasures.
    ///
    /// An unbound legacy write could have reached the workout's owner. Discard waits for a claim when a possible
    /// server copy has no known account.
    ///
    /// One save: the session's writes go, its erasures are queued and the session is deleted together, so no kill in
    /// between leaves the copy on the server with nothing to delete it. Only once that save is accepted is it discarded:
    /// the workout closes and the replay runs. A refused save is rolled back (`notSaved`): the workout stays as it was,
    /// its ops queued and no `DELETE`, and the user can try again (RFT-124, residual risk 2).
    @discardableResult
    func discard(_ s: LocalSession) -> DiscardOutcome {
        let id = s.id
        guard let queue = try? store.fetchPendingOps() else { return .notSaved }
        let legacy = s.legacyWriteEvidence(in: queue)
        let sessionOwner = owner(of: s)
        let unknownUpload = s.uploaded && s.uploadedTo == nil && s.putTarget == nil && sessionOwner == nil
        let unknownLegacy = sessionOwner == nil && legacy.unbound
        if unknownUpload || unknownLegacy {
            TrainStore.log.notice("Train: a discard is blocked; nothing says whose the server copy is")
            if !queue.contains(where: { $0.sessionId == id && $0.writesSession }) { enqueuePut(for: s) }
            return .blocked
        }
        var targets = legacy.accounts.union(s.earlierPuts.targets)
        // The owner only stands in for an upload nothing recorded the target of: a recorded `uploadedTo` is where it went.
        let unrecordedUpload = s.uploaded && s.uploadedTo == nil ? sessionOwner : nil
        targets.formUnion([s.uploadedTo, unrecordedUpload].compactMap { $0 })
        if legacy.unbound, let sessionOwner, sessionOwner != Self.demoOwner { targets.insert(sessionOwner) }
        let currentPutOnly = s.putTarget.flatMap { targets.contains($0) ? nil : $0 }
        if let target = s.putTarget { targets.insert(target) }
        let erasures = queue.filter { $0.sessionId == id && $0.kind == .delete }
        var existing = Set(erasures.compactMap(\.account))
        // What's pending first, so a refusal below rolls back only the discard: Train's one context would otherwise take
        // an earlier unsaved change (a finish, its op) back with it.
        guard store.save() else { return .notSaved }
        // The marker must reach disk before a discard can leave a DELETE as the only record of the erasure owed.
        let needsMarker = erasures.contains(where: \.isAccountErasure) || targets.contains { $0 != Self.demoOwner }
        if needsMarker, !store.markParkedWork() { return .notSaved }
        let next = (queue.last?.seq ?? 0) + 1
        // One by one, so ops only inserted are found too. Its own `put` and `complete` go: sent after the delete,
        // they'd bring the session back.
        for op in queue where op.sessionId == id && op.kind != .delete {
            store.context.delete(op)
        }
        if let target = s.legacyErasureAccount {
            for op in erasures where op.canBindErasure {
                if existing.insert(target).inserted { op.account = target } else { store.context.delete(op) }
            }
        }
        var attemptErasure: PendingTrainOp?
        for (offset, target) in targets.subtracting(existing).sorted().enumerated() {
            let op = PendingTrainOp(seq: next + offset, kind: .delete, sessionId: id, account: target)
            store.context.insert(op)
            if target == currentPutOnly { attemptErasure = op }
        }
        store.context.delete(s)
        guard store.save() else {
            // Nothing of it reached the file, and nothing else was pending: the session and its ops come back as they were.
            store.rollBack()
            if needsMarker { store.clearParkedMarkerIfEmpty() }
            TrainStore.log.error("Train: a discard wasn't saved; the workout stays")
            return .notSaved
        }
        if let attemptErasure, newPutAttempt?.id == id, newPutAttempt?.account == currentPutOnly,
           newPutAttempt?.generation == generation {
            newPutAttempt?.erasure = attemptErasure
        }
        refreshCount()
        Task { await flush() }
        return .discarded
    }

    /// What `discard` did.
    enum DiscardOutcome: Equatable {
        case discarded
        /// Nothing says whose the server copy is: its `PUT` is queued, quarantined, to claim first.
        case blocked
        /// The store refused the save: nothing changed, try again.
        case notSaved
    }

    /// Demo data on or off (RyftApp): the count and replay follow the binding in use. Off, demo's ops go: they could only
    /// reach the in-memory platform, which is gone with it. First an older build's sessions on the demo list are adopted
    /// by demo. A quarantined session's ops stay even when they're tagged demo's: nobody can tell they are. One by one,
    /// so ops only inserted are found too.
    func demoModeChanged(_ on: Bool) {
        adoptLegacySessions()
        if !on {
            // The demo's platform starts over with it: its hold and its exercise list go too.
            setServerHolds(serverHolds.filter { $0.key != Self.demoOwner })
            listedExercises[Self.demoOwner] = nil
            let queue = store.pendingOps()
            let demos = queue.filter { $0.account == Self.demoOwner && !isQuarantinedWrite($0, in: queue) }
            for op in demos { store.context.delete(op) }
            store.save()
        }
        refreshCount()
        _ = startReplay()
    }

    /// O1b: a finished workout whose ops an earlier build dropped (or an older build installed over this one) reads
    /// "Will sync" forever. At launch, after the store step, and after each account change, every completed session
    /// still to be completed with no op of any binding, no refusal and no undo window open is queued again (`recover`):
    /// `PUT`, then `complete` with Finish's body weight, in one save. Only a session whose owner is known (`owner(of:)`:
    /// on record, or the demo list) and is the binding in use, for that owner. One with no known owner is an older
    /// build's (RFT-124): adopted on positive evidence, else quarantined (`adoptLegacySessions`), never queued here; where
    /// its copy went (`uploadedTo`) says nothing (Codex round 1 on #164, finding 1). Never a parked one: only `unpark`
    /// queues those, when their account is back (RFT-124). Idempotent (the first pass leaves ops); a store in memory in
    /// place of its file is left alone. Logs the count, never ids.
    func requeueOrphans() {
        guard !store.lostItsFile, let owner = owner() else { return }
        let descriptor = FetchDescriptor<LocalSession>(
            predicate: #Predicate { $0.pendingCompletion == true && $0.parkedFor == nil },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        guard let sessions = try? fetchSessions(store, descriptor), !sessions.isEmpty,
              let queue = try? store.context.fetch(FetchDescriptor<PendingTrainOp>()) else { return }
        let subjects = Set(queue.map(\.sessionId))
        let orphans = sessions.filter {
            $0.status == .completed && $0.pendingCompletion && !subjects.contains($0.id)
                && $0.lastAttempt?.isRefusal != true && !holds.contains($0.id)
                // Never another binding's workout, and never one nothing vouches for.
                && self.owner(of: $0) == owner
        }
        guard !orphans.isEmpty else { return }
        recover(orphans.map { ($0, owner) })
        TrainStore.log.notice("Train workouts requeued: \(orphans.count, privacy: .public)")
        refreshCount()
        _ = startReplay()
    }

    // MARK: custom exercises (O1)

    /// A custom exercise made here (`TrainLibrary.createExercise`): cached, so it can be logged at once, offline too,
    /// and its `POST /v1/exercises` queued ahead of every op; then the queue goes. A session that uses it doesn't go
    /// while the op is queued or refused (the platform would refuse its `PUT`). The op sends the cached row as it is
    /// when it goes, and the answer replaces the row; a resend updates the same id (API.md). It's no data write (ADR 0008
    /// §1), so no gate holds it, but it's bound to its account like every op. One op per exercise and binding: creating
    /// it again clears a refusal (ADR 0022 §7). Returns the replay to wait for (nil offline).
    ///
    /// `sessionID`: the workout it's made for (the session's add and replace sheets). Its op is that session's owner's,
    /// not the binding's: an account's workout with Demo data switched on mid-workout needs the exercise on the account's
    /// platform, ahead of its `PUT`. Without one (the plan builder, the import) it's the binding's. For a quarantined
    /// session (no known owner) it's only cached: its name goes nowhere until the session is adopted or claimed, which
    /// queues it for demo's binding, and for an account holds the session until the account's exercise list has it, or
    /// Retry (`recover`).
    ///
    /// The one rule for a call that names a session (RFT-124, Codex round 5): it's bound to *that session's* account,
    /// never the binding's. When the session is gone or parked (`store.storedSession(id:)` finds no parked row) — the form's
    /// async save landed after the account's expiry parked or removed the workout — the save is dropped before anything
    /// is cached or queued: A's draft must not reach B's library, nor an unbound op B's replay would accept. Only a call
    /// with no session falls back to the binding. The library caches nothing of its own (`TrainLibrary.createExercise`).
    ///
    /// And the rule for a call with no session (RFT-124, Codex round 6): every new exercise op carries an explicit owner,
    /// an account or demo, never nil. `openedAs`: the binding the form captured when it opened (the plan builder); when
    /// the binding now differs (an expiry, a sign-in, the Demo data switch), the save is dropped before anything is cached
    /// or queued. With no binding at all (signed out) it's dropped too: an unowned op would be the next account's.
    @discardableResult
    func queueExercise(_ exercise: Exercise, forSession sessionID: UUID? = nil, openedAs: Binding? = nil) -> ExerciseSave {
        let session = sessionID.flatMap { store.storedSession(id: $0) }
        if sessionID != nil, session == nil {
            TrainStore.log.notice("Train: a custom exercise for a workout that's gone or parked was dropped")
            return .dropped
        }
        if session == nil, let openedAs, openedAs != binding {
            TrainStore.log.notice("Train: a custom exercise saved after the account changed was dropped")
            return .dropped
        }
        let id = exercise.id
        if let session, self.owner(of: session) == nil {
            store.cache(exercises: [exercise])
            refreshCount()
            return .kept(replay: nil)
        }
        guard let owner = session.map({ self.owner(of: $0) }) ?? self.owner() else {
            TrainStore.log.notice("Train: a custom exercise saved with nobody signed in was dropped")
            return .dropped
        }
        store.cache(exercises: [exercise])
        let queued = store.pendingOps().first { $0.kind == .exercise && $0.sessionId == id && Self.belongs($0, to: owner) }
        if let queued {
            backoffs[queued.seq] = nil
            queued.lastAttemptData = nil
            store.save()
        } else {
            store.enqueueAhead(.exercise, subject: id, account: owner)
        }
        refreshCount()
        return .kept(replay: startReplay())
    }

    /// `queueExercise`'s answer: dropped (nothing cached, nothing queued), or kept with the replay to wait for (nil
    /// offline, or for a quarantined session's exercise, which is only cached).
    enum ExerciseSave {
        case dropped
        case kept(replay: Task<Void, Never>?)
    }

    /// For a plan save (ADR 0022 §7): waits until none of `ids` has an `exercise` op of this binding's that can still
    /// go (it went, was refused, has failed after repeated holds, or is gone), at most `limit` on the clock.
    /// The ops, the replay's end, the cap or cancellation can end the wait.
    func exercisesSent(_ ids: Set<UUID>, upTo limit: Duration) async {
        let owner = owner()
        guard !ids.isEmpty, awaitsExercise(ids, owner: owner, in: store.pendingOps()),
              let replay = startReplay() else { return }
        let wakeup = Wakeup()
        exerciseWaiters.append(ExerciseWaiter(ids: ids, owner: owner, wakeup: wakeup))
        let clock = clock
        let replayEnded = Task {
            await replay.value
            wakeup.fire()
        }
        let cap = Task {
            try? await clock.sleep(for: limit)
            wakeup.fire()
        }
        await withTaskCancellationHandler {
            await wakeup.wait()
        } onCancel: {
            wakeup.fire()
        }
        cap.cancel()
        replayEnded.cancel()
        exerciseWaiters.removeAll { $0.wakeup === wakeup }
    }

    /// A plan save waiting for exercise ops (`exercisesSent`): woken by `refreshCount` once they can't go any more.
    private struct ExerciseWaiter {
        let ids: Set<UUID>
        let owner: String?
        let wakeup: Wakeup
    }

    private var exerciseWaiters: [ExerciseWaiter] = []

    /// Plan saves waiting for their exercises right now (tests: none is left behind).
    var exerciseWaiterCount: Int { exerciseWaiters.count }

    private func awaitsExercise(_ ids: Set<UUID>, owner: String?, in queue: [PendingTrainOp]) -> Bool {
        queue.contains {
            $0.kind == .exercise && ids.contains($0.sessionId) && Self.belongs($0, to: owner)
                && $0.lastAttempt?.isRefusal != true && (backoff(for: $0)?.failures ?? 0) < RetrySchedule.failedAfter
        }
    }

    // MARK: refusals (ADR 0022)

    /// Retry, from "Couldn't sync". The session's refusal goes, and so does that of every custom exercise it uses (a
    /// `PUT` is refused while the platform lacks one). A custom exercise it uses that has no op for this binding (one
    /// demo's binding left, or a build before O1 tried once) is queued again, ahead, unless the binding's exercise list
    /// read this launch has it, archived or not (`exerciseNeeds`). Then the session's `PUT` and, when
    /// it's still to be completed, its `complete` with the body weight given at Finish go to the end of the queue,
    /// behind the exercises: what a `404` on `complete` or a refused `PUT` left (and a session an earlier build dropped).
    ///
    /// A session with no known owner (quarantined) isn't claimed here: Retry doesn't say where it would go. Only Sync
    /// details' "Send to my account" claims, after the user confirms (`claimUnownedSessions`). The user asked, so unlike
    /// recovery, Retry may queue a custom exercise's `POST` (`UploadAttempt.exerciseUnconfirmed` goes with the refusal).
    /// The ops go in one save. Neither the session's backoffs nor Retry wait out what the platform said to wait for
    /// (`serverHolds`).
    func retry(sessionID: UUID) async {
        guard let s = store.storedSession(id: sessionID), let owner = owner(of: s) else { return }
        s.lastAttemptData = nil
        let used = Set(s.exercises.map(\.exerciseId))
        let queue = store.pendingOps()
        for op in queue {
            if op.kind == .exercise, used.contains(op.sessionId) {
                backoffs[op.seq] = nil
                op.lastAttemptData = nil
            } else if op.sessionId == sessionID {
                backoffs[op.seq] = nil
            }
        }
        // As a claim: what the account's list lacks, or every one while no list was read. Never one the list has, archived
        // included: its `POST` would un-archive it (`exerciseNeeds`).
        let needs = exerciseNeeds(of: s, for: owner, in: queue)
        let ahead = (needs.post + needs.hold).sorted { $0.uuidString < $1.uuidString }
            .map { TrainStore.QueuedOp(kind: .exercise, subject: $0, account: owner) }
        requeue([(s, owner)], ahead: ahead, in: queue)
        refreshCount()
        await flush()
    }

    /// Where session `id` is on its way to the platform, for Train's summary and history: derived from the outbox and
    /// the session each time it's asked, never stored (ADR 0022 §3). `failed`: the platform refused it or a custom
    /// exercise it uses, or it was held three times (Retry, Details with the request ID). `confirmed`: nothing of it
    /// waits, or the store doesn't have it (a session only the platform has). A session finished here whose ops a build
    /// before O2 dropped has none left: it reads `queued`, as "Will sync" did, until O1b queues them again. A quarantined
    /// session (`isQuarantined`) is `failed` with a local attempt (`UploadAttempt.ownerUnknown`): Sync details claims it
    /// for the account. One fetch of the queue per call.
    func state(of id: UUID) -> UploadState {
        _ = outboxRevision // drawn again when an op or a refusal changes (`refreshCount`)
        guard let s = store.storedSession(id: id) else { return .confirmed }
        let queue = store.pendingOps()
        if isQuarantined(s, in: queue) { return .failed(.ownerUnknown(at: s.updatedAt)) }
        if let attempt = s.lastAttempt, attempt.isRefusal { return .failed(attempt) }
        let owner = owner(of: s)
        let blocker = blockingExercise(for: s, owner: owner, in: queue)
        if let attempt = blocker?.lastAttempt, attempt.isRefusal { return .failed(attempt) }
        let ops = queue.filter { $0.sessionId == id && $0.kind != nil && Self.matchesSessionOwner($0, owner: owner) }
            + (blocker.map { [$0] } ?? [])
        guard !ops.isEmpty || s.pendingCompletion else { return .confirmed }
        if let inFlightSeq, ops.contains(where: { $0.seq == inFlightSeq }) { return .pending(.inFlight) }
        let delays = ops.compactMap { backoff(for: $0) }
        if let failed = delays.first(where: { $0.failures >= RetrySchedule.failedAfter })?.attempt {
            return .failed(failed)
        }
        let now = clock.now()
        if !isOnline {
            // No answer, but the path is up (a timeout): its own timer tries again then. Without a path it's offline.
            if let due = transportRetry?.due, due > now, !monitorsNetwork || connectivity.isOnline {
                return .pending(.retrying(at: due))
            }
            return .pending(.offline)
        }
        let uptime = clock.uptime()
        let dues = delays.map { $0.goesAt(now: now, uptime: uptime) } + [serverHold(for: owner)].compactMap { $0 }
        if let due = dues.filter({ $0 > now }).min() { return .pending(.retrying(at: due)) }
        // Only the policy version is missing, and asking for it is the replay's first step: not a gate the user passes.
        if let hold = gate(.data), hold != .policyUnknown { return .pending(.gated) }
        return .pending(.queued)
    }

    /// An edit. A refusal answered an earlier document (O2), so this one goes; and a `PUT` in flight now answers a stale
    /// one (`drain`). Its op's backoff goes too, but not what the platform said to wait for (`serverHolds`), and not
    /// recovery's hold for a custom exercise while one it uses is still unconfirmed (that's not about the document). An
    /// edit that ends that hold (it took the unconfirmed exercise out) queues, ahead, the `POST`s of the ones the list
    /// read showed missing, as `exercisesListed` does: else the `PUT` would name an exercise the platform lacks.
    @discardableResult
    private func enqueuePut(for s: LocalSession, finishing: Bool = false, bodyweightKg: Double? = nil) -> Bool {
        let id = s.id
        let ops: [PendingTrainOp]
        if finishing {
            guard let queue = try? store.fetchPendingOps() else { return false }
            ops = queue
        } else {
            ops = store.pendingOps()
        }
        var posts: [TrainStore.QueuedOp] = []
        let owner = owner(of: s)
        let needs = s.lastAttempt?.isExerciseUnconfirmed == true
            ? owner.map { exerciseNeeds(of: s, for: $0, in: ops) } : nil
        let keepsHold = needs.map { !$0.hold.isEmpty } == true
        // Saved with the op below.
        var cleared = false
        if !keepsHold, s.lastAttemptData != nil {
            s.lastAttemptData = nil
            cleared = true
            if let owner, let post = needs?.post, !post.isEmpty {
                posts = post.map { TrainStore.QueuedOp(kind: .exercise, subject: $0, account: owner) }
            }
        }
        // One queued PUT per session and binding is enough: it sends the document as it is then.
        let last = ops.last { $0.sessionId == id && $0.account == owner }
        var writes: [TrainStore.QueuedOp] = []
        if last?.kind != .put || last?.seq == inFlightSeq {
            writes.append(.init(kind: .put, subject: id, account: owner))
        }
        if finishing {
            writes.append(.init(kind: .complete, subject: id, bodyweightKg: bodyweightKg, account: owner))
        }
        let added = store.insertOps(around: ops, ahead: posts, behind: writes)
        let saved = store.save()
        // A refused finish must not ride a later save or disturb an active PUT's backoff.
        if finishing && !saved {
            for op in added { store.context.delete(op) }
            return false
        }
        putEdits[id, default: 0] += 1
        for op in ops where op.sessionId == id {
            if backoffs.removeValue(forKey: op.seq) != nil { cleared = true }
        }
        if cleared || !posts.isEmpty || !writes.isEmpty { refreshCount() }
        return saved
    }

    private func scheduleFlush() {
        debounceTask?.cancel()
        let wait = debounce
        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: wait)
            guard !Task.isCancelled else { return }
            await self?.flush()
        }
    }

    private func backoff(for op: PendingTrainOp) -> Backoff? {
        guard let delay = backoffs[op.seq], delay.opID == op.persistentModelID else { return nil }
        return delay
    }

    /// One timer for the earliest of: an op backing off, the binding's server hold, the next try after a transport
    /// failure. A timer ready to wake keeps its turn until it asks for a replay. `owner`: the binding in use, as the caller
    /// read it (`refreshCount` reads it once: the launch's first count must not read it again, `OwedWipeLaunchTests`).
    private func scheduleRetry(owner: String?) {
        let now = clock.now(), uptime = clock.uptime()
        let dues = backoffs.values.map { $0.goesAt(now: now, uptime: uptime) }
            + [serverHold(for: owner), transportRetry?.due].compactMap { $0 }
        let due = dues.filter { $0 > now || $0 == retryTimer?.due }.min()
        guard due != retryTimer?.due else { return }
        retryTimer?.task.cancel()
        retryTimer = nil
        guard let due else { return }
        let generation = generation, clock = clock
        let task = Task { [weak self] in
            let left = due.timeIntervalSince(clock.now())
            if left > 0 { try? await clock.sleep(for: .seconds(left)) }
            guard !Task.isCancelled, let self else { return }
            self.retryTimer = nil
            guard generation == self.generation else { return }
            await self.flush()
            if generation == self.generation { self.scheduleRetry(owner: self.owner()) }
        }
        retryTimer = (due, task)
    }

    // MARK: replay

    /// Sends queued ops in order until the queue is empty or the network fails. A replay already
    /// running goes round once more for this caller, who waits for it.
    func flush() async {
        guard let replay = startReplay() else { return }
        await replay.value
    }

    /// The same, waiting at most `limit` (app active: the library needn't wait for a slow upload).
    func flush(upTo limit: Duration) async {
        guard let replay = startReplay() else { return }
        _ = await wait(for: replay, upTo: limit)
    }

    /// Starts the replay, or has the running one go round once more; nil offline, or while the gate holds every op.
    private func startReplay() -> Task<Void, Never>? {
        guard !monitorsNetwork || connectivity.isOnline else { return nil }
        // A custom exercise POST needs the same consent as a session (D338). Keep erasures independent.
        let data = gate(.data)
        if let data, data != .policyUnknown, gate(.erasure) != nil {
            heldAt = data
            return nil
        }
        if let replay {
            flushAgain = true
            return replay
        }
        let generation = generation, id = UUID()
        // Its own task: cancelling the caller (the debounce, Finish's view) can't cancel a PUT; only
        // `accountChanged()` does.
        let task = Task { [weak self] in
            guard let self else { return }
            // At most once per replay, when the first `PUT` finds the policy unknown.
            var revalidated = false
            repeat {
                flushAgain = false
                await drain(generation, revalidated: &revalidated)
            } while flushAgain && isOnline && generation == self.generation
            // Same main-actor step as the last check: nobody can join a replay that's over.
            guard replayID == id else { return }
            flushAgain = false
            replay = nil
            replayID = nil
            isFlushing = false
        }
        replay = task
        replayID = id
        isFlushing = true
        return task
    }

    /// Whether `task` ended within `limit`; it goes on either way.
    private func wait(for task: Task<Void, Never>, upTo limit: Duration) async -> Bool {
        await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            let once = ResumeOnce(continuation)
            Task {
                await task.value
                once.resume(true)
            }
            Task {
                try? await Task.sleep(for: limit)
                once.resume(false)
            }
        }
    }

    /// Sends the queued ops in order. Passed over for this pass, and kept: another binding's ops (never sent through
    /// this client), the ops the gate holds, a kind this build doesn't know, refused ones (ADR 0022), ops backing off,
    /// and a session's ops while a custom exercise it uses is queued or refused. Once one of a session's ops waits,
    /// its later ones do too, and once a `PUT` or completion waits at the gate, every later one does (their order stays);
    /// a `delete` or a custom exercise may still go.
    private func drain(_ generation: Generation, revalidated: inout Bool) async {
        guard generation == self.generation else { return }
        var held: UploadGate?
        defer { if generation == self.generation { heldAt = held } }
        // An older build's sessions first: adopted from the demo list, or left out of every binding (quarantined).
        if adoptLegacySessions() { refreshCount() }
        store.bindLegacyErasures(for: owner())
        if !backoffs.isEmpty { refreshCount() }
        // What the platform said to wait for (a `Retry-After`, a `429`) holds the binding's whole pass, whatever an edit,
        // Retry or a relaunch did since; its timer starts the replay then.
        if serverHold(for: owner()) != nil {
            refreshCount()
            return
        }
        await drainQueue(generation, held: &held, revalidated: &revalidated)
    }

    /// Codex r2 on #197, finding 3. A session read failure holds that workout's writes and leaves other erasures sendable.
    private func drainQueue(_ generation: Generation, held: inout UploadGate?, revalidated: inout Bool) async {
        var passedOver = Set<Int>()
        // Sessions with an op passed over in this pass: their later ops wait too (a `complete` never overtakes its
        // `PUT`). A refused op doesn't add its session: `isRefused` decides for each of its ops (ADR 0022 §5).
        var waiting = Set<UUID>()
        while generation == self.generation {
            let queue = store.pendingOps()
            let queuedWrites = Set(queue.filter(\.writesSession).map(\.sessionId))
            guard let op = queue.first(where: {
                !passedOver.contains($0.seq) && ($0.kind != .delete || !queuedWrites.contains($0.sessionId))
            }) else { break }
            // A kind a later build queued: kept, never sent and never read as another kind (ADR 0022 §8).
            guard let kind = op.kind else {
                passedOver.insert(op.seq)
                continue
            }
            let writesSession = op.writesSession
            let subject = op.sessionId
            guard Self.belongs(op, to: owner()), !writesSession || !waiting.contains(subject) else {
                passedOver.insert(op.seq)
                if writesSession { waiting.insert(subject) }
                continue
            }
            // Held while both clocks say so: the clock set back doesn't stretch it, and the timer, which wakes on the
            // wall date, finds it due.
            if let delay = backoff(for: op), delay.deadline > clock.uptime(), delay.due > clock.now() {
                passedOver.insert(op.seq)
                if writesSession { waiting.insert(op.sessionId) }
                continue
            }
            let session: LocalSession?
            do {
                session = writesSession ? try replaySession(id: subject) : nil
            } catch {
                retryAfterSessionRead(error, op: op)
                passedOver.insert(op.seq)
                if writesSession { waiting.insert(subject) }
                continue
            }
            // Refused: kept, and passed over until Retry or an edit.
            if isRefused(op, session: session) {
                passedOver.insert(op.seq)
                continue
            }
            let write: UploadWrite = kind == .delete ? .erasure : .data
            if let hold = await holdsBack(op, write, held: held, revalidated: &revalidated) {
                if case .gate(let closed) = hold { held = closed }
                if hold != .askedAgain {
                    passedOver.insert(op.seq)
                    if writesSession { waiting.insert(op.sessionId) }
                }
                continue
            }
            // The binding is checked and the client read in the same step: an op goes only through its session's owner
            // (RFT-124). Another binding's ops wait without holding up this one's; a session's later writes wait behind
            // one of its own that waits (a `complete` never overtakes its `PUT`, even with a legacy op's other owner).
            guard generation == self.generation else { return }
            let owner = owner()
            guard queues(op, for: owner, session: session) else {
                passedOver.insert(op.seq)
                if writesSession { waiting.insert(op.sessionId) }
                continue
            }
            // A custom exercise the session uses is still queued, or was refused: its `PUT` would be refused too (`422`).
            if let s = session,
               blockingExercise(for: s, owner: self.owner(of: s), in: queue) != nil {
                passedOver.insert(op.seq)
                waiting.insert(op.sessionId)
                continue
            }
            let client = remote
            // What a `PUT` sends is the session as it is when it goes: an edit while it's out makes a refusal stale.
            let sentEdit = kind == .put ? putEdits[subject] : nil
            let seq = op.seq, opID = op.persistentModelID
            if writesSession { session?.preserveLegacyWrites(in: queue) }
            inFlightSeq = seq
            defer { inFlightSeq = nil }
            let signpost = Self.signposter.beginInterval("train-op", id: Self.signposter.makeSignpostID(),
                                                         "\(op.kindRaw, privacy: .public)")
            defer { Self.signposter.endInterval("train-op", signpost) }
            do {
                try await withWrite(write, for: Binding(generation: generation, owner: owner)) {
                    try await perform(op, kind, generation, client, as: owner, session: session)
                }
                // Another account meanwhile: its queue and sessions aren't this replay's.
                guard generation == self.generation else { return }
                backoffs[seq] = nil
                store.dequeue(op)
                reached()
            } catch is CancellationError {
                // A cancelled request is never a refusal: the op stays queued for the next replay.
                guard generation == self.generation else { return }
                refreshCount()
                // A gate closed during dispatch. Keep the edit and still allow independent erasures.
                if write == .data, let closed = gate(.data) {
                    held = closed
                    passedOver.insert(seq)
                    if writesSession { waiting.insert(subject) }
                    continue
                }
                return
            } catch where generation != self.generation {
                return
            } catch let error as SessionReadFailure {
                retryAfterSessionRead(error, op: op)
                passedOver.insert(seq)
                waiting.insert(subject)
                continue
            } catch is PutQueuedAhead {
                // `complete` found no such session there: its `PUT` was queued ahead of it and goes first, now.
                reached()
                refreshCount()
                continue
            } catch {
                let now = clock.now()
                switch Self.disposition(of: kind, error, at: now) {
                case .delivered:
                    do {
                        try delivered(op, kind, subject: subject, as: owner)
                    } catch {
                        retryAfterSessionRead(error, op: op)
                        passedOver.insert(seq)
                        waiting.insert(subject)
                        continue
                    }
                    backoffs[seq] = nil
                    reached()
                case .hold:
                    let api = error as? APIError
                    guard let status = api?.status, status != 401 else {
                        // An answered exercise request was already passed over on a final `401`.
                        if kind == .exercise, api?.status == 401 {
                            reached()
                            passedOver.insert(seq)
                            refreshCount()
                            continue
                        }
                        if case .transport? = api {
                            isOnline = false
                            retryAfterTransportFailure(at: now)
                        }
                        refreshCount()
                        return
                    }
                    reached()
                    let previous = backoffs[seq]
                    let failures = (previous?.opID == opID ? previous?.failures ?? 0 : 0) + 1
                    let due = RetrySchedule.due(after: failures, retryAfter: api?.retryAfter, now: now, random: random)
                    let attempt = Self.uploadAttempt(for: kind, error, at: now)
                    backoffs[seq] = Backoff(failures: failures, due: due,
                                            deadline: clock.uptime() + .seconds(due.timeIntervalSince(now)),
                                            attempt: attempt, opID: opID)
                    // The platform's word holds the whole binding, past edits, Retry and relaunches: a `429` until its
                    // due, a `Retry-After` for as long as it says.
                    if status == 429 {
                        holdBinding(owner, until: due, now: now)
                    } else if let seconds = api?.retryAfter {
                        holdBinding(owner, until: now.addingTimeInterval(TimeInterval(seconds)), now: now)
                    }
                    refreshCount()
                    // Early failures can affect the platform as a whole. An exercise only holds the workouts that use it.
                    if serverHold(for: owner) != nil || (kind != .exercise && failures < RetrySchedule.failedAfter) { return }
                    passedOver.insert(seq)
                    if writesSession { waiting.insert(subject) }
                    continue
                case .refused(let attempt):
                    reached()
                    if kind == .put, putEdits[subject] != sentEdit {
                        // Edited while the request was out: the refusal was for the older document. The same op goes
                        // again now, with the newer one, still ahead of the session's later ops (ADR 0022 §4).
                        backoffs[seq] = nil
                        refreshCount()
                        continue
                    }
                    do {
                        try refuse(op, kind, attempt, subject: subject)
                        backoffs[seq] = nil
                    } catch {
                        retryAfterSessionRead(error, op: op)
                        waiting.insert(subject)
                    }
                    passedOver.insert(seq)
                }
            }
            refreshCount()
        }
    }

    /// Why a data write or erasure waits this pass, if it does: its undo window, the gate, or a gate an earlier op of
    /// this pass waited at. `askedAgain`: the policy in force was asked for (once per replay); look at the queue again.
    private enum HoldBack: Equatable {
        case undoWindow, gate(UploadGate), heldBefore, askedAgain
    }

    private func holdsBack(_ op: PendingTrainOp, _ write: UploadWrite, held: UploadGate?,
                           revalidated: inout Bool) async -> HoldBack? {
        // Its undo window is open: this session's ops wait; the ones after them (other sessions') may go.
        if write == .data, holds.contains(op.sessionId) { return .undoWindow }
        if write == .data, held != nil { return .heldBefore }
        // Asked before every op: consent withdrawn mid-queue holds the next `PUT`, which stays queued.
        let hold = gate(write)
        if hold == .policyUnknown, write == .data, !revalidated {
            revalidated = true
            try? await revalidatePolicy?()
            return .askedAgain // the account, the binding and the policy may have moved meanwhile
        }
        guard let hold else { return nil }
        return write == .data ? .gate(hold) : .heldBefore
    }

    /// Refused and not cleared since: an exercise's op by its own attempt, a session's `PUT` and completion by the
    /// session's. A refused `PUT` of a session the platform already has doesn't hold its completion: the platform's copy
    /// is completed and scored, and a later `PUT` replaces the session whole (ADR 0022 §5).
    private func isRefused(_ op: PendingTrainOp, session: LocalSession?) -> Bool {
        switch op.kind {
        case .exercise?:
            return op.lastAttempt?.isRefusal == true
        case .put?:
            return session?.lastAttempt?.isRefusal == true
        case .complete?:
            guard let s = session, let attempt = s.lastAttempt, attempt.isRefusal else {
                return false
            }
            return !(attempt.request == .put && s.uploaded)
        case .delete?, nil:
            return false
        }
    }

    /// A completion's answer is the platform's copy as its last `PUT` left it. It's older than this one while a `PUT` of
    /// the session is refused (the attempt's request) or queued, in any binding: then the answer brings only what the
    /// platform owns (ADR 0022 §5).
    private func keepsLocalDocument(_ s: LocalSession) -> Bool {
        s.lastAttempt?.request == .put
            || store.pendingOps().contains { $0.sessionId == s.id && $0.kind == .put }
    }

    /// The first of `owner`'s queued `exercise` ops, refused or not, for a custom exercise `s` uses (ADR 0022 §7).
    private func blockingExercise(for s: LocalSession, owner: String?, in queue: [PendingTrainOp]) -> PendingTrainOp? {
        let exercises = queue.filter { $0.kind == .exercise && Self.matchesSessionOwner($0, owner: owner) }
        guard !exercises.isEmpty else { return nil }
        let used = Set(s.exercises.map(\.exerciseId))
        return exercises.first { used.contains($0.sessionId) }
    }

    /// What a failed op's error means (ADR 0022 §1). `delivered`: a `2xx` this build couldn't read, so the platform
    /// took it. `refused`: `UploadAttempt.isRefusal`, the one definition (an `EncodingError` included). Everything else
    /// holds: the op stays, with a backoff for answered holds other than `401`.
    enum Disposition: Equatable {
        case delivered, hold, refused(UploadAttempt)
    }

    static func disposition(of kind: PendingTrainOp.Kind, _ error: Error, at date: Date) -> Disposition {
        let api = error as? APIError
        if api?.wasDelivered == true { return .delivered }
        // No server to send to: nothing went out, and nothing about the document is wrong.
        if case .notConfigured? = api { return .hold }
        let attempt = uploadAttempt(for: kind, error, at: date)
        return attempt.isRefusal ? .refused(attempt) : .hold
    }

    private static func uploadAttempt(for kind: PendingTrainOp.Kind, _ error: Error, at date: Date) -> UploadAttempt {
        let api = error as? APIError
        let request: UploadAttempt.Request = switch kind {
        case .put: .put
        case .complete: .complete
        case .delete: .delete
        case .exercise: .create
        }
        return UploadAttempt(at: date, request: request, status: api?.status, code: api?.code?.rawValue,
                             requestID: api?.requestID, kind: FailureKind.of(error))
    }

    /// A `2xx` whose body this build couldn't read: the platform took the request, so the op goes (ADR 0022 §1).
    private func delivered(_ op: PendingTrainOp, _ kind: PendingTrainOp.Kind, subject: UUID, as owner: String?) throws {
        if kind == .put || kind == .complete, let s = try replaySession(id: subject) {
            switch kind {
            case .put:
                s.confirmPut(to: owner)
            case .complete:
                s.pendingCompletion = false
            case .delete, .exercise:
                break
            }
        }
        TrainStore.log.notice("Train \(kind.rawValue, privacy: .public) delivered; its answer couldn't be read")
        store.dequeue(op)
    }

    /// Codex r2 on #197, finding 2. A refused `DELETE` goes (ADR 0022 §6), releasing the reset guard if nothing is parked.
    /// Keep other refusals on the session or exercise op. Log status and request ID, since the message can quote a value.
    private func refuse(_ op: PendingTrainOp, _ kind: PendingTrainOp.Kind, _ attempt: UploadAttempt, subject: UUID) throws {
        switch kind {
        case .delete:
            store.dequeue(op)
        case .exercise:
            op.lastAttempt = attempt
            store.save()
        case .put, .complete:
            // Read again: a discard while the request was out took the session, and its ops with it.
            guard let s = try replaySession(id: subject) else { return }
            s.lastAttempt = attempt
            store.save()
        }
        let status = attempt.status ?? 0, requestID = attempt.requestID ?? "-"
        TrainStore.log.error("Train \(kind.rawValue, privacy: .public) refused: \(status, privacy: .public) \(requestID, privacy: .public)")
    }

    /// `complete` answered `404` for a session the platform never got: its `PUT` is queued ahead, and goes first.
    private struct PutQueuedAhead: Error {}

    private struct SessionReadFailure: Error {
        let underlying: NSError
    }

    /// Codex r2 on #197, finding 3. A failed read uses the capped retry timer and leaves the server's streak alone.
    private func retryAfterSessionRead(_ error: Error, op: PendingTrainOp) {
        let failure = (error as? SessionReadFailure)?.underlying ?? error as NSError
        TrainStore.log.error("Train session read failed: \(failure.domain, privacy: .public) \(failure.code, privacy: .public)")
        guard op.modelContext != nil else { return }
        let previous = backoff(for: op)
        let failures = min((previous?.readFailures ?? 0) + 1, RetrySchedule.backoff.count)
        let now = clock.now()
        let cap = now.addingTimeInterval(RetrySchedule.backoff.last?.timeInterval ?? 3_600)
        let due = min(cap, RetrySchedule.due(after: failures, retryAfter: nil, now: now, random: random))
        backoffs[op.seq] = Backoff(failures: previous?.failures ?? 0, due: due,
                                  deadline: clock.uptime() + .seconds(due.timeIntervalSince(now)),
                                  attempt: previous?.attempt, readFailures: failures, opID: op.persistentModelID)
        refreshCount()
    }

    /// Confirm a miss before treating the workout as discarded. The first fetch after rollback can miss restored rows.
    private func replaySession(id: UUID) throws -> LocalSession? {
        do {
            return try store.fetchStoredSession(id: id) ?? store.fetchStoredSession(id: id)
        } catch {
            throw SessionReadFailure(underlying: error as NSError)
        }
    }

    /// Whether `op` goes through the client whose binding is `owner` (an account's ID, `demoOwner`, nil signed out).
    /// Older unbound writes also need their session's owner (`queues`). An unbound erasure waits for an account on record.
    ///
    /// Only an op from before `ownerRequired` may lack its owner (RFT-124, Codex round 6): this build queues none
    /// without one, so an unowned op made since is nobody's, and no binding sends it. Older ones keep the rule above and
    /// the quarantine that comes with it.
    static func belongs(_ op: PendingTrainOp, to owner: String?) -> Bool {
        guard let account = op.account else {
            return !op.isUnboundErasure && owner != demoOwner && op.createdAt < ownerRequired
        }
        return account == owner
    }

    /// From here on every op carries its owner (2026-12-01T00:00:00Z).
    nonisolated static let ownerRequired = Date(timeIntervalSince1970: 1_796_083_200)

    /// An op of the session's owner's. A session with no known owner has none: it's quarantined, and waits for nothing.
    private static func matchesSessionOwner(_ op: PendingTrainOp, owner: String?) -> Bool {
        guard let owner else { return false }
        return belongs(op, to: owner)
    }

    /// Within an exercise the answer carries, a set of `local` that the answer lacks, or has with an `updated_at` at least
    /// a second earlier: the platform's copy is older there. Only those exercises: an answer may leave its exercises out
    /// (API.md's completion example has none), and that says nothing about them. A second, because the wire carries whole
    /// seconds (`APIClient.jsonEncoder`, `.iso8601`): the answer's echo of the set this phone sent is up to a second
    /// behind its own copy, and isn't older.
    static func hasNewerSets(_ local: TrainSession, than answer: TrainSession) -> Bool {
        let carried = Set(answer.exercises.map(\.id))
        let theirs = Dictionary(answer.exercises.flatMap(\.sets).map { ($0.id, $0.updatedAt) },
                                uniquingKeysWith: { max($0, $1) })
        return local.exercises.filter { carried.contains($0.id) }.flatMap(\.sets).contains { set in
            theirs[set.id].map { set.updatedAt.timeIntervalSince($0) >= 1 } ?? true
        }
    }

    /// `owner`: the binding `remote` belongs to. For session writes, `session` is the checked lookup from `drainQueue`.
    private func perform(_ op: PendingTrainOp, _ kind: PendingTrainOp.Kind, _ generation: Generation,
                         _ remote: TrainDataSource, as owner: String?, session: LocalSession?) async throws {
        let subject = op.sessionId
        switch kind {
        case .put:
            guard let s = session else { return } // confirmed miss
            guard let owner else { throw CancellationError() }
            try await put(s, generation, remote, as: owner)
        case .complete:
            guard let s = session else { return }
            let done: TrainSession
            do {
                // `ended_at` from here: the queue may replay this long after the workout.
                done = try await remote.completeSession(id: s.id, SessionComplete(bodyweightKg: op.bodyweightKg,
                                                                                endedAt: s.endedAt))
            } catch let error as APIError where error.status == 409 || error.status == 404 {
                guard generation == self.generation else { throw CancellationError() }
                guard let s = try replaySession(id: subject) else { return }
                if error.status == 409 {
                    // Discarded on the platform (API.md: "treat it as discarded"): nothing to complete, and no
                    // refusal either (ADR 0022 §6). The op goes.
                    s.pendingCompletion = false
                    store.save()
                    return
                }
                // No such session there because its `PUT` never arrived (an earlier build dropped it): that goes
                // first. Once the platform has the session, a `404` is a refusal.
                guard !s.uploaded else { throw error }
                store.enqueueAhead(.put, subject: s.id, account: self.owner(of: s) ?? op.account)
                throw PutQueuedAhead()
            }
            // Another account meanwhile: the session may be wiped, and the answer isn't theirs.
            guard generation == self.generation else { throw CancellationError() }
            // Discarded meanwhile (its ops went with it): nothing to write, and its rows mustn't be read.
            guard let s = try replaySession(id: subject) else { return }
            s.pendingCompletion = false
            if keepsLocalDocument(s) {
                // The platform completed its own copy, older than this one: what's logged here (a refused `PUT`'s
                // sets, an edit queued behind) stays, and that `PUT` sends it later (ADR 0022 §5).
                s.applyPlatformFields(done)
            } else {
                // The answer is the platform's copy as the last `PUT` it took left it, which an older build's queue may
                // not have carried to the final revision. Sets are merged by id (the later `updated_at`, this one's on a
                // tie); the rest comes from the answer. A set here that's newer, or that the answer lacks, goes up in a
                // `PUT` (RFT-124).
                let local = s.wire
                let merged = SessionMerge.merge(local: local, server: done, deletedSetIDs: Set(s.deletedSetIDs),
                                                deletedExerciseIDs: Set(s.deletedExerciseIDs))
                var doc = done
                doc.exercises = merged.exercises
                s.apply(doc, names: store.exercise(id:), in: store.context)
                if Self.hasNewerSets(local, than: done) {
                    store.enqueue(.put, sessionID: s.id, account: self.owner(of: s) ?? owner)
                }
            }
            s.prs = done.prs
            store.save()
            lastCompletion = done
        case .delete:
            do {
                try await remote.deleteSession(id: subject)
            } catch let e as APIError where e.status == 404 {
                return // already gone
            }
        case .exercise:
            // Not cached any more (nothing removes a custom exercise but a wipe, which takes the op too): nothing to send.
            guard let exercise = store.exercise(id: subject) else { return }
            let saved = try await remote.createExercise(exercise)
            guard generation == self.generation else { throw CancellationError() }
            // The answer replaces the cached row (the library reads it again when the replay ends).
            store.cache(exercises: [saved])
        }
    }

    /// Save a possible copy before sending so a discard can erase it while the answer is still owed.
    private func put(_ s: LocalSession, _ generation: Generation, _ remote: TrainDataSource,
                     as owner: String) async throws {
        let id = s.id
        if s.putTarget != owner {
            let previous = s.putTarget
            let earlier = s.earlierPutsData
            if let previous, previous != s.uploadedTo { s.earlierPuts.unresolved.insert(previous) }
            s.putTarget = owner
            guard store.save() else {
                s.putTarget = previous
                s.earlierPutsData = earlier
                throw CancellationError()
            }
            newPutAttempt = (id, owner, generation, nil)
        }
        defer {
            if newPutAttempt?.generation == generation { newPutAttempt = nil }
        }
        var doc = s.wire
        var conflictID: String?
        for _ in 0..<Self.maxConflictRounds {
            let result: SessionPutResult
            do {
                result = try await remote.putSession(doc)
            } catch {
                // A 409 still means the platform has a copy, even if its body couldn't be read.
                if generation == self.generation, let attempt = newPutAttempt, attempt.generation == generation,
                   (error as? APIError)?.status != 409, case .refused = Self.disposition(of: .put, error, at: clock.now()) {
                    if let erasure = attempt.erasure {
                        store.dequeue(erasure)
                    } else if let s = try replaySession(id: id), s.putTarget == owner {
                        s.putTarget = nil
                        store.save()
                    }
                }
                throw error
            }
            guard generation == self.generation else { throw CancellationError() }
            // Discarded meanwhile (its ops went with it): nothing to write, and its rows mustn't be read.
            guard let s = try replaySession(id: id) else { return }
            switch result {
            case .saved:
                s.confirmPut(to: owner)
                store.save()
                return
            case .conflict(let server, let requestID):
                conflictID = requestID
                s.confirmPut(to: owner)
                let merged = SessionMerge.merge(local: s.wire, server: server, deletedSetIDs: Set(s.deletedSetIDs),
                                                deletedExerciseIDs: Set(s.deletedExerciseIDs))
                s.apply(merged, names: store.exercise(id:), in: store.context)
                store.save()
                // Replaced meanwhile and still undoable: the next round would send that. The op waits, queued.
                guard !holds.contains(s.id) else { throw CancellationError() }
                doc = s.wire
            }
        }
        // Still newer there after every round: refused, with the last answer's request ID (O2).
        throw APIError.http(409, Self.conflictMessage, requestID: conflictID)
    }

    /// The ops the client in use can send: another binding's (demo's after demo data is switched off, the
    /// account's while it's on) don't show as waiting here.
    /// Every change to an op, a refusal or a backoff comes through here: the count, `state(of:)`'s readers (the
    /// revision), the retry timer, and a plan save waiting for its exercises. A kind this build doesn't know isn't
    /// counted, nor is a quarantined session's op: those are `quarantinedCount`, by session.
    private func refreshCount(queue: [PendingTrainOp]? = nil) {
        let owner = owner(), queue = queue ?? store.pendingOps()
        if !backoffs.isEmpty {
            let ids = Set(queue.map(\.persistentModelID))
            backoffs = backoffs.filter { ids.contains($0.value.opID) }
        }
        scheduleRetry(owner: owner)
        pendingCount = queue.filter {
            $0.kind != nil && queues($0, for: owner, session: store.storedSession(id: $0.sessionId))
        }.count
        let quarantined = legacySessions(in: queue).filter { isQuarantined($0, in: queue) }.count
        if quarantined != quarantinedCount { quarantinedCount = quarantined }
        // Only the binding in use's, and only what the store lets it read: another account's (a refused wipe left them
        // readable) never show in Sync details, not even as a count (Codex on #164 after #163).
        let scope = store.readScope()
        let held = HeldCount(count: owner == nil ? 0 : exerciseHeldSessions().filter {
            self.owner(of: $0) == owner && scope.admits($0)
        }.count, owner: owner, scope: scope)
        if held != exerciseHeld { exerciseHeld = held }
        outboxRevision += 1
        exerciseWaiters.removeAll { waiter in
            guard !awaitsExercise(waiter.ids, owner: waiter.owner, in: queue) else { return false }
            waiter.wakeup.fire()
            return true
        }
    }

    /// One interval per op (`train-op`, its kind as the message): Instruments, or `log show --signpost`.
    private static let signposter = OSSignposter(subsystem: "dev.timkrebs.ryft", category: "uploads")

    // MARK: network

    /// The platform answered: online, and no transport retry is owed.
    private func reached() {
        isOnline = true
        transportRetry = nil
    }

    /// A request got no answer. Without a path, NWPathMonitor starts the replay when one comes back. With one (or no
    /// monitor), nothing will: the replay goes again on the app clock, at `RetrySchedule`'s pace, capped at an hour.
    private func retryAfterTransportFailure(at now: Date) {
        guard !monitorsNetwork || connectivity.isOnline else {
            transportRetry = nil
            return
        }
        let failures = (transportRetry?.failures ?? 0) + 1
        transportRetry = (failures, RetrySchedule.due(after: failures, retryAfter: nil, now: now, random: random))
    }

    private func startMonitoring() {
        isOnline = connectivity.isOnline
        connectivity.onChange { [weak self] online in
            guard let self else { return }
            self.isOnline = online
            if online { Task { await self.flush() } }
        }
    }
}

extension TrainSyncService {
    /// For previews and tests that don't send: demo data's binding, the mock platform, an open gate, no network monitor.
    static func preview(store: TrainStore) -> TrainSyncService {
        let sync = TrainSyncService(store: store, remote: { MockTrainSource.shared }, owner: { TrainSyncService.demoOwner },
                                    monitorsNetwork: false)
        sync.gate = { _ in nil }
        return sync
    }
}

/// Wakes one waiting task, once: from any thread, and also when it fires before the wait has begun (a cancellation).
private final class Wakeup: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Never>?
    private var fired = false

    func wait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let now = lock.withLock { () -> Bool in
                if fired { return true }
                self.continuation = continuation
                return false
            }
            if now { continuation.resume() }
        }
    }

    func fire() {
        let pending = lock.withLock { () -> CheckedContinuation<Void, Never>? in
            fired = true
            defer { continuation = nil }
            return continuation
        }
        pending?.resume()
    }
}

/// Resumes a continuation once, whichever of its racers comes first.
private final class ResumeOnce<T: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<T, Never>?

    init(_ continuation: CheckedContinuation<T, Never>) {
        self.continuation = continuation
    }

    func resume(_ value: T) {
        let pending = lock.withLock { () -> CheckedContinuation<T, Never>? in
            defer { continuation = nil }
            return continuation
        }
        pending?.resume(returning: value)
    }
}
