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
    private static let skippedKey = "recovery.skipped"

    private static let historyKey = "recovery.hasHistory"

    private let env: AppEnvironment
    private let accountClock: () -> AccountClock
    private let apiStatus: APIStatus
    private var generation = 0
    private var restored = false
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    /// A load asked for while one ran (a gate opening, a reconnect): the running pass may have passed the queue by.
    @ObservationIgnored private var loadAgain = false
    private var writes = 0
    private var knowsHistory = false
    private var skippedDate: String?
    private var statusReadOnDay: String?
    private(set) var status: RecoveryStatus?
    private(set) var availability: Availability = .unknown
    private(set) var pending: [Pending] = []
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

    var now: Date { env.clock.now() }
    var timeZone: TimeZone { accountClock().timeZone }
    var today: String { accountClock().day(at: now) }
    var ringDay: String { wakeDay }
    private var online: Bool { env.isDemo || env.connectivity.isOnline }

    var enabled: Bool { env.recoveryCheckinEnabled }
    /// What holds a write now: the shared upload gate first (ADR 0008: consent to the policy in force, confirmed by a
    /// `GET /v1/me` after Agree's `204`, the invite gate, a fresh policy), then the refusals this store heard itself.
    /// Asked before every attempt. Demo data's writes go to the in-memory platform.
    private var heldBy: UploadGate? {
        guard !env.isDemo else { return nil }
        if let gate = env.recoveryGate(.data) { return gate }
        if apiStatus.gates.contains(.consentRequired) || env.consent.refusals.contains(.consentRequired)
            || env.consent.withdrawnAt != nil || env.consent.withdrawalUnresolvedSince != nil {
            return .gate(.consentRequired)
        }
        return nil
    }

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

    var offersHistory: Bool {
        guard env.isDemo || env.auth.isSignedIn else { return false }
        let disk = env.accountDocuments
        return enabled || knowsHistory || status?.checkin != nil || !pending.isEmpty
            || disk?.document(Bool.self, key: Self.historyKey) == true
            || disk?.document(RecoveryStatus.self, key: Self.statusKey)?.checkin != nil
            || disk?.document([Pending].self, key: Self.pendingKey)?.isEmpty == false
    }

    func canEdit(_ checkin: RecoveryCheckin) -> Bool {
        enabled && availability != .notLive && !checkin.superseded
            && checkin.date <= wakeDay && checkin.date >= firstEditableDay(from: wakeDay)
            && (checkin.date != wakeDay || offersSheet)
    }

    private func firstEditableDay(from day: String) -> String {
        // Shift the wake date as a calendar day, including across daylight saving changes.
        let clock = accountClock()
        guard let noon = SleepDialMath.compose(wakeDay: day, bed: 720, wake: 720, timeZone: clock.timeZone)?.wakeTime
        else { return day }
        return clock.day(at: noon, shifting: -14)
    }

    func history() async throws -> [RecoveryCheckin] {
        let owner = self.owner
        guard env.isDemo || env.auth.isSignedIn else { throw CancellationError() }
        guard online else { throw URLError(.notConnectedToInternet) }
        let clock = accountClock()
        let now = now
        let answers = try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) }) {
            try await env.api.recoveryCheckins(from: clock.day(at: now, shifting: -29), to: clock.day(at: now))
        }
        guard owns(owner) else { throw CancellationError() }
        if !answers.isEmpty { rememberHistory() }
        return answers.sorted { $0.date > $1.date }
    }

    func delete(date: String) async throws {
        let owner = self.owner
        guard env.isDemo || env.auth.isSignedIn else { throw CancellationError() }
        guard online, !isSending else { throw SettingsWrite.NoAnswer() }
        restore()
        isSending = true
        writes += 1
        defer { if owns(owner) { isSending = false; writes += 1 } }

        let previous = pending.first { $0.date == date }
        if previous != nil {
            pending.removeAll { $0.date == date }
            guard persistPending() else {
                unstage(date, restoring: previous)
                throw RecoveryWriteError.notStored
            }
        }
        let api = env.api
        do {
            try await SettingsWrite.answer(in: env) {
                guard self.owns(owner), self.online else { throw CancellationError() }
                try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) }) {
                    try await api.deleteRecoveryCheckin(date: date)
                }
            }
        } catch {
            guard owns(owner) else { throw CancellationError() }
            if previous != nil { unstage(date, restoring: previous) }
            throw error
        }
        guard owns(owner) else { throw CancellationError() }
        rejectedDates.removeAll { $0 == date }
        // Erased means erased here too: a cached status carrying this check-in goes, whatever day it was cached for
        // (with the flag off no load replaces it).
        if status?.checkin?.date == date
            || env.accountDocuments?.document(RecoveryStatus.self, key: Self.statusKey)?.checkin?.date == date {
            status = nil
            statusReadOnDay = nil
            env.accountDocuments?.removeDocument(key: Self.statusKey)
        }
        guard date == wakeDay else { return }
        // Erasure works while disabled. Refresh the gated status only while it is available.
        guard enabled else { return }
        do {
            let fresh = try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) && self.enabled }) {
                try await api.recoveryStatus()
            }
            guard owns(owner), enabled else { return }
            availability = .live
            cache(fresh)
        } catch where error.isEndpointMissing {
            if owns(owner), enabled { availability = .notLive }
        } catch {
            // The erasure succeeded. A later load can refresh the status.
        }
    }

    private func rememberHistory() {
        guard !knowsHistory else { return }
        knowsHistory = true
        env.accountDocuments?.saveDocument(true, key: Self.historyKey, at: now)
    }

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
        return Origin(revision: status?.date == date ? status?.checkin?.updatedAt : nil)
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
        knowsHistory = false
        availability = .unknown
        pending = []
        skippedDate = nil
        rejectedDates = []
    }

    private func restore() {
        guard !restored else { return }
        restored = true
        guard let disk = env.accountDocuments else { return }
        status = disk.document(RecoveryStatus.self, key: Self.statusKey)
        pending = disk.document([Pending].self, key: Self.pendingKey) ?? []
        skippedDate = disk.document(String.self, key: Self.skippedKey)
    }

    func load(userInitiated: Bool = false) async {
        guard enabled, !Task.isCancelled else { return }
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
        // Expiry waits for a fresh account day (after the read below): this phone's date may not be the account's,
        // and offline nothing says which days RYFT still takes.
        guard online else { return }
        let api = env.api

        // Restored queues and known missing routes confirm status before sending anything.
        let shouldProbeFirst = availability != .live && !pending.isEmpty
        if !shouldProbeFirst, availability != .notLive {
            guard await retryPending(owner: owner, api: api) else { return }
        }
        guard owns(owner), enabled else { return }

        let revision = writes
        do {
            let result = try await env.reads.run(ReadKey(.recovery, id: String(owner.generation)),
                                                 userInitiated: userInitiated) { () async throws -> RecoveryStatus? in
                guard self.owns(owner), self.enabled else { throw ReadScheduler.NotSent() }
                return try await APIClient.$recoveryRequestAllowed.withValue({ self.owns(owner) && self.enabled }) {
                    do {
                        return try await api.recoveryStatus()
                    } catch where error.isEndpointMissing {
                        return nil
                    }
                }
            }
            guard owns(owner), enabled, revision == writes else { return }
            switch result {
            case .some(.some(let fresh)):
                availability = .live
                cache(fresh)
                discardExpired(accountDay: fresh.date)
                if shouldProbeFirst { _ = await retryPending(owner: owner, api: api) }
            case .some(.none):
                availability = .notLive
            case .none:
                break
            }
        } catch {
            // A failed read leaves today's cached status and the queue available.
        }
    }

    func skip() {
        guard enabled, availability != .notLive, card == .due else { return }
        skippedDate = wakeDay
        env.accountDocuments?.saveDocument(wakeDay, key: Self.skippedKey, at: now)
        env.analytics.track(.recoveryCheckin(.skipped))
    }

    func opened(as owner: Owner) {
        guard owns(owner), enabled, availability != .notLive else { return }
        env.analytics.track(.recoveryCheckin(.opened))
    }

    func dismissRejection() { if !rejectedDates.isEmpty { rejectedDates.removeFirst() } }

    /// `interactive`: from an open sheet, which may only save its own wake day (`sheetStatus`), checked after the gate's
    /// revalidation: the day can turn while the policy is asked for.
    /// `origin`: what the sheet opened on (`origin(for:)` then). Given, an online save first reads RYFT's answer and
    /// sends only while it is still that one (or this phone's own); otherwise the draft stays with `newerElsewhere`.
    /// Queued, the outbox carries it, and the replay makes the same check.
    func save(date: String, body: RecoveryCheckinPut, as owner: Owner, from origin: Origin? = nil,
              interactive: Bool = false) async throws -> SaveResult {
        guard owns(owner), enabled, availability != .notLive, !isSending else { throw CancellationError() }
        restore()
        let previous = pending.first { $0.date == date }
        let checks = origin != nil
        let origin = origin ?? self.origin(for: date)
        // The answer this edit replaces on RYFT, and the ones of this phone's own it may hold since: a replay later
        // goes only while RYFT has one of them (`reconcile`).
        let entry = Pending(date: date, body: body, basis: origin.revision,
                            dispatched: Self.unconfirmed(origin.ours + (previous?.dispatched ?? [])))
        if interactive, sheetStatus?.date != date { throw RecoveryWriteError.dayChanged }

        isSending = true
        writes += 1
        defer { if owns(owner) { isSending = false; writes += 1 } }
        // Save is durable before revalidation or reconcile can observe a flag change.
        guard stage(entry) else {
            unstage(date, restoring: previous)
            throw RecoveryWriteError.notStored
        }
        let hold = await currentHold()
        guard owns(owner) else { throw CancellationError() }
        guard enabled else { return .waiting }
        if interactive, sheetStatus?.date != date {
            unstage(date, restoring: previous)
            throw RecoveryWriteError.dayChanged
        }
        if let hold {
            env.analytics.track(.recoveryCheckin(.saved))
            return hold == .gate(.consentRequired) ? .consentRequired : .waiting
        }
        guard online else {
            env.analytics.track(.recoveryCheckin(.saved))
            return .waiting
        }

        let api = env.api
        do {
            var sending = entry
            if checks {
                let replay = try await reconcile(entry, owner: owner, api: api)
                guard owns(owner) else { throw CancellationError() }
                guard enabled else { return .waiting }
                switch replay {
                case .landed(let answer):
                    guard owns(owner) else { throw CancellationError() }
                    accept(answer, for: date)
                    if enabled { env.analytics.track(.recoveryCheckin(.saved)) }
                    return .saved
                case .superseded:
                    throw Superseded()
                case .send(let revision):
                    sending = Self.confirmed(entry, revision: revision)
                }
            } else {
                sending.dispatched = Self.unconfirmed((entry.dispatched ?? []) + [body])
            }
            // The body about to leave is on disk next to the draft until RYFT's answer says how it went: a lost
            // response then reads as this phone's own answer on the next replay, not another device's.
            guard stage(sending) else { throw RecoveryWriteError.notStored }
            let answer = try await send(sending, owner: owner, api: api)
            guard owns(owner) else { throw CancellationError() }
            // Reconcile the staged answer once the route reopens. A confirmed match clears it without another PUT.
            guard enabled else { return .waiting }
            accept(answer, for: date)
            env.analytics.track(.recoveryCheckin(.saved))
            return .saved
        } catch {
            guard owns(owner) else { throw CancellationError() }
            guard enabled else { return .waiting }
            if error is Superseded || error is RecoveryWriteError {
                // Nothing went over RYFT's answer: the outbox has what it had, the draft stays open with the notice.
                unstage(entry.date, restoring: previous)
                throw error is Superseded ? RecoveryWriteError.newerElsewhere : error
            }
            if error.isCancellation {
                // Stopped at dispatch by a gate that closed meanwhile: nothing left, and the staged answer waits.
                guard let held = heldBy else { throw CancellationError() }
                if enabled { env.analytics.track(.recoveryCheckin(.saved)) }
                return held == .gate(.consentRequired) ? .consentRequired : .waiting
            }
            if (error as? APIError)?.status == 404 {
                // "Hide the feature", never "drop what the user entered": kept, sent once the status answers again.
                availability = .notLive
                return .unavailable
            }
            if error.gate == .consentRequired {
                reportGate(error, api: api)
                if enabled { env.analytics.track(.recoveryCheckin(.saved)) }
                return .consentRequired
            }
            if !env.isDemo, Self.shouldQueue(error) {
                if enabled { env.analytics.track(.recoveryCheckin(.saved)) }
                return .waiting
            }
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

    /// Stop the pass on a refusal that also applies to the rest of the queue.
    private func retryPending(owner: Owner, api: PlatformAPI) async -> Bool {
        guard !isSending, !pending.isEmpty else { return true }
        guard await currentHold() == nil, owns(owner), enabled else { return true }
        guard !isSending else { return true }
        isSending = true
        defer { if owns(owner) { isSending = false } }
        for entry in pending.sorted(by: { $0.date < $1.date }) {
            guard owns(owner), enabled, online, heldBy == nil, !Task.isCancelled else { return false }
            do {
                let replay = try await reconcile(entry, owner: owner, api: api)
                guard owns(owner), enabled else { return false }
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
                    guard stage(sending) else {
                        unstage(entry.date, restoring: entry)
                        return false
                    }
                    let answer = try await send(sending, owner: owner, api: api)
                    guard owns(owner) else { return false }
                    accept(answer, for: entry.date)
                }
            } catch {
                guard owns(owner), !error.isCancellation else { return false }
                switch (error as? APIError)?.status {
                case 404:
                    availability = .notLive
                    return false
                case 422:
                    removePending(date: entry.date)
                    rejectedDates.append(entry.date)
                default:
                    reportGate(error, api: api)
                    return error.gate == nil && FailureKind.of(error) != .signedOut
                }
            }
        }
        return true
    }

    private func send(_ entry: Pending, owner: Owner, api: PlatformAPI) async throws -> RecoveryCheckin {
        try await SettingsWrite.answer(in: env) {
            guard self.owns(owner), self.enabled else { throw CancellationError() }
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
                // The flag too: nothing but reads and DELETE leaves with it off (contract). A save stopped here is
                // already staged and returns `.waiting`; the outbox sends it once the flag is on again (D6).
                self.owns(owner) && self.enabled && self.heldBy == nil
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
        Pending(date: entry.date, body: entry.body, basis: revision, dispatched: [entry.body])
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
        if let previous { pending.append(previous) }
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
        rememberHistory()
        guard answer.date == wakeDay, status?.source != .wearable || status?.date != wakeDay else { return }
        availability = .live
        let previous = status?.date == date ? status : nil
        cache(RecoveryStatus(date: answer.date, source: .checkin, confidence: answer.confidence,
                             recoveryScore: answer.recoveryScore, needsCheckin: false, checkin: answer,
                             suggestedBedtime: previous?.suggestedBedtime, suggestedWakeTime: previous?.suggestedWakeTime,
                             suggestionBasis: previous?.suggestionBasis))
    }

    private func cache(_ status: RecoveryStatus) {
        self.status = status
        if status.checkin != nil { rememberHistory() }
        statusReadOnDay = today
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
