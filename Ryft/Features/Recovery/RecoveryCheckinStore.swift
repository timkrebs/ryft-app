import Foundation
import Observation

/// Today's recovery status and the account's small check-in outbox.
@MainActor
@Observable
final class RecoveryCheckinStore {
    enum Availability: Equatable { case unknown, live, notLive }
    /// `waiting`: kept on this iPhone until it's online; `waitingForConsent`: online, but held until the consent is given.
    enum CardState: Equatable { case due, skipped, done(RecoveryCheckin), waiting, waitingForConsent }
    enum SaveResult: Equatable { case saved, waiting, consentRequired, unavailable }

    struct Pending: Codable, Hashable, Sendable {
        let date: String
        let body: RecoveryCheckinPut
        /// The `updated_at` of RYFT's answer this one was edited from; nil when none was known. A replay goes only
        /// while RYFT still has that answer (or none): never over a newer one from another device (`reconcile`).
        var basis: Date? = nil
        /// Bodies this phone sent (or queued) for the day whose outcome RYFT hasn't confirmed, newest last: a PUT whose
        /// response was lost may have landed. RYFT holding one of them is this phone's own answer, not a newer one.
        var dispatched: [RecoveryCheckinPut]? = nil
        /// The token of the day's open erasure this was staged after (`erasures`); nil when none was open (and in
        /// outboxes written before #180 r3). A relaunch keeps a draft for a day being erased only when it matches.
        var erasure: String? = nil

        // Legacy drafts are readable in their original session but cannot prove ownership at expiry.
        var account: String? = nil
        var withdrawalRevision: Int? = nil

        var origin: Origin { Origin(revision: basis, ours: [body] + (dispatched ?? [])) }
    }

    /// What an edit began from, captured when the sheet opens: RYFT's revision then, and the answers of this phone's
    /// own that RYFT may hold. A save or replay goes only while RYFT's answer is one of those (`reconcile`).
    struct Origin: Equatable, Sendable {
        var revision: Date?
        var ours: [RecoveryCheckinPut] = []
    }

    /// What a queued answer meets on RYFT before its replay (`reconcile`).
    private enum Replay {
        /// RYFT has the answer this one replaces (or none): send it, on RYFT's current revision (nil: none).
        case send(Date?)
        /// RYFT already has exactly this answer (the PUT landed before the app closed).
        case landed(RecoveryCheckin)
        /// RYFT has a newer answer than the one this was edited from: it wins, this one goes.
        case superseded
    }

    /// RYFT's answer changed after the edit began: nothing goes over it.
    private struct Superseded: Error {}

    /// At most this many unconfirmed bodies are kept per day (each replay confirms or clears them).
    private static let dispatchedLimit = 3

    struct Owner: Equatable {
        fileprivate let binding: AccountBinding
        fileprivate let generation: Int
    }

    static let statusKey = "recovery.status"
    static let pendingKey = "recovery.pending"
    static let parkedPrefix = "recovery.parked."
    /// Where the days whose erasure `account` asked for on this iPhone and RYFT hasn't confirmed yet wait
    /// (`delete(date:scope:)`), oldest first: `env.defaults`, per account, outside the store the sign-out wipe empties,
    /// as the consent withdrawal's record (`ConsentState.withdrawalKey`). They outlive a sign-out and a session expiry and
    /// go when that account is signed in again; the account's deletion takes them (`AuthService`'s wipe). Dates only.
    nonisolated static func deletesKey(_ account: String) -> String { "recovery.deletes.\(account)" }
    /// Beside `deletesKey`: each open erasure's token, by day (`erasures`). Kept and wiped with it.
    nonisolated static func erasuresKey(_ account: String) -> String { "recovery.deletes.tokens.\(account)" }
    static let skippedKey = "recovery.skipped"

    private let env: AppEnvironment
    private let accountClock: () -> AccountClock
    private let apiStatus: APIStatus
    private var generation = 0
    private var restored = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    /// A load asked for while one ran (a gate opening, a reconnect): the running pass may have passed the queue by.
    @ObservationIgnored private var loadAgain = false
    private var writes = 0
    /// The days whose erasure RYFT hasn't confirmed, oldest first (`deletesKey`). No PUT for such a day leaves
    /// until a DELETE for it answers `204`/`404`: a DELETE whose response was lost may have landed, or not.
    private var deletes: [String] = []
    /// A new token for every erasure asked for, by day, while it is open (`erasuresKey`). The outbox is written after
    /// the erasure: an app that ends in between leaves a draft the erasure should have taken, and only the token tells
    /// it from one saved after the erasure (`Pending.erasure`, `restore`).
    private var erasures: [String: String] = [:]
    /// Status reads started so far, and how many had started when RYFT last confirmed an erasure: a read started
    /// before that may carry the erased check-in, so its answer is never cached (`isCurrent`).
    @ObservationIgnored private var readsStarted = 0
    @ObservationIgnored private var readsBeforeErasure = 0
    // History and the no-watch week share one session-only range. An erasure invalidates that day
    // in replies already in flight. A later request can still return a new check-in for the same day.
    private var historyOwner: Owner?
    private var historyAnswers: [RecoveryCheckin] = []
    @ObservationIgnored private var publishedHistoryRead = 0
    @ObservationIgnored private var erasedDuringRead: [Int: Set<String>] = [:]
    private var skippedDate: String?
    private var statusReadOnDay: String?
    private(set) var status: RecoveryStatus?
    private(set) var availability: Availability = .unknown
    private(set) var pending: [Pending] = []
    /// Answers RYFT took in this session, by day (#180 r2): a sheet reopened on a day the status doesn't name (the
    /// phone's day after travel, D7) starts from the saved answer, on its revision (`storedAnswer(for:)`).
    private var accepted: [String: RecoveryCheckin] = [:]
    private var rejectedDates: [String] = []
    var rejectedDate: String? { rejectedDates.first }
    private(set) var isSending = false
    var isPresentingSheet = false

    init(env: AppEnvironment, apiStatus: APIStatus? = nil, accountClock: @escaping () -> AccountClock = {
        AccountClock(accountTimeZone: nil)
    }) {
        self.env = env
        self.accountClock = accountClock
        self.apiStatus = apiStatus ?? .shared
    }

