import Foundation
import SwiftData

/// What a log-out would delete from this iPhone because RYFT doesn't have it yet, by kind (D1). A log-out the user
/// asked for parks nothing (`AuthService.Wipe.parking`): the confirmation is the only place that can say so.
struct LogOutLoss: Equatable, Sendable {
    /// In the order the confirmation lists them.
    enum Kind: Int, CaseIterable, Sendable {
        /// Activities and nights saved here that RYFT hasn't confirmed (design.md §8.4).
        case activities
        /// Finished workouts with a write still queued or a completion owed.
        case workouts
        /// The workout being logged. Nothing can send it finished, so "Send first" never clears it.
        case openWorkout
        /// Morning check-ins waiting in the check-in's outbox.
        case checkins
        /// Drink and tag changes. Pending deletions survive a sign-out separately.
        case hydration
        /// A local meal awaiting confirmation, including a draft held for explicit review.
        case meals
        /// The edits kept for later: journal days and drafts, profile changes, how hard a workout felt.
        case edits
    }

    /// Only kinds with something: two values with the same counts are equal.
    private var counts: [Kind: Int] = [:]

    init() {}

    init(_ counts: [Kind: Int]) {
        for (kind, count) in counts { add(count, of: kind) }
    }

    subscript(kind: Kind) -> Int { counts[kind] ?? 0 }

    private(set) var unreadable: Set<Kind> = []
    /// A positive total keeps the existing warning and Send first gates closed. Never display the
    /// unknown part as an item count. Only verifiedTotal can prove that nothing remains.
    private var knownCount: Int { counts.values.reduce(0, +) }
    var verifiedTotal: Int? { unreadable.isEmpty ? knownCount : nil }
    var total: Int { max(knownCount, unreadable.isEmpty ? 0 : 1) }
    var isEmpty: Bool { counts.isEmpty && unreadable.isEmpty }
    /// The kinds with something, in the confirmation's order.
    var kinds: [Kind] { Kind.allCases.filter { self[$0] > 0 } }

    mutating func add(_ count: Int?, of kind: Kind) {
        guard let count else {
            unreadable.insert(kind)
            return
        }
        guard count > 0 else { return }
        counts[kind, default: 0] += count
    }

    /// More of some kind than `shown` listed: confirming `shown` isn't a word on this.
    func exceeds(_ shown: LogOutLoss) -> Bool {
        // Newly unreadable data needs a warning. A second explicit discard of the same warning is valid.
        !unreadable.isSubset(of: shown.unreadable) || Kind.allCases.contains { self[$0] > shown[$0] }
    }
}

extension LogOutLoss {
    /// The confirmation's message while something is listed. Activities and nights alone keep their sentence
    /// (design.md §8.4); with anything else, one line per kind between what it is and what logging out does to it.
    func message(offline: Bool) -> String {
        if !unreadable.isEmpty {
            let warning = Locale.current.language.languageCode?.identifier == "de"
                ? "RYFT konnte nicht alle gespeicherten Daten prüfen. Beim Abmelden gehen alle noch nicht gesendeten Daten auf diesem iPhone verloren."
                : "RYFT couldn’t check all saved data. Logging out deletes any unsent data from this iPhone."
            return (kinds.map { Self.line($0, count: self[$0]) } + [warning]).joined(separator: "\n")
        }
        let activities = self[.activities]
        if activities == total {
            guard offline else {
                return String(localized: "\(activities) activities or nights haven't reached RYFT yet. Logging out deletes them from this iPhone.",
                              comment: "Log out with uploads pending; the number of activities and nights.")
            }
            return String(localized: """
                          \(activities) activities or nights haven't reached RYFT yet, and you're offline. \
                          Logging out deletes them from this iPhone.
                          """,
                          comment: "Log out offline with uploads pending (Send first isn't offered); the number of activities and nights.")
        }
        let intro = offline
            ? String(localized: "logOut.loss.intro.offline", defaultValue: "This hasn't reached RYFT yet, and you're offline:",
                     comment: "Log out offline with several kinds of unsent data: the line above the list (Send first isn't offered).")
            : String(localized: "logOut.loss.intro", defaultValue: "This hasn't reached RYFT yet:",
                     comment: "Log out with several kinds of unsent data: the line above the list.")
        let outro = String(localized: "logOut.loss.outro", defaultValue: "Logging out deletes all of it from this iPhone.",
                           comment: "Log out with several kinds of unsent data: the line under the list.")
        return ([intro] + kinds.map { Self.line($0, count: self[$0]) } + [outro]).joined(separator: "\n")
    }

