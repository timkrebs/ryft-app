import Foundation
import Observation
import UserNotifications

/// Profile → Notifications: iOS permission, one toggle per category and quiet
/// hours, saved with `PATCH /v1/me/notifications`. Changes show at once and
/// roll back if the platform refuses them.
///
/// Saves can overlap (a time chip's wheel sends each value it stops on): they go
/// one after another, in the order they were made, so the platform ends with the
/// latest; only the latest one's answer is shown, and if it fails the page goes
/// back to what the platform last confirmed.
///
/// Each save is the account's that was signed in at the tap, sent to that side's platform (the Demo data switch changes
/// `env.api`): another account or the switch before its turn and it isn't sent, while it's out and its answer is dropped,
/// and the queue is cancelled (PR 6 C security review S1). A save waits as every settings write does (`SettingsWrite`):
/// one attempt, an answer within 25 s or none, none at once when the network goes.
///
/// A save that may have saved (no answer, an unreadable answer, a `5xx`) marks the cached user, the latest or not, so the
/// next refresh asks (`Repository.userMayDiffer`); only the latest asks at once. Since such a write may still land after a
/// newer one, the next save that succeeds reads the settings back once and shows what RYFT holds (PR 6 C review 2).
@MainActor
@Observable
final class NotificationSettingsViewModel {
    private let state: AppState
    private let push: PushRegistrar
    private let retainsFailedEdits: Bool

    /// New server preferences supply the base while outstanding edits cover only the fields they change.
    private var outbox: ProfileOutbox { ProfileOutbox.box(in: state) }

    var prefs: NotificationPrefs {
        guard observedFor.isCurrent(in: state.env) else { return state.user?.notifications ?? .allOn }
        let local = outbox.pending.reduce(confirmed) { $1.notification?.overlay(on: $0) ?? $0 }
        return pendingPatches.keys.sorted().reduce(local) { prefs, number in
            pendingPatches[number]?.overlay(on: prefs) ?? prefs
        }
    }

    private var failedPatch: NotificationPatch?
    var draftFailure: NotificationSettingsFailure? { observedFor.isCurrent(in: state.env) ? failure : nil }
    var canRetry: Bool { draftFailure != nil && failedPatch != nil }

    func retry() async {
        guard canRetry, let patch = failedPatch, !saving else { return }
        await save(patch)
    }

    private var pendingPatches: [Int: NotificationPatch] = [:]
    private var observedFor: AccountBinding
    private var observedPrefs: NotificationPrefs?
    private var observedFetchRevision: Int
    /// The last change that didn't save, in words (`NotificationSettingsFailure`).
    private(set) var failure: NotificationSettingsFailure?
    /// Saves on their way.
    private var inFlight = 0
    /// Saves started, never reset: an answer is shown only while its save is the latest.
    private var saves = 0
    /// The settings as the platform last confirmed them (or as loaded): where a failed latest save goes back to.
    private var confirmed: NotificationPrefs
    /// The last save handed on: the next one waits for it.
    private var lastSave: Task<Void, Never>?
    /// The saves handed on and not done yet, by their number: another account or the Demo data switch cancels them all.
    @ObservationIgnored private var turns: [Int: Task<Void, Never>] = [:]
    /// Whose the queued saves are (`dropQueueIfAccountChanged`).
    @ObservationIgnored private var queuedFor: AccountBinding?
    @ObservationIgnored private var userWatch: ObservationWatch?
    /// RYFT asked again after a change that may have saved, while it's out (`askAgain`; tests await it).
    private(set) var asking: Task<Void, Never>?
    /// An earlier save may have saved without an answer, and may still land after a later one: the next save that succeeds
    /// reads the settings back once (`send`).
    @ObservationIgnored private var unsure = false

    /// A server save is on its way: server switches and time chips wait for it.
    var saving: Bool { inFlight > 0 }
    var announcesDenial = false

    /// The default window when quiet hours are switched on.
    static let defaultQuietHours = QuietHours(from: "22:30", to: "07:00")