    convenience init(state: AppState, apiStatus: APIStatus) {
        self.init(env: state.env, apiStatus: apiStatus, accountClock: { [weak state] in
            AccountClock(accountTimeZone: state?.user?.tz)
        })
        state.forgetsAccountState { [weak self] in self?.accountChanged() }
    }

    var owner: Owner { Owner(binding: AccountBinding(env), generation: generation) }
    func owns(_ owner: Owner) -> Bool { owner == self.owner }

    // A grant can close and reopen while a save waits. Scope only writes to it:
    // the account can still read history and finish previously requested erasures.
    @ObservationIgnored private var draftGeneration = 0
    private var writeRevision: (withdrawal: Int, generation: Int) {
        (env.consent.withdrawalRevision, draftGeneration)
    }

    var now: Date { env.clock.now() }
    var timeZone: TimeZone { accountClock().timeZone }
    var today: String { accountClock().day(at: now) }
    var ringDay: String { wakeDay }
    private var online: Bool { env.isDemo || env.connectivity.isOnline }

    var enabled: Bool { env.recoveryCheckinEnabled }

    /// Today can use the last successful status read on the current wake day.
    var todayOfferStatus: RecoveryStatus? {
        guard availability == .live, statusReadOnDay == today, let status, status.date == today else { return nil }
        return status
    }

    /// What holds a write now: the shared upload gate first (ADR 0008: consent to the policy in force, confirmed by a
    /// `GET /v1/me` after Agree's `204`, the invite gate, a fresh policy), then the refusals this store heard itself,
    /// which also outrank an unknown policy: that one means consent to the last-known policy is confirmed, and a refusal
    /// or a withdrawal says it isn't. Asked before every attempt. Demo data's writes go to the in-memory platform.
    private var heldBy: UploadGate? {
        guard !env.isDemo else { return nil }
        let gate = env.recoveryGate(.data)
        if let gate, gate != .policyUnknown { return gate }
        if apiStatus.gates.contains(.consentRequired) || env.consent.refusals.contains(.consentRequired)
            || env.consent.withdrawnAt != nil || env.consent.withdrawalUnresolvedSince != nil {
            return .gate(.consentRequired)
        }
        return gate
    }

    /// Whether an answer may be kept on this iPhone under `hold` (D8, #180 r2): only with the gate open, or with only the
    /// current policy's version unknown. Any other hold (the consent gate, the invite gate) keeps nothing.
    private static func stages(under hold: UploadGate?) -> Bool { hold == nil || hold == .policyUnknown }

    private var consentBlocked: Bool { heldBy == .gate(.consentRequired) }

    /// `heldBy`, with a policy this phone doesn't know asked for once first (`ConsentState.revalidate`), as every
    /// other outbox does: online, only a read brings it.
    private func currentHold() async -> UploadGate? {
        guard heldBy == .policyUnknown, online else { return heldBy }
        try? await env.consent.revalidate()
        return heldBy
    }

    /// A fresh status names the account's wake day. Restored status is usable on the account clock's current day.
    private var wakeDay: String { online && statusReadOnDay == today ? status?.date ?? today : today }

    /// Past check-ins (Privacy and data): every signed-in account may have some, whatever the flag or this install
    /// knows (a fresh install, another device's answers), and erasure works with the flag off.
    var offersHistory: Bool { env.isDemo || env.auth.isSignedIn }

    func canEdit(_ checkin: RecoveryCheckin) -> Bool {
        enabled && availability != .notLive && !checkin.superseded
            && checkin.date <= wakeDay && checkin.date >= firstEditableDay(from: wakeDay)
            && (checkin.date != wakeDay || offersSheet)
    }

    /// Whether RYFT takes a check-in for `day` now (API.md: `{date}` within the last 14 days, today included, in the
    /// account's timezone; never in the future). The one rule that still needs the account's zone: the wake day
    /// itself comes from the clock the user saw at the wake (the phone's).
    func isEditableDay(_ day: String) -> Bool {
        let today = today
        return day <= today && day >= firstEditableDay(from: today)
    }

    private func firstEditableDay(from day: String) -> String {
        // Shift the wake date as a calendar day, including across daylight saving changes.
        let clock = accountClock()
        guard let noon = SleepDialMath.compose(wakeDay: day, bed: 720, wake: 720, timeZone: clock.timeZone)?.wakeTime
        else { return day }
        return clock.day(at: noon, shifting: -14)
    }

    var recentHistory: [RecoveryCheckin] {
        guard historyOwner == owner, offersHistory else { return [] }
        return historyAnswers.filter { !deletes.contains($0.date) }
    }