    /// One kind's line in the list: "2 workouts".
    static func line(_ kind: Kind, count: Int) -> String {
        switch kind {
        case .activities:
            String(localized: "logOut.loss.activities", defaultValue: "\(count) activities or nights",
                   comment: "Log out, the list of unsent data: activities and nights saved on this iPhone. 1: how many.")
        case .workouts:
            String(localized: "logOut.loss.workouts", defaultValue: "\(count) workouts",
                   comment: "Log out, the list of unsent data: finished strength workouts not at RYFT yet. 1: how many.")
        case .openWorkout:
            String(localized: "logOut.loss.openWorkout", defaultValue: "\(count) workouts in progress",
                   comment: "Log out, the list of unsent data: the strength workout being logged right now. 1: how many (almost always 1).")
        case .checkins:
            String(localized: "logOut.loss.checkins", defaultValue: "\(count) check-ins",
                   comment: "Log out, the list of unsent data: morning check-ins waiting to be sent. 1: how many.")
        case .hydration:
            String(localized: "logOut.loss.hydration", defaultValue: "\(count) changes to drinks or stickers",
                   comment: "Unsent drink or hydration tag changes that signing out would delete.")
        case .meals:
            String(localized: "logOut.loss.meals", defaultValue: "\(count) pending meal drafts",
                   comment: "Local meal drafts that signing out would delete.")
        case .edits:
            String(localized: "logOut.loss.edits", defaultValue: "\(count) changes to your journal, profile or workout ratings",
                   comment: "Log out, the list of unsent data: journal days, profile changes and how hard a workout felt, kept here for later. 1: how many.")
        }
    }
}

/// One kind of work on this iPhone that a log-out would delete, and how to send it first. The seam other queues join
/// through (`LogOutGuard.add`): each counts for the account it is asked about, never for whoever is signed in by then.
struct LogOutSource {
    let kind: LogOutLoss.Kind
    /// How many of `account`'s a log-out would delete, as this iPhone holds them now. Never another account's, never
    /// demo data's. Nil means the source could not verify its count.
    let count: @MainActor (_ account: String) -> Int?
    /// Whether `send` can do anything now (a gate, a contract not served yet). Asked only about a kind with something.
    var canSend: @MainActor () -> Bool = { true }
    /// Sends what can go, waiting at most `limit` (the work goes on after it); nil when nothing can send this kind.
    var send: (@MainActor (_ limit: Duration) async -> Void)?
    /// A definitive rejection can empty a queue. An empty queue alone then cannot authorize automatic logout.
    typealias CompletionCheck = @MainActor () -> String?
    var prepareCheck: (@MainActor () -> CompletionCheck)?
}

/// Log out's data-loss guard (D1): what the log-out would delete, counted across every local queue, and "Send first"
/// for all of them at once. It decides nothing: `ProfileViewModel` logs out, and the wipe itself is unchanged (an
/// expiry, a deletion and another account's arrival keep their own rules).
@MainActor
final class LogOutGuard {
    private(set) var sources: [LogOutSource] = []

    func add(_ source: LogOutSource) { sources.append(source) }
    func add(contentsOf sources: [LogOutSource]) { self.sources += sources }

    /// What logging `account` out now would delete. Nobody signed in: nothing.
    func loss(of account: String?) -> LogOutLoss {
        guard let account else { return LogOutLoss() }
        var loss = LogOutLoss()
        for source in sources { loss.add(source.count(account), of: source.kind) }
        return loss
    }

    /// Whether "Send first" could send any of what `loss` lists: a kind with something, a source that sends it, and
    /// nothing holding that source now. A shared source can check which of its requests are currently supported.
    func canSend(anyOf loss: LogOutLoss) -> Bool {
        sources.contains { loss[$0.kind] > 0 && $0.send != nil && $0.canSend() }
    }

    /// "Send first": every source with something of `account`'s sends at once, each waited for `limit` at most, so the
    /// whole wait is `limit` too. What's left afterwards is the caller's to count again.
    func send(of account: String, upTo limit: Duration, whileCurrent: @escaping @MainActor () -> Bool) async -> String? {
        let selected = sources.filter { ($0.count(account) ?? 0) > 0 && $0.canSend() }
        let checks = selected.compactMap { $0.prepareCheck?() }
        let work = selected.compactMap { $0.send }.map { send in
            Task { @MainActor in
                guard whileCurrent() else { return }
                await send(limit)
            }
        }
        for task in work { await task.value }
        guard whileCurrent() else { return nil }
        return checks.compactMap { $0() }.first
    }

