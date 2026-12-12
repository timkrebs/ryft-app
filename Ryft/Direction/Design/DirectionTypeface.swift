// The Direction prototype's typeface switch (slice 1, D-L16): the system face or the bundled Inter 18 pt optical
// faces. The controls sheet changes it; every Direction text style reads it from the environment.
#if DEBUG
import SwiftUI

enum DirectionTypeface: String, CaseIterable {
    case system
    case inter
}

private struct DirectionTypefaceKey: EnvironmentKey {
    static let defaultValue: DirectionTypeface = .system
}

extension EnvironmentValues {
    /// The face every `directionText(_:)` uses. Default `.system`.
    var directionTypeface: DirectionTypeface {
        get { self[DirectionTypefaceKey.self] }
        set { self[DirectionTypefaceKey.self] = newValue }
    }
}
#endif
