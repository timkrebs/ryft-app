import Foundation
import Observation

/// The journal (API.md → Journal), shared by Today's card and sheet, Profile →
/// Journal and Insights → Behaviors.
///
/// - **Not live yet:** a `404` on `GET /v1/behaviors` means the platform hasn't
///   deployed M5: everything hides, nothing shows an error.
/// - **Offline-first reads:** the account's catalog, each day and the last impacts are kept in SwiftData
///   (`CachedDocument` "journal.*"). Demo data's journal lives in memory only: it never reads the account's documents and
///   never writes any (`AppEnvironment.accountDocuments`), so neither side shows the other's habits, answers or effects.
/// - Confirmed offline saves are replayed separately from editor drafts (JournalOutbox).
/// - **The account's**: every read and write is bound to the account and side it began on (`AccountBinding` and
///   `generation`); another account, a sign-out or the Demo data switch forgets what's shown (`accountChanged()`, run with
///   the other account-state forgetters), and an answer for the previous one is dropped, in memory and on disk. Back on
///   the account (Demo data off, or the next account's first load), its own documents come back from its store.
@MainActor
@Observable
final class JournalStore {
    enum Availability: Equatable { case unknown, live, notLive }

    enum JournalError: LocalizedError, Equatable {
        case offline
        /// `409` twice: the generated id was taken even after a new one.
        case idTaken
        var errorDescription: String? {
            switch self {
            case .offline: return String(localized: "You're offline, so this wasn't saved. Try again when you're back online.")
            case .idTaken:
                return String(localized: "That habit couldn't be saved. Try again.",
                              comment: "Add a habit: the platform took the habit's id twice (409), so it wasn't created.")
            }
        }
    }

    let env: AppEnvironment
    /// Usage analytics, for the sheet's save.
    var analytics: Analytics { env.analytics }

    private(set) var availability: Availability = .unknown
    private var catalog: [Behavior] = []
    var behaviors: [Behavior] {
        var list = catalog
        for habit in local()?.habits ?? [] { habit.action.apply(to: &list) }
        return list
    }

    var hasQueuedHabits: Bool { local()?.habits.isEmpty == false }
    var hasHabitConflict: Bool { local()?.habits.contains(where: { $0.conflict }) == true }
    private var serverDays: [String: JournalDay] = [:]
    var days: [String: JournalDay] {
        guard let saves = local()?.confirmed, !saves.isEmpty else { return serverDays }
        return serverDays.merging(saves.mapValues(\.local)) { _, local in local }
    }
    private(set) var impacts: BehaviorImpacts?
    private(set) var error: String?

    /// Writes to the catalog that completed (`PATCH`, `POST`, `DELETE /v1/behaviors`), never reset. A list asked for
    /// before the latest of them may be from before it: `load()` drops it (the page's opening `GET` can't undo a switch),
    /// and a `PATCH` answered after another write brings only its own switch (its list may still hold a habit deleted
    /// meanwhile). Two writes in one tick of the clock still differ.
    private var completedWrites = 0
    #if DEBUG
    /// Tests only: runs once a catalog answer arrived (`"behaviors"`, `"patchBehaviors"`), before it's applied, so a test
    /// can finish another write meanwhile.
    @ObservationIgnored var beforeApplying: (@MainActor (String) async -> Void)?
    #endif
    /// Bumped when the account's state is forgotten (`accountChanged()`): an answer asked for before it is dropped.
    private var generation = 0
    @ObservationIgnored private var replayWatch: ObservationWatch?
    private var outbox = JournalOutbox()
    private var loadedFor: Owner?
    private var writes: [String: Int] = [:]
    private var flushing = false
    private var again = false
    private var sending: Set<String> = []
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    private var delay = 5
    /// Days the cache was asked for and didn't hold: the reminder's every pass asks for the same ones, and each miss
    /// would be a SwiftData fetch on the main actor (review S4). Only this store writes the account's days, and a day it
    /// stores is in `days` first; the account's change forgets them.
    @ObservationIgnored private var notCached: Set<String> = []
    /// A day found answered, by a save here or a read (another device): its journal reminder goes (`ReminderScheduler`).
    @ObservationIgnored var onAnswered: (@MainActor (String) -> Void)?
    /// The list asked for again after a write that may have saved (no answer, a `5xx`); tests await it.
    private(set) var rereading: Task<Void, Never>?
    /// The side changed since the account's documents were read (`accountChanged()`): the account's next `load()` reads
    /// them again first (`restore()`). Demo data has none to read.
    @ObservationIgnored private var restores = false

    static let behaviorsKey = "journal.behaviors"
    static let impactKey = "journal.impact"
    static func dayKey(_ day: String) -> String { "journal.day.\(day)" }

