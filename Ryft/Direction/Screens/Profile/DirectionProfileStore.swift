#if DEBUG
import Observation

@MainActor @Observable
final class DirectionProfileStore {
    var settings = DirectionProfilePreferences()
    let appIcons: DirectionAppIconPicker

    init(iconClient: (any DirectionAppIconClient)? = nil) {
        appIcons = DirectionAppIconPicker(client: iconClient ?? DirectionMemoryAppIcons())
    }
}

/// Each preview or hosted root keeps its own selection.
final class DirectionMemoryAppIcons: DirectionAppIconClient {
    let supportsAlternates = true
    private(set) var activeName: String?

    func request(_ name: String?) async throws { activeName = name }
}
#endif
