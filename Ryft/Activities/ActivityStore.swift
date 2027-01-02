import Foundation
import Observation
import SwiftData
import os

/// The only reader and writer of the activity rows (`LocalActivity`, `ActivityTrackChunk`, `LocalManualSleep`;
/// ADR 0004). It runs on the main context of the account's store, one save per write.
///
/// - **Scoped to the account.** Every fetch is filtered by the signed-in account (design.md §8.4): another
///   account's rows can't be shown or sent, even before `purge(notBelongingTo:)` ran. Signed out, reads return
///   nothing and writes write nothing.
/// - **Demo data** reads and writes a store of its own in memory, as `"demo"`, so nothing typed in demo mode
///   reaches the account's store or its uploads (as the Repository keeps demo's read models apart).
/// - **The queue is the rows.** A row needs uploading while `localRevision > confirmedRevision` or while it's a
///   tombstone (`unconfirmed()`); the uploader (A2) confirms the revision it sent.
/// - **Snapshots out.** Callers get value copies, never the models.
@MainActor
@Observable
final class ActivityStore {
    /// Whose rows demo data's store holds.
    static let demoAccount = "demo"
    static let log = Logger(subsystem: "dev.timkrebs.ryft", category: "activities")

    /// Bumped by every write: whoever read snapshots reads again.
    private(set) var revision = 0

    @ObservationIgnored private let liveStore: Persistence
    @ObservationIgnored private let clock: AppClock
    @ObservationIgnored private let signedInAccount: @MainActor () -> String?
    @ObservationIgnored private let isDemo: @MainActor () -> Bool
    @ObservationIgnored private var demoStoreInstance: TrainStore?
    @ObservationIgnored private var uploadSupported: @MainActor () -> Bool = { false }
    @ObservationIgnored private var canFinishRecording: @MainActor () -> Bool = { true }

    /// `account` is asked on every call (the signed-in account's id, nil when signed out).
    init(store: Persistence, clock: AppClock, account: @escaping @MainActor () -> String?,
         isDemo: @escaping @MainActor () -> Bool = { false }) {
        liveStore = store
        self.clock = clock
        signedInAccount = account
        self.isDemo = isDemo
    }

    /// The environment's store, account and demo switch (`AppEnvironment.activities`).
    convenience init(env: AppEnvironment) {
        self.init(store: env.persistence, clock: env.clock,
                  account: { [weak env] in env?.auth.accountID },
                  isDemo: { [weak env] in env?.isDemo ?? false })
        uploadSupported = { [weak env] in env?.api.publishesActivities == true }
        canFinishRecording = { [weak env] in
            guard let env else { return false }
            return !env.auth.isLeaving && !env.auth.isDeletingAccount
        }
    }

    /// Whose rows reads see and writes create: the signed-in account, demo data's own, or nobody.
    var account: String? { isDemo() ? Self.demoAccount : signedInAccount() }

    /// False when the store lives in memory only (it couldn't be opened on disk, demo data, tests): a recording
    /// won't survive the app closing, and pre-start says so (design.md §3.9).
    var isDurable: Bool { store.isDurable }

    private var store: Persistence {
        guard isDemo() else { return liveStore }
        if let demo = demoStoreInstance { return demo }
        let demo = TrainStore(inMemory: true)
        demoStoreInstance = demo
        return demo
    }

    private var context: ModelContext { store.context }

    /// Where `account`'s rows live: demo data's store for `demoAccount` (only while it exists), else the account's.
    private func storeHolding(_ account: String) -> Persistence {
        if account == Self.demoAccount, let demo = demoStoreInstance { return demo }
        return liveStore
    }
    private var now: Date { clock.now() }
    /// A missing route stops this launch, including foreground and manual retry.
    private(set) var activityRoutesMissing = false
    @ObservationIgnored private(set) var summarySession = UUID()

    func markActivityRoutesMissing() { activityRoutesMissing = true }

    // MARK: reads

    /// Recovery drafts belong to the recorder and its pill. A history row would count wall time
    /// through pauses and interruptions. Promotion clears the header and exposes the frozen totals.
    private func historySnapshots(_ descriptor: FetchDescriptor<LocalActivity>) -> [LocalActivitySnapshot] {
        fetch(descriptor).compactMap { row in
            if row.phaseRaw != LocalActivity.savedPhase, row.headerData != nil { return nil }
            return row.snapshot
        }
    }

    /// The account's activities that start on `day` (local, `yyyy-MM-dd`), oldest first: saved documents,
    /// tombstones and recordings. Confirmed rows are included until compaction; `needsUpload` tells them apart.
    func snapshots(onDay day: String) -> [LocalActivitySnapshot] {
        _ = revision
        guard let account, let start = DayFormat.date(from: day) else { return [] }
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let d = FetchDescriptor<LocalActivity>(
            predicate: #Predicate { $0.account == account && $0.start >= start && $0.start < end },
            sortBy: [SortDescriptor(\.start)])
        return historySnapshots(d)
    }

