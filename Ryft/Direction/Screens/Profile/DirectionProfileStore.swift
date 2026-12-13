#if DEBUG
import Observation

@MainActor @Observable
final class DirectionProfileStore {
    var settings = DirectionProfilePreferences()
}
#endif
