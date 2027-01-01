import Foundation
import SwiftData
import OSLog

/// The app's SwiftData container: Train's sessions being logged, its offline
/// library and upload outbox, (`ReadModels.swift`) every platform read model
/// the Repository caches, and (`LocalActivity.swift`) the activities and manual
/// sleep not yet confirmed. On disk in the App Group container (`init`), in memory for
/// tests, previews and demo data. Everything runs on the main context; documents are small.
@MainActor
final class TrainStore {
    /// Every route to the store passes the launch's store step first: an owed wipe that can't wait for the object wipe
    /// replaces the files before the container opens (`StoreReset`).
    static let shared = TrainStore(opening: liveConfiguration(), ledger: .live, orphans: .current(), now: Date(),
                                   checksLaunchOrder: true)

    static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "train")
    /// Every model the container holds: the schema, and what `rollBack` settles.
    static let models: [any PersistentModel.Type] = [LocalSession.self, LocalSessionExercise.self, LocalSet.self,
                                                     CachedExercise.self, CachedPlan.self, PendingTrainOp.self,
                                                     ImportMapping.self, PendingImport.self] + readModels + activityModels
    static let schema = Schema(models)

    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    /// On disk. False in memory: asked for (tests, previews, demo data), or the file couldn't be opened.
    let isDurable: Bool
    /// Asked for a file and got memory (`init`): what's in that file is out of reach, so a wipe can't take it, and
    /// what this store doesn't find may still be there (the demo's list isn't pruned against it, ADR 0019).
    let lostItsFile: Bool

    convenience init(inMemory: Bool = false) {
        self.init(configuration: Self.liveConfiguration(inMemory: inMemory))
    }

    static func liveConfiguration(inMemory: Bool = false) -> ModelConfiguration {
        // In memory, each instance gets its own name, so tests and previews never share a store.
        //
        // On disk the store lives in the App Group container: the app has the `group.dev.timkrebs.ryft` entitlement,
        // so `.automatic` resolves to `<group>/Library/Application Support/Train.store`. Builds from before the
        // entitlement wrote the same name into the app container, which `OrphanedStoreCleanup` deletes at launch.
        // A move to `groupContainer: .none` resolves to exactly that old path: it must delete (or deliberately migrate)
        // whatever is there before the container opens, or it reopens an earlier account's read models and pending
        // uploads, which sign-out never wiped.
        //
        // Never CloudKit: `.automatic` would start mirroring the health read models to iCloud the day the app gets an
        // iCloud capability.
        ModelConfiguration(inMemory ? "Train-\(UUID().uuidString)" : "Train", schema: schema, isStoredInMemoryOnly: inMemory,
                           groupContainer: .automatic, cloudKitDatabase: .none)
    }

    /// Tests: a store on disk at `url` (its own folder), never CloudKit. What only a file shows (external storage,
    /// a wipe's leftovers) is tested on it, never on the app's own store.
    convenience init(url: URL) {
        self.init(configuration: ModelConfiguration(schema: Self.schema, url: url, cloudKitDatabase: .none))
    }

    /// Tests: the launch's way in, on a store of their own.
    convenience init(url: URL, ledger: WipeLedger, orphans: OrphanedStoreCleanup.Locations, now: Date) {
        self.init(opening: ModelConfiguration(schema: Self.schema, url: url, cloudKitDatabase: .none), ledger: ledger,
                  orphans: orphans, now: now)
    }

    private convenience init(opening config: ModelConfiguration, ledger: WipeLedger,
                             orphans: OrphanedStoreCleanup.Locations, now: Date, checksLaunchOrder: Bool = false) {
        // The launch order, in Debug: `AuthService.shared` resolves the ledger before anything opens the app's store.
        // Opened first, the store step replaces nothing (`forStoreStep` is still nil), and whatever opened it could
        // build on it, a Repository included, before the launch's pass inside `AuthService.init`, which runs without
        // `onWipe`. UISmoke launches this way.
        assert(!checksLaunchOrder || Self.opensInLaunchOrder(ledger.resolvedAtLaunch,
                                                             environment: ProcessInfo.processInfo.environment),
               "TrainStore.shared opened before AuthService.shared resolved the wipe ledger")
        let entry = ledger.forStoreStep
        if StoreReset.replaces(entry, now: now), !StoreReset.holdsParkedWork(store: config.url),
           Self.needsObjectWipe(config) {
            ledger.storeStepLeftFiles = false
        } else {
            ledger.storeStepLeftFiles = StoreReset.run(entry: entry, store: config.url, orphans: orphans, now: now).leftFiles
        }
        self.init(configuration: config)
    }

    /// Codex r2 on #197, finding 2. A previous build may have queued erasures without a marker. Inspect the outbox
    /// before a reset would replace that file. A failed read leaves the file for the object wipe to handle.
    private static func needsObjectWipe(_ config: ModelConfiguration) -> Bool {
        guard !config.isStoredInMemoryOnly, FileManager.default.fileExists(atPath: config.url.path) else { return false }
        return autoreleasepool {
            do {
                let readOnly = ModelConfiguration(schema: schema, url: config.url, allowsSave: false, cloudKitDatabase: .none)
                let container = try ModelContainer(for: schema, configurations: readOnly)
                let ops = try container.mainContext.fetch(FetchDescriptor<PendingTrainOp>())
                return ops.contains(where: \.isAccountErasure)
            } catch {
                logWipeFailure(of: PendingTrainOp.self, error)
                return true
            }
        }
    }

    /// Debug's launch-order check. The unit-test host and previews open the store in any order: they never launch the
    /// app (`AppLauncher`).
    nonisolated static func opensInLaunchOrder(_ ledgerResolved: Bool, environment: [String: String]) -> Bool {
        ledgerResolved || environment["XCTestConfigurationFilePath"] != nil || environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private init(configuration config: ModelConfiguration) {
        do {
            container = try ModelContainer(for: Self.schema, configurations: config)
            isDurable = !config.isStoredInMemoryOnly
            lostItsFile = false
        } catch {
            // A store that can't be opened must not keep the app from launching.
            // Domain and code only: a store error's description can quote values.
            let e = error as NSError
            Self.log.error("Train store unavailable, using memory: \(e.domain, privacy: .public) \(e.code, privacy: .public)")
            let memory = ModelConfiguration("TrainFallback", schema: Self.schema, isStoredInMemoryOnly: true,
                                            cloudKitDatabase: .none)
            isDurable = false
            lostItsFile = true
            do {
                container = try ModelContainer(for: Self.schema, configurations: memory)
            } catch {
                fatalError("SwiftData can't create an in-memory store: \(error)")
            }
        }
        context.autosaveEnabled = true
        if let storeURL, !StoreReset.holdsParkedWork(store: storeURL), pendingOps().contains(where: \.isAccountErasure) {
            _ = markParkedWork()
        }
    }

    /// The open store's file; `nil` in memory (tests, previews, and the fallback when the file couldn't open).
    var storeURL: URL? {
        container.configurations.first { !$0.isStoredInMemoryOnly }?.url
    }

    /// False when the store refused: the changes stay pending in the context, and aren't in the file.
    @discardableResult
    func save() -> Bool {
        do {
            try context.save()
            return true
        } catch {
            // Domain and code only: a store error's description can quote values.
            let e = error as NSError
            Self.log.error("Train save failed: \(e.domain, privacy: .public) \(e.code, privacy: .public)")
            return false
        }
    }

    /// After a refused save, restore the context from the file and settle its reads. Every rollback goes through here.
    ///
    /// SwiftData below iOS 27 (seen on 26.1 and 26.5; 27.2 is right): after a rollback that took back deletes, the next
    /// fetch through the context, of whatever model, misses the rows the rollback restored; the fetch after it sees
    /// them. A count of another model settled it on 26.1, so try a count of each model on this path. If reads still fail,
    /// replay keeps the queued ops and confirms empty session lookups before treating them as discards.
    func rollBack() {
        context.rollback()
        for model in Self.models { settle(model) }
    }

    private func settle<T: PersistentModel>(_ model: T.Type) {
        _ = try? context.fetchCount(FetchDescriptor<T>())
    }

    // MARK: sessions

    /// Whose sessions Train's reads may show (RFT-124, Codex round 6). While an account's wipe is owed (it failed, and
    /// its rows are still readable), only that account's own signed-in session sees them; Demo sees only Demo's rows;
    /// anyone else (signed out, another account) sees nothing. With no wipe owed, everything unparked.
    enum ReadScope: Equatable {
        case everything
        /// Demo's own: `owner` demo, or an older build's session on the demo list.
        case demo(listed: Set<UUID>)
        case nothing

        /// The one rule. `owed`: the wipe ledger's entry (a scrub-only entry owes no rows). `account`: the signed-in one.
        static func resolve(owed: OwedWipe?, demo: Bool, account: String?,
                            demoSessions: @autoclosure () -> Set<UUID>) -> ReadScope {
            guard let owed, !owed.scrubOnly else { return .everything }
            if demo { return .demo(listed: demoSessions()) }
            if let account, account == owed.wipe.account { return .everything }
            return .nothing
        }

        func admits(_ s: LocalSession) -> Bool {
            switch self {
            case .everything: true
            case .demo(let listed): s.owner == TrainSyncService.demoOwner || (s.owner == nil && listed.contains(s.id))
            case .nothing: false
            }
        }
    }

    /// Asked by every account-backed read below (the active workout, history, lookups by id, and so the quick actions
    /// that follow the active workout). The app wires it to the wipe ledger and the binding (`ScreenModels`); unwired,
    /// everything.
    var readScope: @MainActor () -> ReadScope = { .everything }

    /// Every lookup by id (a deep link, history, a summary) goes through here, so a parked workout (`parkedFor`) is
    /// nobody's to open: another account's, or its own before it signs in again (RFT-124, Codex round 3). Only the
    /// wipe's park and `unpark` see parked rows, through their own fetches. And nothing `readScope` keeps out (round 6).
    func session(id: UUID) -> LocalSession? {
        storedSession(id: id).flatMap { readScope().admits($0) ? $0 : nil }
    }

    /// Best-effort lookup for display and counts. Replay uses `fetchStoredSession(id:)` to tell an error from a miss.
    func storedSession(id: UUID) -> LocalSession? {
        try? fetchStoredSession(id: id)
    }

    /// The replay's lookup skips `readScope` because ops are already bound. A read error must keep the op queued.
    func fetchStoredSession(id: UUID) throws -> LocalSession? {
        var d = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.id == id && $0.parkedFor == nil })
        d.fetchLimit = 1
        return try context.fetch(d).first
    }

    /// The workout being logged, if any (the newest one if several survived). Never a parked one (`parkedFor`), nor
    /// one `readScope` keeps out.
    func activeSession(admitting accepts: ((LocalSession) -> Bool)? = nil) -> LocalSession? {
        let raw = SessionStatus.inProgress.rawValue
        let scope = readScope()
        if scope == .nothing { return nil }
        var d = FetchDescriptor<LocalSession>(predicate: #Predicate { $0.statusRaw == raw && $0.parkedFor == nil },
                                              sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        if scope == .everything, accepts == nil { d.fetchLimit = 1 }
        return ((try? context.fetch(d)) ?? []).first { scope.admits($0) && (accepts?($0) ?? true) }
    }

    /// Finished sessions, newest first. Never a parked one (`parkedFor`), nor one `readScope` keeps out.
    func completedSessions(from: Date = .distantPast, to: Date = .distantFuture) -> [LocalSession] {
        let raw = SessionStatus.completed.rawValue
        let scope = readScope()
        if scope == .nothing { return [] }
        let d = FetchDescriptor<LocalSession>(
            predicate: #Predicate {
                $0.statusRaw == raw && $0.parkedFor == nil && $0.startedAt >= from && $0.startedAt <= to
            },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        let rows = (try? context.fetch(d)) ?? []
        return scope == .everything ? rows : rows.filter(scope.admits)
    }

    func insert(_ s: LocalSession) {
        context.insert(s)
        save()
    }

    func delete(_ s: LocalSession) {
        context.delete(s)
        save()
    }

    // MARK: library

    /// The library, without a parked workout's custom exercises (`CachedExercise.parkedFor`).
    func exercises() -> [Exercise] {
        let d = FetchDescriptor<CachedExercise>(predicate: #Predicate { $0.parkedFor == nil }, sortBy: [SortDescriptor(\.name)])
        return ((try? context.fetch(d)) ?? []).compactMap(\.exercise).filter { !$0.archived }
    }

    /// Never a parked workout's custom exercise, as `session(id:)`.
    func exercise(id: UUID) -> Exercise? {
        var d = FetchDescriptor<CachedExercise>(predicate: #Predicate { $0.id == id && $0.parkedFor == nil })
        d.fetchLimit = 1
        return (try? context.fetch(d))?.first?.exercise
    }

    func cache(exercises: [Exercise]) {
        let existing = Dictionary(((try? context.fetch(FetchDescriptor<CachedExercise>())) ?? []).map { ($0.id, $0) },
                                  uniquingKeysWith: { a, _ in a })
        for e in exercises {
            if let row = existing[e.id] {
                row.name = e.name
                row.kindRaw = e.kind.rawValue
                row.isCustom = e.isCustom
                row.payload = (try? APIClient.jsonEncoder.encode(e)) ?? row.payload
                row.updatedAt = .now
            } else {
                context.insert(CachedExercise(e))
            }
        }
        save()
    }

    func plans() -> [Plan] {
        let d = FetchDescriptor<CachedPlan>(sortBy: [SortDescriptor(\.name)])
        return ((try? context.fetch(d)) ?? []).compactMap(\.plan)
    }

    func plan(id: UUID) -> Plan? {
        var d = FetchDescriptor<CachedPlan>(predicate: #Predicate { $0.id == id })
        d.fetchLimit = 1
        return (try? context.fetch(d))?.first?.plan
    }

    func cache(plans: [Plan]) {
        let existing = Dictionary(((try? context.fetch(FetchDescriptor<CachedPlan>())) ?? []).map { ($0.id, $0) },
                                  uniquingKeysWith: { a, _ in a })
        for p in plans {
            if let row = existing[p.id] { row.update(p) } else { context.insert(CachedPlan(p)) }
        }
        save()
    }

    func removePlan(id: UUID) {
        try? context.delete(model: CachedPlan.self, where: #Predicate { $0.id == id })
        save()
    }

    // MARK: outbox

    func pendingOps() -> [PendingTrainOp] {
        (try? fetchPendingOps()) ?? []
    }

    func fetchPendingOps() throws -> [PendingTrainOp] {
        try context.fetch(FetchDescriptor<PendingTrainOp>(sortBy: [SortDescriptor(\.seq)]))
    }

    /// The workout's record takes priority. An older build queued an ownerless erasure for its signed-in account.
    func bindLegacyErasures(for binding: String?) {
        let signedInAccount = binding == TrainSyncService.demoOwner ? nil : binding
        var bound: [PendingTrainOp] = []
        for op in pendingOps() where op.canBindErasure {
            let session: LocalSession?
            // Only a successful lookup can establish that there is no recorded account.
            do { session = try fetchStoredSession(id: op.sessionId) } catch { continue }
            let fallback = op.createdAt < TrainSyncService.ownerRequired ? signedInAccount : nil
            guard let account = session?.legacyErasureAccount ?? fallback else { continue }
            op.account = account
            bound.append(op)
        }
        if !bound.isEmpty, !markParkedWork() || !save() {
            for op in bound { op.account = nil }
        }
    }

    /// Codex r2 on #197, finding 1. Stamp every new write so an unsent workout owes no erasure on discard.
    @discardableResult
    private func insertOp(_ kind: PendingTrainOp.Kind, seq: Int, subject: UUID, bodyweightKg: Double? = nil,
                          account: String?) -> PendingTrainOp {
        let op = PendingTrainOp(seq: seq, kind: kind, sessionId: subject, bodyweightKg: bodyweightKg, account: account)
        if op.writesSession { op.tracksPutTarget = true }
        context.insert(op)
        return op
    }

    /// `account`: whose op it is (`PendingTrainOp.account`).
    func enqueue(_ kind: PendingTrainOp.Kind, sessionID: UUID, bodyweightKg: Double? = nil, account: String? = nil) {
        let next = (pendingOps().last?.seq ?? 0) + 1
        insertOp(kind, seq: next, subject: sessionID, bodyweightKg: bodyweightKg, account: account)
        save()
    }

    /// Ahead of every op queued (a custom exercise's `POST`, O1): it depends on nothing, and a session's `PUT` sends the
    /// document as it is when it goes, so one queued before the exercise was made may already carry it.
    func enqueueAhead(_ kind: PendingTrainOp.Kind, subject: UUID, account: String?) {
        let first = (pendingOps().first?.seq ?? 1) - 1
        insertOp(kind, seq: first, subject: subject, account: account)
        save()
    }

    /// One op for `rewriteQueue`.
    struct QueuedOp: Equatable {
        let kind: PendingTrainOp.Kind
        /// `PendingTrainOp.sessionId`: the session's id, or the custom exercise's.
        let subject: UUID
        var bodyweightKg: Double?
        let account: String?
    }

    /// One change to the outbox, saved once (Codex round 1 on #164, finding 2): `old` go, `ahead` are queued ahead of every
    /// op (in their order), `behind` at the end. New seqs follow the queue as it was, so none reuses a deleted op's. A kill
    /// before the save leaves the file as it was, old ops included; a save the store refuses leaves the whole change
    /// pending in the context, as every refused save does. False then.
    @discardableResult
    func rewriteQueue(dropping old: [PendingTrainOp], ahead: [QueuedOp] = [], behind: [QueuedOp] = []) -> Bool {
        let queue = pendingOps()
        for op in old { context.delete(op) }
        _ = insertOps(around: queue, ahead: ahead, behind: behind)
        return save()
    }

    /// Stage a single queue edit. The caller owns the save and can cancel just these inserts on failure.
    func insertOps(around queue: [PendingTrainOp], ahead: [QueuedOp], behind: [QueuedOp]) -> [PendingTrainOp] {
        var first = queue.first?.seq ?? 1, last = queue.last?.seq ?? 0
        var added: [PendingTrainOp] = []
        for op in ahead.reversed() {
            first -= 1
            added.append(insertOp(op.kind, seq: first, subject: op.subject, bodyweightKg: op.bodyweightKg, account: op.account))
        }
        for op in behind {
            last += 1
            added.append(insertOp(op.kind, seq: last, subject: op.subject, bodyweightKg: op.bodyweightKg, account: op.account))
        }
        return added
    }

    func dequeue(_ op: PendingTrainOp) {
        // A discard can already have removed this op while its request was out.
        guard op.modelContext != nil else { return }
        let erasure = op.isAccountErasure
        context.delete(op)
        if save(), erasure { clearParkedMarkerIfEmpty() }
    }

    func dropOps(for sessionID: UUID) {
        try? context.delete(model: PendingTrainOp.self, where: #Predicate { $0.sessionId == sessionID })
        save()
    }

    // MARK: account

    /// Log out / account switch: keep parked Train work and erase the rest.
    /// Advanced by `wipe()` first: work started before it (an upload's answer, a read-model write) must not write into
    /// rows the wipe deleted (`TrainSyncService.Generation`, `ReadModelDrain`). The read-model writer saves inside it, so
    /// the wipe waits for a save in progress, then deletes what it saved.
    let epoch = StoreEpoch()

    @discardableResult
    func wipe() -> Bool {
        wipe(parkingActivitiesOf: nil, at: Date())
    }

    /// One owed wipe, the only way an account's wipe reaches the store: what it parks, dated from its first attempt; a
    /// workout from the latest expiry the wipe carries (`Wipe.workoutsParkedAt`, Codex round 9).
    @discardableResult
    func wipe(_ wipe: AuthService.Wipe) -> Bool {
        self.wipe(parkingActivitiesOf: wipe.parking, workoutsOf: wipe.trainParking, at: wipe.since,
                  parkingWorkoutsAt: wipe.workoutsParkedAt, accountWipe: wipe)
    }

    /// The platform confirmed account deletion, settling the workout erasures for that account.
    func purgeErasures(forDeletedAccount account: String) {
        guard let ops = fetched(PendingTrainOp.self) else { return }
        let erasures = ops.filter { $0.isAccountErasure && $0.account == account }
        // Save pending changes first so a rollback only restores the erasures.
        guard !erasures.isEmpty, save() else { return }
        for op in erasures { context.delete(op) }
        guard save() else {
            rollBack()
            return
        }
        clearParkedMarkerIfEmpty()
    }

    /// Activities and workouts parked for the same account (tests, and every caller before `Wipe.trainParking`).
    @discardableResult
    func wipe(parkingActivitiesOf account: String?, at now: Date,
              demoSessions: Set<UUID> = TrainStore.listedDemoSessions()) -> Bool {
        wipe(parkingActivitiesOf: account, workoutsOf: account, at: now, demoSessions: demoSessions)
    }

    /// The same, keeping what a session expiry parks (design.md §8.4): of the activity tables, exactly `account`'s
    /// unconfirmed or recording `LocalActivity` rows and their chunks, and its unconfirmed `LocalManualSleep`, marked
    /// `parkedAt` (`now` unless already parked, so the 30-day limit never restarts). Every other row of those tables
    /// goes, any account's. `nil`: they all go (sign-out, deletion, another account). A5 parks the account's
    /// `LocalPrivacyZone` rows too; A3b deletes vault keys first.
    ///
    /// True when the store took every step: each delete and fetch here succeeded, the final save was accepted, and the
    /// store is on the file it was asked for. False: the file may still hold the account's data, and `AuthService` keeps
    /// the ledger's entry, so no account is published over it. A step that fails doesn't stop the ones after it, with two
    /// exceptions: a failed read of Train's sessions, outbox or custom exercises stops the wipe before it changes
    /// anything (Codex round 5); and when parking can't read the activities, every chunk stays, because a kept chunk is the only copy of a
    /// track. Those rows carry no `parkedAt`, so the 30-day limit doesn't reach them until an account signs in.
    ///
    /// True doesn't prove the rows are gone: nothing counts them afterwards. (A row only inserted into a table that goes
    /// by batch delete is written by the first save, `markParked`, so the batch delete takes it: since Codex round 4 that
    /// gap is closed.) Parked rows stay, as they should. Nothing
    /// outside this store is covered. A store that was asked to run in memory reports true: it has no file to reach.
    ///
    /// Train parks too, for `workoutsOf` (`Wipe.trainParking`; RFT-124, Codex rounds 2 and 3): its unsent workout (its
    /// own or ownerless, not demo's, and a `PUT` or completion queued or a completion owed, so the platform hasn't
    /// confirmed its latest revision) is the only copy of the user's training, claimed or quarantined alike, so it stays,
    /// with its exercises and sets and the custom exercises it uses, marked `parkedFor` `workoutsOf`. A queued
    /// completion's body weight goes onto the session and the completion stays owed (`pendingCompletion`): its ops go
    /// with the other writes, so nothing parked can be sent, and `unpark` queues them again. What an earlier wipe parked
    /// stays parked for its account: the row is the only copy. A wipe without `workoutsOf` (a sign-out, a deletion,
    /// another account with no expiry owed) parks nothing new, and still keeps every row parked for any account (Codex
    /// round 4: B's sign-out took A's parked workouts). `demoSessions`: the demo list
    /// (`TrainSyncService.demoSessionsKey`), whose sessions are demo's.
    ///
    /// The parking marks reach the file before anything is deleted (Codex round 4): a batch delete of the outbox goes
    /// straight to the file, so a kill between it and an unsaved mark lost the only sign the workout was unsent. When the
    /// marks (or the marker that keeps `StoreReset` off parked rows) can't be written, nothing is deleted and the wipe
    /// reports false.
    ///
    /// `parkingWorkoutsAt`: the date a workout parked here for the first time carries (`now` when nil); one parked
    /// already keeps its own, so the 30 days never restart.
    @discardableResult
    func wipe(parkingActivitiesOf account: String?, workoutsOf trainAccount: String?, at now: Date,
              parkingWorkoutsAt: Date? = nil, demoSessions: Set<UUID> = TrainStore.listedDemoSessions(),
              accountWipe: AuthService.Wipe? = nil) -> Bool {
        epoch.advance()
        // Codex round 5: sessions, outbox and custom exercises are read before anything changes. A read that fails
        // changes nothing and the wipe stays owed: without them nothing says what's parked, and a guess deletes it.
        guard let kept = parkUnsentSessions(for: trainAccount, demoSessions: demoSessions,
                                            at: parkingWorkoutsAt ?? now, wipe: accountWipe) else { return false }
        guard markParked(kept) else { return false }
        if let account, !account.isEmpty {
            guard reconcileCheckins(for: account, now: now, parking: true),
                  moveScopedOutboxes(for: account, now: now, parking: true) else { return false }
        }
        let deleteKind = PendingTrainOp.Kind.delete.rawValue
        let demo: String? = TrainSyncService.demoOwner
        let unkeptOps = #Predicate<PendingTrainOp> {
            $0.kindRaw != deleteKind || $0.account == demo
        }
        // An array, so every step runs, in this order, whatever the ones before it did.
        let steps = [
            // One by one, the way `PendingImport` goes below. A batch delete of `LocalSet` or `LocalSessionExercise`
            // throws on saved rows (their inverse), and none sees a session that was only inserted, which the `save()`
            // below would then write. Children first, orphans included: the save is measurably faster than when the
            // sessions' cascade finds them. A parked workout's rows stay.
            deleteEach(LocalSet.self, keeping: { kept.has($0.exercise?.session?.id) }),
            deleteEach(LocalSessionExercise.self, keeping: { kept.has($0.session?.id) }),
            deleteEach(LocalSession.self, keeping: { kept.has($0.id) }) { session in
                // Read now: a live workout still holds this row until the account change, and reading either list on
                // a deleted row is a fatal error unless it was resolved before the delete.
                _ = (session.deletedSetIDs, session.deletedExerciseIDs)
            },
            kept.exercises.isEmpty ? batchDelete(CachedExercise.self)
                : deleteEach(CachedExercise.self, keeping: { kept.exercises.contains($0.id) }),
            batchDelete(CachedPlan.self),
            batchDelete(PendingTrainOp.self, where: unkeptOps),
            // The import's remembered matches are the account's too (training import design §4, §10).
            batchDelete(ImportMapping.self),
            // And its import job, never uploaded for another account (design §7). One by one: its payload is external
            // storage, and only deleting the object is sure to take that file (the whole imported history) with it. On
            // the iOS 27 simulator SwiftData's batch delete removed it too; on iOS 18.6 that's unmeasured.
            deleteEach(PendingImport.self),
            batchDelete(CachedDay.self),
            batchDelete(CachedTrend.self),
            batchDelete(CachedInsight.self),
            batchDelete(CachedUser.self),
            batchDelete(CachedSleepRange.self),
            batchDelete(CachedWorkout.self),
            wipeDocuments(parkingFor: account),
            wipeActivities(parking: account, at: now),
            // Last, and not a reason to skip it: with nothing pending it succeeds with nothing to do, so it can't
            // stand for the steps above.
            save(),
        ]
        let wiped = steps.allSatisfy { $0 } && !lostItsFile
        if wiped, kept.isEmpty { clearParkedMarkerIfEmpty() }
        return wiped
    }

    /// The wipe's first durable step: the marker `StoreReset` reads, then one save of the parking marks. False stops
    /// the wipe before its first delete.
    private func markParked(_ kept: ParkedTrain) -> Bool {
        if !kept.isEmpty, !markParkedWork() { return false }
        return save()
    }

    func markParkedWork() -> Bool {
        guard let storeURL else { return true }
        return StoreReset.markParkedWork(store: storeURL)
    }

    /// Codex r2 on #197, finding 2. Clear the reset guard only after a save and a successful read of all parked work.
    func clearParkedMarkerIfEmpty() {
        guard let storeURL, StoreReset.holdsParkedWork(store: storeURL),
              let ops = try? fetchPendingOps(), !ops.contains(where: \.isAccountErasure),
              (try? context.fetchCount(FetchDescriptor<LocalSession>(predicate: #Predicate { $0.parkedFor != nil }))) == 0,
              (try? context.fetchCount(FetchDescriptor<CachedExercise>(predicate: #Predicate { $0.parkedFor != nil }))) == 0
        else { return }
        StoreReset.clearParkedWork(store: storeURL)
    }

    private static let parkedOutbox = "parked.outbox.v1."

    // The feature stores use independent contexts. Read committed bytes after markParked's
    // save and move the rows atomically. Only parked keys use fetchedAt as the expiry clock.
    private func moveScopedOutboxes(for account: String, now: Date, parking: Bool) -> Bool {
        let writer = ModelContext(container)
        writer.autosaveEnabled = false
        let cutoff = now.addingTimeInterval(-ActivityStore.parkingLimit)
        do {
            for prefix in ["journal.outbox.v1.", "profile.edits.v1.", "recovery.effort.v1."] {
                let active = prefix + account
                let parked = Self.parkedOutbox + active
                let query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == active || $0.key == parked })
                let rows = try writer.fetch(query)
                let live = rows.first { $0.key == active }
                let held = rows.first { $0.key == parked }
                // A new active queue is authoritative. Never overwrite it on a retry.
                if let live, parking {
                    if let held {
                        held.data = live.data
                        held.fetchedAt = now
                        writer.delete(live)
                    } else {
                        live.key = parked
                        live.fetchedAt = now
                    }
                } else if let held {
                    if live != nil || held.fetchedAt < cutoff {
                        writer.delete(held)
                    } else if !parking {
                        held.key = active
                    }
                }
            }
            if writer.hasChanges { try writer.save() }
            return true
        } catch {
            return false
        }
    }

    private func wipeDocuments(parkingFor account: String?) -> Bool {
        guard let account, !account.isEmpty else { return batchDelete(CachedDocument.self) }
        let checkins = RecoveryCheckinStore.parkedPrefix + account
        let journal = Self.parkedOutbox + "journal.outbox.v1." + account
        let profile = Self.parkedOutbox + "profile.edits.v1." + account
        let effort = Self.parkedOutbox + "recovery.effort.v1." + account
        let purge = #Predicate<CachedDocument> {
            $0.key != checkins && $0.key != journal && $0.key != profile && $0.key != effort
        }
        return batchDelete(CachedDocument.self, where: purge)
    }

    @discardableResult
    func resumeCheckins(for account: String, now: Date) -> Bool {
        reconcileCheckins(for: account, now: now, parking: false)
    }

    // Reconcile before changing either unique key. A late save can leave both rows. Keep
    // disjoint days and use the newer snapshot for overlaps (active wins a timestamp tie).
    private func reconcileCheckins(for account: String, now: Date, parking: Bool) -> Bool {
        typealias Entry = RecoveryCheckinStore.Pending
        let active = RecoveryCheckinStore.pendingKey
        let parked = RecoveryCheckinStore.parkedPrefix + account
        let query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == active || $0.key == parked })
        guard let rows = try? context.fetch(query) else { return false }
        guard parking || rows.contains(where: { $0.key == parked }) else { return true }
        guard !rows.isEmpty else { return true }
        let cutoff = now.addingTimeInterval(-ActivityStore.parkingLimit)
        var byDay: [String: Entry] = [:]
        var newest: Date?
        for row in rows.sorted(by: {
            $0.fetchedAt == $1.fetchedAt ? $0.key == parked && $1.key == active : $0.fetchedAt < $1.fetchedAt
        }) where row.key == active || row.fetchedAt >= cutoff {
            guard let entries = WireCoding.decode([Entry].self, row.data) else { return false }
            for entry in entries where entry.account == account {
                byDay[entry.date] = entry
                newest = row.fetchedAt
            }
        }
        // Save unrelated changes first. A failed merge must leave both committed originals
        // intact and block replay or replacement until the next successful read.
        guard save() else { return false }
        let target = parking ? parked : active
        if let newest, let destination = rows.first(where: { $0.key == target }) ?? rows.first {
            guard let data = WireCoding.encode(byDay.values.sorted { $0.date < $1.date }) else { return false }
            let firstPark = rows.first { $0.key == parked && $0.fetchedAt >= cutoff }?.fetchedAt
            destination.key = target
            destination.data = data
            destination.fetchedAt = parking ? (firstPark ?? now) : newest
            for row in rows where row !== destination { context.delete(row) }
        } else {
            for row in rows { context.delete(row) }
        }
        guard save() else {
            rollBack()
            return false
        }
        return true
    }

    private func wipeActivities(parking account: String?, at now: Date) -> Bool {
        // Chunks have no relationship to their row (batch deletes skip cascades), so they go explicitly, orphans
        // included.
        guard let account else {
            return [batchDelete(ActivityTrackChunk.self), batchDelete(LocalActivity.self),
                    batchDelete(LocalManualSleep.self)].allSatisfy { $0 }
        }
        var kept: [UUID] = []
        let rows = fetched(LocalActivity.self)
        for row in rows ?? [] {
            if row.account == account, row.isUnconfirmedOrRecording {
                row.parkedAt = row.parkedAt ?? now
                kept.append(row.id)
            } else {
                context.delete(row)
            }
        }
        // Without the rows nothing says which chunks are parked work, so a failed read takes none of them.
        let chunks = rows != nil && batchDelete(ActivityTrackChunk.self,
                                                where: #Predicate { $0.account != account || !kept.contains($0.activityID) })
        let nights = fetched(LocalManualSleep.self)
        for night in nights ?? [] {
            if night.account == account, night.isUnconfirmed {
                night.parkedAt = night.parkedAt ?? now
            } else {
                context.delete(night)
            }
        }
        return chunks && nights != nil
    }

    /// What a wipe keeps of Train (`wipe`): the parked workouts' ids and the custom exercises they use.
    struct ParkedTrain {
        var sessions: Set<UUID> = []
        var exercises: Set<UUID> = []
        var hasErasures = false
        var isEmpty: Bool { sessions.isEmpty && exercises.isEmpty && !hasErasures }

        func has(_ id: UUID?) -> Bool { id.map(sessions.contains) ?? false }
    }

    /// The demo list as `TrainSyncService.shared` keeps it.
    nonisolated static func listedDemoSessions(_ defaults: UserDefaults = .standard) -> Set<UUID> {
        Set((defaults.stringArray(forKey: TrainSyncService.demoSessionsKey) ?? []).compactMap(UUID.init(uuidString:)))
    }

    /// Marks the parked workouts: with an `account` (an expiry), its unsent ones (its own on record, or ownerless and
    /// not on the demo list; a `PUT` or completion queued or a completion owed), for `account`; and always, whatever the
    /// wipe, those already parked, for whoever they were parked for (Codex round 4). The one rule, whether the workout
    /// was claimed or is quarantined: a claimed one whose first upload an expiry interrupted is no less the only copy
    /// (Codex round 3). A queued completion's body weight goes onto the session, and the completion stays owed.
    ///
    /// Nil, with nothing marked, when the sessions, the outbox or the custom exercises can't be read (Codex round 5): all
    /// three are read before the first mark, so the wipe can stop with the file as it was.
    private func parkUnsentSessions(for account: String?, demoSessions: Set<UUID>, at now: Date,
                                    wipe: AuthService.Wipe?) -> ParkedTrain? {
        guard let sessions = fetched(LocalSession.self), let ops = fetched(PendingTrainOp.self),
              let cachedExercises = fetched(CachedExercise.self) else { return nil }
        var parked = ParkedTrain()
        // Exercise → the account its workout is parked for.
        var used: [UUID: String] = [:]
        for s in sessions {
            let writes = ops.filter { $0.sessionId == s.id && $0.writesSession }
            let leavers = account.map { (s.owner == nil || s.owner == $0) && !demoSessions.contains(s.id) } ?? false
            let unsent = s.parkedFor == nil && leavers && (s.pendingCompletion || !writes.isEmpty)
            guard let holder = s.parkedFor ?? (unsent ? account : nil) else { continue }
            s.preserveLegacyWrites(in: writes)
            if let complete = writes.filter({ $0.kind == .complete }).max(by: { $0.seq < $1.seq }) {
                s.pendingCompletion = true
                if let kg = complete.bodyweightKg { s.bodyweightKg = kg }
            }
            s.parkedFor = holder
            // The first park's date: a later wipe doesn't restart the 30 days (`deleteExpiredParked`).
            s.parkedAt = s.parkedAt ?? now
            parked.sessions.insert(s.id)
            for id in s.exercises.map(\.exerciseId) { used[id] = used[id] ?? holder }
        }
        for exercise in cachedExercises where exercise.isCustom {
            guard let holder = used[exercise.id] else { continue }
            exercise.parkedFor = exercise.parkedFor ?? holder
            parked.exercises.insert(exercise.id)
        }
        // A resumed wipe can run before Train starts replay. Record the leaving account in the parking save.
        for op in ops where op.isAccountErasure {
            if let wipe, op.canBindErasure, op.createdAt < TrainSyncService.ownerRequired {
                if wipe.reason?.isDeletion == true {
                    context.delete(op)
                    continue
                }
                if let leaving = wipe.account, leaving != TrainSyncService.demoOwner {
                    op.account = leaving
                } else {
                    op.legacyErasureUnresolved = true
                }
            }
            parked.hasErasures = true
        }
        if !parked.sessions.isEmpty {
            Self.log.notice("Train: \(parked.sessions.count, privacy: .public) unsent workouts parked by a wipe")
        }
        return parked
    }

    /// The account a wipe parked workouts for (`wipe`) signed in again: they're back, each with its `PUT` (and its owed
    /// completion) queued again for its owner on record. A claimed one goes for the account; a quarantined one (no owner)
    /// is counted in Sync details and goes nowhere until the user claims it (`TrainSyncService`). Its custom exercises
    /// are in the library again. Returns how many workouts came back.
    ///
    /// One save (Codex round 5): the cleared marks, a claimed workout's custom exercise `POST`s (the wipe took their ops
    /// with the outbox, and the platform refuses a `PUT` that names an exercise it lacks; a resend updates the same id,
    /// API.md), each ahead of every op, then its `PUT` and owed `COMPLETE`. A quarantined workout's exercises wait for the
    /// claim, which queues them (`TrainSyncService.adopt`). When the save fails, every change here is taken back and the
    /// workouts stay parked; the marker that keeps `StoreReset` off them goes only after the save, once none is left.
    @discardableResult
    func unpark(account: String, now: Date = Date()) -> Int {
        _ = moveScopedOutboxes(for: account, now: now, parking: false)
        let owner: String? = account
        let sessions = (try? context.fetch(FetchDescriptor<LocalSession>(predicate: #Predicate { $0.parkedFor == owner }))) ?? []
        let exercises = (try? context.fetch(FetchDescriptor<CachedExercise>(predicate: #Predicate { $0.parkedFor == owner })))
            ?? []
        guard !sessions.isEmpty || !exercises.isEmpty else { return 0 }
        let custom = Set(((try? context.fetch(FetchDescriptor<CachedExercise>(predicate: #Predicate { $0.isCustom }))) ?? [])
            .map(\.id))
        let queue = pendingOps()
        var ahead = (queue.first?.seq ?? 1) - 1, behind = queue.last?.seq ?? 0
        var inserted: [PendingTrainOp] = []
        func insert(_ kind: PendingTrainOp.Kind, _ subject: UUID, seq: Int, kg: Double? = nil, account: String?) {
            inserted.append(insertOp(kind, seq: seq, subject: subject, bodyweightKg: kg, account: account))
        }
        for exercise in exercises { exercise.parkedFor = nil }
        let parkedAt = Dictionary(uniqueKeysWithValues: sessions.map { ($0.id, $0.parkedAt) })
        for s in sessions.sorted(by: { $0.startedAt < $1.startedAt }) {
            s.parkedFor = nil
            s.parkedAt = nil
            if let sessionOwner = s.owner {
                let needed = Set(s.exercises.map(\.exerciseId)).intersection(custom)
                for id in needed.sorted(by: { $0.uuidString < $1.uuidString })
                where !queue.contains(where: { $0.kind == .exercise && $0.sessionId == id && $0.account == sessionOwner })
                    && !inserted.contains(where: { $0.kind == .exercise && $0.sessionId == id && $0.account == sessionOwner }) {
                    insert(.exercise, id, seq: ahead, account: sessionOwner)
                    ahead -= 1
                }
            }
            behind += 1
            insert(.put, s.id, seq: behind, account: s.owner)
            if s.pendingCompletion {
                behind += 1
                insert(.complete, s.id, seq: behind, kg: s.bodyweightKg, account: s.owner)
            }
        }
        guard save() else {
            // Parked as before: the file still says so, and so does this context now.
            for op in inserted { context.delete(op) }
            for exercise in exercises { exercise.parkedFor = account }
            for s in sessions {
                s.parkedFor = account
                s.parkedAt = parkedAt[s.id] ?? nil
            }
            Self.log.error("Train: an unpark wasn't saved; the workouts stay parked")
            return 0
        }
        clearParkedMarkerIfEmpty()
        return sessions.count
    }

    /// Parked workouts older than `ActivityStore.parkingLimit` (30 days, as parked activities), whoever's, with their
    /// exercises and sets, and the parked custom exercises no workout left uses (RFT-124, residual risk 3). At launch
    /// and in the nightly compaction, next to `ActivityStore.deleteExpiredParked`. The wipe's read-first rule: sessions
    /// and custom exercises are read before anything changes, and a failed read changes nothing. False when a read or
    /// a save failed: its changes are rolled back, the rows stay parked, so invisible, and the next launch tries again; their dates are the debt,
    /// nothing else has to remember it. A workout parked before `parkedAt` existed is dated now.
    @discardableResult
    func deleteExpiredParked(now: Date = Date()) -> Bool {
        guard let sessions = fetched(LocalSession.self), let cached = fetched(CachedExercise.self) else { return false }
        let cutoff = now.addingTimeInterval(-ActivityStore.parkingLimit)
        // The outbox writers use independent contexts. Read committed keys so a cached
        // parked row cannot cause a now-active document to be deleted.
        let writer = ModelContext(container)
        writer.autosaveEnabled = false
        let stale = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.fetchedAt < cutoff })
        do {
            for row in try writer.fetch(stale) where row.key.hasPrefix(Self.parkedOutbox)
                || row.key.hasPrefix(RecoveryCheckinStore.parkedPrefix) {
                writer.delete(row)
            }
            if writer.hasChanges { try writer.save() }
        } catch {
            return false
        }
        let parked = sessions.filter { $0.parkedFor != nil }
        guard !parked.isEmpty || cached.contains(where: { $0.parkedFor != nil }) else { return true }
        // What's pending first, so a refusal below rolls back only this: its deletes never ride along with a later save
        // (the live workout's) and fail it too.
        guard save() else { return false }
        for s in parked where s.parkedAt == nil { s.parkedAt = now }
        let expired = parked.filter { ($0.parkedAt ?? now) < cutoff }
        let gone = Set(expired.map(\.id))
        let used = Set(sessions.filter { !gone.contains($0.id) }.flatMap { $0.exercises.map(\.exerciseId) })
        let exercises = cached.filter { $0.parkedFor != nil && !used.contains($0.id) }
        for s in expired {
            // Read now: reading either list on a deleted row is a fatal error unless it was resolved before the delete.
            _ = (s.deletedSetIDs, s.deletedExerciseIDs)
            // Cascades to its exercises and sets.
            context.delete(s)
        }
        for exercise in exercises { context.delete(exercise) }
        guard save() else {
            rollBack()
            Self.log.error("Train: expired parked workouts weren't deleted; the next launch tries again")
            return false
        }
        if !expired.isEmpty {
            Self.log.notice("Train: \(expired.count, privacy: .public) parked workouts deleted after 30 days")
        }
        clearParkedMarkerIfEmpty()
        return true
    }

    /// The wipe's steps report instead of `try?`, and log domain and code only (a store error's description can quote
    /// values).
    private func batchDelete<T: PersistentModel>(_ type: T.Type, where predicate: Predicate<T>? = nil) -> Bool {
        do {
            try context.delete(model: type, where: predicate)
            return true
        } catch {
            Self.logWipeFailure(of: type, error)
            return false
        }
    }

    private func deleteEach<T: PersistentModel>(_ type: T.Type, keeping keep: (T) -> Bool = { _ in false },
                                                resolving resolve: (T) -> Void = { _ in }) -> Bool {
        guard let rows = fetched(type) else { return false }
        for row in rows where !keep(row) {
            resolve(row)
            context.delete(row)
        }
        return true
    }

    private func fetched<T: PersistentModel>(_ type: T.Type) -> [T]? {
        do {
            return try context.fetch(FetchDescriptor<T>())
        } catch {
            Self.logWipeFailure(of: type, error)
            return nil
        }
    }

    private static func logWipeFailure<T: PersistentModel>(of type: T.Type, _ error: Error) {
        let e = error as NSError
        Self.log.error("Train wipe of \(String(describing: type), privacy: .public): \(e.domain, privacy: .public) \(e.code, privacy: .public)")
    }
}
