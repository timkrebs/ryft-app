import Foundation
import SwiftData

/// Only confirmed days participate in replay. Drafts are editor state, never card or reminder data.
struct JournalOutbox: Codable {
    struct Save: Codable {
        let id: UUID
        var base: JournalDay
        let local: JournalDay
        var conflict = false
    }

    struct Draft: Codable {
        let id: UUID
        let base: JournalDay
        let entries: [JournalEntry]
        /// Absent on older drafts. This baseline is an expectation for replay, never a fetched day.
        var startedLocally: Bool?
    }

    struct Habit: Codable {
        enum Action: Codable {
            case create(Behavior)
            case enable(UUID, Bool)
            case remove(Behavior)

            var behaviorID: UUID {
                switch self {
                case .create(let b), .remove(let b): b.id
                case .enable(let id, _): id
                }
            }

            func apply(to list: inout [Behavior]) {
                switch self {
                case .create(let b):
                    list.removeAll { $0.id == b.id }
                    list.append(b)
                case .enable(let id, let on):
                    if let index = list.firstIndex(where: { $0.id == id }) { list[index].enabled = on }
                case .remove(let b):
                    list.removeAll { $0.id == b.id }
                }
            }
        }

        let id: UUID
        let action: Action
        var conflict = false
    }

    /// Legacy queues predate the first withdrawal. Only that original grant may adopt one.
    private var withdrawal: Int?
    var habits: [Habit] = []
    var confirmed: [String: Save] = [:]
    var drafts: [String: Draft] = [:]

    /// A separate context lets us fail a confirmation without rolling back another feature's edits.
    /// Use the same protected, wiped container as the journal read cache. Fail closed on decode errors.
    @MainActor
    static func access(_ disk: Persistence, account: String, withdrawal: Int? = nil,
                       change: ((inout Self) -> Void)? = nil) throws -> Self {
        let key = "journal.outbox.v1.\(account)"
        let context = ModelContext(disk.container)
        context.autosaveEnabled = false
        var query = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
        query.fetchLimit = 1
        let row = try context.fetch(query).first
        var box = try row.map { try JSONDecoder().decode(Self.self, from: $0.data) } ?? Self()
        // Log-out inventory can count all stored edits. A writer or replay always supplies its revision.
        if let withdrawal {
            if (box.withdrawal ?? 0) != withdrawal { box = Self() }
            box.withdrawal = withdrawal
        }
        if let change {
            change(&box)
            let data = try JSONEncoder().encode(box)
            if let row {
                row.data = data
            } else {
                context.insert(CachedDocument(key: key, data: data, fetchedAt: .now))
            }
            try context.save()
        }
        return box
    }

    @MainActor
    static func clear(_ disk: Persistence, account: String) {
        disk.removeDocument(key: "journal.outbox.v1.\(account)")
    }
}

extension JournalDay {
    var isKnownRevision: Bool {
        guard Set(entries.map(\.behaviorId)).count == entries.count else { return false }
        return answered ? answeredAt != nil : answeredAt == nil && entries.isEmpty
    }

    func matchesAnswers(_ other: JournalDay) -> Bool {
        day == other.day && answered == other.answered && Set(entries) == Set(other.entries)
    }
}

extension Behavior {
    func sameDefinition(as expected: Behavior) -> Bool {
        isCustom && id == expected.id && kind == expected.kind && category == expected.category
            && nameEn == expected.nameEn && nameDe == expected.nameDe
    }
}
