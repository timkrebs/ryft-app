// The Direction prototype's logging (finding N2): one subsystem of its own, "<bundle id>.direction", so a console filtered
// to the app's subsystem never shows a prototype line. It logs no path, account ID or health value.
#if DEBUG
import Foundation
import os

enum DirectionLog {
    /// The bundle identifier with ".direction" appended.
    static let subsystem = "\(Bundle.main.bundleIdentifier ?? "app").direction"

    static func logger(_ category: String) -> Logger {
        Logger(subsystem: subsystem, category: category)
    }
}
#endif