    init(state: AppState, push: PushRegistrar, retainsFailedEdits: Bool = false) {
        self.retainsFailedEdits = retainsFailedEdits
        self.state = state
        self.push = push
        let saved = state.user?.notifications
        observedFor = AccountBinding(state.env)
        observedPrefs = saved
        observedFetchRevision = state.repository.userFetchRevision
        confirmed = saved ?? .allOn
        userWatch = ObservationWatch(read: { [weak state] in
            guard let state else { return }
            _ = AccountBinding(state.env)
            _ = state.user?.notifications
            _ = state.repository.userFetchRevision
        }, changed: { [weak self] in self?.adoptUserPrefs() })
    }

    /// `push.enabled` for this account.
    var isRolledOut: Bool { state.env.flags.isOn(.pushEnabled) }
    var remindersEnabled: Bool { state.env.flags.isOn(.notificationsReminders) }

    var backgroundHint: BackgroundHint? {
        guard remindersEnabled else { return nil }
        let background = state.env.background
        return BackgroundHint.decide(refresh: background.refreshStatus, lowPower: background.isLowPowerMode)
    }

    /// What the screen is, which decides its controls.
    enum Mode: Equatable {
        /// `push.enabled` is off for this account: what will come, and no switch that looks on.
        case rollingOut
        /// On; iOS hasn't asked yet: the switches, and "Allow notifications".
        case notAsked
        /// On, but off in iOS Settings: the switches stay, with "Open Settings".
        case denied
        case allowed
    }

    var mode: Mode {
        guard isRolledOut else { return .rollingOut }
        if push.isAllowed { return .allowed }
        return push.status == .notDetermined ? .notAsked : .denied
    }

    /// The category switches and quiet hours: only once notifications can reach the account.
    var showsSwitches: Bool { mode != .rollingOut }

    /// While `push.enabled` rolls out, the categories this iPhone can already send, as switches: "No new data" whenever the
    /// on-device fallback can run, which is behind the same flag (`ReminderScheduler`'s gate), so it's never sent without
    /// a switch to turn it off (Codex #167 r2 (1)).
    var rolloutSwitches: [NotificationCategory] { remindersEnabled ? [.syncStale] : [] }
    /// While `push.enabled` rolls out, the rest of the categories the account is served: rows to read (never the app's own
    /// list, so "Plan changes" only while the server lists `COACH_GUARDRAIL`).
    var shownCategories: [NotificationCategory] { prefs.shownCategories.filter { push.allowsCategory($0.rawValue) } }

    var switchCategories: [NotificationCategory] { showsSwitches ? shownCategories : shownCategories.filter { rolloutSwitches.contains($0) } }

    var rolloutRows: [NotificationCategory] { shownCategories.filter { !rolloutSwitches.contains($0) } }

    enum Permission: Equatable {
        case notAsked, denied, allowed
    }

    /// iOS permission, independent of the server rollout.
    var permission: Permission {
        if push.status == .notDetermined || push.status == .provisional { return .notAsked }
        return push.isAllowed ? .allowed : .denied
    }

    /// Before the reminders rollout, the server rollout also determines whether permission is shown.
    var pagePermission: Permission? {
        // Demo data never asks, nor sends to Settings: this installation's permission isn't Demo data's to change.
        if state.isDemo { return nil }
        if remindersEnabled { return permission }
        switch mode {
        case .rollingOut: return nil
        case .notAsked: return .notAsked
        case .denied: return .denied
        case .allowed: return .allowed
        }
    }

    /// Revalidate the server preferences on entry, independently of the iOS permission and APNs work.
    func load() async {
        let binding = AccountBinding(state.env)
        (state.env.flags as? FlagStore)?.applyPending()
        async let permission: Void = push.refresh()
        if !binding.demo, binding.account != nil, state.env.connectivity.isOnline {
            try? await state.repository.refreshUser(mode: .changed(since: state.env.clock.now()))
            if binding.isCurrent(in: state.env) { adoptUserPrefs() }
        }
        await permission
    }

    /// "Allow notifications". With `push.enabled` on, the push path (`accept`: APNs behind its own checks); otherwise only
    /// the local permission the journal reminder needs (Codex #167 (2)). Either way the scheduler reads iOS's answer again
    /// and plans, without waiting for an app active (Codex #167 (1)). Demo data never asks.
    func allow() async {
        guard !state.isDemo else { return }
        if remindersEnabled && permission == .notAsked { announcesDenial = true }
        if isRolledOut { await push.accept() } else { await push.requestPermission() }
        state.reminders.reschedule(.permission)
        if permission != .denied { announcesDenial = false }
    }

