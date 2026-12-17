import SwiftUI

struct DirectionDeviceSource {
    let name: String
    let origin: String
    let lastSeen: Date
    let samples: Int?
}

struct DirectionHealthStream {
    let title: LocalizedStringKey
    let arriving: Bool?
}

struct DirectionDevicesData {
    let sources: [DirectionDeviceSource]?
    let streams: [DirectionHealthStream]
    let sourceStatus: String?
    let lastSync: String?
    let syncHeadline: String
    let allSynced: Bool
    let syncing: Bool
    let canSync: Bool
    let syncError: String?
    let syncDetails: String?
    let sync: () async -> Void
    let addDevice: (() -> AnyView)?
    let openHealth: () -> Void
}
