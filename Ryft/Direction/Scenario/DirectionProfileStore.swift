// The Debug prototype's profile preferences, in memory, and its app icon picker. A producer: Profile gets the values
// and a binding through `input(_:)`, never this store.
#if DEBUG
import Observation
import SwiftUI

@MainActor @Observable
final class DirectionProfileStore {
    var settings = DirectionProfileFixtures.preferences
    let appIcons: DirectionAppIconPicker

    init(iconClient: (any DirectionAppIconClient)? = nil) {
        appIcons = DirectionAppIconPicker(client: iconClient ?? DirectionMemoryAppIcons())
    }

    /// What Profile gets: the values, a binding to these preferences and the icon picker.
    func input(_ data: DirectionProfileData = DirectionProfileFixtures.data) -> DirectionProfileInput {
        DirectionProfileInput(data: data, preferences: Binding(get: { self.settings }, set: { self.settings = $0 }), appIcons: appIcons)
    }
}

/// Each preview or hosted root keeps its own selection.
final class DirectionMemoryAppIcons: DirectionAppIconClient {
    let supportsAlternates = true
    private(set) var activeName: String?

    func request(_ name: String?) async throws { activeName = name }
}
#endif
