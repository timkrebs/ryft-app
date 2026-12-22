import Foundation
import Observation
import SwiftData

/// Main-actor serialization, one committed document per account. The server cache remains authoritative
/// for consent, scoring and scheduling. Only editors project outstanding edits.
@MainActor @Observable
final class ProfileOutbox {
    private struct Entry: Codable {
        let id: UUID
        let value: ProfileChange
        let base: ProfileChange
        var attempted: ProfileChange?
        let grant: String?
    }

    private struct Queue: Codable {
        let withdrawal: Int
        var entries: [Entry] = []
        var conflicts: [Entry] = []
    }

    private static let boxes = NSMapTable<AppState, ProfileOutbox>.weakToStrongObjects()
    private weak var state: AppState?
    private var revision = 0
    @ObservationIgnored private var cached: (owner: AccountBinding, epoch: Int, queue: Queue)?
    @ObservationIgnored private var watch: ObservationWatch?
    @ObservationIgnored private var running: Task<Void, Never>?
    @ObservationIgnored private var retry: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    static func install(in state: AppState) { _ = box(in: state) }

    static func pendingCount(in state: AppState) -> Int {
        guard let queue = box(in: state).load() else { return 0 }
        return queue.entries.count + queue.conflicts.count
    }

    /// Re-read the committed queue even during logout or demo, when replay and editor reads are held.
    static func committedCount(in disk: Persistence, account: String) throws -> Int {
        guard let data = try disk.committedDocumentData(key: key(account)) else { return 0 }
        let queue = try JSONDecoder().decode(Queue.self, from: data)
        return queue.entries.count + queue.conflicts.count
    }

    static func sendFirst(in state: AppState) async -> Int {
        let box = box(in: state)
        box.retry?.cancel()
        box.retry = nil
        box.resume()
        await box.running?.value
        return pendingCount(in: state)
    }

    static func discard(in state: AppState) {
        let box = box(in: state)
        box.stop()
        box.cached = nil
        guard !state.env.isDemo, let account = state.env.auth.accountID else { return }
        state.env.persistence.removeDocument(key: key(account))
        box.revision += 1
    }

    static func box(in state: AppState) -> ProfileOutbox {
        if let box = boxes.object(forKey: state) { return box }
        let box = ProfileOutbox(state)
        boxes.setObject(box, forKey: state)
        box.resume()
        return box
    }

    private init(_ state: AppState) {
        self.state = state
        watch = ObservationWatch(read: { [weak state] in
            guard let env = state?.env else { return }
            _ = AccountBinding(env)
            _ = env.connectivity.isOnline
            _ = env.auth.isLeaving
            _ = env.auth.isDeletingAccount
            _ = env.auth.owedWipe
            _ = env.consent.withdrawalInFlight
            _ = env.consent.withdrawalRevision
            _ = state?.repository.userFetchRevision
        }, changed: { [weak self] in self?.resume() })
    }

    private static func key(_ account: String) -> String { "profile.edits.v1.\(account)" }

    private func load() -> Queue? {
        _ = revision
        guard let env = state?.env, !env.isDemo, let account = env.auth.accountID,
              !env.auth.isLeaving, !env.auth.isDeletingAccount, env.auth.owedWipe == nil, !env.consent.withdrawalInFlight,
              env.consent.withdrawnAt == nil, env.consent.withdrawalUnresolvedSince == nil,
              env.persistence.isDurable || !env.consent.requiresDurableStore else { return nil }
        do {
            let empty = Queue(withdrawal: env.consent.withdrawalRevision)
            let epoch = env.persistence.epoch.current
            if let cached, cached.owner.isCurrent(in: env), cached.epoch == epoch,
               cached.queue.withdrawal == empty.withdrawal { return cached.queue }
            cached = nil
            let data = try env.persistence.committedDocumentData(key: Self.key(account))
            let stored = try data.map { try JSONDecoder().decode(Queue.self, from: $0) } ?? empty
            let queue = stored.withdrawal == empty.withdrawal ? stored : empty
            if stored.withdrawal != empty.withdrawal { env.persistence.removeDocument(key: Self.key(account)) }
            cached = (AccountBinding(env), epoch, queue)
            return queue
        } catch { return nil }
    }