    /// The app supplies its onboarding gate. A standalone settings client has no onboarding
    /// coordinator, so the recovery uploader's closed startup default cannot decide its PATCH.
    private let settingsAllowed: @MainActor () -> Bool

    init(env: AppEnvironment, settingsAllowed: @escaping @MainActor () -> Bool = { true }) {
        self.env = env
        self.settingsAllowed = settingsAllowed
        if let disk = env.accountDocuments {
            catalog = disk.document([Behavior].self, key: Self.behaviorsKey) ?? []
            impacts = disk.document(BehaviorImpacts.self, key: Self.impactKey)
        } else {
            // Launched in demo data: the account's documents are read when it's back (`restore()`).
            restores = true
        }
        if !catalog.isEmpty { availability = .live }
    }

    /// The app's journal: it forgets the account's state with the others (`AppState.forgetsAccountState`: a sign-out,
    /// another account, a wipe, the Demo data switch).
    convenience init(state: AppState) {
        self.init(env: state.env, settingsAllowed: { [env = state.env] in env.recoveryGate(.data) == nil })
        replayWatch = ObservationWatch(read: { [weak self] in
            _ = self?.owner
            _ = self?.hold
            _ = self?.isOnline
            _ = self?.env.auth.isLeaving
            _ = self?.env.auth.isDeletingAccount
        }, changed: { [weak self] in
            Task { await self?.flush() }
        })
        Task { [weak self] in await self?.flush() }
        state.forgetsAccountState { [weak self] in self?.accountChanged() }
    }

    /// The previous account's journal goes: its habits (custom names too), its days and its effects, and whether it was
    /// live. An answer for it that arrives later changes nothing, here or in the store on disk. The next account's comes
    /// with its own `load()`.
    func accountChanged() {
        generation += 1
        loadedFor = nil
        outbox = JournalOutbox()
        retryTask?.cancel()
        retryTask = nil
        delay = 5
        sending = []
        writes = [:]
        rereading?.cancel()
        rereading = nil
        catalog = []
        serverDays = [:]
        notCached = []
        impacts = nil
        error = nil
        availability = .unknown
        // Not read here: a sign-out's wipe may not have run yet. The next account's first load reads its own.
        restores = true
    }

    /// Back on the account: its catalog and effects as kept on this iPhone, before its `GET` answers (offline-first). After a
    /// sign-out's wipe they're gone, so another account finds nothing of the previous one's. Demo data reads nothing.
    private func restore() {
        guard restores, let disk = env.accountDocuments else { return }
        restores = false
        catalog = disk.document([Behavior].self, key: Self.behaviorsKey) ?? []
        impacts = disk.document(BehaviorImpacts.self, key: Self.impactKey)
        if !catalog.isEmpty { availability = .live }
    }

    #if DEBUG
    /// Previews and tests: what a demo data graph's journal holds before its load answers (it lives in memory only, so
    /// nothing kept on disk shows there).
    func seedForPreview(behaviors list: [Behavior], days seeded: [JournalDay] = []) {
        catalog = list
        for day in seeded { serverDays[day.day] = day }
        if !list.isEmpty { availability = .live }
    }
    #endif

    /// Whose a read or write is (or the journal sheet, from when it opened): the account and side then, and no forgetting
    /// since.
    struct Owner: Equatable {
        fileprivate let binding: AccountBinding
        fileprivate let generation: Int
        fileprivate let epoch: Int
        fileprivate let withdrawal: Int
    }

    var owner: Owner {
        Owner(binding: AccountBinding(env), generation: generation, epoch: env.persistence.epoch.current,
              withdrawal: env.consent.withdrawalRevision)
    }
    func owns(_ owner: Owner) -> Bool { owner == self.owner }

    var isLive: Bool { availability == .live }
    private var consentBlocked: Bool {
        env.consent.refusals.contains(.consentRequired) || env.consent.withdrawnAt != nil
            || env.consent.withdrawalUnresolvedSince != nil || env.consent.withdrawalInFlight
    }

    private var hold: UploadGate? {
        guard !env.isDemo else { return nil }
        if consentBlocked { return .gate(.consentRequired) }
        // The same account-bound health data gate as the morning check-in.
        return env.recoveryGate(.data)
    }

    private var activeAccount: Bool {
        !env.isDemo && env.auth.accountID != nil && env.auth.isSignedIn && !env.auth.isLeaving
            && !env.auth.isDeletingAccount && env.auth.owedWipe == nil
    }

    var keepsOfflineAnswers: Bool {
        activeAccount && (hold == nil || hold == .policyUnknown)
    }

    private func local() -> JournalOutbox? {
        guard keepsOfflineAnswers, let account = env.auth.accountID else { return nil }
        if loadedFor != owner {
            guard let box = try? JournalOutbox.access(env.persistence, account: account, withdrawal: owner.withdrawal) else { return nil }
            outbox = box
            loadedFor = owner
        }
        return outbox
    }

