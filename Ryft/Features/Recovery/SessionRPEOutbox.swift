import Foundation
import Observation
import SwiftData

/// One desired state per workout. A nil value is a DELETE, including when a PUT lost its reply.
@MainActor
@Observable
final class SessionRPEOutbox {
    struct Change: Codable, Sendable {
        let revision: UUID
        let workout: UUID
        let value: Double?
        let day: String?
        let grant: Consent?
        let withdrawal: Int

        var kind: UploadWrite { value == nil ? .erasure : .data }
    }

    struct Receipt {
        let at: Date
        let value: Double?
    }

    // Editors and background replay share the same writer. Never retain the environment through this table.
    private static let boxes = NSMapTable<AppEnvironment, SessionRPEOutbox>.weakToStrongObjects()
    let epoch: Int
    private let owner: AccountBinding
    private(set) var changes: [UUID: Change] = [:]
    var receipts: [UUID: Receipt] = [:]
    @ObservationIgnored var sending: Set<UUID> = []
    @ObservationIgnored private var loaded = false

    private init(owner: AccountBinding, epoch: Int) {
        self.epoch = epoch
        self.owner = owner
    }

    static func shared(in env: AppEnvironment) -> SessionRPEOutbox {
        let epoch = env.persistence.epoch.current
        if let box = boxes.object(forKey: env), box.epoch == epoch, box.owner.isCurrent(in: env) {
            box.load(in: env)
            return box
        }
        let box = SessionRPEOutbox(owner: AccountBinding(env), epoch: epoch)
        boxes.setObject(box, forKey: env)
        box.load(in: env)
        return box
    }

    private static func key(_ account: String) -> String { "recovery.effort.v1.\(account)" }

    private static func committed(in disk: Persistence, account: String) throws -> [UUID: Change] {
        guard let data = try disk.committedDocumentData(key: key(account)) else { return [:] }
        let entries = try APIClient.jsonDecoder.decode([Change].self, from: data)
        return Dictionary(entries.map { ($0.workout, $0) }, uniquingKeysWith: { _, last in last })
    }

    static func committedCount(in disk: Persistence, account: String) throws -> Int {
        try committed(in: disk, account: account).count
    }

    /// Logout must verify the committed queue even when a previous read populated the editor cache.
    static func verifiedCount(in env: AppEnvironment) -> Int? {
        guard !env.isDemo, env.auth.isSignedIn else { return 0 }
        guard let disk = env.accountDocuments, let account = env.auth.accountID, env.auth.owedWipe == nil,
              disk.isDurable || !env.consent.requiresDurableStore, env.consent.isProtectedDataAvailable() else { return nil }
        return try? committed(in: disk, account: account).count
    }

    private func load(in env: AppEnvironment) {
        guard !loaded, env.auth.owedWipe == nil, let disk = env.accountDocuments, let account = owner.account else { return }
        do {
            changes = try Self.committed(in: disk, account: account)
            loaded = true
            if changes.values.contains(where: { $0.value != nil && $0.withdrawal != env.consent.withdrawalRevision }) {
                consentClosed(in: env)
            }
        } catch {
            // Retry on the next access. Never replace an unreadable queue with an empty one.
        }
    }

    func stage(_ change: Change, in env: AppEnvironment) throws {
        load(in: env)
        var next = changes
        next[change.workout] = change
        try commit(next, in: env)
    }

    func finish(_ change: Change, in env: AppEnvironment) throws {
        guard changes[change.workout]?.revision == change.revision else { throw CancellationError() }
        var next = changes
        next[change.workout] = nil
        try commit(next, in: env)
    }

    func consentClosed(in env: AppEnvironment) {
        receipts.removeAll()
        let deletes = changes.filter { $0.value.value == nil }
        guard deletes.count != changes.count else { return }
        // Even a refused disk commit must stop any live request. A later grant cannot match the old one.
        do { try commit(deletes, in: env) } catch { changes = deletes }
    }

    private func commit(_ next: [UUID: Change], in env: AppEnvironment) throws {
        guard owner.isCurrent(in: env), epoch == env.persistence.epoch.current else { throw CancellationError() }
        if !owner.demo {
            guard loaded, let disk = env.accountDocuments, disk.isDurable || !env.consent.requiresDurableStore,
                  let account = owner.account else { throw RecoveryWriteError.notStored }
            let key = Self.key(account)
            // Isolate failures from unsaved work in the main store context.
            let context = ModelContext(disk.container)
            context.autosaveEnabled = false
            var query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
            query.fetchLimit = 1
            let row = try context.fetch(query).first
            if next.isEmpty {
                if let row { context.delete(row) }
            } else {
                let data = try APIClient.jsonEncoder.encode(Array(next.values))
                if let row {
                    row.data = data
                    row.fetchedAt = env.clock.now()
                } else {
                    context.insert(CachedDocument(key: key, data: data, fetchedAt: env.clock.now()))
                }
            }
            try context.save()
        }
        changes = next
    }
}