    // MARK: journal reminder

    private var journalSettings: JournalReminderStore { state.reminders.journalSettings }
    var journalReminderOn: Bool { journalSettings.current?.on ?? false }
    var journalReminderTime: Date { Self.date(journalSettings.current?.minute ?? JournalReminderSettings.default.minute) }

    func setJournalReminder(on: Bool) {
        guard var settings = journalSettings.current, settings.on != on else { return }
        settings.on = on
        if journalSettings.set(settings), on, !state.isDemo, permission == .notAsked {
            Task { await allow() }
        }
    }

    func setJournalReminderTime(_ date: Date) {
        guard var settings = journalSettings.current else { return }
        settings.minute = Self.minutes(date)
        journalSettings.set(settings)
    }

    /// What the page's journal load follows (`.task(id:)`): the effective reminder flag, whose the journal is, and whether
    /// it can be asked (a first read offline, with no cache, leaves it unknown: back online, it's asked again).
    struct JournalLoadKey: Equatable {
        let reminders: Bool
        let owner: JournalStore.Owner
        let online: Bool
    }

    func journalLoadKey(_ journal: JournalStore) -> JournalLoadKey {
        JournalLoadKey(reminders: remindersEnabled, owner: journal.owner, online: journal.isOnline)
    }

    /// Whether the journal is live decides the reminder's row: asked when nothing read it yet, also when the flag turns on,
    /// the journal's owner changes or the phone comes back online while the page is open (Codex #167 (3), Copilot #167).
    func loadJournalIfNeeded(_ journal: JournalStore) async {
        guard remindersEnabled, journal.availability == .unknown else { return }
        await journal.load()
    }

    var journalQuietHoursEnd: Date? {
        guard let minute = journalSettings.current?.minute, let quiet = state.user?.notifications.quietHours,
              QuietWindow.isQuiet(minute, quiet: quiet), let end = QuietWindow.minutes(quiet.to) else { return nil }
        return Self.date(end)
    }

    // MARK: categories

    func isOn(_ category: NotificationCategory) -> Bool { prefs.isOn(category) }

    /// Only a category the last `GET /v1/me` listed is sent: one the server didn't list would be refused (`422`).
    /// The primer edits only switches the account actually serves. Do not start a system prompt
    /// on the strength of a pending, refused or stale preference change.
    func applyPrimer(_ edits: [NotificationCategory: Bool]) async -> Bool {
        let binding = AccountBinding(state.env)
        guard !saving, showsSwitches, state.user != nil, state.env.flags.newest(.pushEnabled),
              edits.keys.allSatisfy({ switchCategories.contains($0) }) else { return false }
        let changes = edits.filter { isOn($0.key) != $0.value }
        if !changes.isEmpty {
            let fields = Dictionary(uniqueKeysWithValues: changes.map { ($0.key.rawValue, $0.value) })
            await save(NotificationPatch(categories: fields))
        }
        let fields = Set(switchCategories.map { ProfileChange.Field.category($0.rawValue) })
        guard binding.isCurrent(in: state.env), !state.env.auth.isLeaving, !state.env.auth.isDeletingAccount,
              showsSwitches, state.env.flags.newest(.pushEnabled), !outbox.pending.contains(where: { fields.contains($0.field) })
        else { return false }
        return edits.allSatisfy { switchCategories.contains($0.key) && confirmed.isOn($0.key) == $0.value }
    }

    func set(_ category: NotificationCategory, on: Bool) async {
        guard shownCategories.contains(category) else { return }
        await save(NotificationPatch(categories: [category.rawValue: on]))
    }

    static func title(_ category: NotificationCategory, locale: Locale = .autoupdatingCurrent) -> String {
        switch category {
        case .morningScore: return String(localized: "Morning summary", locale: locale)
        case .sessionScored: return String(localized: "Workout summary", locale: locale)
        case .pr: return String(localized: "Records", locale: locale)
        case .syncStale: return String(localized: "No new data", locale: locale)
        case .coachGuardrail: return String(localized: "Plan changes", locale: locale)
        }
    }