    @discardableResult
    func history() async throws -> [RecoveryCheckin] {
        let owner = self.owner
        guard env.isDemo || env.auth.isSignedIn else { throw CancellationError() }
        guard online else { throw URLError(.notConnectedToInternet) }
        restore()
        // Erasures still open go first (flag off and without consent too): a day being erased never comes back here.
        await drainDeletes(owner: owner)
        guard owns(owner) else { throw CancellationError() }
        try Task.checkCancellation()
        readsStarted += 1
        let read = readsStarted
        erasedDuringRead[read] = []
        defer { erasedDuringRead[read] = nil }
        let clock = accountClock()
        let now = now
        let answers = try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) }) {
            try await env.api.recoveryCheckins(from: clock.day(at: now, shifting: -29), to: clock.day(at: now))
        }
        guard owns(owner), let erased = erasedDuringRead[read] else { throw CancellationError() }
        try Task.checkCancellation()
        if read > publishedHistoryRead {
            publishedHistoryRead = read
            historyOwner = owner
            historyAnswers = answers.filter { !erased.contains($0.date) }.sorted { $0.date > $1.date }
        }
        return recentHistory
    }

    /// What a delete is of, as the caller knows it (#180 r2).
    enum DeleteScope: Equatable, Sendable {
        /// A check-in RYFT holds or may hold (Past check-ins, a sheet opened on a stored check-in): always erased on RYFT
        /// too, even if this iPhone holds a never-sent draft for the day (another device's answer may be there).
        case everywhere
        /// A draft the caller knows exists only on this iPhone: it goes here alone, offline and with the flag off too,
        /// unless the store knows RYFT may have it (an answer it replaced, a body sent, an open erasure, a cached
        /// check-in), which is erased everywhere then.
        case draftOnlyHere
    }

    /// Erases `date`'s check-in (`scope`). Erased everywhere, the erasure is kept first (per account, outside the store:
    /// it outlives a sign-out and a session expiry, `deletesKey`) and the day's draft goes for good; the idempotent
    /// DELETE is sent now and, until RYFT confirms it (`204`/`404`), again on every load, history read and save of that
    /// day, with the flag off and without consent too. While another write runs (a drain, a replay) it is queued and
    /// sent by that drain or the next trigger. Returns once the erasure is confirmed or queued (offline, busy, a lost or
    /// transient answer); throws a definitive refusal (the erasure is dropped then) or `notStored`.
    func delete(date: String, scope: DeleteScope) async throws {
        let owner = self.owner
        guard env.isDemo || env.auth.isSignedIn else { throw CancellationError() }
        restore()
        guard restored else { throw RecoveryWriteError.notStored }
        let previous = pending.first { $0.date == date }
        if scope == .draftOnlyHere, !isSending, let previous, previous.basis == nil, previous.dispatched?.isEmpty != false,
           !deletes.contains(date), cachedCheckinDate != date {
            pending.removeAll { $0.date == date }
            guard persistPending() else {
                pending.append(previous)
                throw RecoveryWriteError.notStored
            }
            writes += 1
            rejectedDates.removeAll { $0 == date }
            discardHeldDrafts()
            return
        }

        let queued = (pending, deletes, erasures)
        pending.removeAll { $0.date == date }
        if !deletes.contains(date) { deletes.append(date) }
        // A new token even while the day's erasure is open: a draft saved after the last one goes with this one too.
        erasures[date] = UUID().uuidString
        persistDeletes()
        guard persistPending() else {
            (pending, deletes, erasures) = queued
            persistDeletes()
            persistPending()
            throw RecoveryWriteError.notStored
        }
        writes += 1
        rejectedDates.removeAll { $0 == date }
        accepted[date] = nil
        // Offline, or another write runs: the erasure waits in the queue (a running drain sends it too).
        guard online, !isSending else {
            forgetCheckin(of: date)
            discardHeldDrafts()
            return
        }

        isSending = true
        defer { if owns(owner) { isSending = false; writes += 1 } }
        let api = env.api
        let erasure = try await erase(date, owner: owner, api: api)
        // Erased, or queued: the day doesn't come back from this iPhone's caches either, whatever day a cached status
        // was read for (with the flag off no load replaces it).
        forgetCheckin(of: date)
        discardHeldDrafts()
        guard erasure == .confirmed, date == wakeDay else { return }
        // Erasure works while disabled. Refresh the gated status only while it is available.
        guard enabled else { return }
        do {
            try await refreshStatus(as: owner, fetch: { try await self.readStatus(owner: owner, api: api) })
        } catch {
            // The erasure succeeded. A later load can refresh the status.
        }
    }

    private enum Erasure { case confirmed, open }

    /// One idempotent DELETE for `date`, whose erasure is on disk: `confirmed` (`204`/`404`, the erasure is cleared)
    /// or `open` (a lost or transient answer: it may have landed, so it stays). A definitive refusal clears the
    /// erasure and is thrown; so is a cancellation (an account change), with the erasure kept.
    private func erase(_ date: String, owner: Owner, api: PlatformAPI) async throws -> Erasure {
        do {
            try await SettingsWrite.answer(in: env) {
                guard self.owns(owner) else { throw CancellationError() }
                guard self.online else { throw SettingsWrite.NoAnswer() }
                try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) }) {
                    try await api.deleteRecoveryCheckin(date: date)
                }
            }
        } catch where (error as? APIError)?.status == 404 {
            // Nothing (left) to erase: as good as a `204`.
        } catch {
            guard owns(owner) else { throw CancellationError() }
            if error.isCancellation { throw error }
            guard Self.refusesErasure(error) else { return .open }
            deletes.removeAll { $0 == date }
            erasures[date] = nil
            persistDeletes()
            throw error
        }
        guard owns(owner) else { throw CancellationError() }
        // A pre-delete snapshot can arrive even after the pending erasure has been removed.
        readsBeforeErasure = readsStarted
        historyAnswers.removeAll { $0.date == date }
        for read in erasedDuringRead.keys { erasedDuringRead[read]?.insert(date) }
        deletes.removeAll { $0 == date }
        erasures[date] = nil
        persistDeletes()
        return .confirmed
    }

    /// A `4xx` RYFT won't take back by itself (not `401`, `404`, `408`, `429`): retrying it would never succeed.
    private static func refusesErasure(_ error: Error) -> Bool {
        guard let status = (error as? APIError)?.status, (400..<500).contains(status) else { return false }
        return ![401, 404, 408, 429].contains(status)
    }

    /// Sends the open erasures, oldest first, until one stays open: one queued meanwhile (`delete` while this runs) goes
    /// too. Works with the flag off and without consent: erasure is always allowed. Skipped while another write runs
    /// (it drains on the next trigger).
    private func drainDeletes(owner: Owner) async {
        guard !deletes.isEmpty, online, !isSending, owns(owner), env.isDemo || env.auth.isSignedIn else { return }
        isSending = true
        writes += 1
        defer { if owns(owner) { isSending = false; writes += 1 } }
        let api = env.api
        // Each pass confirms (or, refused for good, drops) the first erasure, or stops.
        while let date = deletes.first {
            guard owns(owner), online, !Task.isCancelled else { return }
            do {
                guard try await erase(date, owner: owner, api: api) == .confirmed else { return }
            } catch {
                // Refused for good (the erasure is dropped), or the account changed.
                guard owns(owner), !error.isCancellation else { return }
            }
        }
    }

    /// The date of the check-in a cached status carries (memory or disk), if any.
    private var cachedCheckinDate: String? {
        status?.checkin?.date ?? env.accountDocuments?.document(RecoveryStatus.self, key: Self.statusKey)?.checkin?.date
    }

    private func forgetCheckin(of date: String) {
        guard status?.checkin?.date == date
            || env.accountDocuments?.document(RecoveryStatus.self, key: Self.statusKey)?.checkin?.date == date else { return }
        status = nil
        statusReadOnDay = nil
        env.accountDocuments?.removeDocument(key: Self.statusKey)
    }

    /// D8: with the flag off, or behind the consent gate (no confirmed consent, a `403 consent_required`, a withdrawal),
    /// nothing is kept. Drafts queued before go from this iPhone (no request), so the flag or the consent coming back
    /// sends nothing the user didn't save again. An answer RYFT already holds stays there, and so do open erasures.
    private func discardHeldDrafts() {
        if !enabled || consentBlocked { dropDrafts() }
    }

    /// The consent gate closed (`ScreenModels`: a withdrawal recorded on this iPhone, the gate's closing edge): the queued
    /// drafts go now, on disk too (D8), so a replay once consent is given again sends none of them. Open erasures stay.
    func consentClosed() {
        restore()
        dropDrafts()
    }

    private func dropDrafts() {
        draftGeneration += 1
        guard !pending.isEmpty else { return }
        pending = []
        persistPending()
    }

    /// Also covers a standalone store without ScreenModels' withdrawal callback.
    private func discardWithdrawnDrafts() {
        let revision = env.consent.withdrawalRevision
        guard pending.contains(where: { ($0.withdrawalRevision ?? 0) != revision }) else { return }
        pending.removeAll { ($0.withdrawalRevision ?? 0) != revision }
        persistPending()
    }

    /// A status read, numbered when it leaves (`isCurrent`). `status` nil: the route is missing (not live).
    private struct StatusRead: Sendable {
        let status: RecoveryStatus?
        let number: Int
        let day: String
    }

    private func readStatus(owner: Owner, api: PlatformAPI) async throws -> StatusRead {
        readsStarted += 1
        let number = readsStarted
        let day = today
        return try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) && self.enabled }) {
            do {
                return StatusRead(status: try await api.recoveryStatus(), number: number, day: day)
            } catch where error.isEndpointMissing {
                return StatusRead(status: nil, number: number, day: day)
            }
        }
    }

    /// Whether `read` started after RYFT last confirmed an erasure: an earlier one may still carry the erased check-in.
    private func isCurrent(_ read: StatusRead) -> Bool { read.number > readsBeforeErasure }

    var offersSheet: Bool {
        enabled && availability != .notLive && (status?.date != wakeDay
            || (status?.source != .wearable && status?.checkin?.superseded != true))
    }

    /// What a sheet may open on: the wake day's own status, or, with only a queued answer for that day (offline, no
    /// read yet), a status naming the day. Never another day's: a cached status from yesterday would save over
    /// yesterday's night. Nil: no eligible day (Quick log falls back to the manual Add sleep).
    var sheetStatus: RecoveryStatus? {
        guard offersSheet else { return nil }
        let day = wakeDay
        if let status, status.date == day { return status }
        guard pending.contains(where: { $0.date == day }) else { return nil }
        return RecoveryStatus(date: day, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
                              checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil)
    }

    /// The answer queued for `date`, newer than the platform's copy: a sheet edits it, not the stored one.
    func pendingAnswer(for date: String) -> RecoveryCheckinPut? {
        pending.first { $0.date == date }?.body
    }

    /// What an edit of `date` begins from now: the queued answer's origin, else RYFT's stored answer's revision. The
    /// sheet captures this when it opens, so a refresh while it's open never moves the basis to a newer answer.
    func origin(for date: String) -> Origin {
        if let queued = pending.first(where: { $0.date == date }) { return queued.origin }
        return Origin(revision: storedAnswer(for: date)?.updatedAt)
    }

    /// RYFT's answer for `date` as this iPhone last knew it: the status's when it names the day, else one saved in this
    /// session (a day the status doesn't name: the phone's day after travel, D7). A sheet starts from it.
    func storedAnswer(for date: String) -> RecoveryCheckin? {
        if status?.date == date { return status?.checkin }
        return accepted[date]
    }

    /// `bodies` without repeats, the newest `dispatchedLimit`; nil when empty.
    private static func unconfirmed(_ bodies: [RecoveryCheckinPut]) -> [RecoveryCheckinPut]? {
        var kept: [RecoveryCheckinPut] = []
        for body in bodies.reversed() where !kept.contains(body) && kept.count < dispatchedLimit { kept.insert(body, at: 0) }
        return kept.isEmpty ? nil : kept
    }

    var card: CardState? {
        let day = wakeDay
        let state = Self.card(flag: enabled && availability != .notLive, today: day, status: status,
                              pending: pending.contains { $0.date == day }, skipped: skippedDate == day)
        return state == .waiting && online && consentBlocked ? .waitingForConsent : state
    }

    static func card(flag: Bool, today: String, status: RecoveryStatus?, pending: Bool, skipped: Bool) -> CardState? {
        guard flag else { return nil }
        let current: RecoveryStatus? = status.flatMap { $0.date == today ? $0 : nil }
        guard current?.source != .wearable, current?.checkin?.superseded != true else { return nil }
        if pending { return .waiting }
        guard let current else { return nil }
        if current.source == .checkin, let checkin = current.checkin, checkin.date == today { return .done(checkin) }
        if current.needsCheckin { return skipped ? .skipped : .due }
        return nil
    }

    func accountChanged() {
        generation += 1
        restored = false
        loadTask?.cancel()
        loadTask = nil
        loadAgain = false
        isSending = false
        isPresentingSheet = false
        status = nil
        statusReadOnDay = nil
        availability = .unknown
        pending = []
        accepted = [:]
        historyOwner = nil
        historyAnswers = []
        erasedDuringRead = [:]
        deletes = []
        erasures = [:]
        skippedDate = nil
        rejectedDates = []
    }

    /// Where the signed-in account's open erasures are kept (`deletesKey`); nil for demo data (in memory, by design).
    private var deletesStorageKey: String? {
        guard !env.isDemo, let account = env.auth.accountID else { return nil }
        return Self.deletesKey(account)
    }

    /// Where their tokens are kept (`erasuresKey`); nil for demo data.
    private var erasuresStorageKey: String? {
        guard !env.isDemo, let account = env.auth.accountID else { return nil }
        return Self.erasuresKey(account)
    }

    func restoreCachedStatus() {
        guard !restored, status == nil else { return }
        status = env.accountDocuments?.document(RecoveryStatus.self, key: Self.statusKey)
    }

    func restoreOffline() {
        restore()
        discardHeldDrafts()
    }

    private func restore() {
        guard !restored else { return }
        restoreCachedStatus()
        restored = true
        deletes = deletesStorageKey.flatMap { env.defaults.stringArray(forKey: $0) } ?? []
        erasures = erasuresStorageKey.flatMap { env.defaults.dictionary(forKey: $0) as? [String: String] } ?? [:]
        // An erasure left open by a build before #180 r3 has no token yet: it gets one now, so an answer saved for its
        // day from here on carries it and outlives the next relaunch.
        let untokened = deletes.filter { erasures[$0] == nil }
        if !untokened.isEmpty {
            for day in untokened { erasures[day] = UUID().uuidString }
            persistDeletes()
        }
        guard let disk = env.accountDocuments else { return }
        let account = env.auth.accountID
        if let account, env.auth.isSignedIn, !env.auth.isLeaving, !env.auth.isDeletingAccount {
            guard (disk as? TrainStore)?.resumeCheckins(for: account, now: now) != false else {
                restored = false
                return
            }
        }
        let stored = disk.document([Pending].self, key: Self.pendingKey) ?? []
        // A legacy draft with no account or revision belongs only to the original grant.
        pending = stored.filter { $0.account == nil || $0.account == account }
        discardWithdrawnDrafts()
        skippedDate = disk.document(String.self, key: Self.skippedKey)
        // A draft for a day being erased stays only when it was staged after that very erasure. Any other is one the
        // erasure took, on disk still because the app ended between the two writes (`delete`): it goes now, before
        // the erasure can be confirmed and its day replayed. A draft from before #180 r3 has no token and goes too.
        let erased = pending.filter { deletes.contains($0.date) && ($0.erasure == nil || $0.erasure != erasures[$0.date]) }
        guard !erased.isEmpty else { return }
        pending.removeAll { erased.contains($0) }
        persistPending()
    }

    func load(userInitiated: Bool = false) async {
        guard !Task.isCancelled else { return }
        guard enabled else {
            // Off: nothing is read or sent but the open erasures (always allowed), and the drafts go (D8).
            restore()
            discardHeldDrafts()
            await drainDeletes(owner: owner)
            return
        }
        // Behind the consent gate too, online or not (#180 r2): drafts go, erasures stay.
        defer { discardHeldDrafts() }
        if let loadTask {
            // Joined, and remembered: a pass that already went by the queue (the gate was closed then) drains it
            // once more when it ends, so this trigger isn't lost.
            loadAgain = true
            await loadTask.value
            return
        }
        var passes = 0
        repeat {
            loadAgain = false
            passes += 1
            let owner = self.owner
            let task = Task { @MainActor [weak self] in
                guard let self else { return }
                await self.load(as: owner, userInitiated: userInitiated)
            }
            loadTask = task
            await task.value
        } while loadAgain && passes < 2 && !pending.isEmpty && enabled && online && !Task.isCancelled
        loadAgain = false
    }

    private func load(as owner: Owner, userInitiated: Bool) async {
        defer { if owns(owner) { loadTask = nil } }
        guard owns(owner), enabled, !Task.isCancelled else { return }
        restore()
        guard restored else { return }
        // Expiry waits for a fresh account day (after the read below): this phone's date may not be the account's,
        // and offline nothing says which days RYFT still takes.
        guard online else { return }
        let api = env.api
        // Open erasures first: the replay below skips their days until RYFT confirms them.
        await drainDeletes(owner: owner)
        guard owns(owner), enabled, !Task.isCancelled else { return }

        // Restored queues and known missing routes confirm status before sending anything.
        let shouldProbeFirst = availability != .live && !pending.isEmpty
        if !shouldProbeFirst, availability != .notLive {
            guard await retryPending(owner: owner, api: api) else { return }
        }
        guard owns(owner), enabled else { return }

        do {
            try await refreshStatus(as: owner, fetch: {
                try await self.env.reads.run(ReadKey(.recovery, id: String(owner.generation)), userInitiated: userInitiated) {
                    guard self.owns(owner), self.enabled else { throw ReadScheduler.NotSent() }
                    return try await self.readStatus(owner: owner, api: api)
                }
            }) { fresh in
                discardExpired(accountDay: fresh.date)
                if shouldProbeFirst { _ = await retryPending(owner: owner, api: api) }
            }
        } catch {
            // A failed read leaves today's cached status and the queue available.
        }
    }

    private func refreshStatus(as owner: Owner, fetch: @MainActor () async throws -> StatusRead?,
                               onFresh: @MainActor (RecoveryStatus) async -> Void = { _ in }) async throws {
        let revision = writes
        for _ in 0..<2 {
            guard online, !Task.isCancelled, let read = try await fetch() else { return }
            guard owns(owner), enabled, revision == writes, isCurrent(read), !Task.isCancelled else { return }
            // Midnight during the read: ask once for the new day before changing the card or expiring drafts.
            guard read.day == today else { continue }
            guard let fresh = read.status else {
                availability = .notLive
                return
            }
            availability = .live
            cache(fresh, on: read.day)
            await onFresh(fresh)
            return
        }
    }

    func skip(date: String? = nil) {
        let day = wakeDay
        guard date == nil || date == day, enabled, availability != .notLive, card == .due else { return }
        skippedDate = day
        env.accountDocuments?.saveDocument(day, key: Self.skippedKey, at: now)
    }

    func dismissRejection() { if !rejectedDates.isEmpty { rejectedDates.removeFirst() } }

    /// `interactive`: from an open sheet, which may only save its own wake day (`sheetStatus`), checked after the gate's
    /// revalidation: the day can turn while the policy is asked for.
    /// `origin`: what the sheet opened on (`origin(for:)` then). Given, an online save first reads RYFT's answer and
    /// sends only while it is still that one (or this phone's own); otherwise the draft stays with `newerElsewhere`.
    /// Queued, the outbox carries it, and the replay makes the same check.
    /// `whileAllowed`: the presenting sheet's eligibility through dispatch. An answer already sent may finish.
    func save(date: String, body: RecoveryCheckinPut, as owner: Owner, from origin: Origin? = nil,
              interactive: Bool = false, whileAllowed: (@MainActor @Sendable () -> Bool)? = nil) async throws -> SaveResult {
        guard owns(owner), enabled, availability != .notLive, !isSending else { throw CancellationError() }
        restore()
        guard restored else { throw RecoveryWriteError.notStored }
        if interactive, !(offersSheet && isEditableDay(date)) { throw RecoveryWriteError.dayChanged }

        discardWithdrawnDrafts()
        let started = writeRevision
        isSending = true
        writes += 1
        defer {
            if owns(owner) {
                discardWithdrawnDrafts()
                isSending = false
                writes += 1
            }
        }
        // Nothing reaches this iPhone's disk before the flag and the consent allow it (D8): both are asked first.
        let hold = await currentHold()
        guard owns(owner), started == writeRevision else { throw CancellationError() }
        guard enabled else {
            discardHeldDrafts()
            return .unavailable
        }
        if interactive, !(offersSheet && isEditableDay(date)) { throw RecoveryWriteError.dayChanged }
        // Only an open gate or an unknown policy keeps the answer (#180 r2): behind the consent gate nothing is kept,
        // and what was queued goes too; behind the invite gate this one isn't kept either.
        guard Self.stages(under: hold) else { return closed(by: hold) }
        guard whileAllowed?() != false else { throw CancellationError() }

        let previous = pending.first { $0.date == date }
        let checks = origin != nil
        let origin = origin ?? self.origin(for: date)
        // The answer this edit replaces on RYFT, and the ones of this phone's own it may hold since: a replay later
        // goes only while RYFT has one of them (`reconcile`).
        // Staged after the day's open erasure, if any: a relaunch keeps it (`restore`).
        let entry = Pending(date: date, body: body, basis: origin.revision,
                            dispatched: Self.unconfirmed(origin.ours + (previous?.dispatched ?? [])),
                            erasure: erasures[date], account: owner.binding.account, withdrawalRevision: started.withdrawal)
        guard stage(entry) else {
            unstage(date, restoring: previous)
            throw RecoveryWriteError.notStored
        }
        guard hold == nil, online else { return .waiting }

        // Remove an ineligible draft from disk even while the read or PUT is suspended. Never restore
        // over an erasure, a consent withdrawal or a successful PUT, all of which took the draft.
        func discardIfIneligible() {
            guard owns(owner), started == writeRevision, whileAllowed?() == false,
                  let staged = pending.first(where: { $0.date == date }), staged != previous else { return }
            unstage(date, restoring: previous)
        }
        let watch = whileAllowed.map { allowed in
            ObservationWatch(read: { _ = allowed() }, changed: discardIfIneligible)
        }
        defer { withExtendedLifetime(watch) { discardIfIneligible() } }

        let api = env.api
        if deletes.contains(date) {
            // This day's erasure is still open: no PUT for it leaves before RYFT confirms the DELETE.
            do {
                guard try await erase(date, owner: owner, api: api) == .confirmed else { return .waiting }
            } catch {
                guard owns(owner) else { throw CancellationError() }
                if error.isCancellation { throw error }
                // Refused for good: the erasure is dropped, and the answer goes as any other.
            }
            guard owns(owner), started == writeRevision else { throw CancellationError() }
            guard enabled else {
                discardHeldDrafts()
                return .unavailable
            }
            guard whileAllowed?() != false else { throw CancellationError() }
        }
        do {
            var sending = entry
            if checks {
                let replay = try await reconcile(entry, owner: owner, api: api)
                guard owns(owner), started == writeRevision else { throw CancellationError() }
                guard enabled else {
                    discardHeldDrafts()
                    return .unavailable
                }
                guard whileAllowed?() != false else { throw CancellationError() }
                switch replay {
                case .landed(let answer):
                    guard owns(owner) else { throw CancellationError() }
                    accept(answer, for: date)
                    return .saved
                case .superseded:
                    throw Superseded()
                case .send(let revision):
                    sending = Self.confirmed(entry, revision: revision)
                }
            } else {
                sending.dispatched = Self.unconfirmed((entry.dispatched ?? []) + [body])
            }
            // The day was erased meanwhile (Past check-ins): the erasure wins, nothing for the day is staged or sent.
            guard !deletes.contains(date) else { throw CancellationError() }
            // The body about to leave is on disk next to the draft until RYFT's answer says how it went: a lost
            // response then reads as this phone's own answer on the next replay, not another device's.
            guard stage(sending) else { throw RecoveryWriteError.notStored }
            let answer = try await send(sending, owner: owner, api: api, whileAllowed: whileAllowed)
            guard owns(owner), started == writeRevision else { throw CancellationError() }
            // The flag went off meanwhile: nothing stays queued (D8); what RYFT took stays there.
            guard enabled else {
                discardHeldDrafts()
                return .unavailable
            }
            accept(answer, for: date)
            return .saved
        } catch {
            guard owns(owner), started == writeRevision else { throw CancellationError() }
            guard enabled else {
                discardHeldDrafts()
                return .unavailable
            }
            if error is Superseded || error is RecoveryWriteError {
                // Nothing went over RYFT's answer: the outbox has what it had, the draft stays open with the notice.
                unstage(entry.date, restoring: previous)
                throw error is Superseded ? RecoveryWriteError.newerElsewhere : error
            }
            if error.gate == .consentRequired { reportGate(error, api: api) }
            // A gate that closed meanwhile (at dispatch, or RYFT's `403 consent_required`): nothing stays behind it.
            let hold: UploadGate? = error.gate == .consentRequired ? .gate(.consentRequired) : heldBy
            guard Self.stages(under: hold) else {
                if hold != .gate(.consentRequired) { unstage(entry.date, restoring: previous) }
                return closed(by: hold)
            }
            if error.isCancellation {
                // Stopped at dispatch while only the policy is unknown: the staged answer waits. Otherwise an account
                // change or an erasure of the day meanwhile (which removed the draft).
                guard hold == .policyUnknown, !deletes.contains(date) else { throw CancellationError() }
                return .waiting
            }
            if (error as? APIError)?.status == 404 {
                // "Hide the feature", never "drop what the user entered": kept, sent once the status answers again.
                availability = .notLive
                return .unavailable
            }
            if !env.isDemo, Self.shouldQueue(error) { return .waiting }
            // A rejection the draft shows: the draft keeps the answer, the outbox what it had before.
            unstage(entry.date, restoring: previous)
            if (error as? APIError)?.isFieldError == true {
                let fallback = String(localized: "Check the times and try again.",
                                      comment: "Morning check-in: the server rejected the values without field details.")
                throw RecoveryWriteError.field(error, fallback: fallback)
            }
            throw error
        }
    }

    /// What a save returns behind `hold`, under which nothing is kept (`stages(under:)`). Behind the consent gate every
    /// queued draft goes too (D8). Behind another gate (the invite gate) this answer isn't kept, and the sheet closes as
    /// with the flag off: no notice of its own (the invite screen is the app's).
    private func closed(by hold: UploadGate?) -> SaveResult {
        guard hold == .gate(.consentRequired) else { return .unavailable }
        dropDrafts()
        return .consentRequired
    }

    /// Stop the pass on a refusal that also applies to the rest of the queue. Behind the consent gate the queue goes
    /// (the caller's `discardHeldDrafts`, and here on RYFT's `403 consent_required`).
    private func retryPending(owner: Owner, api: PlatformAPI) async -> Bool {
        guard !isSending, !pending.isEmpty else { return true }
        guard await currentHold() == nil, owns(owner), enabled else { return true }
        guard !isSending else { return true }
        discardWithdrawnDrafts()
        let started = writeRevision
        isSending = true
        defer {
            if owns(owner) {
                discardWithdrawnDrafts()
                isSending = false
            }
        }
        // A day whose erasure is open waits: its PUT goes only after RYFT confirmed the DELETE (`drainDeletes`).
        for entry in pending.sorted(by: { $0.date < $1.date }) where !deletes.contains(entry.date) {
            guard owns(owner), enabled, online, heldBy == nil, !Task.isCancelled else { return false }
            // Erased meanwhile (`delete` while this pass ran): the erasure took the draft.
            guard pending.contains(where: { $0.date == entry.date }), !deletes.contains(entry.date) else { continue }
            do {
                let replay = try await reconcile(entry, owner: owner, api: api)
                guard owns(owner), enabled, started == writeRevision else { return false }
                switch replay {
                case .landed(let answer):
                    accept(answer, for: entry.date)
                    continue
                case .superseded:
                    // Another device answered after this edit began: RYFT keeps the newer one, the user hears.
                    removePending(date: entry.date)
                    rejectedDates.append(entry.date)
                    continue
                case .send(let revision):
                    // RYFT's answer now is the basis, and this body the one whose outcome is open until the answer.
                    let sending = Self.confirmed(entry, revision: revision)
                    guard owns(owner), enabled, online, heldBy == nil else { return false }
                    guard !deletes.contains(entry.date) else { continue }
                    guard stage(sending) else {
                        unstage(entry.date, restoring: entry)
                        return false
                    }
                    let answer = try await send(sending, owner: owner, api: api)
                    guard owns(owner), started == writeRevision else { return false }
                    accept(answer, for: entry.date)
                }
            } catch {
                guard owns(owner), started == writeRevision, !error.isCancellation else { return false }
                switch (error as? APIError)?.status {
                case 404:
                    availability = .notLive
                    return false
                case 422:
                    removePending(date: entry.date)
                    rejectedDates.append(entry.date)
                default:
                    reportGate(error, api: api)
                    if error.gate == .consentRequired { dropDrafts() }
                    return error.gate == nil && FailureKind.of(error) != .signedOut
                }
            }
        }
        return true
    }

    private func canDispatch(_ entry: Pending, owner: Owner) -> Bool {
        owns(owner) && enabled && !deletes.contains(entry.date) && pending.contains(entry)
            && (entry.withdrawalRevision ?? 0) == env.consent.withdrawalRevision
    }

    private func send(_ entry: Pending, owner: Owner, api: PlatformAPI,
                      whileAllowed: (@MainActor @Sendable () -> Bool)? = nil) async throws -> RecoveryCheckin {
        try await SettingsWrite.answer(in: env) {
            // An erasure of the day queued meanwhile wins: no PUT for it leaves until RYFT confirmed the DELETE.
            guard self.canDispatch(entry, owner: owner),
                  whileAllowed?() != false else { throw CancellationError() }
            guard self.online else { throw SettingsWrite.NoAnswer() }
            // The gate again, right before each attempt: it may have closed since the save began.
            switch self.heldBy {
            case nil: break
            case .gate(.consentRequired)?: throw APIError.http(403, "", code: .consentRequired)
            case .some: throw SettingsWrite.NoAnswer()
            }
            // And at dispatch, every attempt (a 401 refresh or App Attest retry included): the gate may close while
            // the token is fetched. Stopped there, the request is cancelled and the answer stays queued.
            return try await APIClient.$recoveryRequestAllowed.withValue({
                // The flag too: nothing but reads and DELETE leaves with it off (contract). A save stopped here
                // drops its draft and returns `.unavailable` (D8).
                self.canDispatch(entry, owner: owner) && self.heldBy == nil
                    && whileAllowed?() != false
            }) {
                try await api.putRecoveryCheckin(date: entry.date, entry.body)
            }
        }
    }

    /// RYFT's answer for the day, read before a replay or a sheet's save: the edit may be older than what another device
    /// wrote since. Sent only while RYFT has the answer the edit began from (`basis`), one of this phone's own
    /// unconfirmed bodies (a lost response), or none. The PUT has no precondition yet (API_REQUESTS.md, RC1), so a write
    /// between this read and the PUT can still be overwritten; that window is the request's length.
    private func reconcile(_ entry: Pending, owner: Owner, api: PlatformAPI) async throws -> Replay {
        let server: RecoveryCheckin
        do {
            server = try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) && self.enabled }) {
                try await api.recoveryCheckin(date: entry.date)
            }
        } catch let error as APIError where error.status == 404 {
            // No answer for that day (the routes are live: `retryPending` runs after a status read, or with
            // `availability == .live`): nothing newer to lose. Unless this edit began from one that's gone since
            // (deleted elsewhere): that deletion is newer, and stands.
            return entry.basis == nil ? .send(nil) : .superseded
        }
        if Self.matches(server, entry.body) { return .landed(server) }
        guard !server.superseded else { return .superseded }
        // A body this phone sent whose response never came: RYFT's copy of it is the basis now.
        if entry.dispatched?.contains(where: { Self.matches(server, $0) }) == true { return .send(server.updatedAt) }
        // `basis` went through the outbox's encoder: a second's rounding is the same answer, not a newer one.
        if let basis = entry.basis, server.updatedAt.timeIntervalSince(basis) <= 1 { return .send(server.updatedAt) }
        return .superseded
    }

    /// `entry` once a read confirmed RYFT holds its basis (or one of this phone's bodies) at `revision`: that is the
    /// basis now, and only this body's outcome is open.
    private static func confirmed(_ entry: Pending, revision: Date?) -> Pending {
        Pending(date: entry.date, body: entry.body, basis: revision, dispatched: [entry.body],
                erasure: entry.erasure, account: entry.account, withdrawalRevision: entry.withdrawalRevision)
    }

    private static func matches(_ server: RecoveryCheckin, _ body: RecoveryCheckinPut) -> Bool {
        abs(server.bedtime.timeIntervalSince(body.bedtime)) < 1 && abs(server.wakeTime.timeIntervalSince(body.wakeTime)) < 1
            && server.tzOffsetSec == body.tzOffsetSec && server.perceivedSleepQuality == body.perceivedSleepQuality
            && server.perceivedFreshness == body.perceivedFreshness && server.soreness == body.soreness
    }

    private func reportGate(_ error: Error, api: PlatformAPI) {
        // APIClient already reports refusals for the request's account. The mock has no APIStatus of its own.
        if let gate = error.gate, !(api is APIClient) { apiStatus.observe([gate], enforced: true) }
    }

    private static func shouldQueue(_ error: Error) -> Bool {
        if let status = (error as? APIError)?.status, (500...599).contains(status) { return true }
        let kind = FailureKind.of(error)
        return kind == .transient || kind == .signedOut || error is SettingsWrite.NoAnswer
    }

    /// `entry` replaces its day's answer in the outbox; true once that is on disk (demo data: in memory, by design).
    private func stage(_ entry: Pending) -> Bool {
        pending.removeAll { $0.date == entry.date }
        pending.append(entry)
        return persistPending()
    }

    private func unstage(_ date: String, restoring previous: Pending?) {
        pending.removeAll { $0.date == date }
        // A day erased while the save was out stays erased: the older draft never comes back to be replayed.
        if let previous, !deletes.contains(date) { pending.append(previous) }
        persistPending()
    }

    private func removePending(date: String) {
        guard pending.contains(where: { $0.date == date }) else { return }
        pending.removeAll { $0.date == date }
        persistPending()
    }

    /// Whether the store committed the outbox.
    @discardableResult private func persistPending() -> Bool {
        guard let disk = env.accountDocuments else { return true }
        if pending.isEmpty {
            disk.removeDocument(key: Self.pendingKey)
        } else {
            disk.saveDocument(pending, key: Self.pendingKey, at: now)
        }
        // `saveDocument` keeps its commit's result to itself: a refused save leaves the context dirty, so this one
        // fails too; after a good one there's nothing left to save.
        return disk.save()
    }

    /// Writes the open erasures for the signed-in account (`deletesKey`; demo data keeps them in memory). The defaults
    /// take the write at once and persist it themselves, so a delete writes it before the outbox.
    private func persistDeletes() {
        guard let key = deletesStorageKey, let tokens = erasuresStorageKey else { return }
        // The tokens first: an erasure kept without its token takes every draft of its day on the next launch.
        if erasures.isEmpty {
            env.defaults.removeObject(forKey: tokens)
        } else {
            env.defaults.set(erasures, forKey: tokens)
        }
        if deletes.isEmpty {
            env.defaults.removeObject(forKey: key)
        } else {
            env.defaults.set(deletes, forKey: key)
        }
    }

    /// Answers RYFT no longer takes (more than 14 days before the account's wake day, as a fresh status names it) go,
    /// with a notice each. Never on this phone's date alone: after a flight it can be a day off the account's, and an
    /// answer the server would still take stays (a `422` on replay remains the definitive rejection).
    private func discardExpired(accountDay: String) {
        let firstDay = firstEditableDay(from: accountDay)
        let expired = pending.filter { $0.date < firstDay }.map(\.date).sorted()
        guard !expired.isEmpty else { return }
        pending.removeAll { $0.date < firstDay }
        rejectedDates.append(contentsOf: expired)
        persistPending()
    }

    private func accept(_ answer: RecoveryCheckin, for date: String) {
        removePending(date: date)
        // Remembered for this session, whatever day the card shows (`storedAnswer(for:)`); never a day being erased.
        if !deletes.contains(date) { accepted[date] = answer }
        let day = today
        guard answer.date == wakeDay, status?.source != .wearable || status?.date != wakeDay else { return }
        availability = .live
        let previous = status?.date == date ? status : nil
        cache(RecoveryStatus(date: answer.date, source: .checkin, confidence: answer.confidence,
                             recoveryScore: answer.recoveryScore, needsCheckin: false, checkin: answer,
                             suggestedBedtime: previous?.suggestedBedtime, suggestedWakeTime: previous?.suggestedWakeTime,
                             suggestionBasis: previous?.suggestionBasis), on: day)
    }

    private func cache(_ status: RecoveryStatus, on day: String) {
        // Never a check-in whose erasure is still open: RYFT may already have erased it.
        if let day = status.checkin?.date, deletes.contains(day) { return }
        self.status = status
        statusReadOnDay = day
        env.accountDocuments?.saveDocument(status, key: Self.statusKey, at: now)
    }
}

