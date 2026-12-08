import Foundation

// Hydration (D390–D395). Drink type and sweat source are open strings on the wire.
enum HydrationDrinkType: String, CaseIterable, Hashable, Sendable {
    case water, electrolytes, coffee, tea

    static func displayName(for rawValue: String) -> String {
        switch Self(rawValue: rawValue) {
        case .water?: return String(localized: "Water")
        case .electrolytes?: return String(localized: "Electrolytes")
        case .coffee?: return String(localized: "Coffee")
        case .tea?: return String(localized: "Tea")
        case nil: return String(localized: "Drink")
        }
    }
}

enum HydrationDefaultMode: String, Codable, Hashable, Sendable {
    case instant
    case askHalf = "ask_half"
}

enum HydrationLogSource: String, Codable, Hashable, Sendable {
    case nfc
    case quickAdd = "quick_add"
    case manual
}

/// PUT sends revision 0 for setup. POST /tags/{id}/restore sends the tombstone's revision.
struct HydrationTagInput: Codable, Hashable, Sendable {
    let revision: Int
    let name: String
    let volumeMl: Int
    let drinkType: String
    let defaultMode: HydrationDefaultMode
    let caffeineMg: Double?
}

struct HydrationTag: Codable, Hashable, Sendable {
    let tagId: UUID
    let revision: Int
    let deletedAt: Date?
    // Tombstones set the rest of these fields to null.
    let name: String?
    let volumeMl: Int?
    let drinkType: String?
    let defaultMode: HydrationDefaultMode?
    let caffeineMg: Double?
    let createdAt: Date?
    let updatedAt: Date?
}

struct HydrationTagList: Codable, Hashable, Sendable {
    let tags: [HydrationTag]
}

struct HydrationLogInput: Codable, Hashable, Sendable {
    let clientLogId: UUID
    let tagId: UUID?
    let volumeMl: Int
    let drinkType: String
    let caffeineMg: Double?
    let loggedAt: String   // RFC 3339, preserving the device's offset
    let timezone: String
    let source: HydrationLogSource
}

struct HydrationLog: Codable, Hashable, Sendable {
    let clientLogId: UUID
    let revision: Int
    let deletedAt: Date?
    // Tombstones set the rest of these fields to null.
    let tagId: UUID?
    let volumeMl: Int?
    let drinkType: String?
    let caffeineMg: Double?
    let effectiveHydrationMl: Int?
    let factorVersion: String?
    let loggedAt: String?   // RFC 3339, preserving the device's offset
    let timezone: String?
    let localDate: String?
    let source: HydrationLogSource?
    let healthkitSampleUuid: UUID?
    let createdAt: Date?
    let updatedAt: Date?
}

struct HydrationLogPatch: Codable, Hashable, Sendable {
    let revision: Int
    var volumeMl: Int? = nil
    // nil omits the field, .some(nil) clears it, .some(value) sets it.
    var caffeineMg: Double?? = nil
    var healthkitSampleUuid: UUID?? = nil

    private enum CodingKeys: String, CodingKey {
        case revision, volumeMl, caffeineMg, healthkitSampleUuid
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(revision, forKey: .revision)
        try container.encodeIfPresent(volumeMl, forKey: .volumeMl)
        if let caffeineMg { try container.encode(caffeineMg, forKey: .caffeineMg) }
        if let healthkitSampleUuid { try container.encode(healthkitSampleUuid, forKey: .healthkitSampleUuid) }
    }
}

extension HydrationLogPatch {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        revision = try container.decode(Int.self, forKey: .revision)
        volumeMl = try container.decodeIfPresent(Int.self, forKey: .volumeMl)
        if container.contains(.caffeineMg) {
            caffeineMg = .some(try container.decodeIfPresent(Double.self, forKey: .caffeineMg))
        }
        if container.contains(.healthkitSampleUuid) {
            healthkitSampleUuid = .some(try container.decodeIfPresent(UUID.self, forKey: .healthkitSampleUuid))
        }
    }
}

struct HydrationChanges: Codable, Hashable, Sendable {
    let tags: [HydrationTag]
    let logs: [HydrationLog]
    let nextCursor: String
    let hasMore: Bool
}

struct HydrationDay: Codable, Hashable, Sendable {
    let localDate: String
    let totalMl: Int
    let volumeMl: Int
    let logCount: Int
    let caffeineMg: Double
    let goal: HydrationGoal
}

struct HydrationGoal: Codable, Hashable, Sendable {
    let goalMl: Int
    let baseMl: Int
    let sweatMl: Int
    let bodyMassKg: Double?
    let fallback: Bool
    let sweatSource: String
    let formulaVersion: String
}

struct HydrationExportPage: Codable, Hashable, Sendable {
    let tags: [HydrationTag]?   // present on the first page
    let logs: [HydrationLog]
    let nextAfter: String?
}