    /// When each one is sent (API.md → Push notifications).
    static func detail(_ category: NotificationCategory, locale: Locale = .autoupdatingCurrent) -> String {
        switch category {
        case .morningScore:
            return String(localized: "Once a day when your recovery score is ready, or later if sleep data is still missing.", locale: locale)
        case .sessionScored:
            return String(localized: "Once strain is calculated for your first strength workout of the day and for each synced activity.", locale: locale)
        case .pr:
            return String(localized: "When you set a personal record and Workout summary is off.", locale: locale)
        case .syncStale:
            return String(localized: "Between 09:00 and 21:00 if there’s been no new heart rate or step data for 20 hours.", locale: locale)
        case .coachGuardrail:
            // Quiet hours win (owner, 2026-12-04): nothing here promises a later delivery.
            return String(localized: "When RYFT adjusts today’s plan based on your energy intake. You won’t get this notification during quiet hours.", locale: locale)
        }
    }

    // MARK: quiet hours

    var quietHoursOn: Bool { prefs.quietHours != nil }
    var quietFrom: Date { Self.date(prefs.quietHours?.from ?? Self.defaultQuietHours.from) }
    var quietTo: Date { Self.date(prefs.quietHours?.to ?? Self.defaultQuietHours.to) }

    func setQuietHours(on: Bool) async {
        await setQuietHours(on ? (prefs.quietHours ?? Self.defaultQuietHours) : nil)
    }

    func setQuietFrom(_ date: Date) async {
        await setQuietHours(QuietHours(from: Self.string(date), to: prefs.quietHours?.to ?? Self.defaultQuietHours.to))
    }

    func setQuietTo(_ date: Date) async {
        await setQuietHours(QuietHours(from: prefs.quietHours?.from ?? Self.defaultQuietHours.from, to: Self.string(date)))
    }

    private func setQuietHours(_ quiet: QuietHours?) async {
        guard quiet != prefs.quietHours || failedPatch?.quietHours != nil else { return }
        await save(NotificationPatch(quietHours: .some(quiet)))
    }

    private func recordFailure(_ failure: NotificationSettingsFailure, patch: NotificationPatch) {
        self.failure = failure
        guard retainsFailedEdits else { return }
        var retained = failedPatch ?? NotificationPatch()
        if let values = patch.categories {
            retained.categories = (retained.categories ?? [:]).merging(values) { _, latest in latest }
        }
        if let hours = patch.quietHours { retained.quietHours = .some(hours) }
        failedPatch = retained
    }

    /// Editing another field leaves the failed draft visible. Retrying or editing that field supersedes its earlier draft.
    private func clearFailure(changing patch: NotificationPatch) {
        if var retained = failedPatch {
            retained.categories = retained.categories?.filter { patch.categories?[$0.key] == nil }
            if patch.quietHours != nil { retained.quietHours = nil }
            if retained.quietHours != nil || retained.categories?.isEmpty == false {
                failedPatch = retained
                return
            }
        }
        failedPatch = nil
        failure = nil
    }

    // MARK: saving

    private func save(_ patch: NotificationPatch) async {
        adoptUserPrefs()
        if let edit = ProfileChange(patch), outbox.shouldQueue(edit.field) {
            if outbox.enqueue(edit) {
                // A suspended older turn must not re-enqueue itself over this newer intent.
                pendingPatches = pendingPatches.filter { ProfileChange($0.value)?.field != edit.field }
                clearFailure(changing: patch)
            } else {
                let reason: SettingsWriteFailure = state.env.connectivity.isOnline ? .refused : .offline
                recordFailure(NotificationSettingsFailure(reason, quietHours: patch.quietHours != nil), patch: patch)
            }
            return
        }
        // Offline nothing is sent: the change says so at once, instead of waiting for a network that isn't there.
        guard state.isDemo || state.env.connectivity.isOnline else {
            recordFailure(NotificationSettingsFailure(.offline, quietHours: patch.quietHours != nil), patch: patch)
            return
        }
        clearFailure(changing: patch)
        saves += 1
        let mine = saves
        pendingPatches[mine] = patch
        inFlight += 1
        defer { inFlight -= 1 }
        // The account's, and its side's platform, as at the tap: a sign-out (another account) or the Demo data switch before
        // its turn keeps it unsent, and while the PATCH is out drops its answer.
        let binding = AccountBinding(state.env), api = state.env.api
        queuedFor = binding
        let before = lastSave
        let turn = Task { @MainActor in
            await before?.value
            await self.send(patch, mine: mine, binding: binding, api: api)
        }
        lastSave = turn
        turns[mine] = turn
        await withTaskCancellationHandler { await turn.value } onCancel: { turn.cancel() }
        turns[mine] = nil
    }