    /// The account's activities among `ids`, in no particular order: one fetch, only those rows (My Day: where a
    /// day's platform rows are on this iPhone, wherever they start now).
    func snapshots(ids: [UUID]) -> [LocalActivitySnapshot] {
        _ = revision
        guard let account, !ids.isEmpty else { return [] }
        let d = FetchDescriptor<LocalActivity>(predicate: #Predicate { ids.contains($0.id) && $0.account == account })
        return historySnapshots(d)
    }

    /// One of the account's activities.
    func snapshot(id: UUID) -> LocalActivitySnapshot? {
        _ = revision
        return row(id)?.snapshot
    }

    /// What the uploader sends, in the order the rows were created: edits the platform hasn't confirmed, and
    /// tombstones. A recording isn't here until Save gives it a revision.
    func unconfirmed() -> [LocalActivitySnapshot] {
        _ = revision
        guard let account else { return [] }
        let d = FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account == account },
                                               sortBy: [SortDescriptor(\.createdAt)])
        return fetch(d).filter { $0.localRevision > $0.confirmedRevision || $0.deletedAt != nil }.map(\.snapshot)
    }

    /// The account's manual sleep for the night that ends on `day`, if any.
    func manualSleep(onDay day: String) -> ManualSleepSnapshot? {
        _ = revision
        return sleepRow(day)?.snapshot
    }

    // MARK: documents

    /// Add activity: a new document at revision 1, waiting for its first upload. Nil when signed out.
    @discardableResult
    func save(manual draft: ActivityDraft) -> LocalActivitySnapshot? {
        guard let account, draft.validEffort, !context.hasChanges || store.save() else { return nil }
        let row = LocalActivity(account: account, sport: draft.sport, origin: .manual, start: draft.start,
                                end: draft.end, movingSec: max(0, draft.end.timeIntervalSince(draft.start)),
                                distanceM: draft.distanceM, perceivedEffort: draft.perceivedEffort, notes: draft.notes,
                                localRevision: 1, createdAt: now)
        row.createdWithUploadSupport = uploadSupported()
        row.timezone = draft.timezone.identifier
        row.inputRaw = ActivityContract.ActivityPut.Input.manual.rawValue
        row.variant = draft.variant
        row.formatRaw = draft.format?.rawValue
        row.rpe = draft.rpe
        row.pausesData = Data("[]".utf8)
        context.insert(row)
        return commitActivity() ? row.snapshot : nil
    }

    /// Finish once under the owner and UUID captured at Start. Only the summary enters the ordinary
    /// revision queue. GPS measures the activity, never grants permission to store a route.
    @discardableResult
    // swiftlint:disable:next function_parameter_count
    func saveRecording(id: UUID, owner: String, sport: Sport, startedAt: Date, endedAt: Date,
                       snapshot: TrackSnapshot, gps: Bool, treadmillMetres: Double? = nil,
                       replacing checkpoint: RecordingCheckpoint? = nil) -> LocalActivitySnapshot? {
        let savedAt = now
        let elapsed = endedAt.timeIntervalSince(startedAt)
        guard !owner.isEmpty, !isDemo(), owner == account, canFinishRecording(), snapshot.state == .finished,
              elapsed.isFinite, elapsed > 0, elapsed <= 86_400, endedAt <= savedAt,
              snapshot.elapsedSec == elapsed, snapshot.movingSec > 0, snapshot.movingSec <= elapsed else { return nil }

        guard let timing = RecordingTiming(snapshot, start: startedAt, end: endedAt) else { return nil }
        let measured = gps && sport.hasGPS
        let gpsStart = snapshot.startedWithGPS ?? measured
        guard !gpsStart || sport.hasGPS, !measured || gpsStart else { return nil }
        let input: ActivityContract.ActivityPut.Input = gpsStart ? .gps : .timer
        let treadmill = sport == .indoorRunning && !gps && snapshot.distanceM == 0 && snapshot.gps == .off
        if let treadmillMetres {
            guard treadmill, AddActivityModel.distanceRange.contains(treadmillMetres) else { return nil }
        }
        let metres = measured ? snapshot.distanceM : (treadmillMetres ?? 0)
        let ascent = measured ? snapshot.ascentM : nil
        let descent = measured ? snapshot.descentM : nil
        guard metres.isFinite, metres >= 0,
              metres == 0 || ((snapshot.movingSec / metres * 1_000).isFinite && (metres / snapshot.movingSec * 3.6).isFinite),
              [ascent, descent].compactMap({ $0 }).allSatisfy({ $0.isFinite && $0 >= 0 }) else { return nil }
        let distance = metres > 0 ? metres : nil
        let partial = measured && distance != nil && snapshot.partialGPS

        let persistence = store
        let context = persistence.context
        // SwiftData upserts a unique UUID even across owners. A failed lookup must never
        // be treated as an empty result. A retry must not resurrect or revise a saved row.
        guard let rows = try? recordingRows(id: id) else { return nil }
        if let row = rows.first, row.phaseRaw == LocalActivity.savedPhase {
            guard row.account == owner, row.parkedAt == nil, row.deletedAt == nil,
                  row.origin == .recorded, row.localRevision > 0,
                  row.sport == sport, row.start == startedAt, row.end == endedAt,
                  row.timezone == snapshot.timezone, row.inputRaw == input.rawValue, row.pauses == timing.pauses,
                  treadmillMetres == nil || row.treadmillTimer == true, (row.partialGPS == true) == partial,
                  row.movingSec == snapshot.movingSec, row.distanceM == distance, row.ascentM == ascent,
                  row.descentM == descent else { return nil }
            return row.snapshot
        }

        // Promote the exact draft in place. A failed commit leaves its previous checkpoint recoverable.
        if context.hasChanges, !persistence.save() { return nil }
        let row: LocalActivity
        if let draft = rows.first {
            guard let checkpoint, self.checkpoint(draft, owner: owner) == checkpoint,
                  checkpoint.sport == sport, checkpoint.pipeline.start == startedAt,
                  checkpoint.time <= endedAt, checkpoint.timezone == snapshot.timezone,
                  checkpoint.gps == gpsStart else { return nil }
            row = draft
            row.phaseRaw = LocalActivity.savedPhase
            row.headerData = nil
            row.end = endedAt
            row.movingSec = snapshot.movingSec
            row.localRevision = 1
            // A recovery checkpoint is not the first user save.
            row.createdAt = savedAt
            row.updatedAt = savedAt
        } else {
            guard checkpoint == nil else { return nil }
            row = LocalActivity(id: id, account: owner, sport: sport, origin: .recorded,
                                start: startedAt, end: endedAt, movingSec: snapshot.movingSec,
                                localRevision: 1, createdAt: savedAt)
            context.insert(row)
        }
        row.inputRaw = input.rawValue
        row.timezone = snapshot.timezone
        row.pausesData = timing.data
        row.treadmillTimer = treadmill ? true : nil
        row.partialGPS = partial ? true : nil
        row.createdWithUploadSupport = uploadSupported()
        row.distanceM = distance
        row.ascentM = ascent
        row.descentM = descent
        return commitActivity() ? row.snapshot : nil
    }

    /// Manual activities take every field. Recorded activities keep measured values. An explicit treadmill
    /// edit is tied to the revision that supplied the field. A change bumps the revision, so it's uploaded
    /// again; no change, no new revision. Nil for a tombstone, a recording in progress or another account's id.
    @discardableResult
    func update(_ id: UUID, _ draft: ActivityDraft) -> LocalActivitySnapshot? {
        guard let row = row(id), row.deletedAt == nil, row.phaseRaw == LocalActivity.savedPhase,
              draft.validEffort, !context.hasChanges || store.save() else { return nil }
        var changed = false
        func set<T: Equatable>(_ keyPath: ReferenceWritableKeyPath<LocalActivity, T>, _ value: T) {
            guard row[keyPath: keyPath] != value else { return }
            row[keyPath: keyPath] = value
            changed = true
        }
        if let revision = draft.treadmillRevision {
            guard row.treadmillTimer == true, row.origin == .recorded, row.localRevision == revision,
                  row.parkedAt == nil, row.sport.family == draft.sport.family, canFinishRecording(),
                  draft.distanceM.map(AddActivityModel.distanceRange.contains) ?? true else { return nil }
            set(\.distanceM, draft.distanceM)
        }
        // A sport this build doesn't know (an adopted row) shows as Other: keeping Other keeps the platform's value.
        let keepsSport = row.unknownSport != nil && draft.sport == .other
        let changesSport = !keepsSport && draft.sport != row.sport
        if changesSport, row.origin == .manual || draft.sport.family == row.sport.family {
            set(\.variant, nil)
        }
        switch row.origin {
        case .manual:
            if !keepsSport { set(\.sportRaw, draft.sport.rawValue) }
            if row.start != draft.start || row.end != draft.end {
                set(\.start, draft.start)
                set(\.end, Optional(draft.end))
                set(\.movingSec, max(0, draft.end.timeIntervalSince(draft.start)))
                // The current form specifies a continuous window. Never reuse pauses from a different one.
                if row.pausesData != nil { set(\.pausesData, Data("[]".utf8)) }
            }
            set(\.distanceM, draft.distanceM)
        case .recorded:
            if !keepsSport, draft.sport.family == row.sport.family { set(\.sportRaw, draft.sport.rawValue) }
        }
        if draft.rpe != (row.rpe ?? row.perceivedEffort.map(Double.init)) {
            set(\.rpe, draft.rpe)
            set(\.perceivedEffort, draft.perceivedEffort)
        }
        set(\.notes, draft.notes)
        guard changed else { return row.snapshot }
        row.localRevision += 1
        if row.summaryHold == SummaryHold.invalid.rawValue { row.summaryHold = SummaryHold.ready.rawValue }
        row.updatedAt = now
        // A new revision is a new request: the platform's refusal of the last one no longer applies.
        row.lastAttemptData = nil
        return commitActivity() ? row.snapshot : nil
    }

    /// Edit or delete of one of the platform's activities this iPhone has no row for (recorded or added on another
    /// device, or compacted here): its copy becomes a confirmed row of the account (revision 1 of 1), which
    /// `update(_:_:)` and `tombstone(_:)` then change as usual. An existing row of the account is returned as it is.
    /// Nil when signed out, for an origin this build doesn't know (read-only, code nit 7), or when another account
    /// holds the id (its row is never overwritten).
    @discardableResult
    func adopt(_ activity: SportActivity) -> LocalActivitySnapshot? {
        guard let account, activity.isEditable else { return nil }
        if let row = row(activity.id) { return row.snapshot }
        let id = activity.id
        var taken = FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.id == id })
        taken.fetchLimit = 1
        guard fetch(taken).isEmpty else { return nil }
        let row = LocalActivity(id: id, account: account, sport: activity.sport, origin: activity.origin,
                                start: activity.start, end: activity.end, movingSec: activity.movingSec,
                                distanceM: activity.distanceM, ascentM: activity.ascentM, descentM: activity.descentM,
                                perceivedEffort: activity.perceivedEffort, notes: activity.notes ?? "",
                                splits: activity.splits, localRevision: 1, confirmedRevision: 1, createdAt: now)
        if let unknown = activity.unknownSport { row.sportRaw = unknown }
        row.updatedAt = activity.clientUpdatedAt
        context.insert(row)
        return wrote(row)
    }

    /// Delete: the row stays as a tombstone until the platform confirms the `DELETE` (the uploader then calls
    /// `remove`). Its notes go at once: a `DELETE` needs only the id (privacy review N3). False for another
    /// account's id.
    @discardableResult
    func tombstone(_ id: UUID) -> Bool {
        guard let row = row(id), row.phaseRaw == LocalActivity.savedPhase,
              !context.hasChanges || store.save() else { return false }
        if row.deletedAt == nil {
            row.deletedAt = now
            row.updatedAt = now
        }
        row.notes = ""
        // Never replay a superseded PUT or retain its note after deletion.
        row.summaryBody = nil
        if !SummaryHold.isConflict(row.summaryHold) { row.summaryHold = nil }
        return commitActivity()
    }

    /// For a validated P1 PUT response, after checking its id and content. The legacy uploader never calls this.
    /// A later edit (or delete) remains pending. Save the two revision numbers in one transaction.
    @discardableResult
    func confirmSummary(_ id: UUID, owner: String, localRevision sent: Int, serverRevision received: Int) -> Bool {
        guard owner == account, let row = row(id), row.parkedAt == nil, row.phaseRaw == LocalActivity.savedPhase,
              row.createdWithUploadSupport == true, sent > 0, sent <= row.localRevision, received > 0 else { return false }
        if sent == row.confirmedRevision { return row.serverRevision == received }
        // P1 can acknowledge unchanged content with 200 and the same server revision.
        guard sent > row.confirmedRevision, received >= (row.serverRevision ?? 0),
              !context.hasChanges || store.save() else { return false }
        row.summaryBody = nil
        row.summaryRevision = nil
        row.summaryAttempt = nil
        row.summaryHold = nil
        row.serverRevision = received
        row.confirmedRevision = sent
        row.sentAt = nil
        if sent == row.localRevision, row.deletedAt == nil { row.lastAttemptData = nil }
        return commitActivity()
    }

    /// The platform answered 2xx to the `PUT` of `revision`. An answer for an older revision than one already
    /// confirmed changes nothing; an edit made while the request was out stays unconfirmed (one more `PUT`).
    @discardableResult
    func confirm(_ id: UUID, revision sent: Int) -> Bool {
        guard let row = row(id) else { return false }
        let confirmed = min(sent, row.localRevision)
        guard confirmed > row.confirmedRevision else { return true }
        row.confirmedRevision = confirmed
        if confirmed == row.localRevision {
            row.lastAttemptData = nil
            row.sentAt = nil
        }
        _ = wrote(row)
        return true
    }

    /// The uploader, right before a `PUT` goes out (a date), and after an answer that says nothing was stored
    /// (the value before it): whether the platform may hold a revision (`LocalActivity.sentAt`).
    func setSent(_ id: UUID, _ date: Date?) {
        guard let row = row(id), row.sentAt != date else { return }
        row.sentAt = date
        _ = wrote(row)
    }

    /// Deletes one of the account's activities and its chunks: a confirmed `DELETE`, a tombstone that was never
    /// uploaded, Discard (the uploader's and the recorder's call; nothing else deletes before confirmation).
    func remove(_ id: UUID) {
        guard let row = row(id) else { return }
        // Keys first once routes are sealed (ActivityVault, A3), then the chunks, then the row.
        let account = row.account
        try? context.delete(model: ActivityTrackChunk.self,
                            where: #Predicate { $0.activityID == id && $0.account == account })
        context.delete(row)
        store.save()
        revision += 1
    }

    /// The last failed request for a row (Details; a refusal makes it "failed" until Retry or an edit), or nil
    /// to clear it. The uploader's call; it doesn't change the revision.
    func recordFailure(_ id: UUID, _ attempt: UploadAttempt?) {
        guard let row = row(id) else { return }
        let data = attempt.flatMap { WireCoding.encode($0) }
        guard row.lastAttemptData != data else { return }
        row.lastAttemptData = data
        _ = wrote(row)
    }

    /// Every row of the account, oldest first: documents, tombstones and recordings.
    func allSnapshots() -> [LocalActivitySnapshot] {
        account.map(allSnapshots(ofAccount:)) ?? []
    }

    /// The same for `account`, whoever is signed in now ("Export my data" reads the account it started for):
    /// demo data's own store for `demoAccount`, else the account's store.
    func allSnapshots(ofAccount account: String) -> [LocalActivitySnapshot] {
        _ = revision
        let d = FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account == account },
                                               sortBy: [SortDescriptor(\.createdAt)])
        return fetch(d, in: storeHolding(account).context).map(\.snapshot)
    }

    // MARK: manual sleep

    /// Add sleep, or its edit: the night that ends on `day`, at the next revision (the first is 1). A deleted
    /// night comes back. Existing nights retain their sync mode. No change, no new revision. Nil when signed out
    /// or when the store refuses the write: then nothing changed, and the form keeps its draft.
    @discardableResult
    func saveSleep(day: String, bed: Date, wake: Date, localOnly: Bool = false, perceivedQuality: String? = nil) -> ManualSleepSnapshot? {
        guard let account else { return nil }
        // Settle other pending writes before making a change we may have to roll back.
        if context.hasChanges, !store.save() { return nil }
        guard let night = sleepRow(day) else {
            let night = LocalManualSleep(day: day, account: account, bed: bed, wake: wake)
            if localOnly { night.localOnly = true }
            night.perceivedQuality = perceivedQuality
            context.insert(night)
            return commitSleep(night)
        }
        let quality = perceivedQuality ?? night.perceivedQuality
        guard night.bed != bed || night.wake != wake || night.deletedAt != nil || night.perceivedQuality != quality else { return night.snapshot }
        night.perceivedQuality = quality
        night.bed = bed
        night.wake = wake
        night.deletedAt = nil
        night.localRevision += 1
        night.lastAttemptData = nil
        return commitSleep(night)
    }

    /// Delete a night: a tombstone until the platform confirms the `DELETE` (the uploader then calls
    /// `removeSleep`). False when the account has no night for `day`.
    @discardableResult
    func tombstoneSleep(day: String) -> Bool {
        guard let night = sleepRow(day) else { return false }
        if night.deletedAt == nil { night.deletedAt = now }
        night.lastAttemptData = nil
        _ = wrote(night)
        return true
    }

    /// The platform answered 2xx to the night's `PUT` of `revision` (as `confirm(_:revision:)`). The row stays:
    /// My Day marks the platform's copy "added by you" by it (until API request R11).
    @discardableResult
    func confirmSleep(day: String, revision sent: Int) -> Bool {
        guard let night = sleepRow(day) else { return false }
        let confirmed = min(sent, night.localRevision)
        guard confirmed > night.confirmedRevision else { return true }
        night.confirmedRevision = confirmed
        if confirmed == night.localRevision {
            night.lastAttemptData = nil
            night.sentAt = nil
        }
        _ = wrote(night)
        return true
    }

    /// As `setSent(_:_:)`, for a night.
    func setSleepSent(day: String, _ date: Date?) {
        guard let night = sleepRow(day), night.sentAt != date else { return }
        night.sentAt = date
        _ = wrote(night)
    }

    /// Deletes the account's night for `day`: a confirmed `DELETE`, or a delete of a night never sent.
    /// `onlyIfDeleted`: only while it's still a tombstone (a confirmed `DELETE` mustn't take a night added again
    /// meanwhile).
    func removeSleep(day: String, onlyIfDeleted: Bool = false) {
        guard let night = sleepRow(day), !onlyIfDeleted || night.deletedAt != nil else { return }
        context.delete(night)
        store.save()
        revision += 1
    }

    /// As `recordFailure(_:_:)`, for a night.
    func recordSleepFailure(day: String, _ attempt: UploadAttempt?) {
        guard let night = sleepRow(day) else { return }
        let data = attempt.flatMap { WireCoding.encode($0) }
        guard night.lastAttemptData != data else { return }
        night.lastAttemptData = data
        _ = wrote(night)
    }

    /// The account's nights the platform hasn't confirmed (edits and deletes), by day.
    func unconfirmedSleeps() -> [ManualSleepSnapshot] {
        manualSleeps().filter(\.needsUpload)
    }

    /// Every night the account added on this iPhone, by day.
    func manualSleeps() -> [ManualSleepSnapshot] {
        account.map(manualSleeps(ofAccount:)) ?? []
    }

    /// The same for `account`, whoever is signed in now ("Export my data").
    func manualSleeps(ofAccount account: String) -> [ManualSleepSnapshot] {
        _ = revision
        let d = FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.account == account },
                                                  sortBy: [SortDescriptor(\.day)])
        return fetch(d, in: storeHolding(account).context).map(\.snapshot)
    }

    // MARK: accounts

    /// How long a session expiry keeps an account's unconfirmed rows (design.md §8.4). An account deleted on the
    /// web looks exactly like an expiry (a final `401`), so this limit is what removes its data from the phone.
    nonisolated static let parkingLimit: TimeInterval = 30 * 86_400

    /// The same account signed in again after its session expired: its parked rows and nights are its own again
    /// (the uploader then sends them). Always the account's store. Returns how many came back.
    @discardableResult
    func unpark(account: String) -> Int {
        let context = liveStore.context
        let rows = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account == account && $0.parkedAt != nil }),
                         in: context)
        let nights = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.account == account && $0.parkedAt != nil }),
                           in: context)
        guard !rows.isEmpty || !nights.isEmpty else { return 0 }
        for row in rows { row.parkedAt = nil }
        for night in nights { night.parkedAt = nil }
        liveStore.save()
        revision += 1
        return rows.count + nights.count
    }

    /// Rows and nights parked longer than `parkingLimit`, whoever's, with their chunks (keys first once A3b seals
    /// them). At launch and in the nightly compaction. Returns how many rows and nights went.
    @discardableResult
    func deleteExpiredParked() -> Int {
        let context = liveStore.context
        let cutoff = now.addingTimeInterval(-Self.parkingLimit)
        let rows = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
            .filter { ($0.parkedAt ?? .distantFuture) < cutoff }
        let nights = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
            .filter { ($0.parkedAt ?? .distantFuture) < cutoff }
        guard !rows.isEmpty || !nights.isEmpty else { return 0 }
        deleteWithChunks(rows, nights, in: context)
        return rows.count + nights.count
    }

    /// The account store's rows (keys first once A3b seals chunks, then the chunks) and nights.
    private func deleteWithChunks(_ rows: [LocalActivity], _ nights: [LocalManualSleep], in context: ModelContext) {
        for row in rows {
            let id = row.id, owner = row.account
            try? context.delete(model: ActivityTrackChunk.self,
                                where: #Predicate { $0.activityID == id && $0.account == owner })
            context.delete(row)
        }
        for night in nights { context.delete(night) }
        liveStore.save()
        revision += 1
    }

    /// Rows and nights a session expiry parked on this iPhone, whoever's (signed out, Welcome says so and offers
    /// to delete them: `purgeParked()`). Always the account's store.
    func parkedCount() -> Int {
        _ = revision
        let context = liveStore.context
        let rows = (try? context.fetchCount(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.parkedAt != nil }))) ?? 0
        let nights = (try? context.fetchCount(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.parkedAt != nil }))) ?? 0
        return rows + nights
    }

    /// When the first parked row or night goes (`deleteExpiredParked`): the earliest `parkedAt` plus
    /// `parkingLimit`; nil when nothing is parked. Welcome says "Log in by {date}" with it.
    func parkedUntil() -> Date? {
        _ = revision
        let context = liveStore.context
        let rows = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
        let nights = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
        let earliest = (rows.compactMap(\.parkedAt) + nights.compactMap(\.parkedAt)).min()
        return earliest?.addingTimeInterval(Self.parkingLimit)
    }

    /// "Delete from this iPhone": every parked row and night, with its chunks (keys first once A3b seals them),
    /// whoever's. Returns how many rows and nights went.
    @discardableResult
    func purgeParked() -> Int {
        let context = liveStore.context
        let rows = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
        let nights = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.parkedAt != nil }), in: context)
        guard !rows.isEmpty || !nights.isEmpty else { return 0 }
        deleteWithChunks(rows, nights, in: context)
        return rows.count + nights.count
    }

    /// What signing out of `account` would delete without the platform having it (the confirmation, §8.4):
    /// activities and nights not confirmed, recordings not saved. Always the account's store, whatever the Demo
    /// data switch says. 0 for nil.
    func unconfirmedCount(ofAccount account: String?) -> Int {
        _ = revision
        guard let account else { return 0 }
        let context = liveStore.context
        let rows = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account == account }), in: context)
        let nights = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.account == account }),
                           in: context)
        return rows.filter(\.isUnconfirmedOrRecording).count + nights.filter(\.isUnconfirmed).count
    }

    /// Deletes every activity row, chunk and manual sleep of any account but `account` (nil: of every account),
    /// parked or not. Called when another account signs in, before anything reads (A2 wires
    /// `AuthService.onAccountWillChange`). Always the account's store, whatever the Demo data switch says.
    /// Returns the number of activity and sleep rows deleted.
    /// - Important: pass the incoming account's id (`onAccountWillChange`'s `to`), never `self.account`: that's
    ///   `"demo"` while demo data is on, and would purge the signed-in account's own unsent rows.
    @discardableResult
    func purge(notBelongingTo account: String?) -> Int {
        let context = liveStore.context
        let activities: [LocalActivity]
        let sleeps: [LocalManualSleep]
        // Keys first once routes are sealed (ActivityVault, A3), then the chunks, then the rows.
        let chunks: Int
        if let account {
            activities = fetch(FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.account != account }),
                               in: context)
            sleeps = fetch(FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.account != account }),
                           in: context)
            chunks = (try? context.fetchCount(FetchDescriptor<ActivityTrackChunk>(predicate: #Predicate { $0.account != account }))) ?? 0
            if chunks > 0 { try? context.delete(model: ActivityTrackChunk.self, where: #Predicate { $0.account != account }) }
        } else {
            activities = fetch(FetchDescriptor<LocalActivity>(), in: context)
            sleeps = fetch(FetchDescriptor<LocalManualSleep>(), in: context)
            chunks = (try? context.fetchCount(FetchDescriptor<ActivityTrackChunk>())) ?? 0
            if chunks > 0 { try? context.delete(model: ActivityTrackChunk.self) }
        }
        // Nothing of anyone else's: no save (the launch runs this on every start, before the first frame).
        guard !activities.isEmpty || !sleeps.isEmpty || chunks > 0 else { return 0 }
        for row in activities { context.delete(row) }
        for row in sleeps { context.delete(row) }
        liveStore.save()
        revision += 1
        return activities.count + sleeps.count
    }

    /// Another account, a sign-out or the Demo data switch (`AppState.reset`): demo data's store starts over, so
    /// nothing typed in demo mode by one account is shown to the next, and readers read again (the sign-out wipe
    /// changed the account's store underneath).
    func accountChanged() {
        summarySession = UUID()
        demoStoreInstance = nil
        revision += 1
    }

    // MARK: helpers

    private func row(_ id: UUID) -> LocalActivity? {
        guard let account else { return nil }
        var d = FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.id == id && $0.account == account })
        d.fetchLimit = 1
        return fetch(d).first
    }

    private func wrote(_ row: LocalActivity) -> LocalActivitySnapshot {
        store.save()
        revision += 1
        return row.snapshot
    }

    private func sleepRow(_ day: String) -> LocalManualSleep? {
        guard let account else { return nil }
        let key = LocalManualSleep.key(account: account, day: day)
        var d = FetchDescriptor<LocalManualSleep>(predicate: #Predicate { $0.key == key && $0.account == account })
        d.fetchLimit = 1
        return fetch(d).first
    }

    private func commitSleep(_ night: LocalManualSleep) -> ManualSleepSnapshot? {
        guard store.save() else {
            if let train = store as? TrainStore { train.rollBack() } else { context.rollback() }
            return nil
        }
        revision += 1
        return night.snapshot
    }

    private func wrote(_ night: LocalManualSleep) -> ManualSleepSnapshot {
        store.save()
        revision += 1
        return night.snapshot
    }

    private func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>, in context: ModelContext? = nil) -> [T] {
        do {
            return try (context ?? self.context).fetch(descriptor)
        } catch {
            // Domain and code only: a store error's description can quote values.
            let e = error as NSError
            Self.log.error("activity fetch failed: \(e.domain, privacy: .public) \(e.code, privacy: .public)")
            return []
        }
    }
}

