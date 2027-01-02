import SwiftUI

/// The management read can confirm a new link before the next sync snapshot.
struct DirectionGarminWaitingKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct DirectionDeviceSource {
    let name: String
    let origin: String
    let lastSeen: Date
    let samples: Int?
    let icon: DirectionIcon

    init(name: String, origin: String, lastSeen: Date, samples: Int?, icon: DirectionIcon = .watch) {
        self.name = name
        self.origin = origin
        self.lastSeen = lastSeen
        self.samples = samples
        self.icon = icon
    }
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
    /// The direct provider's rows for the Sources card, drawn by the adapter that owns the connection; the argument is
    /// whether the area is Coming soon. Nil where no account can hold a connection: the page keeps its Coming soon row.
    let directConnection: ((Bool) -> AnyView)?
    let openHealth: () -> Void
    var healthPaused = false
    var connectHealth: (() async -> Bool)?
}