    /// One `PATCH` through `api`, once the saves before it are done, while the account is still `binding`'s.
    private func send(_ patch: NotificationPatch, mine: Int, binding: AccountBinding, api: PlatformAPI) async {
        // Its turn came after a sign-out, another account or the Demo data switch: never sent, to anyone.
        guard binding.isCurrent(in: state.env) else { return }
        guard !Task.isCancelled, pendingPatches[mine] != nil else {
            pendingPatches[mine] = nil
            return
        }
        let userAtTap = state.user
        let withdrawal = state.env.consent.withdrawalRevision
        if let edit = ProfileChange(patch), outbox.shouldQueue(edit.field), outbox.enqueue(edit) {
            pendingPatches[mine] = nil
            return
        }
        // Offline by its turn: nothing is sent, and it says so (the check at the tap, again).
        guard state.isDemo || state.env.connectivity.isOnline else {
            pendingPatches[mine] = nil
            guard mine == saves else { return }
            recordFailure(NotificationSettingsFailure(.offline, quietHours: patch.quietHours != nil), patch: patch)
            return
        }
        do {
            let env = state.env
            let repository = state.repository
            let change = repository.userChange()
            let fetchRevision = repository.userFetchRevision
            let saved = try await SettingsWrite.answer(in: env) {
                guard binding.isCurrent(in: env), !env.auth.isLeaving else { throw CancellationError() }
                if binding.demo { return try await api.patchNotifications(patch) }
                return try await env.auth.withBoundAccount(binding) { try await api.patchNotifications(patch) }
            }
            guard binding.isCurrent(in: env), repository.isCurrent(change) else {
                pendingPatches[mine] = nil
                return
            }
            adoptUserPrefs()
            let newerRead = fetchRevision != repository.userFetchRevision
            confirmed = newerRead ? patch.overlay(on: confirmed) : saved
            if repository.noteNotificationsSaved() || newerRead { unsure = true }
            pendingPatches[mine] = nil
            // A later change is on its way: its answer is the one to read back.
            guard mine == saves else { return }
            let readBack = unsure
            unsure = false
            // The user as the platform has it now, these settings with it: asked again, not assembled here from the
            // cached user, which a change of the user stored meanwhile (the withdrawal) may already have replaced.
            guard readBack else {
                try? await state.repository.refreshUser(mode: .changed(since: state.env.clock.now()))
                return
            }
            // An earlier save got no answer and may have landed after this one: the page shows what RYFT holds now (once).
            await readSettingsBack(mine: mine, binding: binding)
        } catch where error.isCancellation {
            // Not confirmed, not failed: the platform's answer on the next load decides.
            guard binding.isCurrent(in: state.env) else { return }
            // Cancelled on its way, it may still have saved: the next refresh asks.
            mayHaveSaved()
            pendingPatches[mine] = nil
        } catch {
            guard binding.isCurrent(in: state.env) else { return }
            let failed = NotificationSettingsFailure(error, quietHours: patch.quietHours != nil)
            // It may have saved (no answer, an unreadable answer), or RYFT had a problem (5xx), the latest save or not: the
            // cached user is marked, so the next refresh asks (as the editors do), even offline.
            if failed.kind.rereads { mayHaveSaved() }
            guard pendingPatches.removeValue(forKey: mine) != nil else { return }
            if !binding.demo, failed.kind == .offline || failed.kind == .noAnswer,
               let userAtTap, withdrawal == state.env.consent.withdrawalRevision, let edit = ProfileChange(patch),
               outbox.enqueue(edit, begun: userAtTap) { return }
            guard mine == saves else { return }
            recordFailure(failed, patch: patch)
            // A `422` for a category: the account may no longer be served it (`COACH_GUARDRAIL` after the flag went off while
            // the cached `GET /v1/me` still lists it). Read the user again, so the row drops out (RFT-171 review C3).
            let refusedCategory = (error as? APIError)?.status == 422 && !(patch.categories ?? [:]).isEmpty
            // Offline the question would wait for the network: the mark is enough.
            guard failed.kind.rereads || refusedCategory, state.isDemo || state.env.connectivity.isOnline else { return }
            // The page shows what RYFT holds, asked again outside this turn, so the switches don't wait for the question (and
            // the next save doesn't either). That's the read-back an earlier unsure save needed too: unsure until its answer
            // is in.
            asking = Task { await self.askAgain(patch, mine: mine, binding: binding) }
        }
    }