    private func persist(_ change: @escaping (inout JournalOutbox) -> Void) throws {
        guard keepsOfflineAnswers, let account = env.auth.accountID else { throw JournalError.offline }
        outbox = try JournalOutbox.access(env.persistence, account: account, withdrawal: owner.withdrawal, change: change)
        loadedFor = owner
    }

    func consentClosed() {
        guard let account = env.auth.accountID else { return }
        JournalOutbox.clear(env.persistence, account: account)
        accountChanged()
    }

    func draft(_ day: String) -> JournalOutbox.Draft? { local()?.drafts[day] }
    func pending(_ day: String) -> JournalOutbox.Save? { local()?.confirmed[day] }

    func canStartLocalEntry(_ day: String) -> Bool {
        !isOnline && keepsOfflineAnswers && isLive && !catalog.isEmpty && !enabledBehaviors.isEmpty
            && JournalSheetModel.isEditable(day, yesterday: yesterday) && cachedDay(day) == nil
            && local() != nil && draft(day) == nil
    }

    /// The empty expectation stays inside the draft. Neither the cache nor reminder callbacks see it.
    func startLocalEntry(_ day: String) throws {
        guard canStartLocalEntry(day) else { throw JournalError.offline }
        let empty = JournalDay(day: day, answered: false, answeredAt: nil, editable: true, entries: [])
        let draft = JournalOutbox.Draft(id: UUID(), base: empty, entries: [], startedLocally: true)
        try persist { box in
            guard box.confirmed[day] == nil, box.drafts[day] == nil else { return }
            box.drafts[day] = draft
        }
        guard self.draft(day)?.id == draft.id else { throw JournalError.offline }
    }

    func keepDraft(_ draft: JournalOutbox.Draft) {
        try? persist { $0.drafts[draft.base.day] = draft }
    }

    func discardDraft(_ day: String, id: UUID?) {
        guard let id, draft(day)?.id == id else { return }
        try? persist { box in
            if box.drafts[day]?.id == id { box.drafts[day] = nil }
        }
    }

    /// Whether a write can go and a day is asked for: demo data answers on the phone, with no network to lose (as
    /// Notifications, the editors and the planners). The journal sheet's Offline pill says it.
    var isOnline: Bool { env.isDemo || env.connectivity.isOnline }
    private var now: Date { env.clock.now() }

    var yesterday: String { DayFormat.string(from: DayFormat.shift(now, days: -1)) }

    /// On the sheet, in the platform's order (category, then `sort`).
    var enabledBehaviors: [Behavior] { behaviors.filter(\.enabled) }

    func behavior(_ id: UUID) -> Behavior? { behaviors.first { $0.id == id } }

    /// A day as known now: in memory, else the SwiftData cache (no request).
    func cachedDay(_ day: String) -> JournalDay? {
        if let pending = pending(day) { return pending.local }
        if let known = serverDays[day] { return known }
        guard !notCached.contains(day), let disk = env.accountDocuments else { return nil }
        let cached = disk.document(JournalDay.self, key: Self.dayKey(day))
        if let cached { serverDays[day] = cached } else { notCached.insert(day) }
        return cached
    }

    // MARK: reads

    /// A journal read through the read pipeline (`ReadKey(.journal)`): coalesced, retried and
    /// recorded with the other reads. `nil` inside means "not deployed" (a `404`, which isn't a
    /// failure); `nil` outside means nothing was sent (offline, or held back after a failure). One the user asked for
    /// (`userInitiated`: Try again) goes even while the journal's reads are held back (`Retry-After`).
    private func read<T: Sendable>(_ id: String, userInitiated: Bool = false,
                                   _ fetch: @escaping @MainActor () async throws -> T) async throws -> T?? {
        try await env.reads.run(ReadKey(.journal, id: id), userInitiated: userInitiated) { () async throws -> T? in
            do {
                return try await fetch()
            } catch where error.isEndpointMissing {
                return nil
            }
        }
    }

    /// The catalog (and with it, whether the journal is live). `userInitiated`: the user asked (Try again).
    func load(userInitiated: Bool = false) async {
        guard env.isDemo || env.auth.isSignedIn else { return }
        restore()
        let api = env.api, owner = self.owner
        let asked = completedWrites
        do {
            switch try await read("behaviors", userInitiated: userInitiated, { try await api.behaviors() }) {
            case .some(.some(let list)):
                #if DEBUG
                await beforeApplying?("behaviors")
                #endif
                // Another account's (or the other side of the Demo data switch): not this one's to show or keep.
                guard owns(owner) else { return }
                // A write completed while it was on its way: the list may be from before it, and the page has newer.
                if completedWrites == asked { replace(list, as: owner) }
                availability = .live
                error = nil
            case .some(.none):
                guard owns(owner) else { return }
                availability = .notLive
            case .none:
                break // offline: the cache (and whether it was live) stays
            }
        } catch {
            // A failure: the cache (and whether it was live) stays.
        }
    }