    /// Runs `work` and waits for it at most `limit` on `clock`. The work isn't cancelled at the limit: an upload half
    /// sent goes on, and its own store ends it if the account changes.
    static func wait(upTo limit: Duration, on clock: AppClock, for work: @escaping @MainActor () async -> Void) async {
        let (done, finish) = AsyncStream<Void>.makeStream()
        Task { @MainActor in
            await work()
            finish.finish()
        }
        // Iterating the stream stops on cancellation (`Task.value` wouldn't), so the limit can end the wait.
        await withTaskGroup(of: Void.self) { group in
            group.addTask { for await _ in done {} }
            group.addTask { try? await clock.sleep(for: limit) }
            await group.next()
            group.cancelAll()
        }
    }
}

// MARK: - the queues

@MainActor
extension LogOutSource {
    private static func readable(_ env: AppEnvironment) -> Bool {
        env.auth.owedWipe == nil && env.consent.isProtectedDataAvailable()
            && (env.persistence.isDurable || !env.consent.requiresDurableStore)
    }

    /// A meal can require a new grant and explicit resubmission. Logout never submits it.
    static func meals(_ env: AppEnvironment) -> LogOutSource {
        LogOutSource(kind: .meals, count: { account in
            guard env.auth.accountID == account else { return 0 }
            guard readable(env) else { return nil }
            return try? NutritionMealOutbox.logOutCount(in: env.persistence, account: account)
        })
    }

    /// Activities and nights (`ActivityStore`, `ActivityUploader`): "Send first" as it always was, behind the
    /// uploader's own gate.
    static func activities(_ env: AppEnvironment) -> LogOutSource {
        LogOutSource(kind: .activities, count: { account in
            guard readable(env) else { return nil }
            // ActivityStore's display count substitutes [] on a fetch failure. Use the same live
            // context and predicates here so a failed read cannot authorize a wipe.
            _ = env.activities.revision
            let context = env.persistence.context
            do {
                let rows = try context.fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account == account }))
                let nights = try context.fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.account == account }))
                return rows.filter(\.isUnconfirmedOrRecording).count + nights.filter(\.isUnconfirmed).count
            } catch { return nil }
        }, canSend: { env.uploader.canSendBeforeLogout },
        send: { limit in _ = await env.uploader.flush(upTo: limit) })
    }

    /// Train: the finished workouts RYFT hasn't confirmed, and the one being logged. Only the outbox's own replay sends
    /// them, for the binding in use and behind its own gate; a workout no account owns yet waits for its claim in Sync
    /// details and stays listed.
    static func workouts(_ sync: TrainSyncService) -> [LogOutSource] {
        [LogOutSource(kind: .workouts, count: { sync.logOutLoss(of: $0).unsent },
                      canSend: { sync.pendingCount > 0 && sync.gate(.data) == nil },
                      send: { await sync.flush(upTo: $0) }),
         LogOutSource(kind: .openWorkout, count: { sync.logOutLoss(of: $0).open })]
    }

    /// The morning check-in's outbox. The file is what the wipe empties, so it is read as well as the store's copy:
    /// the account's answers queued before Demo data went on are only there (demo's own stay in memory and never
    /// count), and so is a queue the store hasn't read yet.
    ///
    /// Sent only while the check-in is on and its gate is open. Behind either, the store's own read drops the queued
    /// answers (D8): "Send first" asking for that read would delete what the confirmation listed and then log out.
    static func checkins(_ store: RecoveryCheckinStore, env: AppEnvironment) -> LogOutSource {
        LogOutSource(kind: .checkins, count: { account in
            let mine: (RecoveryCheckinStore.Pending) -> Bool = { $0.account == nil || $0.account == account }
            guard readable(env) else { return nil }
            let stored: [RecoveryCheckinStore.Pending]
            do {
                let data = try env.persistence.committedDocumentData(key: RecoveryCheckinStore.pendingKey)
                stored = try data.map { try APIClient.jsonDecoder.decode([RecoveryCheckinStore.Pending].self, from: $0) } ?? []
            } catch { return nil }
            var days = Set(stored.filter(mine).map(\.date))
            if !env.isDemo { days.formUnion(store.pending.filter(mine).map(\.date)) }
            return days.count
        }, canSend: { store.enabled && env.recoveryGate(.data) == nil }, send: { limit in
            await LogOutGuard.wait(upTo: limit, on: env.clock) { await store.load(userInitiated: true) }
        })
    }

    /// Decode just the queue, not the full drink history. Include writes staged during a failed save.
    /// The deletion journal in defaults survives logout and is replayed only for its owner.
    static func hydration(_ store: HydrationStore, env: AppEnvironment) -> LogOutSource {
        struct Pending: Decodable {
            let queue: [HydrationStoreState.Entry]
            let waterDrafts: [HydrationLogInput]?
        }
        return LogOutSource(kind: .hydration, count: { account in
            guard readable(env) else { return nil }
            do {
                let data = try env.persistence.committedDocumentData(key: HydrationStore.stateKey(account))
                let saved = try data.map { try APIClient.jsonDecoder.decode(Pending.self, from: $0) }
                let ids = saved?.queue.compactMap { $0.write.isErasure ? nil : $0.id } ?? []
                let drafts = saved?.waterDrafts?.map(\.clientLogId) ?? []
                return store.pendingChangesBeforeLogout(of: account).union(ids).union(drafts).count
            } catch { return nil }
        }, canSend: { store.canSendBeforeLogout }, send: { limit in
            let owner = AccountBinding(env)
            await LogOutGuard.wait(upTo: limit, on: env.clock) {
                guard owner.isCurrent(in: env), store.canSendBeforeLogout else { return }
                await store.sync()
            }
        }, prepareCheck: {
            // Revalidating consent may discard obsolete writes without a transport error.
            let grant = env.confirmedConsent()
            let before = store.rejectionRevision
            return {
                guard store.syncState == .idle, store.canLogFromDiary,
                      grant == nil || grant == env.confirmedConsent(),
                      store.rejectionRevision == before else {
                    return String(localized: "Hydration couldn’t sync. Try again later.")
                }
                return nil
            }
        })
    }

    /// The edits kept for later, as whoever owns them counts and sends them (`ScreenModels.verifiedPendingEditCount`,
    /// `flushPendingEdits`). `count` is asked while the account in question is the signed-in one and Demo data is off.
    /// With Demo data on the owner's queues rest and its count is 0, but the account's outboxes are still in the file
    /// the wipe empties: then they are counted from that file (`committedEdits`).
    static func edits(env: AppEnvironment, count: @escaping @MainActor () -> Int?,
                      send: @escaping @MainActor () async -> Void) -> LogOutSource {
        LogOutSource(kind: .edits, count: { account in
            // The owner counts for the signed-in account only: asked about another, nothing is claimed.
            guard env.auth.accountID == account else { return 0 }
            guard readable(env) else { return nil }
            if env.isDemo { return try? committedEdits(of: account, in: env.persistence) }
            return count()
        }, canSend: {
            // What `flushPendingEdits` itself waits for: nothing leaves around a sign-out, a deletion or an owed wipe.
            env.auth.isSignedIn && !env.isDemo && !env.auth.isLeaving && !env.auth.isDeletingAccount && env.auth.owedWipe == nil
        }, send: { limit in
            await LogOutGuard.wait(upTo: limit, on: env.clock, for: send)
        })
    }

    /// Read each outbox through its own decoder. A failed fetch or decode is not an empty queue.
    static func committedEdits(of account: String, in disk: Persistence) throws -> Int {
        let journal = try JournalOutbox.access(disk, account: account)
        let days = journal.habits.count + journal.confirmed.count + journal.drafts.count
        let profile = try ProfileOutbox.committedCount(in: disk, account: account)
        let effort = try SessionRPEOutbox.committedCount(in: disk, account: account)
        return days + profile + effort
    }
}