extension ActivityStore {
    // Look up the UUID across owners to prevent SwiftData upserts. Only the exact owner's draft may change.
    private func recordingRows(id: UUID) throws -> [LocalActivity] {
        var lookup = FetchDescriptor<LocalActivity>(predicate: #Predicate { $0.id == id })
        lookup.fetchLimit = 1
        return try context.fetch(lookup)
    }

    private func checkpoint(_ row: LocalActivity, owner: String) -> RecordingCheckpoint? {
        guard row.account == owner, row.parkedAt == nil, row.deletedAt == nil, row.origin == .recorded,
              row.localRevision == 0, row.confirmedRevision == 0, row.end == nil, let data = row.headerData,
              let saved = try? JSONDecoder().decode(RecordingCheckpoint.self, from: data),
              saved.valid, saved.id == row.id, saved.sport.rawValue == row.sportRaw,
              saved.pipeline.start == row.start, saved.phase == row.phaseRaw else { return nil }
        return saved
    }

    func interruptedRecording(owner: String, grant: String) -> RecordingCheckpoint? {
        guard !isDemo(), !owner.isEmpty, account == owner, canFinishRecording() else { return nil }
        let lookup = FetchDescriptor<LocalActivity>(
            predicate: #Predicate { $0.account == owner && $0.localRevision == 0 && $0.headerData != nil },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        for row in fetch(lookup) {
            if let saved = checkpoint(row, owner: owner), saved.grant == grant { return saved }
        }
        return nil
    }

    func checkpointRecording(_ saved: RecordingCheckpoint, owner: String, replacing previous: RecordingCheckpoint?) -> Bool {
        guard !owner.isEmpty, !isDemo(), owner == account, canFinishRecording(), saved.valid,
              let data = try? JSONEncoder().encode(saved), let rows = try? recordingRows(id: saved.id),
              !context.hasChanges || store.save() else { return false }
        let row: LocalActivity
        if let draft = rows.first {
            guard let previous, checkpoint(draft, owner: owner) == previous,
                  previous.grant == saved.grant, previous.sport == saved.sport, previous.gps == saved.gps,
                  previous.timezone == saved.timezone, previous.pipeline.start == saved.pipeline.start,
                  previous.time <= saved.time else { return false }
            row = draft
        } else {
            guard previous == nil, interruptedRecording(owner: owner, grant: saved.grant) == nil else { return false }
            row = LocalActivity(id: saved.id, account: owner, sport: saved.sport, origin: .recorded,
                                phase: saved.phase, start: saved.pipeline.start, end: nil, movingSec: 0,
                                localRevision: 0, createdAt: saved.time)
            context.insert(row)
        }
        row.timezone = saved.timezone
        row.inputRaw = (saved.gps ? ActivityContract.ActivityPut.Input.gps : .timer).rawValue
        row.phaseRaw = saved.phase
        row.headerData = data
        row.updatedAt = saved.time
        return commitActivity()
    }

    func discardRecording(_ saved: RecordingCheckpoint, owner: String) -> Bool {
        guard !isDemo(), owner == account, canFinishRecording(), let draft = row(saved.id),
              checkpoint(draft, owner: owner) == saved, !context.hasChanges || store.save() else { return false }
        context.delete(draft)
        return commitActivity()
    }

    private func commitActivity() -> Bool {
        guard store.save() else {
            if let train = store as? TrainStore { train.rollBack() } else { context.rollback() }
            return false
        }
        revision += 1
        return true
    }
}

/// Preserve the actual boundaries on disk. Whole-second rounding and P1's 200-pause limit belong to the future writer.
private struct RecordingTiming {
    let pauses: [DateInterval]?
    let data: Data?