    /// A failed transaction cannot be saved later by an unrelated main-context write.
    private func commit(_ queue: Queue) -> Bool {
        guard let env = state?.env, let account = env.auth.accountID, !env.isDemo,
              queue.withdrawal == env.consent.withdrawalRevision else { return false }
        let key = Self.key(account)
        let context = ModelContext(env.persistence.container)
        context.autosaveEnabled = false
        do {
            let query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
            let row = try context.fetch(query).first
            if queue.entries.isEmpty && queue.conflicts.isEmpty {
                if let row { context.delete(row) }
            } else {
                let data = try JSONEncoder().encode(queue)
                if let row {
                    row.data = data
                    row.fetchedAt = env.clock.now()
                } else {
                    context.insert(CachedDocument(key: key, data: data, fetchedAt: env.clock.now()))
                }
            }
            try context.save()
            cached = (AccountBinding(env), env.persistence.epoch.current, queue)
            revision += 1
            return true
        } catch { return false }
    }

    var pending: [ProfileChange] {
        guard let state, let user = state.user, user.id.uuidString == state.env.auth.accountID else { return [] }
        guard let queue = load() else { return [] }
        return (queue.entries + queue.conflicts).compactMap {
            $0.grant == user.consent?.grant && $0.value.current(in: user) != nil ? $0.value : nil
        }
    }

    func value(_ field: ProfileChange.Field) -> ProfileChange? { pending.first { $0.field == field } }

    func note(_ fields: Set<ProfileChange.Field>, locale: Locale) -> String? {
        let german = locale.language.languageCode?.identifier == "de"
        if let conflicts = load()?.conflicts, conflicts.contains(where: { fields.contains($0.value.field) && $0.grant == state?.user?.consent?.grant }) {
            return german ? "Bitte prüfe deine Änderung und speichere sie erneut." : "Your edit needs review. Save again to apply it."
        }
        guard pending.contains(where: { fields.contains($0.field) }) else { return nil }
        return german ? "Auf diesem iPhone gespeichert. Synchronisierung steht aus." : "Saved on this iPhone. Waiting to sync."
    }

    func shouldQueue(_ field: ProfileChange.Field) -> Bool {
        guard let state, !state.isDemo else { return false }
        return !state.env.connectivity.isOnline || load()?.entries.contains { $0.value.field == field } == true
            || load()?.conflicts.contains { $0.value.field == field } == true
    }

    func enqueue(_ value: ProfileChange, begun userAtTap: User? = nil) -> Bool {
        guard let state, let user = state.user, user.id.uuidString == state.env.auth.accountID,
              userAtTap == nil || (userAtTap?.id == user.id && userAtTap?.consent?.grant == user.consent?.grant),
              let base = value.current(in: userAtTap ?? user), var queue = load(),
              value.patch?.setsBodyDetails != true || state.env.consent.coversBodyDetails(of: user) else { return false }
        let previous = queue.entries.first { $0.value.field == value.field && $0.grant == user.consent?.grant }
        queue.entries.removeAll { $0.value.field == value.field }
        queue.conflicts.removeAll { $0.value.field == value.field }
        queue.entries.append(Entry(id: UUID(), value: value, base: previous?.base ?? base,
                                   attempted: userAtTap == nil ? previous?.attempted : value, grant: user.consent?.grant))
        guard commit(queue) else { return false }
        // An ambiguous online write must not trigger another attempt in the same turn.
        if userAtTap == nil { resume() }
        else if state.env.connectivity.isOnline, running == nil, retry == nil { scheduleRetry() }
        return true
    }

    private func stop() {
        generation += 1
        running?.cancel()
        running = nil
        retry?.cancel()
        retry = nil
    }

