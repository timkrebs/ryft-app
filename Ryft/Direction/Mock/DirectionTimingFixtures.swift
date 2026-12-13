#if DEBUG
import Foundation

enum DirectionTimingFixtures {
    // All thirteen loading frames, then 144:3306's first countdown value.
    private static let loadMilliseconds = 1600
    static let loadDuration = Duration.milliseconds(loadMilliseconds)
    static let loadSeconds = TimeInterval(loadMilliseconds) / 1000
    static let busySeconds = 30
}
#endif