    init?(_ snapshot: TrackSnapshot, start: Date, end: Date) {
        guard let intervals = snapshot.pauses else {
            pauses = nil
            data = nil
            return
        }
        var previous = start
        var result: [DateInterval] = []
        var paused: TimeInterval = 0
        for interval in intervals {
            guard let stop = interval.end, interval.start >= previous, stop >= interval.start, stop <= end else { return nil }
            previous = stop
            // A finish at the recovery checkpoint closes a zero-duration interruption.
            guard stop > interval.start else { continue }
            let pause = DateInterval(start: interval.start, end: stop)
            result.append(pause)
            paused += pause.duration
        }
        guard abs(snapshot.elapsedSec - paused - snapshot.movingSec) < 0.001,
              let encoded = try? JSONEncoder().encode(result) else { return nil }
        pauses = result
        data = encoded
    }
}

// MARK: - P1 summary writes (local preparation only)

enum SummaryHold: String {
    case lookup, conflict, invalid, localOnly, refreshConfig, ready

    static func isConflict(_ hold: String?) -> Bool {
        hold == lookup.rawValue || hold == conflict.rawValue
    }
}

extension ActivityStore {
    /// Called only after probing availability. Recheck access against the frozen sport and mode on every attempt.
    /// No grant, including a later consent, can opt historical rows into upload.
    func prepareSummary(_ id: UUID, owner: String, freshConfig: Bool = false,
                        permits: (ActivityContract.ActivityPut) -> Bool) -> ActivitySummaryRequest? {
        guard !activityRoutesMissing, !isDemo(), !owner.isEmpty, owner == account,
              let row = row(id), row.parkedAt == nil, row.phaseRaw == LocalActivity.savedPhase,
              row.isUnconfirmedOrRecording, !context.hasChanges || store.save() else { return nil }
        let attempt = UUID()
        if row.deletedAt != nil {
            guard let base = row.serverRevision, base > 0, row.summaryHold == nil else { return nil }
            row.summaryAttempt = attempt
            guard commitActivity() else { return nil }
            return ActivitySummaryRequest(session: summarySession, attempt: attempt, owner: owner, id: id, localRevision: row.localRevision,
                                          baseRevision: base, body: nil)
        }

        guard row.createdWithUploadSupport == true,
              row.summaryHold == nil || row.summaryHold == SummaryHold.ready.rawValue
              || (freshConfig && row.summaryHold == SummaryHold.refreshConfig.rawValue) else { return nil }
        let body: Data
        let sent: Int
        let put: ActivityContract.ActivityPut
        if let frozen = row.summaryBody {
            guard let revision = row.summaryRevision, revision > 0, revision <= row.localRevision,
                  let decoded = try? APIClient.jsonDecoder.decode(ActivityContract.ActivityPut.self, from: frozen),
                  decoded.baseRevision == (row.serverRevision ?? 0),
                  let encoded = try? APIClient.jsonEncoder.encode(decoded),
                  let original = try? JSONSerialization.jsonObject(with: frozen) as? NSDictionary,
                  let checked = try? JSONSerialization.jsonObject(with: encoded) as? NSDictionary,
                  original.isEqual(checked) else { return nil }
            put = decoded
            body = frozen
            sent = revision
        } else {
            let snapshot = row.snapshot
            guard row.summaryRevision == nil, let base = snapshot.baseRevision,
                  row.pausesData == nil || snapshot.pauses != nil,
                  let summary = snapshot.summary(base: base, now: now),
                  let data = try? APIClient.jsonEncoder.encode(summary) else { return nil }
            put = summary
            body = data
            sent = row.localRevision
        }
        guard permits(put), owner == account, row.deletedAt == nil, row.parkedAt == nil else { return nil }
        row.summaryHold = nil
        row.summaryBody = body
        row.summaryRevision = sent
        row.summaryAttempt = attempt
        row.sentAt = row.sentAt ?? now
        guard commitActivity() else { return nil }
        return ActivitySummaryRequest(session: summarySession, attempt: attempt, owner: owner, id: id, localRevision: sent,
                                      baseRevision: put.baseRevision, body: body)
    }

