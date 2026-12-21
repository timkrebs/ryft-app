// Debug launch argument parsing for the Direction flag and fixture mode.
#if DEBUG
import Foundation

enum DirectionSwitch {
    /// The branch default: on. The owner prompt (docs/work/2026-12-12-direction-ui/owner-prompt.md → "Entry: how it runs
    /// on the iPhone") asks that a launch from the Home Screen opens Direction until it is switched off.
    static let branchDefault = true

    /// The override for one launch: `-RyftDirection 1|0` (also YES/NO and true/false).
    static let overrideArgument = "-RyftDirection"
    /// Every prototype launch argument starts with this: `-DirectionScenario`, `-DirectionStart`.
    static let argumentPrefix = "-Direction"

    /// Debug precedence: `-RyftDirection`, then `local` (`-RyftFlagsOff` / `-RyftFlags`), then the harness (a Direction
    /// argument: on; any other argument: off), and only then `saved`, the Developer flags override in `UserDefaults`.
    /// So a launch with arguments is decided by its arguments alone, and an override saved by one launch never carries
    /// into a UI test's next launch; an argument-less launch (the Home Screen, Xcode's Run) still reads it. A
    /// `-flags.overrides <dict>` launch argument lands in `saved` too, so for `app.design_direction` it loses to the
    /// harness: use `-RyftDirection` or `-RyftFlags` instead.
    /// The full argument vector includes the executable at index zero.
    static func launchValue(arguments: [String], local: Bool?, saved: Bool? = nil) -> Bool? {
        let launch = appArguments(arguments.dropFirst())
        if let index = launch.firstIndex(of: overrideArgument), index + 1 < launch.count,
           let value = boolValue(launch[index + 1]) {
            return value
        }
        if let local { return local }
        if launch.contains(where: { $0.hasPrefix(argumentPrefix) }) { return true }
        if otherArgumentCount(launch) > 0 { return false }
        return saved
    }

    static func requestsFixtures(_ arguments: [String]) -> Bool {
        let launch = appArguments(arguments.dropFirst())
        return launch.contains(DirectionLaunchOptions.scenarioArgument) || launch.contains(DirectionLaunchOptions.startArgument)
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