    /// A save that may have saved without saying so: the cached user may differ from the platform's.
    private func mayHaveSaved() {
        state.repository.userMayDiffer()
        unsure = true
    }

    /// The latest save succeeded after one that may still land: `GET /v1/me`, and the page takes the settings RYFT holds.
    /// Only an answer the repository stored counts (`readUserBack`): when nothing was sent (offline, or the user's read
    /// waits out a retry-after), the question fails or its answer was dropped (a change of the user stored while it was
    /// out, PR #255 review, 2), the page keeps this save's confirmed answer, the cached user is marked so the next refresh
    /// asks, and it's still unsure, so the next save that succeeds reads back again.
    private func readSettingsBack(mine: Int, binding: AccountBinding) async {
        let stored = await readUserBack(mine: mine, binding: binding)
        guard binding.isCurrent(in: state.env) else { return }
        guard stored, mine == saves else {
            mayHaveSaved()
            return
        }
        guard let held = state.user?.notifications else { return }
        observedPrefs = held
        confirmed = held
    }

    /// `GET /v1/me` after a change that may have saved. Only an answer the repository stored counts: when nothing was sent,
    /// the question fails or its answer was dropped, the page stays as it went back, the cached user is marked so the next
    /// refresh asks (`Repository.userMayDiffer`), and it's still unsure. Only while the change is the latest; and only the
    /// change's own key decides whether it did save (another device may have changed the rest meanwhile).
    private func askAgain(_ patch: NotificationPatch, mine: Int, binding: AccountBinding) async {
        let stored = await readUserBack(mine: mine, binding: binding)
        guard mine == saves, binding.isCurrent(in: state.env) else { return }
        guard stored else {
            mayHaveSaved()
            return
        }
        guard let held = state.user?.notifications else { return }
        unsure = false
        observedPrefs = held
        confirmed = held
        // It did save, or RYFT no longer lists what it changed (its row is gone): nothing to say.
        if patch.isHeld(by: held) || patch.isUnlisted(in: held) { clearFailure(changing: patch) }
    }

    /// Whether a `GET /v1/me` asked now was stored for this account (`Repository.acceptFetchedUser`). Its own flight, so a
    /// later save's refresh can run while this answer is out; the save number is checked before publishing to the
    /// repository, where `userWatch` would otherwise pick up the superseded preferences. An answer the repository drops
    /// (a change of the user stored after it was asked) isn't the account's: the cached user is marked and RYFT asked
    /// once more, as `Repository.readUserBack(since:)` does. Its preferences never replace a confirmed state.
    private func readUserBack(mine: Int, binding: AccountBinding) async -> Bool {
        for attempt in 0..<2 {
            guard mine == saves, binding.isCurrent(in: state.env) else { return false }
            let key = ReadKey(.me, id: UUID().uuidString)
            let api = state.env.api
            let read = StoredRead()
            let answer = try? await state.env.reads.run(key, storeAsked: { [weak self] (user: User, asked: Date) in
                guard let self, mine == self.saves, binding.isCurrent(in: self.state.env) else { return }
                read.stored = await self.state.repository.acceptFetchedUser(user, askedAt: asked)
            }, { try await api.me() })
            if read.stored { return true }
            // Nothing sent, or the question failed: no second question now.
            guard answer != nil, attempt == 0, binding.isCurrent(in: state.env) else { return false }
            state.repository.userMayDiffer()
        }
        return false
    }