    /// The caller checks the session generation before handing over a response. Timeouts leave the frozen PUT intact.
    func applySummary(_ request: ActivitySummaryRequest, status: Int, data: Data) -> ActivitySummaryRequest.Result {
        guard summarySession == request.session, account == request.owner, let row = row(request.id), row.parkedAt == nil,
              row.summaryAttempt == request.attempt, request.baseRevision == (row.serverRevision ?? 0),
              request.body == nil ? row.deletedAt != nil : row.summaryRevision == request.localRevision else { return .ignored }
        let result = request.result(status: status, data: data)
        guard !context.hasChanges || store.save() else { return .storageFailure }
        switch result {
        case .confirmed(let server):
            guard confirmSummary(request.id, owner: request.owner, localRevision: request.localRevision,
                                 serverRevision: server) else { return .storageFailure }
            return result
        case .removed:
            return removeSummary(row)
        case .unavailable:
            markActivityRoutesMissing()
            return result
        case .refreshConfig:
            if row.deletedAt != nil { return result }
            row.summaryHold = SummaryHold.refreshConfig.rawValue
        case .conflict(let current):
            row.summaryHold = current == nil ? SummaryHold.lookup.rawValue : SummaryHold.conflict.rawValue
        case .localOnly:
            if row.deletedAt != nil { return .access }
            row.summaryHold = SummaryHold.localOnly.rawValue
        case .invalid:
            if request.body != nil, row.deletedAt != nil { return .reconcile }
            row.summaryHold = row.localRevision == request.localRevision ? SummaryHold.invalid.rawValue : SummaryHold.ready.rawValue
        default:
            return result
        }
        row.summaryAttempt = nil
        if row.summaryHold != SummaryHold.refreshConfig.rawValue {
            row.summaryBody = nil
            row.summaryRevision = nil
            if !SummaryHold.isConflict(row.summaryHold) { row.sentAt = nil }
        }
        return commitActivity() ? result : .storageFailure
    }