struct RecoveryWriteError: LocalizedError {
    let message: String
    let details: String?
    var errorDescription: String? { message }

    /// The outbox couldn't be written (the store refused the commit): nothing was sent, the draft stays.
    static var notStored: Self {
        Self(message: String(localized: "This couldn't be saved on your iPhone. Free up some storage and try again.",
                             comment: "Morning check-in: the answer could not be stored on the device (for example, full storage)."),
             details: nil)
    }

    /// The sheet's day is no longer the one a check-in is for (midnight, a new status): nothing was saved.
    static var dayChanged: Self {
        Self(message: String(localized: "The day changed while this was open. Close it and check in again.",
                             comment: "Morning check-in: the wake day changed while the sheet was open; nothing was saved."),
             details: nil)
    }

    /// RYFT's answer changed after the sheet opened (another device): nothing was sent over it, the draft stays.
    static var newerElsewhere: Self {
        Self(message: String(localized: "This check-in was changed on another device while this was open. Close it to see the latest.",
                             comment: "Morning check-in: another device changed the answer after the sheet opened; nothing was saved, the draft stays."),
             details: nil)
    }

    static func field(_ error: Error, fallback: String) -> Self {
        if case .http(422, let message, _, _, _)? = error as? APIError,
           !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return Self(message: message, details: error.diagnosticDetails)
        }
        return Self(message: fallback, details: error.diagnosticDetails)
    }
}

extension RecoveryWriteError {
    static var couldNotDeleteCheckin: Self {
        Self(message: String(localized: "Couldn’t delete the check-in. Try again when you’re online.",
                             comment: "An attempt to erase a morning check-in failed."), details: nil)
    }
}
