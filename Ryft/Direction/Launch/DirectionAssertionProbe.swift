// A probe for T9 (entry.md §1.7, finding B1): are Swift assertions evaluated in the app module as it was built? In the
// prototype, the Resume workout intent stops at `TrainStore`'s launch-order `assert`, which exists only when assertions
// are live. The build setting that decides is read from the project, but a git-ignored xcconfig could override it, so
// the test asks the compiled module itself. It reads nothing and writes nothing.
#if DEBUG
import Foundation

enum DirectionAssertionProbe {
    /// True when `assert` evaluates its condition in this module: Debug, without `-Ounchecked` or whole-module removal.
    static var assertionsAreLive: Bool {
        var live = false
        assert({ live = true; return true }())
        return live
    }
}
#endif