    private func removeSummary(_ row: LocalActivity) -> ActivitySummaryRequest.Result {
        let id = row.id, owner = row.account
        do {
            try context.delete(model: ActivityTrackChunk.self, where: #Predicate { $0.activityID == id && $0.account == owner })
        } catch { return .storageFailure }
        context.delete(row)
        return commitActivity() ? .removed : .storageFailure
    }

    func needsConflictLookup(_ id: UUID) -> Bool {
        guard let row = row(id), row.parkedAt == nil else { return false }
        return row.summaryHold == SummaryHold.lookup.rawValue
    }

    /// Keep a durable lookup hold through network failures. Only a validated live GET can advance it to user choice.
    func finishConflictLookup(_ current: ActivityContract.Activity, owner: String, session: UUID) -> ActivitySummaryRequest.Result {
        guard session == summarySession, owner == account, let row = row(current.id), row.parkedAt == nil,
              current.revision >= (row.serverRevision ?? 0) else { return .ignored }
        if row.summaryHold == SummaryHold.lookup.rawValue {
            guard !context.hasChanges || store.save() else { return .storageFailure }
            row.summaryHold = SummaryHold.conflict.rawValue
            guard commitActivity() else { return .storageFailure }
        } else if row.deletedAt == nil || row.sentAt == nil {
            return .ignored
        }
        return .conflict(current)
    }

    /// A validated 410 on the follow-up GET is final. A missing route or a failed read is never proof of deletion.
    func removeGoneSummary(_ id: UUID, owner: String, session: UUID) -> ActivitySummaryRequest.Result {
        guard session == summarySession, owner == account, let row = row(id), row.parkedAt == nil,
              row.summaryHold == SummaryHold.lookup.rawValue || (row.deletedAt != nil && row.sentAt != nil) else { return .ignored }
        guard !context.hasChanges || store.save() else { return .storageFailure }
        return removeSummary(row)
    }

    /// Explicit choice after a 409 (fetch the live copy first if current was null), or a delete after a lost create.
    /// Never issue another PUT just to discover the revision of an activity the user already deleted.
    func keepLocalSummary(_ current: ActivityContract.Activity, owner: String, localRevision: Int) -> Bool {
        guard owner == account, let row = row(current.id), row.parkedAt == nil, row.localRevision == localRevision,
              row.summaryHold == SummaryHold.conflict.rawValue || (row.deletedAt != nil && row.sentAt != nil),
              current.deletedAt == nil, current.sport != nil, current.revision > 0,
              current.revision >= (row.serverRevision ?? 0), !context.hasChanges || store.save() else { return false }
        if row.deletedAt == nil {
            guard let put = row.snapshot.summary(base: current.revision, now: now),
                  put.invalidField(now: now, current: current) == nil else { return false }
        }
        row.serverRevision = current.revision
        row.summaryAttempt = nil
        row.summaryRevision = nil
        row.summaryBody = nil
        row.summaryHold = nil
        row.sentAt = nil
        return commitActivity()
    }
}

extension ActivityStore {
    /// Last check before every HTTP attempt, including a retry after credential renewal.
    func ownsSummary(_ request: ActivitySummaryRequest) -> Bool {
        guard summarySession == request.session, account == request.owner, !isDemo(),
              let row = row(request.id), row.parkedAt == nil, row.summaryAttempt == request.attempt,
              row.summaryHold == nil, (row.serverRevision ?? 0) == request.baseRevision else { return false }
        if request.body == nil { return row.deletedAt != nil && request.baseRevision > 0 }
        return row.deletedAt == nil && row.createdWithUploadSupport == true
            && row.summaryRevision == request.localRevision && row.summaryBody == request.body
    }

