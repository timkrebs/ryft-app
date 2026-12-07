import Foundation

extension MockData {
    static func hydration(at now: Date) -> HydrationStoreState {
        let tagID = UUID(uuid: (0x82, 0x31, 0x11, 0x23, 0x51, 0x35, 0x42, 0x78, 0x91, 0x13, 0, 0, 0, 0, 0, 1))
        let logID = UUID(uuid: (0x82, 0x31, 0x11, 0x23, 0x51, 0x35, 0x42, 0x78, 0x91, 0x13, 0, 0, 0, 0, 0, 2))
        let tag = HydrationTag(tagId: tagID, revision: 1, deletedAt: nil, name: String(localized: "Water bottle"),
                               volumeMl: 500, drinkType: "water", defaultMode: .askHalf, caffeineMg: nil,
                               createdAt: now, updatedAt: now)
        let log = HydrationLogInput(clientLogId: logID, tagId: tagID, volumeMl: 500, drinkType: "water",
                                    caffeineMg: nil, loggedAt: now.ISO8601Format(),
                                    timezone: TimeZone.current.identifier, source: .nfc).localLog
        var state = HydrationStoreState()
        state.tags[tagID] = tag
        state.logs[logID] = log
        state.lastGoal = .init(bodyMassKg: 70, sweatMl: 0, localDate: DayFormat.string(from: now))
        return state
    }
}
