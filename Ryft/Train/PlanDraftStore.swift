import Foundation
import SwiftData

/// Structured input only. Never keep the file, its name, a payment or an instruction to run a task.
extension TrainStore {
    private static let weekDraftKey = "train.local.week.edit"

    struct DraftEnvelope<Value: Codable>: Codable {
        let account: String
        let value: Value
    }

    func weekDraft<Value: Codable>(_ type: Value.Type, account: String) -> Value? {
        guard let row = document(DraftEnvelope<Data>.self, key: Self.weekDraftKey), row.account == account else { return nil }
        return try? JSONDecoder().decode(Value.self, from: row.value)
    }

    func saveWeekDraft<Value: Codable>(_ value: Value, account: String, at date: Date) -> Bool {
        guard !account.isEmpty, let bytes = try? JSONEncoder().encode(value),
              let data = WireCoding.encode(DraftEnvelope(account: account, value: bytes)) else { return false }
        let key = Self.weekDraftKey
        let request = FetchDescriptor<CachedDocument>(predicate: #Predicate { $0.key == key })
        do {
            if let row = try context.fetch(request).first {
                row.data = data
                row.fetchedAt = date
            } else {
                context.insert(CachedDocument(key: key, data: data, fetchedAt: date))
            }
            guard save() else { rollBack(); return false }
            return true
        } catch { return false }
    }

    func discardWeekDraft() { removeDocument(key: Self.weekDraftKey) }
}