    private func mirrorDocument(owner: String) throws -> CachedDocument? {
        guard !owner.isEmpty, account == owner, !isDemo() else { throw CancellationError() }
        let key = "activity.mirror." + owner
        var query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
        query.fetchLimit = 1
        return try context.fetch(query).first
    }

    func activityMirror(owner: String) async throws -> ActivityMirror {
        let session = summarySession
        guard let data = try mirrorDocument(owner: owner)?.data else { return ActivityMirror() }
        let mirror = try await ActivityMirrorCodec.shared.decode(data)
        try Task.checkCancellation()
        guard session == summarySession, account == owner, !isDemo() else { throw CancellationError() }
        return mirror
    }

    /// Keep a cursor and its rows in a single document. No mutation of the local outbox on reset.
    func saveMirror(_ data: Data, replacing version: Data?, owner: String, session: UUID) throws {
        guard session == summarySession, owner == account else { throw CancellationError() }
        guard !context.hasChanges || store.save() else { throw ActivityTransferError.storage }
        let document = try mirrorDocument(owner: owner)
        guard document?.data == version else { throw CancellationError() }
        if let document {
            document.data = data
            document.fetchedAt = now
        } else {
            context.insert(CachedDocument(key: "activity.mirror." + owner, data: data, fetchedAt: now))
        }
        guard commitActivity() else { throw ActivityTransferError.storage }
    }
}