extension TrainSyncService {
    /// What a log-out would delete of `account`'s training, by the wipe's own rule for what an expiry parks
    /// (`TrainStore.parkUnsentSessions`): its own workouts and the ownerless ones not on the demo list, unparked, as far
    /// as the store's read scope admits them. `open`: the one being logged. `unsent`: finished ones with a `PUT` or a
    /// completion queued, or a completion owed. Neither count is verified if a required fetch failed.
    func logOutLoss(of account: String) -> (unsent: Int?, open: Int?) {
        do { return try readLogOutLoss(of: account) } catch { return (nil, nil) }
    }

    private func readLogOutLoss(of account: String) throws -> (unsent: Int, open: Int) {
        let scope = store.readScope()
        guard scope != .nothing, account != Self.demoOwner else { return (0, 0) }
        let demo = Set(demoSessionIDs)
        let writes = Set(try store.fetchPendingOps().filter(\.writesSession).map(\.sessionId))
        let inProgress = SessionStatus.inProgress.rawValue
        let open = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.statusRaw == inProgress && $0.parkedFor == nil })
        let owed = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.parkedFor == nil && $0.pendingCompletion == true })
        var sessions: [UUID: LocalSession] = [:]
        let candidates = try store.context.fetch(open) + store.context.fetch(owed)
        for s in candidates { sessions[s.id] = s }
        for id in writes where sessions[id] == nil {
            if let s = try store.fetchStoredSession(id: id) { sessions[id] = s }
        }
        var loss = (unsent: 0, open: 0)
        for s in sessions.values where (s.owner == nil || s.owner == account) && !demo.contains(s.id) && scope.admits(s) {
            if s.statusRaw == inProgress {
                loss.open += 1
            } else if s.pendingCompletion || writes.contains(s.id) {
                loss.unsent += 1
            }
        }
        return loss
    }
}