    /// One day: the cache first, then the platform's. `userInitiated`: the user asked (Try again).
    @discardableResult
    func loadDay(_ day: String, userInitiated: Bool = false) async -> JournalDay? {
        if let pending = pending(day) { return pending.local }
        let revision = writes[day]
        if days[day] == nil, let cached = env.accountDocuments?.document(JournalDay.self, key: Self.dayKey(day)) {
            serverDays[day] = cached
        }
        guard isLive, isOnline else { return days[day] }
        let api = env.api, owner = self.owner
        let answer = try? await read("day.\(day)", userInitiated: userInitiated, { try await api.journal(day: day) })
        guard owns(owner) else { return nil }
        guard revision == writes[day], pending(day) == nil else { return cachedDay(day) }
        switch answer {
        case .some(.some(let fresh)): store(fresh, as: owner)
        case .some(.none): availability = .notLive
        case .none: break
        }
        return days[day]
    }

    func loadImpacts() async {
        guard isLive, isOnline else { return }
        let api = env.api, owner = self.owner
        let answer = try? await read("impact", { try await api.behaviorImpact() })
        guard owns(owner) else { return }
        switch answer {
        case .some(.some(let fresh)):
            impacts = fresh
            env.accountDocuments?.saveDocument(fresh, key: Self.impactKey, at: now)
        case .some(.none):
            availability = .notLive
        case .none:
            break
        }
    }

    // MARK: writes

    /// Bind token lookup (including refresh) to the session that confirmed the write.
    private func bound<T: Sendable>(_ owner: Owner, _ operation: @MainActor () async throws -> T) async throws -> T {
        let allowed: @MainActor @Sendable () -> Bool = { [self] in
            owns(owner) && keepsOfflineAnswers && hold == nil && isOnline && !Task.isCancelled
        }
        guard allowed() else { throw CancellationError() }
        return try await env.auth.withBoundAccount(owner.binding) {
            try await APIClient.$journalWriteAllowed.withValue(allowed) {
                try await APIClient.$singleAttempt.withValue(true) { try await operation() }
            }
        }
    }

    /// `PUT /v1/journal/{day}` with every row the sheet showed. After saving
    /// yesterday, the impacts are refreshed in the background.
    /// The answer for an account that's gone ends like a cancelled save: nothing is kept, nothing is said.
    func save(day: String, entries: [JournalEntry], recheck: JournalDay? = nil) async throws {
        let api = env.api, owner = self.owner
        let body = JournalPut(entries: entries)
        if env.isDemo {
            let saved = try await api.putJournal(day: day, body)
            guard owns(owner) else { throw CancellationError() }
            writes[day, default: 0] += 1
            store(saved, as: owner)
            if day == yesterday { Task { await loadImpacts() } }
            return
        }

        guard keepsOfflineAnswers else { throw JournalError.offline }
        let previous = pending(day)
        let draft = self.draft(day)
        let startedLocally = draft?.startedLocally == true
        // A reconnect or a chooser read must never upgrade an unseen day's expectation to the
        // server's current answers. Even a confirmation made online must go through replay.
        if startedLocally {
            guard previous == nil, draft?.base.answered == false, draft?.base.entries.isEmpty == true,
                  draft?.base.answeredAt == nil, !entries.isEmpty else { throw JournalError.offline }
        }
        // A full-day PUT replaces every answer. After a reconnect, replay must compare against
        // the version the editor showed, even if a background read refreshed the cache meanwhile.
        var baseline = startedLocally ? draft?.base : (previous?.base ?? recheck ?? cachedDay(day))
        if baseline == nil, isOnline, hold == nil {
            baseline = try await bound(owner) { try await api.journal(day: day) }
            guard owns(owner), pending(day) == nil, hold == nil else { throw CancellationError() }
        }
        guard let base = baseline, base.day == day, base.editable, previous?.conflict != true,
              JournalSheetModel.isEditable(day, yesterday: yesterday) else { throw JournalError.offline }
        let local = JournalDay(day: day, answered: true, answeredAt: now, editable: true, entries: entries)
        let item = JournalOutbox.Save(id: UUID(), base: base, local: local)
        try persist { box in
            guard box.confirmed[day]?.id == previous?.id, box.drafts[day]?.id == draft?.id else { return }
            box.confirmed[day] = item
            box.drafts[day] = nil
        }
        guard pending(day)?.id == item.id else { throw CancellationError() }
        writes[day, default: 0] += 1
        let dependencies = Set(entries.map(\.behaviorId))
        let waiting = outbox.habits.contains { dependencies.contains($0.action.behaviorID) }
        guard !startedLocally, recheck == nil, isOnline, previous == nil, hold == nil, !waiting, sending.insert(day).inserted else {
            onAnswered?(day)
            if isOnline { Task { await flush() } }
            return
        }

        defer {
            if owns(owner) {
                sending.remove(day)
                if let newer = pending(day), newer.id != item.id { Task { await flush() } }
            }
        }
        let saved: JournalDay
        do {
            saved = try await bound(owner) { try await api.putJournal(day: day, body) }
        } catch {
            guard owns(owner) else { throw CancellationError() }
            if error.gate == .consentRequired { consentClosed(); throw error }
            guard pending(day)?.id == item.id else { throw CancellationError() }
            if error is URLError || error.isCancellation || Self.transport(error) || (error as? APIError)?.status == 408 {
                onAnswered?(day)
                retryLater()
                return
            }
            // An explicit rejection leaves the editor's draft for a manual retry only.
            try persist { box in
                guard box.confirmed[day]?.id == item.id else { return }
                box.confirmed[day] = nil
                if box.drafts[day] == nil { box.drafts[day] = draft }
            }
            throw error
        }
        guard owns(owner), keepsOfflineAnswers, saved.day == day else { throw CancellationError() }
        try acknowledge(saved, item: item, owner: owner)
    }

