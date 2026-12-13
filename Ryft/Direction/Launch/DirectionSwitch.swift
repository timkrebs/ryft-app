// Whether this launch runs the Direction prototype or the current app (entry.md §2.2). A pure decision over the launch
// arguments and the prototype's stored setting; it never writes.
#if DEBUG
import Foundation

enum DirectionSwitch {
    /// The branch default: on. The owner prompt (docs/work/2026-12-12-direction-ui/owner-prompt.md → "Entry: how it runs
    /// on the iPhone") asks that a launch from the Home Screen opens the prototype until it is switched off.
    static let branchDefault = true

    /// The override for one launch: `-RyftDirection 1|0` (also YES/NO and true/false).
    static let overrideArgument = "-RyftDirection"
    /// Every prototype launch argument starts with this: `-DirectionScenario`, `-DirectionStart`, `-DirectionFont`.
    static let argumentPrefix = "-Direction"

    /// Decides from the top down:
    /// 1. `-RyftDirection 1|0` (YES/NO, true/false): that value. Any other value decides nothing here.
    /// 2. Any `-Direction…` argument: on.
    /// 3. Any remaining non-system argument: off. This is the harness rule (entry.md R7, decision O1): every UI test,
    ///    `scripts/screenshots.sh`, `ui-shots` and `-RyftScreen` capture passes arguments (`-demoMode YES`), and they must
    ///    keep the current app.
    /// 4. The stored `direction.prototype`, if present.
    /// 5. `branchDefault`.
    ///
    /// `arguments` is the whole argument vector as `ProcessInfo.processInfo.arguments` gives it: argv[0], the executable,
    /// first, and it is never read as an argument. A test passes an executable path first too.
    static func isOn(arguments: [String], defaults: DirectionDefaults) -> Bool {
        let launch = appArguments(arguments.dropFirst())
        if let index = launch.firstIndex(of: overrideArgument), index + 1 < launch.count,
           let value = boolValue(launch[index + 1]) {
            return value
        }
        if launch.contains(where: { $0.hasPrefix(argumentPrefix) }) {
            return true
        }
        if otherArgumentCount(launch) > 0 {
            return false
        }
        return defaults.bool(forKey: DirectionDefaults.prototypeKey) ?? branchDefault
    }

    /// `1`/`0`, `YES`/`NO`, `true`/`false` (any case); nil for anything else.
    static func boolValue(_ text: String) -> Bool? {
        switch text.lowercased() {
        case "1", "yes", "true": return true
        case "0", "no", "false": return false
        default: return nil
        }
    }

    /// Xcode and UIKit supply defaults as key/value pairs. Neither part participates in the launch decision.
    private static func appArguments(_ arguments: ArraySlice<String>) -> [String] {
        let systemKeys: Set<String> = ["-AppleLanguages", "-AppleLocale", "-AppleTextDirection", "-NSDoubleLocalizedStrings",
                                       "-NSShowNonLocalizedStrings", "-UIPreferredContentSizeCategoryName"]
        var result: [String] = []
        var iterator = arguments.makeIterator()
        while let argument = iterator.next() {
            if systemKeys.contains(argument) || argument.hasPrefix("-com.apple.") {
                _ = iterator.next()
            } else {
                result.append(argument)
            }
        }
        return result
    }

    /// The arguments that are neither a Direction argument nor the value that follows one.
    private static func otherArgumentCount(_ launch: [String]) -> Int {
        var count = 0
        var index = 0
        while index < launch.count {
            let argument = launch[index]
            if argument == overrideArgument || argument.hasPrefix(argumentPrefix) {
                index += 2
            } else {
                count += 1
                index += 1
            }
        }
        return count
    }
}
#endif