    private func resume() {
        guard let state else { return }
        let env = state.env
        if cached?.owner.isCurrent(in: env) == false { cached = nil }
        if !env.isDemo, env.consent.withdrawnAt != nil || env.consent.withdrawalUnresolvedSince != nil {
            Self.discard(in: state)
            return
        }
        // Conflicts never enter the drain, so a later server read must retire them separately.
        if let user = state.user, user.id.uuidString == env.auth.accountID, state.repository.userFetchRevision > 0,
           var current = load(), current.conflicts.contains(where: { $0.grant != user.consent?.grant }) {
            current.conflicts.removeAll { $0.grant != user.consent?.grant }
            _ = commit(current)
        }
        guard env.connectivity.isOnline, let queue = load(), !queue.entries.isEmpty else {
            stop()
            return
        }
        guard running == nil, retry == nil else { return }
        let owner = AccountBinding(env)
        let withdrawal = queue.withdrawal
        let epoch = env.persistence.epoch.current
        let token = generation
        running = Task { [weak self, weak state] in
            guard let self, let state else { return }
            let allowed: @MainActor @Sendable () -> Bool = {
                owner.isCurrent(in: env) && token == self.generation && epoch == env.persistence.epoch.current
                    && env.connectivity.isOnline && !env.auth.isLeaving && !env.auth.isDeletingAccount
                    && env.auth.owedWipe == nil && !env.consent.withdrawalInFlight && env.consent.withdrawalRevision == withdrawal
                    && env.consent.withdrawnAt == nil && env.consent.withdrawalUnresolvedSince == nil
            }
            while allowed(), let entry = load()?.entries.first {
                let outcome = await replay(entry, state: state, owner: owner, allowed: allowed)
                guard allowed(), var latest = load() else { break }
                guard latest.entries.first?.id == entry.id else { continue }
                if outcome == .wait { break }
                latest.entries.removeFirst()
                if outcome == .expired {
                    latest.entries.removeAll { $0.grant == entry.grant }
                    latest.conflicts.removeAll { $0.grant == entry.grant }
                }
                if outcome == .conflict { latest.conflicts.append(entry) }
                guard commit(latest) else { break }
            }
            guard token == generation else { return }
            running = nil
            if allowed(), load()?.entries.isEmpty == false {
                scheduleRetry()
            } else if !owner.isCurrent(in: env) { resume() }
        }
    }

    private func scheduleRetry() {
        retry = Task { [weak self] in
            guard let clock = self?.state?.env.clock else { return }
            try? await clock.sleep(for: .seconds(60))
            guard !Task.isCancelled else { return }
            self?.retry = nil
            self?.resume()
        }
    }

    private enum Outcome { case done, conflict, expired, wait }

    private func replay(_ entry: Entry, state: AppState, owner: AccountBinding,
                        allowed: @escaping @MainActor @Sendable () -> Bool) async -> Outcome {
        let env = state.env
        do {
            return try await env.auth.withBoundAccount(owner) {
                guard allowed(), try await state.repository.readUserBack(since: env.clock.now(), settles: false),
                      allowed(), let user = state.user, user.id.uuidString == owner.account else { return .wait }
                guard entry.grant == user.consent?.grant else { return .expired }
                guard let current = entry.value.current(in: user) else { return .conflict }
                if current == entry.value { return .done }
                guard current == entry.base || current == entry.attempted else { return .conflict }
                if entry.value.patch?.setsBodyDetails == true {
                    try await env.consent.revalidate()
                    guard env.consent.coversBodyDetails(of: state.user) else { return .conflict }
                }
                guard allowed(), var queue = load(), queue.entries.first?.id == entry.id else { return .wait }
                queue.entries[0].attempted = entry.value
                guard commit(queue) else { return .wait }
                let change = state.repository.userChange()
                let result = try await SettingsWrite.answer(in: env, whileAllowed: allowed) { [self] in
                    guard allowed(), load()?.entries.first?.id == entry.id, let latest = state.user,
                          latest.consent?.grant == entry.grant, entry.value.current(in: latest) == current else { throw CancellationError() }
                    if let patch = entry.value.patch {
                        return try await state.patchUser(patch, begun: change, via: state.source)
                    }
                    guard let patch = entry.value.notification else { return false }
                    _ = try await env.api.patchNotifications(patch)
                    guard allowed(), state.repository.isCurrent(change) else { throw CancellationError() }
                    _ = state.repository.noteNotificationsSaved()
                    return try await state.repository.readUserBack(since: env.clock.now(), settles: false)
                }
                guard allowed(), result, let saved = state.user else { return .wait }
                guard saved.consent?.grant == entry.grant else { return .expired }
                return entry.value.current(in: saved) == entry.value ? .done : .conflict
            }
        } catch {
            if allowed(), (error as? APIError)?.gate == .consentRequired {
                if entry.value.patch?.setsBodyDetails == true { env.consent.heldBodyDetails(at: env.clock.now()) }
                return .conflict
            }
            if let status = (error as? APIError)?.status, [400, 403, 404, 409, 412, 422, 501].contains(status) { return .conflict }
            return .wait
        }
    }
}