    private static func transport(_ error: Error) -> Bool {
        if case .transport? = error as? APIError { return true }
        return false
    }

    private func acknowledge(_ saved: JournalDay, item: JournalOutbox.Save, owner: Owner) throws {
        let day = saved.day
        guard pending(day)?.id == item.id else {
            // An edit made during the PUT descends from it. Advance only its comparison baseline.
            try persist { $0.confirmed[day]?.base = saved }
            return
        }
        store(saved, as: owner)
        try persist { box in
            if box.confirmed[day]?.id == item.id { box.confirmed[day] = nil }
        }
        delay = 5
        writes[day, default: 0] += 1
        if day == yesterday {
            Task { [weak self] in
                guard let self, self.owns(owner) else { return }
                await self.loadImpacts()
            }
        }
    }

    private func retryLater(after minimum: Int = 0) {
        guard retryTask == nil, isOnline else { return }
        let wait = max(delay, minimum)
        delay = min(delay * 2, 300)
        retryTask = Task { [weak self, clock = env.clock] in
            do { try await clock.sleep(for: .seconds(wait)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            self.retryTask = nil
            await self.flush()
        }
    }

    /// Screen lifetime is irrelevant. Coalesce lifecycle triggers, including a newer save during a PUT.
    func flush() async {
        guard !flushing else { again = true; return }
        flushing = true
        defer { flushing = false }
        repeat {
            again = false
            await replay()
        } while again && !Task.isCancelled
    }

    private func replay() async {
        let owner = self.owner
        guard isOnline, let box = local(), !box.confirmed.isEmpty || !box.habits.isEmpty else { return }
        if hold == .policyUnknown {
            try? await env.consent.revalidate()
            guard owns(owner) else { return }
            if hold == .policyUnknown { retryLater(); return }
        }
        await replayHabits(box.habits, owner: owner)
        for day in box.confirmed.keys.sorted() {
            guard owns(owner), keepsOfflineAnswers, hold == nil, isOnline, !Task.isCancelled else { return }
            guard !sending.contains(day), let item = pending(day), !item.conflict else { continue }
            let dependencies = Set(item.local.entries.map(\.behaviorId))
            if local()?.habits.contains(where: { dependencies.contains($0.action.behaviorID) }) == true { continue }
            let api = env.api
            do {
                let fresh = try await bound(owner) { try await api.journal(day: day) }
                guard owns(owner), hold == nil, pending(day)?.id == item.id, isOnline, !Task.isCancelled else { continue }
                guard fresh.day == day, fresh.isKnownRevision else {
                    try markConflict(day, id: item.id)
                    continue
                }
                let saved: JournalDay
                if fresh.matchesAnswers(item.local) {
                    // A previous response may have been lost. Do not advance answered_at again.
                    saved = fresh
                } else {
                    guard fresh.editable, JournalSheetModel.isEditable(day, yesterday: yesterday), fresh.matchesAnswers(item.base),
                          fresh.answeredAt == item.base.answeredAt,
                          !fresh.answered || fresh.answeredAt != nil else {
                        try markConflict(day, id: item.id)
                        continue
                    }
                    saved = try await bound(owner) {
                        try await api.putJournal(day: day, JournalPut(entries: item.local.entries))
                    }
                }
                guard owns(owner), keepsOfflineAnswers, hold == nil, saved.day == day else { return }
                try acknowledge(saved, item: item, owner: owner)
            } catch {
                guard owns(owner) else { return }
                if error.gate == .consentRequired { consentClosed(); return }
                if let status = (error as? APIError)?.status, [400, 409, 412, 422].contains(status) {
                    try? markConflict(day, id: item.id)
                } else {
                    if case .http(let code, _, _, _, let after)? = error as? APIError {
                        if code >= 500 || code == 429 || code == 408 { retryLater(after: after ?? 0) }
                    } else { retryLater() }
                    return
                }
            }
        }
    }

    private func markConflict(_ day: String, id: UUID) throws {
        try persist { box in
            if box.confirmed[day]?.id == id { box.confirmed[day]?.conflict = true }
        }
    }

    // MARK: explicit review

    struct Review: Identifiable {
        let id: UUID
        let owner: Owner
        let day: String
        let entries: [JournalEntry]
        let expired: Bool
        let isDraft: Bool
    }

    /// Keep expired saves and drafts discoverable even after the date leaves the editor strip.
    var reviews: [Review] {
        guard let box = local() else { return [] }
        var result: [Review] = []
        for (day, item) in box.confirmed {
            let expired = !JournalSheetModel.isEditable(day, yesterday: yesterday)
            if item.conflict || expired {
                result.append(Review(id: item.id, owner: owner, day: day, entries: item.local.entries, expired: expired, isDraft: false))
            }
        }
        for (day, draft) in box.drafts where !JournalSheetModel.isEditable(day, yesterday: yesterday) {
            result.append(Review(id: draft.id, owner: owner, day: day, entries: draft.entries, expired: true, isDraft: true))
        }
        return result.sorted { $0.day == $1.day ? !$0.isDraft && $1.isDraft : $0.day > $1.day }
    }

    private func reviewing(_ item: Review) -> Bool {
        owns(item.owner) && reviews.contains { $0.id == item.id && $0.expired == item.expired }
    }

    func compare(_ item: Review) async throws -> JournalDay {
        guard reviewing(item), !item.isDraft else { throw CancellationError() }
        let api = env.api
        let remote = try await bound(item.owner) { try await api.journal(day: item.day) }
        guard reviewing(item), hold == nil, !Task.isCancelled, remote.day == item.day, remote.isKnownRevision else {
            throw CancellationError()
        }
        return remote
    }

    /// The confirmation belongs to one displayed pair. A newer remote revision requires another decision.
    /// For a local choice, replay checks that revision once more immediately before the replacement PUT.
    func resolve(_ item: Review, comparedWith displayed: JournalDay, useLocal: Bool) async throws {
        let fresh = try await compare(item)
        guard fresh == displayed, !sending.contains(item.day), !useLocal || (fresh.editable && !item.expired) else {
            throw CancellationError()
        }
        var applied = false
        try persist { box in
            guard var save = box.confirmed[item.day], save.id == item.id, save.conflict || item.expired else { return }
            save.base = fresh
            save.conflict = false
            box.confirmed[item.day] = useLocal ? save : nil
            applied = true
        }
        guard applied else { throw CancellationError() }
        writes[item.day, default: 0] += 1
        store(fresh, as: item.owner)
        if useLocal { await flush() }
    }

    /// Only an explicit confirmation can remove an expired draft. It never becomes a confirmed save.
    func discardExpiredDraft(_ item: Review) throws {
        guard item.expired, item.isDraft, reviewing(item) else { throw CancellationError() }
        try persist { box in
            if box.drafts[item.day]?.id == item.id { box.drafts[item.day] = nil }
        }
    }

    /// Keep a projection over the server catalog. A catalog GET or an older PATCH cannot hide newer local edits.
    private func enqueue(_ action: JournalOutbox.Habit.Action) throws {
        try persist { box in
            box.habits.append(.init(id: UUID(), action: action))
        }
        if isOnline { Task { await flush() } }
    }

    private func replayHabits(_ habits: [JournalOutbox.Habit], owner: Owner) async {
        var blocked = Set<UUID>()
        for habit in habits {
            guard owns(owner), keepsOfflineAnswers, hold == nil, isOnline, !Task.isCancelled else { return }
            let id = habit.action.behaviorID
            if habit.conflict { blocked.insert(id) }
            guard !blocked.contains(id) else { continue }
            let api = env.api
            do {
                let list = try await bound(owner) { try await api.behaviors() }
                guard owns(owner), keepsOfflineAnswers, hold == nil, isOnline, !Task.isCancelled else { return }
                let current = list.first { $0.id == id }
                var updated = list
                switch habit.action {
                case .create(let b):
                    if let current {
                        guard current.sameDefinition(as: b) else { throw JournalError.idTaken }
                    } else {
                        let input = BehaviorInput(id: id, name: b.nameEn, nameDe: b.nameDe, kind: b.kind, category: b.category)
                        let created = try await bound(owner) { try await api.createBehavior(input) }
                        guard created.id == id else { throw JournalError.idTaken }
                        updated.append(created)
                    }
                case .enable(_, let on):
                    guard let current else { throw JournalError.idTaken }
                    if current.enabled != on { updated = try await bound(owner) { try await api.patchBehaviors(BehaviorsPatch([id: on])) } }
                case .remove(let b):
                    if let current {
                        guard current.sameDefinition(as: b) else { throw JournalError.idTaken }
                        try await bound(owner) { try await api.deleteBehavior(id: id) }
                        updated.removeAll { $0.id == id }
                    }
                }
                guard owns(owner), keepsOfflineAnswers, hold == nil else { return }
                replace(updated, as: owner)
                completedWrites += 1
                try persist { $0.habits.removeAll { $0.id == habit.id } }
            } catch {
                guard owns(owner) else { return }
                if error.gate == .consentRequired { consentClosed(); return }
                if error as? JournalError == .idTaken || [400, 409, 422].contains((error as? APIError)?.status ?? 0) {
                    blocked.insert(id)
                    try? persist { box in
                        if let index = box.habits.firstIndex(where: { $0.id == habit.id }) { box.habits[index].conflict = true }
                    }
                } else {
                    if case .http(_, _, _, _, let after)? = error as? APIError { retryLater(after: after ?? 0) }
                    else { retryLater() }
                    return
                }
            }
        }
    }

    private var queuesHabit: Bool {
        guard !env.isDemo else { return false }
        return !isOnline || hold == .policyUnknown || local()?.habits.isEmpty == false
    }

    /// `PATCH /v1/behaviors {enabled: {id: on}}`; the whole list comes back. Answered after another write completed, only
    /// this habit's switch is taken from it (`completedWrites`). Answered for an account that's gone, it ends like a
    /// cancelled change.
    func setEnabled(_ id: UUID, _ on: Bool) async throws {
        if queuesHabit {
            guard behavior(id) != nil else { throw JournalError.offline }
            return try enqueue(.enable(id, on))
        }
        guard isOnline else { throw JournalError.offline }
        let api = env.api, owner = self.owner
        let asked = completedWrites
        let list = try await write { try await api.patchBehaviors(BehaviorsPatch([id: on])) }
        #if DEBUG
        await beforeApplying?("patchBehaviors")
        #endif
        guard owns(owner) else { throw CancellationError() }
        if completedWrites == asked {
            replace(list, as: owner)
        } else if let answered = list.first(where: { $0.id == id }), let index = catalog.firstIndex(where: { $0.id == id }) {
            var merged = catalog
            merged[index].enabled = answered.enabled
            replace(merged, as: owner)
        }
        completedWrites += 1
    }

    /// `POST /v1/behaviors` with an app id; `409` once means the id is taken, so a
    /// new one is tried, once. The same `id` again updates the habit (`200`): a sheet sends its own each time it retries.
    @discardableResult
    func create(name: String, nameDe: String?, kind: BehaviorKind, category: BehaviorCategory?,
                id: UUID = UUID(), retryID: UUID = UUID()) async throws -> Behavior {
        let german = nameDe?.trimmingCharacters(in: .whitespaces)
        func input(_ id: UUID) -> BehaviorInput {
            BehaviorInput(id: id, name: name.trimmingCharacters(in: .whitespaces),
                          nameDe: german?.isEmpty == false ? german : nil, kind: kind, category: category)
        }
        let api = env.api, owner = self.owner, first = input(id), retry = input(retryID)
        if queuesHabit {
            guard (1...60).contains(first.name.count), behavior(id) == nil else { throw JournalError.idTaken }
            let b = Behavior(id: id, slug: "", name: first.name, nameEn: first.name, nameDe: first.nameDe ?? first.name,
                             category: category ?? .custom, kind: kind, defaultOn: true, enabled: true, isCustom: true, sort: 0)
            try enqueue(.create(b))
            return b
        }
        guard isOnline else { throw JournalError.offline }
        // Both tries, within the one deadline: the sheet hears within 25 s either way.
        let created: Behavior = try await write {
            do {
                return try await api.createBehavior(first)
            } catch let e as APIError where e.isIDTaken {
                guard self.mayWriteHabit(as: owner) else { throw CancellationError() }
                do {
                    return try await api.createBehavior(retry)
                } catch let again as APIError where again.isIDTaken {
                    throw JournalError.idTaken
                }
            }
        }
        guard owns(owner) else { throw CancellationError() }
        replace(catalog.filter { $0.id != created.id } + [created], as: owner)
        completedWrites += 1
        return created
    }

    /// `DELETE /v1/behaviors/{id}`, custom behaviors only (built-ins answer `403`).
    func delete(_ id: UUID) async throws {
        guard let habit = behavior(id), habit.isCustom else { return }
        if queuesHabit { return try enqueue(.remove(habit)) }
        guard isOnline else { throw JournalError.offline }
        let api = env.api, owner = self.owner
        try await write { try await api.deleteBehavior(id: id) }
        guard owns(owner) else { throw CancellationError() }
        replace(catalog.filter { $0.id != id }, as: owner)
        completedWrites += 1
    }

    private func mayWriteHabit(as owner: Owner) -> Bool {
        guard owns(owner), !Task.isCancelled else { return false }
        return owner.binding.demo || (activeAccount && !consentBlocked && settingsAllowed() && isOnline)
    }

    /// One habit write, as every settings write waits (`SettingsWrite`). When it may have saved (no answer, a `5xx`) the
    /// list is asked again, outside the write, so the page's switch is free meanwhile: it then shows what RYFT holds.
    private func write<T: Sendable>(_ send: @escaping @MainActor () async throws -> T) async throws -> T {
        let owner = self.owner
        do {
            return try await SettingsWrite.answer(in: env) { [self] in
                guard mayWriteHabit(as: owner) else { throw CancellationError() }
                if owner.binding.demo { return try await send() }
                // SettingsWrite owns singleAttempt and its deadline. Propagate HTTP failures unchanged.
                return try await APIClient.$journalWriteAllowed.withValue({ self.mayWriteHabit(as: owner) }) {
                    try await env.auth.withBoundAccount(owner.binding, operation: send)
                }
            }
        } catch {
            if !error.isCancellation, JournalSettingsFailure.kind(of: error).rereads, owns(owner), isOnline {
                rereading = Task { await self.load() }
            }
            throw error
        }
    }

    // MARK: cache

    /// The list, in memory and (the account's) on disk, while it's still `owner`'s (checked again here: nothing of a previous
    /// account's is written into the next one's store, and demo data's never into the account's).
    private func replace(_ list: [Behavior], as owner: Owner) {
        guard owns(owner) else { return }
        catalog = list
        env.accountDocuments?.saveDocument(list, key: Self.behaviorsKey, at: now)
    }

    private func store(_ day: JournalDay, as owner: Owner) {
        guard owns(owner) else { return }
        serverDays[day.day] = day
        // The default wire encoder drops subseconds. Preserve the server revision for replay after a cold start.
        if let disk = env.accountDocuments {
            let encoder = JSONEncoder()
            encoder.keyEncodingStrategy = .convertToSnakeCase
            encoder.dateEncodingStrategy = .custom { stamp, encoder in
                var container = encoder.singleValueContainer()
                try container.encode(stamp.ISO8601Format(.init(includingFractionalSeconds: true)))
            }
            if let data = try? encoder.encode(day) { disk.saveDocumentData(data, key: Self.dayKey(day.day), at: now) }
        }
        // Demo data's answers never take the account's reminder away: the scheduler ignores them.
        if day.answered { onAnswered?(day.day) }
    }

    // MARK: Today's card

    /// "Alcohol · 2, Sauna, Last caffeine 4:30 PM" for an answered day (a time as the locale writes it, `Fmt.time`); nil
    /// otherwise.
    func summary(of day: JournalDay, locale: Locale = .autoupdatingCurrent) -> String? {
        guard day.answered else { return nil }
        let yes = day.entries.filter(\.valueBool).compactMap { e -> String? in
            guard let b = behavior(e.behaviorId) else { return nil }
            switch b.kind {
            case .yesNo: return b.name
            case .count: return e.valueNum.map { "\(b.name) · \($0)" } ?? b.name
            case .time: return e.valueTime.map { "\(b.name) \(Self.time($0, locale: locale))" } ?? b.name
            }
        }
        return yes.isEmpty
            ? String(localized: "None of your habits",
                     comment: "Today's Journal card: yesterday is answered, and none of the habits happened.")
            : yes.formatted(.list(type: .and, width: .narrow).locale(locale))
    }

    /// A habit's "HH:MM" (the platform's 24-hour wall time) as the locale writes a time: "4:30 PM", "16:30". A wall time
    /// without a day (`Fmt.time(hour:minute:locale:)`), so the night the clocks go forward doesn't move "02:30"; anything
    /// else as it came.
    static func time(_ hhmm: String, locale: Locale) -> String {
        let parts = hhmm.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return hhmm }
        return Fmt.time(hour: parts[0], minute: parts[1], locale: locale)
    }
}