    /// Whether a read-back's answer was stored (`readUserBack`).
    @MainActor
    private final class StoredRead {
        var stored = false
    }

    // MARK: the account

    /// Adopt a changed repository snapshot for this account, with pending patches still applied to their own fields.
    private func adoptUserPrefs() {
        let owner = AccountBinding(state.env)
        let saved = state.user?.notifications
        if owner != observedFor {
            dropQueueIfAccountChanged()
            failedPatch = nil
            failure = nil
            observedFor = owner
        } else if saved == observedPrefs, observedFetchRevision == state.repository.userFetchRevision {
            return
        }
        observedPrefs = saved
        observedFetchRevision = state.repository.userFetchRevision
        confirmed = saved ?? .allOn
    }

    /// The queued saves are another account's, or the other side of the Demo data switch: they're cancelled (none of them
    /// is sent, and an answer on its way is dropped), and the page shows this account's settings. A token refresh changes
    /// nothing here.
    private func dropQueueIfAccountChanged() {
        guard let queuedFor, !queuedFor.isCurrent(in: state.env) else { return }
        self.queuedFor = nil
        for turn in turns.values { turn.cancel() }
        turns = [:]
        lastSave = nil
        asking?.cancel()
        asking = nil
        unsure = false
        // Every answer still to come is the previous account's: none of them is shown.
        saves += 1
        failure = nil
        pendingPatches = [:]
    }

    // MARK: "HH:MM" ⇄ Date (today, local)

    static func date(_ hhmm: String, calendar: Calendar = .current, now: Date = .now) -> Date {
        let parts = hhmm.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return now }
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: now) ?? now
    }

    static func string(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    static func date(_ minute: Int, calendar: Calendar = .current, now: Date = .now) -> Date {
        calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: now,
                      matchingPolicy: .strict) ?? now
    }

    static func minutes(_ date: Date, calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

private extension NotificationPatch {
    /// Keep a pending edit over fresh server preferences, including additions or removals of other categories.
    func overlay(on prefs: NotificationPrefs) -> NotificationPrefs {
        var shown = prefs.categories
        for (key, value) in categories ?? [:] where shown[key] != nil { shown[key] = value }
        return NotificationPrefs(categories: shown, quietHours: quietHours.map { $0 } ?? prefs.quietHours)
    }

    /// `prefs` hold what this patch changes: its categories and its quiet hours, nothing else.
    func isHeld(by prefs: NotificationPrefs) -> Bool {
        let categoriesHeld = (categories ?? [:]).allSatisfy { (prefs.categories[$0.key] ?? true) == $0.value }
        guard let quietHours else { return categoriesHeld }
        return categoriesHeld && quietHours == prefs.quietHours
    }

    /// A change to categories only, none of which `prefs` lists any more: no row is left to say it failed.
    func isUnlisted(in prefs: NotificationPrefs) -> Bool {
        guard quietHours == nil, let categories, !categories.isEmpty else { return false }
        return categories.keys.allSatisfy { prefs.categories[$0] == nil }
    }
}

/// What Notifications says when a change didn't save: calm words (`SettingsWriteFailure`, shared with the body-setting
/// editors), and the status and request ID as the caption when RYFT answered (never the raw error text).
struct NotificationSettingsFailure: Equatable {
    let message: String
    let details: String?
    /// The change was to quiet hours (its notice goes under them), not to a category.
    let quietHours: Bool
    /// What went wrong, judged by what left the phone: offline only when nothing did.
    let kind: SettingsWriteFailure

    init(_ error: Error, quietHours: Bool = false) {
        self.init(SettingsWriteFailure(error), details: error.diagnosticDetails, quietHours: quietHours)
    }

    init(_ kind: SettingsWriteFailure, details: String? = nil, quietHours: Bool = false) {
        self.kind = kind
        self.quietHours = quietHours
        message = kind.saveMessage
        self.details = details
    }
}
