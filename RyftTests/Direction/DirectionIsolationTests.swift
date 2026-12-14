#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// The rules of T4 (docs/work/2026-12-12-direction-ui/entry.md §3 → "What T4 checks in each file"): the prototype names nothing of
/// the app and nothing that causes a side effect. They are functions of a file's text (or of all the prototype's files, for the
/// write rule) and a `Context` of names collected from the app's sources, so the test can run them over the real files and over
/// planted snippets alike. "The app" is everything the Ryft target compiles: `Ryft/` and `Shared/`.
@MainActor
enum DirectionIsolationRules {
    /// What the rules compare a file against. Built from the sources, so it never goes stale; the control cases pass a small one.
    struct Context {
        /// Top-level types, enums, protocols and typealiases declared in the app's sources (`Ryft/` outside `Ryft/Direction/`, `Shared/`).
        var appTypes: Set<String>
        /// The top-level types the prototype declares itself: the only names that may shadow an app type (a nested type may not).
        var directionTypes: Set<String>
        /// Everything the prototype declares, at any depth: a member it declares itself is not a call of the app's extension.
        var declared: Set<String>
        /// The `Logger` categories the app uses (`api`, `sync`, `train`, `appattest`, `auth` …).
        var appCategories: Set<String>
        /// Members the app declares in an `extension` of an Apple type (`View`, `EnvironmentValues`, `Double` …), by name.
        var extensionMembers: Set<String>
    }

    /// A file of the prototype, for the rules that read all of them together.
    struct Source {
        let path: String
        let text: String
    }

    static let defaultsFile = "Ryft/Direction/Launch/DirectionDefaults.swift"
    static let iconFile = "Ryft/Direction/Screens/Profile/DirectionSystemAppIcons.swift"
    // Owner follow-up §2 permits exactly these two reads and this setter on the shared application.
    static let iconAdapter = """
    struct DirectionSystemAppIcons: DirectionAppIconClient {
        var supportsAlternates: Bool { UIApplication.shared.supportsAlternateIcons }
        var activeName: String? { UIApplication.shared.alternateIconName }

        func request(_ name: String?) async throws {
            try await UIApplication.shared.setAlternateIconName(name)
        }
    }
    """
    static let logFile = "Ryft/Direction/Launch/DirectionLog.swift"

    static let allowedImports: Set<String> = ["SwiftUI", "Foundation", "UIKit", "Charts", "Observation", "CoreGraphics", "CoreText", "os"]
    static let interFile = "Ryft/Direction/Design/DirectionInterVariable.swift"
    static let allowedCoreTextCalls: Set<String> = [
        "CTFontManagerRegisterFontsForURL", "CTFontManagerCreateFontDescriptorsFromURL",
        "CTFontDescriptorCreateCopyWithAttributes", "CTFontCreateWithFontDescriptor",
    ]
    /// The one allowlist entry of "no app extension member": pure display rounding, `Ryft/App/Rounding.swift` (check-rounding, O3).
    static let allowedExtensionMembers: Set<String> = ["served", "servedPrecision"]

    /// Frameworks the prototype must not import (the allowlist above is what is enforced; this is what the control cases plant).
    nonisolated static let bannedImports = [
        "HealthKit", "BackgroundTasks", "UserNotifications", "WidgetKit", "SwiftData", "StoreKit", "Security", "Network", "ActivityKit",
        "AppIntents", "AlarmKit", "DeviceCheck", "Supabase", "Auth", "PostHog", "Sentry", "CoreNFC", "AVFoundation",
        "AuthenticationServices",
    ]

    /// System APIs that cause a side effect, and the ways to reach the app or the system around the rules, never in code (comments
    /// and strings are blanked first). The label is what the failure names; entry.md §3 and the security review list them.
    static let banned: [(label: String, pattern: String)] = [
        // Networking, and ways to a URL without a session.
        ("URLSession", #"\bURLSession\b"#), ("URLRequest", #"\bURLRequest\b"#), ("URLProtocol", #"\bURLProtocol\b"#),
        ("AsyncImage", #"\bAsyncImage\b"#), ("NWPathMonitor", #"\bNWPathMonitor\b"#), ("contentsOf:", #"\bcontentsOf\s*:"#),
        ("URL(string", #"\bURL\s*\(\s*string\b"#),
        // System services.
        ("UNUserNotificationCenter", #"\bUNUserNotificationCenter\b"#), ("a UserNotifications type", #"\bUN[A-Z]\w*"#),
        ("registerForRemoteNotifications", #"\bregisterForRemoteNotifications\b"#), ("BGTaskScheduler", #"\bBGTaskScheduler\b"#),
        ("unregisterForRemoteNotifications", #"\bunregisterForRemoteNotifications\b"#),
        ("isRegisteredForRemoteNotifications", #"\bisRegisteredForRemoteNotifications\b"#),
        ("setMinimumBackgroundFetchInterval", #"\bsetMinimumBackgroundFetchInterval\b"#),
        ("WidgetCenter", #"\bWidgetCenter\b"#), ("HKHealthStore", #"\bHKHealthStore\b"#), ("SecItem", #"\bSecItem\w*"#),
        ("ModelContainer", #"\bModelContainer\b"#), ("UIPasteboard", #"\bUIPasteboard\b"#),
        ("UIApplication.shared", #"\bUIApplication\s*\.\s*shared\b"#), ("UIApplication", #"\bUIApplication\b"#),
        ("shortcutItems", #"\bshortcutItems\b"#), ("setAlternateIconName", #"\bsetAlternateIconName\b"#), (".open(", #"\.\s*open\s*\("#),
        ("openURL", #"\bopenURL\b"#), ("Link(", #"(?<![\w.])Link\s*\("#), ("ShareLink", #"\bShareLink\b"#),
        ("@SceneStorage", #"\bSceneStorage\b"#), ("@AppStorage", #"\bAppStorage\b"#),
        ("FileManager", #"\bFileManager\b"#), (".onOpenURL", #"\bonOpenURL\b"#), (".backgroundTask(", #"\.backgroundTask\s*\("#),
        ("Task.detached", #"\bTask\s*\.\s*detached\b"#), ("extension UIWindow", #"\bextension\s+UIWindow\b"#),
        // Defaults outside DirectionDefaults.
        ("UserDefaults(suiteName:", #"\bUserDefaults\s*\(\s*suiteName\b"#), ("suiteName", #"\bsuiteName\b"#),
        ("dictionaryRepresentation", #"\bdictionaryRepresentation\b"#), ("CFPreferences", #"\bCFPreferences\w*"#),
        ("removePersistentDomain", #"\bremovePersistentDomain\b"#), ("setPersistentDomain", #"\bsetPersistentDomain\b"#),
        // SF Symbols.
        ("Image(systemName:", #"\bImage\s*\(\s*systemName\s*:"#), ("UIImage(systemName:", #"\bUIImage\s*\(\s*systemName\s*:"#),
        ("systemImage:", #"\bsystemImage\s*:"#),
        // Logging outside DirectionLog.
        ("print(", #"(?<![\w.])print\s*\("#), ("debugPrint(", #"(?<![\w.])debugPrint\s*\("#),
        ("NSLog(", #"\bNSLog\s*\("#), ("os_log", #"\bos_log\b"#), ("os_signpost", #"\bos_signpost\b"#),
        ("OSSignposter", #"\bOSSignposter\b"#), ("OSLogStore", #"\bOSLogStore\b"#),
        // The app by its module name: `Ryft.TrainStore.shared` and `typealias S = Ryft.Settings` pass the app-type rule, which skips
        // a name after a dot.
        ("the module name Ryft.", #"\bRyft\s*\."#),
        // Looking a type or a method up by name at run time.
        ("NSClassFromString", #"\bNSClassFromString\b"#), ("NSSelectorFromString", #"\bNSSelectorFromString\b"#),
        ("perform(", #"(?<![\w])perform\s*\("#), ("objc_", #"\bobjc_\w*"#), ("dlsym", #"\bdlsym\b"#),
        ("@_silgen_name", #"@_silgen_name\b"#), ("_typeByName", #"\b_typeByName\b"#),
    ]

    /// The names of lifecycle methods and builders the system calls on its own: a write there is not a user's action.
    static let lifecycleNames: Set<String> = [
        "viewDidLoad", "viewWillAppear", "viewDidAppear", "viewDidLayoutSubviews", "makeUIViewController", "updateUIViewController",
        "makeUIView", "updateUIView", "makeCoordinator", "applicationDidBecomeActive", "sceneDidBecomeActive",
    ]

    // MARK: per file

    static func violations(path: String, text: String, context: Context) throws -> [String] {
        let bare = DirectionSources.bare(text)
        let code = NocturneGateComponentsTests.code(text)
        var found: [String] = []
        func add(_ what: String) { found.append("\(path): \(what)") }

        // Imports: only these modules (`os` for Logger only, below).
        for module in try DirectionSources.captures(
            #"(?m)^\s*(?:@\w+(?:\([^)]*\))?\s+)*import\s+(?:(?:struct|class|enum|protocol|typealias|func|var|let)\s+)?(\w+)"#, in: bare)
            where !allowedImports.contains(module) {
            add("imports \(module)")
        }

        for call in try DirectionSources.captures(#"\b(CT[A-Z]\w*)\s*\("#, in: bare)
            where path != interFile || !allowedCoreTextCalls.contains(call) {
            add("uses \(call) outside the Inter font allowlist")
        }

        var outsideIconAdapter = bare
        if path == iconFile, let allowed = bare.range(of: iconAdapter) {
            outsideIconAdapter.removeSubrange(allowed)
        }
        for (label, pattern) in banned {
            let code = ["UIApplication", "UIApplication.shared", "setAlternateIconName"].contains(label) ? outsideIconAdapter : bare
            if try DirectionSources.contains(pattern, in: code) { add("uses \(label)") }
        }
        if try DirectionSources.contains(#"group\.dev\.timkrebs\.ryft"#, in: code) { add("names the App Group ID (group.dev.timkrebs.ryft)") }
        // A URL spelled out: a request needs no URLSession in the prototype's own text to leave through another door.
        if try DirectionSources.contains(#""https?://"#, in: code) { add("has a URL literal (https://…): nothing in the prototype may name an address") }

        // UserDefaults: one file only; its keys are literals that start with `direction.`; nobody else builds a store.
        let namesDefaults = try DirectionSources.contains(#"\bUserDefaults\b"#, in: bare)
        if namesDefaults, path != defaultsFile { add("names UserDefaults (only \(defaultsFile) may)") }
        if path != defaultsFile, try DirectionSources.contains(#"\bDirectionDefaults\s*\(\s*store\s*:"#, in: bare) {
            add("builds DirectionDefaults(store:) itself (only DirectionDefaults.swift may; use .standard)")
        }
        if path == defaultsFile {
            for key in try DirectionSources.captures(#""([a-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9_-]+)+)""#, in: code)
                where !key.hasPrefix("direction.") {
                add("stores a key that is not `direction.`-prefixed: \(key)")
            }
            for key in try DirectionSources.captures(#"forKey\s*:\s*"([^"]*)""#, in: code) where !key.hasPrefix("direction.") {
                add("writes a key that is not `direction.`-prefixed: \(key)")
            }
        }

        found += try logging(path: path, code: code, bare: bare, context: context)

        // `#selector` only for a method this file declares.
        for name in try DirectionSources.captures(#"#selector\(\s*(?:getter:|setter:)?\s*(?:\w+\.)*(\w+)\s*\)"#, in: bare)
            where try !DirectionSources.contains(#"\bfunc\s+"# + name + #"\b"#, in: bare) {
            add("uses #selector(\(name)) for a method this file doesn't declare")
        }

        // No app type, no `\.appEnvironment`. Only the prototype's own top-level types may share a name with an app type.
        let capitalised = Set(try DirectionSources.captures(#"(?<![\w.])[A-Z]\w*"#, group: 0, in: bare))
        for type in capitalised.intersection(context.appTypes).subtracting(context.directionTypes).sorted() { add("names the app type \(type)") }
        if try DirectionSources.contains(#"\bappEnvironment\b"#, in: bare) { add("reads \\.appEnvironment, whose default is AppEnvironment.live") }

        // No app extension member (`.presentedRoot()`, `.ryftTab()`, `.toggleStyle(.ryft)` …), but the two rounding helpers.
        let members = Set(try DirectionSources.captures(#"\.\s*([A-Za-z_]\w*)"#, in: bare))
        let reached = members.intersection(context.extensionMembers).subtracting(allowedExtensionMembers).subtracting(context.declared)
        for member in reached.sorted() { add("calls the app extension member .\(member)") }
        return found
    }

    /// Logging (finding N2): every logger comes from `DirectionLog.logger("<literal>")`, under the one subsystem, with no public
    /// privacy and no interpolation.
    private static func logging(path: String, code: String, bare: String, context: Context) throws -> [String] {
        var found: [String] = []
        func add(_ what: String) { found.append("\(path): \(what)") }
        let building = #"\bLogger\s*(?:\.\s*init)?\s*\("#
        let loggerCount = try DirectionSources.matches(building, in: code).count
        if path != logFile {
            if loggerCount > 0 { add("builds a Logger itself: use DirectionLog.logger(\"<category>\")") }
        } else {
            let subsystems = try DirectionSources.captures(building + #"\s*subsystem\s*:\s*([^,)]+?)\s*[,)]"#, in: code)
            if loggerCount != subsystems.count { add("builds a Logger without `subsystem:` as its first argument") }
            for subsystem in subsystems where !["DirectionLog.subsystem", "subsystem", "Self.subsystem"].contains(subsystem) {
                add("logs under the subsystem \(subsystem), not DirectionLog.subsystem")
            }
        }
        for literal in try DirectionSources.captures(#""(dev\.timkrebs\.ryft(?!\.direction")[^"]*)""#, in: code) {
            add("names the app's logging subsystem “\(literal)”")
        }
        let calls = try DirectionSources.matches(#"DirectionLog\s*\.\s*logger\s*\("#, in: code).count
        let literalCalls = try DirectionSources.matches(#"DirectionLog\s*\.\s*logger\s*\(\s*"[A-Za-z0-9_.-]+"\s*\)"#, in: code).count
        if calls != literalCalls { add("DirectionLog.logger(…) needs a plain string literal as its category") }
        let categories = try DirectionSources.captures(#"\bcategory\s*:\s*"([^"]+)""#, in: code)
            + DirectionSources.captures(#"DirectionLog\.logger\(\s*"([^"]+)""#, in: code)
        for category in categories where context.appCategories.contains(category) {
            add("uses the app's logging category “\(category)”")
        }
        // In the text with its strings: a privacy option and an interpolation are inside a string literal.
        if try DirectionSources.contains(#"\bprivacy\s*:\s*\.\s*public\b"#, in: code) {
            add("uses privacy: .public: a logged value would be readable on the device")
        }
        if try DirectionSources.contains(#"\.(?:debug|info|notice|warning|error|fault|critical|trace|log)\s*\(\s*"[^"\n]*\\\("#, in: code) {
            add("logs an interpolated message: a log line carries no value")
        }
        return found
    }

    // MARK: all files together: who may write the defaults

    /// "Only a user's action writes" as an allowlist (findings S3, S4). The writers are the functions whose body writes the defaults
    /// (found from `DirectionDefaults.swift`, then every function that calls one outside a button's action, until nothing new is
    /// found). Every call of a writer must lie inside a `Button`'s action, or inside the body of another function, which then is a
    /// writer itself. A call anywhere else (an `init`, a property initialiser, `onAppear`, `.task`, `.onChange`, a `body`, a
    /// `didSet`) is a failure, and so is a lifecycle method that turns out to be a writer.
    static func writeViolations(_ sources: [Source]) throws -> [String] {
        struct Parsed {
            let source: Source
            let bare: String
            let buttons: [NSRange]
            let functions: [(name: String, range: NSRange)]
        }
        var parsed: [Parsed] = []
        for source in sources {
            let functions = try DirectionSources.slices(in: source.text, startingAt: #"\bfunc\s+\w+"#).compactMap { slice in
                try DirectionSources.captures(#"\bfunc\s+(\w+)"#, in: slice.bare).first.map { (name: $0, range: slice.range) }
            }
            parsed.append(Parsed(source: source, bare: DirectionSources.bare(source.text), buttons: try buttonActions(in: source.text),
                                 functions: functions))
        }

        // The primitives: the functions of DirectionDefaults.swift that call the store's write API.
        var writers: Set<String> = []
        for file in parsed where file.source.path == defaultsFile {
            for slice in try DirectionSources.slices(in: file.source.text, startingAt: #"\bfunc\s+\w+"#)
                where try DirectionSources.contains(#"\.\s*(?:set|removeObject|setValue|register)\s*\("#, in: slice.bare) {
                writers.formUnion(try DirectionSources.captures(#"\bfunc\s+(\w+)"#, in: slice.bare).prefix(1))
            }
        }
        if writers.isEmpty { return ["\(defaultsFile): no function that writes the store was found, so the write rule has nothing to hold"] }

        func calls(of name: String, in file: Parsed) throws -> [Int] {
            let ns = file.bare as NSString
            return try DirectionSources.matches(#"(?<![\w])"# + name + #"\s*\("#, in: file.bare).compactMap { match in
                let before = ns.substring(to: match.range.location).trimmingCharacters(in: .whitespacesAndNewlines)
                return before.hasSuffix("func") ? nil : match.range.location
            }
        }
        func inButton(_ offset: Int, _ file: Parsed) -> Bool { file.buttons.contains { NSLocationInRange(offset, $0) } }
        func innermost(_ offset: Int, _ file: Parsed) -> String? {
            file.functions.filter { NSLocationInRange(offset, $0.range) }.min { $0.range.length < $1.range.length }?.name
        }

        var changed = true
        while changed {
            changed = false
            for file in parsed {
                for name in writers.sorted() {
                    for offset in try calls(of: name, in: file) where !inButton(offset, file) {
                        if let function = innermost(offset, file), !writers.contains(function) {
                            writers.insert(function)
                            changed = true
                        }
                    }
                }
            }
        }

        var found: [String] = []
        for file in parsed {
            for name in writers.sorted() {
                for offset in try calls(of: name, in: file) where !inButton(offset, file) && innermost(offset, file) == nil {
                    let line = DirectionSources.line(ofOffset: offset, in: file.bare) + 1
                    found.append("\(file.source.path):\(line): \(name)(…) writes the defaults outside a Button action and outside a function "
                        + "(an init, a property initialiser, a closure of the view's body, an observer): only a user's action may write")
                }
            }
        }
        for name in writers.intersection(lifecycleNames).sorted() {
            found.append("\(name) writes the defaults, and the system calls it on its own: only a user's action may write")
        }
        return found
    }

    /// The action closures of SwiftUI buttons and the DirectionPrimaryButton that finishes onboarding.
    /// Both trailing actions and explicit action arguments count. Label closures are evaluated during rendering.
    static func buttonActions(in text: String) throws -> [NSRange] {
        let bare = DirectionSources.bare(text)
        let units = Array(bare.utf16)
        func closing(_ from: Int, _ open: UInt16, _ close: UInt16) -> Int? {
            var depth = 0
            var index = from
            while index < units.count {
                if units[index] == open { depth += 1 } else if units[index] == close {
                    depth -= 1
                    if depth == 0 { return index }
                }
                index += 1
            }
            return nil
        }
        var ranges: [NSRange] = []
        for match in try DirectionSources.matches(#"\b(?:Button|DirectionPrimaryButton)\b"#, in: bare) {
            var index = match.range.location + match.range.length
            func skipSpace() {
                while index < units.count, units[index] == 0x20 || units[index] == 0x0A || units[index] == 0x09 { index += 1 }
            }
            skipSpace()
            var action: NSRange?
            var labelled = false
            if index < units.count, units[index] == 0x28, let close = closing(index, 0x28, 0x29) {
                let arguments = String(decoding: units[(index + 1)..<close], as: UTF16.self)
                if let label = try DirectionSources.regex(#"\baction\s*:\s*\{"#)
                    .firstMatch(in: arguments, range: NSRange(location: 0, length: (arguments as NSString).length)) {
                    let brace = index + 1 + label.range.location + label.range.length - 1
                    if let end = closing(brace, 0x7B, 0x7D) { action = NSRange(location: brace, length: end - brace + 1) }
                    labelled = true
                }
                index = close + 1
                skipSpace()
            }
            if !labelled, index < units.count, units[index] == 0x7B, let end = closing(index, 0x7B, 0x7D) {
                action = NSRange(location: index, length: end - index + 1)
            }
            if let action { ranges.append(action) }
        }
        return ranges
    }
}

/// T4 (entry.md §3, §4): every Swift file under `Ryft/Direction/` stays out of the app and out of side effects. The proof that the
/// prototype never builds the app rests on this, T2 and T9 (the compiler does not enforce it: R4).
@MainActor
@Suite("T4: the prototype is isolated from the app")
struct DirectionIsolationTests {
    // MARK: the real sources

    /// Built from the sources once per test process.
    private static var cachedContext: DirectionIsolationRules.Context?

    static func context() throws -> DirectionIsolationRules.Context {
        if let cachedContext { return cachedContext }
        let appFiles = try DirectionSources.app()
        var appTypes: Set<String> = []
        var categories: Set<String> = []
        var members: Set<String> = []
        for file in appFiles {
            let bare = file.bare
            appTypes.formUnion(try DirectionSources.topLevelTypeNames(in: bare))
            categories.formUnion(try DirectionSources.captures(#"\bcategory\s*:\s*"([^"]+)""#, in: file.text))
        }
        for file in appFiles {
            members.formUnion(try extensionMembers(of: file, appTypes: appTypes))
        }
        let directionFiles = try DirectionSources.direction()
        let declared = try Set(directionFiles.flatMap { try DirectionSources.declaredNames(in: $0.bare) })
        let directionTypes = try Set(directionFiles.flatMap { try DirectionSources.topLevelTypeNames(in: $0.bare) })
        let context = DirectionIsolationRules.Context(appTypes: appTypes, directionTypes: directionTypes, declared: declared,
                                                      appCategories: categories, extensionMembers: members)
        cachedContext = context
        return context
    }

    /// The names of the members an app file declares in an `extension` of an Apple type (not of an app type, whose members only the
    /// app's own types reach; not a `private` one).
    static func extensionMembers(of file: DirectionSources.File, appTypes: Set<String>) throws -> Set<String> {
        let header = #"(?m)^[ \t]*(?:(?:public|internal|private|fileprivate|@\w+(?:\([^)]*\))?)[ \t]+)*extension\s+([\w.]+)"#
        var found: Set<String> = []
        for slice in try DirectionSources.slices(in: file.text, startingAt: header) {
            let headerLine = slice.bare.components(separatedBy: "\n").first ?? ""
            if headerLine.contains("private ") || headerLine.contains("fileprivate ") { continue }
            let target = try DirectionSources.captures(header, in: slice.bare).first ?? ""
            if appTypes.contains(String(target.split(separator: ".").first ?? "")) { continue }
            found.formUnion(try membersAtTopLevel(of: slice.bare))
        }
        return found
    }

    /// `func`, `var` and `let` names declared one brace deep in an extension's text (header line included), not `private` ones.
    static func membersAtTopLevel(of extensionText: String) throws -> [String] {
        var names: [String] = []
        var depth = 0
        for line in extensionText.components(separatedBy: "\n") {
            if depth == 1, !line.contains("private "), !line.contains("fileprivate ") {
                let pattern = #"^\s*(?:(?:public|internal|static|class|final|mutating|nonisolated|override|@\w+(?:\([^)]*\))?)\s+)*(?:func|var|let)\s+(\w+)"#
                names += try DirectionSources.captures(pattern, in: line)
            }
            depth += line.filter { $0 == "{" }.count - line.filter { $0 == "}" }.count
        }
        return names
    }

    @Test("Every Swift file under Ryft/Direction/ passes every rule of T4")
    func everyFileIsIsolated() throws {
        let files = try DirectionSources.direction()
        #expect(files.count >= 10, "only \(files.count) Direction sources found")
        let context = try Self.context()
        let found = try files.flatMap {
            try DirectionIsolationRules.violations(path: $0.path, text: $0.text, context: context)
        }
        #expect(found.isEmpty, "\(found.count) violations:\n\(found.joined(separator: "\n"))")
    }

    @Test("Only a user's action writes the defaults: every call of a writer is inside a Button action")
    func onlyUserActionsWrite() throws {
        let sources = try DirectionSources.direction().map { DirectionIsolationRules.Source(path: $0.path, text: $0.text) }
        let found = try DirectionIsolationRules.writeViolations(sources)
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    @Test("The context the rules compare against is built from the app's sources, Ryft/ and Shared/, and is not empty")
    func theContextIsReal() throws {
        let context = try Self.context()
        #expect(try DirectionSources.appFolders().sorted() == ["Ryft", "Shared"], "the Ryft target's synchronized folders changed")
        #expect(context.appTypes.count > 300, "only \(context.appTypes.count) app types found")
        let known = ["AppEnvironment", "Settings", "AuthService", "APIClient", "SyncService", "TrainStore", "Repository", "HealthKitManager",
                     "FlagStore", "Analytics", "CrashReporting", "Theme", "MockData", "Signposts", "RootView", "ReadinessSnapshot"]
        #expect(Set(known).isSubset(of: context.appTypes), "missing: \(Set(known).subtracting(context.appTypes).sorted())")
        #expect(!context.appTypes.contains(where: { $0.hasPrefix("Direction") && $0 != "DirectionHostApp" && $0 != "DirectionNetworkTripwire" }),
                "the Direction folder was read as app")
        for category in ["api", "sync", "train", "appattest", "auth", "crash-reporting", "launch"] {
            #expect(context.appCategories.contains(category), "no app logger category “\(category)” found")
        }
        #expect(context.extensionMembers.isSuperset(of: ["served", "servedPrecision"]), "Rounding.swift's helpers were not found")
        #expect(context.extensionMembers.contains("presentedRoot"), "presentedRoot() was not found among the extension members")
        // `ReadinessSnapshot` is Shared/'s: with it an app type, its extension in Repository.swift adds no member to an Apple type.
        #expect(!context.extensionMembers.contains("clear"), "`clear` is read as an extension member again: is Shared/ scanned?")
        #expect(!context.extensionMembers.contains("load"), "`load` is read as an extension member: is Shared/ scanned?")
        #expect(context.directionTypes.contains("DirectionRoot"), "the prototype's own top-level types were not found")
    }

    /// T6 (`DirectionNoSideEffectsHostedTests`) leans on this for notifications: a fresh simulator's notification centre may not answer.
    @Test("Control: the app's notifier seam is an app type the rules catch, with the context built from the app's sources")
    func theNotifierSeamIsCaught() throws {
        let context = try Self.context()
        let seam: Set<String> = ["Notifier", "SystemNotifier", "MockNotifier"]
        #expect(seam.isSubset(of: context.appTypes), "missing: \(seam.subtracting(context.appTypes).sorted())")
        let found = try Self.problems("let n: any Notifier = MockNotifier()", context: context).joined(separator: "\n")
        #expect(found.contains("names the app type Notifier") && found.contains("names the app type MockNotifier"), "\(found)")
    }

    @Test("Control: the target's synchronized folders are read from project.pbxproj")
    func foldersAreRead() throws {
        let pbxproj = """
            34F14CF4308B4F6100BF7E45 /* Ryft */ = {
                isa = PBXNativeTarget;
                fileSystemSynchronizedGroups = (
                    344B522A3093E4B50016C2E6 /* Shared */,
                    34F14CF4308B4F6100BF7E45 /* Ryft */,
                );
                name = Ryft;
            };
            3 /* RyftWidgetsExtension */ = {
                fileSystemSynchronizedGroups = (
                    344B522A3093E4B50016C2E6 /* Shared */,
                    34FAE7C33086252800C9A7B8 /* RyftWidgets */,
                );
                name = RyftWidgetsExtension;
            };
            """
        #expect(try DirectionSources.synchronizedFolders(pbxproj: pbxproj, target: "Ryft") == ["Shared", "Ryft"])
        #expect(try DirectionSources.synchronizedFolders(pbxproj: pbxproj, target: "RyftWidgetsExtension") == ["Shared", "RyftWidgets"])
        #expect(try DirectionSources.synchronizedFolders(pbxproj: pbxproj, target: "Nothing").isEmpty)
    }

    @Test("UserDefaults is named in exactly one file under Ryft/Direction/: DirectionDefaults")
    func userDefaultsInOneFile() throws {
        let naming = try DirectionSources.direction().filter { try DirectionSources.contains(#"\bUserDefaults\b"#, in: $0.bare) }.map(\.path)
        #expect(naming == [DirectionIsolationRules.defaultsFile], "\(naming)")
    }

    @Test("DirectionLog.subsystem is `<bundle id>.direction`, never the app's own subsystem")
    func theSubsystemIsDirectionsOwn() throws {
        let log = try #require(try DirectionSources.direction().first { $0.path == DirectionIsolationRules.logFile },
                               "DirectionLog.swift is missing")
        #expect(log.text.contains("bundleIdentifier"), "the subsystem no longer starts from the bundle identifier")
        let subsystem = DirectionLog.subsystem
        #expect(subsystem.hasSuffix(".direction"), "\(subsystem)")
        #expect(subsystem != Bundle.main.bundleIdentifier, "it is the app's own subsystem: T8's console filter would show it")
        #expect(subsystem.hasPrefix(Bundle.main.bundleIdentifier ?? "app"), "\(subsystem)")
        _ = DirectionLog.logger("test")
    }

    // MARK: control cases: planted snippets

    private static let control = DirectionIsolationRules.Context(
        appTypes: ["AppEnvironment", "Settings", "AuthService", "TrainStore", "Theme", "Signposts", "AppAttestor", "ReadinessSnapshot"],
        directionTypes: ["DirectionTheme"], declared: ["DirectionTheme", "card"],
        appCategories: ["api", "sync", "train", "appattest", "auth", "crash-reporting", "launch"],
        extensionMembers: ["presentedRoot", "ryftTab", "ryft", "served", "servedPrecision", "card"])

    private nonisolated static let plantedPath = "Ryft/Direction/Root/Planted.swift"

    private static func wrapped(_ body: String) -> String {
        "// planted\n#if DEBUG\nimport SwiftUI\n\n\(body)\n#endif\n"
    }

    private static func problems(_ body: String, path: String = plantedPath, context: DirectionIsolationRules.Context? = nil) throws
        -> [String] {
        try DirectionIsolationRules.violations(path: path, text: wrapped(body), context: context ?? control)
    }

    struct Planted: Sendable, CustomTestStringConvertible {
        let label: String
        let snippet: String
        /// A fragment the failure must contain.
        let expected: String

        var testDescription: String { label }
    }

    /// Each forbidden form of entry.md §3 and of the security review, planted. The list also covers the SF Symbol forms.
    nonisolated static let forbidden: [Planted] = [
        Planted(label: "URLSession", snippet: "let s = URLSession.shared", expected: "uses URLSession"),
        Planted(label: "URLRequest", snippet: "var r = URLRequest(url: u)", expected: "uses URLRequest"),
        Planted(label: "URLProtocol", snippet: "final class P: URLProtocol {}", expected: "uses URLProtocol"),
        Planted(label: "AsyncImage", snippet: "AsyncImage(url: u)", expected: "uses AsyncImage"),
        Planted(label: "NWPathMonitor", snippet: "let m = NWPathMonitor()", expected: "uses NWPathMonitor"),
        Planted(label: "contents of a URL", snippet: "let d = try Data(contentsOf: u)", expected: "uses contentsOf:"),
        Planted(label: "a URL from a string", snippet: "let u = URL(string: s)", expected: "uses URL(string"),
        Planted(label: "an https literal", snippet: "let s = \"https://example.com/x\"", expected: "has a URL literal"),
        Planted(label: "an http literal", snippet: "let s = \"http://example.com\"", expected: "has a URL literal"),
        Planted(label: "UNUserNotificationCenter", snippet: "let c = UNUserNotificationCenter.current()", expected: "uses UNUserNotificationCenter"),
        Planted(label: "a notification request", snippet: "let r = UNNotificationRequest(identifier: i, content: c, trigger: nil)",
                expected: "uses a UserNotifications type"),
        Planted(label: "the notification centre by a typealias", snippet: "typealias C = UNUserNotificationCenter\nlet c = C.current()",
                expected: "uses UNUserNotificationCenter"),
        Planted(label: "registerForRemoteNotifications", snippet: "app.registerForRemoteNotifications()", expected: "uses registerForRemoteNotifications"),
        Planted(label: "BGTaskScheduler", snippet: "BGTaskScheduler.shared.cancelAllTaskRequests()", expected: "uses BGTaskScheduler"),
        Planted(label: "a background task submitted", snippet: "try BGTaskScheduler.shared.submit(r)", expected: "uses BGTaskScheduler"),
        Planted(label: "unregisterForRemoteNotifications", snippet: "app.unregisterForRemoteNotifications()",
                expected: "uses unregisterForRemoteNotifications"),
        Planted(label: "isRegisteredForRemoteNotifications", snippet: "let r = app.isRegisteredForRemoteNotifications",
                expected: "uses isRegisteredForRemoteNotifications"),
        Planted(label: "setMinimumBackgroundFetchInterval", snippet: "app.setMinimumBackgroundFetchInterval(60)",
                expected: "uses setMinimumBackgroundFetchInterval"),
        Planted(label: "WidgetCenter", snippet: "WidgetCenter.shared.reloadAllTimelines()", expected: "uses WidgetCenter"),
        Planted(label: "HKHealthStore", snippet: "let s = HKHealthStore()", expected: "uses HKHealthStore"),
        Planted(label: "SecItem", snippet: "_ = SecItemAdd(query, nil)", expected: "uses SecItem"),
        Planted(label: "ModelContainer", snippet: "let c = try ModelContainer(for: M.self)", expected: "uses ModelContainer"),
        Planted(label: "UIPasteboard", snippet: "UIPasteboard.general.string = text", expected: "uses UIPasteboard"),
        Planted(label: "UIApplication.shared", snippet: "UIApplication.shared.open(url)", expected: "uses UIApplication.shared"),
        Planted(label: "UIApplication by another route", snippet: "let a = UIApplication.self", expected: "uses UIApplication"),
        Planted(label: "shortcut items", snippet: "app.shortcutItems = []", expected: "uses shortcutItems"),
        Planted(label: "the alternate icon", snippet: "app.setAlternateIconName(nil)", expected: "uses setAlternateIconName"),
        Planted(label: "open", snippet: "app.open(url, options: [:])", expected: "uses .open("),
        Planted(label: "openURL", snippet: "@Environment(\\.openURL) private var openURL", expected: "uses openURL"),
        Planted(label: "Link(", snippet: "Link(destination: url) { Text(verbatim: \"x\") }", expected: "uses Link("),
        Planted(label: "ShareLink", snippet: "ShareLink(item: url)", expected: "uses ShareLink"),
        Planted(label: "@SceneStorage", snippet: "@SceneStorage(\"k\") private var x = 0", expected: "uses @SceneStorage"),
        Planted(label: "@AppStorage", snippet: "@AppStorage(\"k\") private var x = 0", expected: "uses @AppStorage"),
        Planted(label: "UserDefaults(suiteName:", snippet: "let d = UserDefaults(suiteName: \"x\")", expected: "uses UserDefaults(suiteName:"),
        Planted(label: "a suite by its parameter name", snippet: "let d = make(suiteName: \"x\")", expected: "uses suiteName"),
        Planted(label: "dictionaryRepresentation", snippet: "let all = store.dictionaryRepresentation()", expected: "uses dictionaryRepresentation"),
        Planted(label: "CFPreferences", snippet: "CFPreferencesCopyAppValue(k, a)", expected: "uses CFPreferences"),
        Planted(label: "removePersistentDomain", snippet: "d.removePersistentDomain(forName: n)", expected: "uses removePersistentDomain"),
        Planted(label: "setPersistentDomain", snippet: "d.setPersistentDomain([:], forName: n)", expected: "uses setPersistentDomain"),
        Planted(label: "a store built outside DirectionDefaults", snippet: "let d = DirectionDefaults(store: s)",
                expected: "builds DirectionDefaults(store:) itself"),
        Planted(label: "the App Group ID", snippet: "let g = \"group.dev.timkrebs.ryft\"", expected: "App Group ID"),
        Planted(label: "FileManager", snippet: "let f = FileManager.default", expected: "uses FileManager"),
        Planted(label: ".onOpenURL", snippet: "Color.clear.onOpenURL { _ in }", expected: "uses .onOpenURL"),
        Planted(label: ".backgroundTask(", snippet: "scene.backgroundTask(.appRefresh(\"x\")) {}", expected: "uses .backgroundTask("),
        Planted(label: "Task.detached", snippet: "Task.detached { }", expected: "uses Task.detached"),
        Planted(label: "extension UIWindow", snippet: "extension UIWindow { }", expected: "uses extension UIWindow"),
        Planted(label: "Image(systemName:", snippet: "Image(systemName: \"xmark\")", expected: "uses Image(systemName:"),
        Planted(label: "UIImage(systemName:", snippet: "let i = UIImage(systemName: \"xmark\")", expected: "uses UIImage(systemName:"),
        Planted(label: "Label with systemImage:", snippet: "Label(\"Close\", systemImage: \"xmark\")", expected: "uses systemImage:"),
        Planted(label: "Button with systemImage:", snippet: "Button(\"Add\", systemImage: \"plus\") {}", expected: "uses systemImage:"),
        Planted(label: "ContentUnavailableView with systemImage:", snippet: "ContentUnavailableView(\"x\", systemImage: \"tray\")",
                expected: "uses systemImage:"),
        Planted(label: "print(", snippet: "print(\"hello\")", expected: "uses print("),
        Planted(label: "NSLog(", snippet: "NSLog(\"hello\")", expected: "uses NSLog("),
        Planted(label: "an OSSignposter", snippet: "let s = OSSignposter()", expected: "uses OSSignposter"),
        Planted(label: "public privacy", snippet: "DirectionLog.logger(\"x\").info(\"a \\(b, privacy: .public)\")", expected: "uses privacy: .public"),
        Planted(label: "NSClassFromString", snippet: "let c = NSClassFromString(\"UIApplication\")", expected: "uses NSClassFromString"),
        Planted(label: "NSSelectorFromString", snippet: "let s = NSSelectorFromString(\"x\")", expected: "uses NSSelectorFromString"),
        Planted(label: "perform(", snippet: "obj.perform(sel)", expected: "uses perform("),
        Planted(label: "objc_", snippet: "let c = objc_getClass(\"x\")", expected: "uses objc_"),
        Planted(label: "dlsym", snippet: "let p = dlsym(h, \"x\")", expected: "uses dlsym"),
        Planted(label: "@_silgen_name", snippet: "@_silgen_name(\"x\") func f()", expected: "uses @_silgen_name"),
        Planted(label: "_typeByName", snippet: "let t = _typeByName(\"x\")", expected: "uses _typeByName"),
        Planted(label: "a selector of another type", snippet: "let s = #selector(Other.method)", expected: "uses #selector(method)"),
        Planted(label: "a selector of a method not in the file", snippet: "let s = #selector(missing)", expected: "uses #selector(missing)"),
        Planted(label: "UserDefaults in another file", snippet: "let d = UserDefaults.standard", expected: "names UserDefaults"),
        Planted(label: "a Logger of the app's subsystem", snippet: "let l = Logger(subsystem: \"dev.timkrebs.ryft\", category: \"x\")",
                expected: "builds a Logger itself"),
        Planted(label: "a Logger with the right subsystem, built outside DirectionLog",
                snippet: "let l = Logger(subsystem: DirectionLog.subsystem, category: \"root\")", expected: "builds a Logger itself"),
        Planted(label: "a Logger through init", snippet: "let l = Logger.init(subsystem: DirectionLog.subsystem, category: \"root\")",
                expected: "builds a Logger itself"),
        Planted(label: "a literal app subsystem", snippet: "let s = \"dev.timkrebs.ryft\"", expected: "names the app's logging subsystem"),
        Planted(label: "a Logger of another subsystem", snippet: "let l = Logger(subsystem: Bundle.main.bundleIdentifier ?? \"\", category: \"x\")",
                expected: "builds a Logger itself"),
        Planted(label: "an app category", snippet: "let l = DirectionLog.logger(\"sync\")", expected: "uses the app's logging category"),
        Planted(label: "an app category through DirectionLog", snippet: "let l = DirectionLog.logger(\"train\")",
                expected: "uses the app's logging category"),
        Planted(label: "a Logger without a subsystem", snippet: "let l = Logger(OSLog.default)", expected: "builds a Logger itself"),
        Planted(label: "a category that is not a literal", snippet: "let l = DirectionLog.logger(name)", expected: "needs a plain string literal"),
        Planted(label: "a category built from a string", snippet: "let l = DirectionLog.logger(\"a\" + b)", expected: "needs a plain string literal"),
        Planted(label: "an interpolated log line", snippet: "DirectionLog.logger(\"x\").notice(\"id \\(id)\")", expected: "interpolated message"),
        Planted(label: "an interpolated log line through a constant", snippet: "log.error(\"value \\(value)\")", expected: "interpolated message"),
        Planted(label: "an app type", snippet: "let e = AppEnvironment.live", expected: "names the app type AppEnvironment"),
        Planted(label: "an app singleton", snippet: "let t = TrainStore.shared", expected: "names the app type TrainStore"),
        Planted(label: "an app theme", snippet: "let c = Theme.ink", expected: "names the app type Theme"),
        Planted(label: "a Shared/ type", snippet: "ReadinessSnapshot.clear()", expected: "names the app type ReadinessSnapshot"),
        Planted(label: "a module-qualified app type", snippet: "let t = Ryft.TrainStore.shared", expected: "uses the module name Ryft."),
        Planted(label: "a module-qualified typealias", snippet: "typealias S = Ryft.Settings", expected: "uses the module name Ryft."),
        Planted(label: "the environment key path", snippet: "@Environment(\\.appEnvironment) private var env", expected: "appEnvironment"),
        Planted(label: "an app extension member", snippet: "Color.clear.presentedRoot()", expected: "app extension member .presentedRoot"),
        Planted(label: "an app toggle style", snippet: "Toggle(isOn: $on) { }.toggleStyle(.ryft)", expected: "app extension member .ryft"),
    ]

    @Test("Control: each forbidden form is caught", arguments: forbidden)
    func forbiddenFormsAreCaught(_ planted: Planted) throws {
        let found = try Self.problems(planted.snippet).joined(separator: "\n")
        let seen = found.isEmpty ? "nothing" : found
        #expect(found.contains(planted.expected), "“\(planted.snippet)” was not caught as “\(planted.expected)”: \(seen)")
    }

    @Test("Control: a nested type named like an app type does not hide the app type; only a top-level type of the prototype's may")
    func shadowingNeedsATopLevelType() throws {
        let nested = DirectionIsolationRules.Context(appTypes: ["TrainStore"], directionTypes: ["DirectionX"], declared: ["DirectionX", "TrainStore"],
                                                     appCategories: [], extensionMembers: [])
        let found = try Self.problems("struct DirectionX { struct TrainStore {} }\nlet t = TrainStore.shared", context: nested)
        #expect(found.contains { $0.contains("names the app type TrainStore") }, "\(found)")
        let top = DirectionIsolationRules.Context(appTypes: ["Card"], directionTypes: ["Card"], declared: ["Card"], appCategories: [],
                                                  extensionMembers: [])
        #expect(try Self.problems("struct Card {}\nlet c = Card()", context: top).isEmpty)
    }

    @Test("Control: each banned import is caught, each allowed one passes", arguments: DirectionIsolationRules.bannedImports)
    func bannedImportsAreCaught(_ module: String) throws {
        let banned = try DirectionIsolationRules.violations(path: "Ryft/Direction/Root/Planted.swift",
                                                            text: "#if DEBUG\nimport \(module)\n#endif\n", context: Self.control)
        #expect(banned.contains { $0.contains("imports \(module)") }, "import \(module) was not caught: \(banned)")
    }

    @Test("Control: allowed imports pass; a testable or scoped import of a banned module is caught")
    func importsAreChecked() throws {
        for module in DirectionIsolationRules.allowedImports.sorted() {
            let found = try DirectionIsolationRules.violations(path: "Ryft/Direction/Root/Planted.swift",
                                                               text: "#if DEBUG\nimport \(module)\n#endif\n", context: Self.control)
            #expect(found.isEmpty, "import \(module): \(found)")
        }
        let scoped = try DirectionIsolationRules.violations(path: "Ryft/Direction/Root/Planted.swift",
                                                            text: "#if DEBUG\nimport struct HealthKit.HKQuantity\n#endif\n", context: Self.control)
        #expect(scoped.contains { $0.contains("imports HealthKit") }, "\(scoped)")
        let testable = try DirectionIsolationRules.violations(path: "Ryft/Direction/Root/Planted.swift",
                                                              text: "#if DEBUG\n@testable import Ryft\n#endif\n", context: Self.control)
        #expect(testable.contains { $0.contains("imports Ryft") }, "\(testable)")
    }

    /// The forms the prototype is meant to use, and forms that only look banned. None may be caught.
    nonisolated static let allowed: [Planted] = [
        Planted(label: "an icon from the prototype's own set", snippet: "DirectionIconView(.x)", expected: ""),
        Planted(label: "an icon image", snippet: "let i = DirectionIcon.x", expected: ""),
        Planted(label: "an image from the prototype's own catalog", snippet: "Image(\"direction-figure\")", expected: ""),
        Planted(label: "a banned call in a comment", snippet: "// Image(systemName: \"x\") and URLSession.shared and print(x)", expected: ""),
        Planted(label: "a banned call in a doc comment", snippet: "/// Label(\"Close\", systemImage: \"xmark\")\nlet x = 1", expected: ""),
        Planted(label: "a URL in a comment", snippet: "// see https://example.com/x\nlet x = 1", expected: ""),
        Planted(label: "systemImage in a string", snippet: "let s = \"systemImage: x, UIApplication.shared\"", expected: ""),
        Planted(label: "print( in a verbatim text", snippet: "Text(verbatim: \"print(x) FileManager\")", expected: ""),
        Planted(label: "NavigationLink is not Link(", snippet: "NavigationLink(\"x\") { Color.clear }", expected: ""),
        Planted(label: "a Direction name that contains a banned word", snippet: "let r = DirectionURLSessionFree()", expected: ""),
        Planted(label: "the logger helper", snippet: "DirectionLog.logger(\"controls\").info(\"reset\")", expected: ""),
        Planted(label: "a log line without a value", snippet: "DirectionLog.logger(\"root\").notice(\"The switch reads off\")", expected: ""),
        Planted(label: "a subsystem literal that ends in .direction", snippet: "let s = \"dev.timkrebs.ryft.direction\"", expected: ""),
        Planted(label: "the served rounding helpers", snippet: "let t = 7.4.formatted(.number.served(digits: 1).grouping(.never))",
                expected: ""),
        Planted(label: "servedPrecision", snippet: "let t = 7.4.formatted(.number.servedPrecision(.fractionLength(1)))", expected: ""),
        Planted(label: "a Direction member that shares an app extension's name", snippet: "let r = DirectionRadius.card", expected: ""),
        Planted(label: "a system name the app's Shared types also declare", snippet: "view.backgroundColor = .clear", expected: ""),
        Planted(label: "a system API the prototype may use",
                snippet: "NotificationCenter.default.addObserver(self, selector: s, name: n, object: nil)", expected: ""),
        Planted(label: "a selector of a method this file declares",
                snippet: "final class V { func hide() {}\n func f() { let s = #selector(hide) } }", expected: ""),
        Planted(label: "the shake responder's UIKit",
                snippet: "final class V: UIViewController { override var canBecomeFirstResponder: Bool { true } }", expected: ""),
        Planted(label: "exit for Close now", snippet: "Button { exit(0) } label: { Text(verbatim: \"Close now\") }", expected: ""),
        Planted(label: "reading defaults in an init",
                snippet: "struct S { init(defaults: DirectionDefaults) { _ = defaults.bool(forKey: DirectionDefaults.onboardedKey) } }",
                expected: ""),
        Planted(label: "the standard defaults", snippet: "let d: DirectionDefaults = .standard", expected: ""),
    ]

    @Test("Only the app window initializer uses the system icon adapter")
    func systemIconsAtAppEntry() throws {
        let adapter = "DirectionSystemAppIcons"
        let users = try DirectionSources.direction().filter { $0.path != DirectionIsolationRules.iconFile && $0.bare.contains(adapter) }
        let root = try #require(users.first)
        try #require(users.map(\.path) == ["Ryft/Direction/Root/DirectionRoot.swift"])
        let entry = try #require(try DirectionSources.slice(in: root.text, startingAt: #"\binit\(\)"#))
        #expect(entry.bare.contains(adapter))
        #expect(root.bare.components(separatedBy: adapter).count == 2)
    }

    @Test("The app-icon exception is limited to the exact UIKit adapter in its own file")
    func appIconException() throws {
        let adapter = DirectionIsolationRules.iconAdapter
        let path = DirectionIsolationRules.iconFile
        @MainActor func problems(_ source: String, in file: String) throws -> [String] {
            try DirectionIsolationRules.violations(path: file, text: Self.wrapped(source), context: Self.control)
        }
        #expect(try problems(adapter, in: path).isEmpty)
        #expect(try problems(adapter, in: Self.plantedPath).contains { $0.contains("uses setAlternateIconName") })
        for (extra, expected) in [("UIApplication.shared.alternateIconName", "uses UIApplication.shared"),
                                  ("app.setAlternateIconName(nil)", "uses setAlternateIconName"),
                                  ("UIApplication.shared.open(url)", "uses .open("), ("URLSession.shared", "uses URLSession")] {
            #expect(try problems(adapter + "\n" + extra, in: path).contains { $0.contains(expected) })
        }
        let changed = adapter.replacingOccurrences(of: "shared.alternateIconName", with: "shared.shortcutItems")
        #expect(try problems(changed, in: path).contains { $0.contains("uses shortcutItems") })
    }

    @Test("Control: the allowed forms pass", arguments: allowed)
    func allowedFormsPass(_ planted: Planted) throws {
        let found = try Self.problems(planted.snippet)
        #expect(found.isEmpty, "“\(planted.snippet)” was caught: \(found)")
    }

    @Test("Control: in DirectionDefaults.swift only `direction.` keys are stored, and UserDefaults and the store are allowed there")
    func theDefaultsFileRules() throws {
        let path = DirectionIsolationRules.defaultsFile
        let head = "struct DirectionDefaults { let store: UserDefaults; static var standard: DirectionDefaults { DirectionDefaults(store: .standard) }\n"
            + " static let a = "
        let good = Self.wrapped(head + "\"direction.prototype\"\n func f() { store.set(true, forKey: \"direction.x\") } }")
        let ok = try DirectionIsolationRules.violations(path: path, text: good, context: Self.control)
        #expect(ok.isEmpty, "\(ok)")
        let bad = Self.wrapped(head + "\"prototype.on\"\n func f() { store.set(true, forKey: \"onboarded\") } }")
        let found = try DirectionIsolationRules.violations(path: path, text: bad, context: Self.control).joined(separator: "\n")
        #expect(found.contains("stores a key that is not `direction.`-prefixed: prototype.on"), "\(found)")
        #expect(found.contains("writes a key that is not `direction.`-prefixed: onboarded"), "\(found)")
    }

    @Test("Control: DirectionLog.swift may build its Logger from its own subsystem constant, and no other file may build one")
    func theLogFileRules() throws {
        let body = Self.wrapped("""
            enum DirectionLog { static let subsystem = "x.direction"
             static func logger(_ c: String) -> Logger { Logger(subsystem: subsystem, category: c) } }
            """)
        let own = try DirectionIsolationRules.violations(path: DirectionIsolationRules.logFile, text: body, context: Self.control)
        #expect(own.isEmpty, "\(own)")
        let elsewhere = try DirectionIsolationRules.violations(path: Self.plantedPath, text: body, context: Self.control)
        #expect(elsewhere.contains { $0.contains("builds a Logger itself") }, "\(elsewhere)")
        let other = Self.wrapped("enum DirectionLog { static func logger(_ c: String) -> Logger { Logger(subsystem: \"other\", category: c) } }")
        let wrong = try DirectionIsolationRules.violations(path: DirectionIsolationRules.logFile, text: other, context: Self.control)
        #expect(wrong.contains { $0.contains("logs under the subsystem \"other\"") || $0.contains("logs under the subsystem") }, "\(wrong)")
    }

    @Test("Control: extension members are read from the declaration, not from private ones or app types'")
    func extensionMembersAreCollected() throws {
        let source = """
            extension View {
                func presentedRoot() -> some View { self }
                private func hidden() -> some View { self }
                var tinted: Bool { false }
                static let flag = 1
            }
            private extension Color {
                static var secret: Color { .clear }
            }
            extension TrainStore {
                func appOnly() {}
            }
            extension ReadinessSnapshot {
                static func clear() {}
                static func load() {}
            }
            extension Double {
                func servedRounded() -> Double { self }
            }
            """
        let file = DirectionSources.File(path: "Ryft/App/Planted.swift", text: source)
        // `ReadinessSnapshot` is an app type (from Shared/) in the context, so its extension adds nothing.
        let members = try Self.extensionMembers(of: file, appTypes: ["TrainStore", "ReadinessSnapshot"])
        #expect(members == ["presentedRoot", "tinted", "flag", "servedRounded"], "\(members.sorted())")
        // Without Shared/ in the app types it would add `clear` and `load`: the hole this test guards.
        let without = try Self.extensionMembers(of: file, appTypes: ["TrainStore"])
        #expect(without.isSuperset(of: ["clear", "load"]), "\(without.sorted())")
    }

    // MARK: control cases: who may write the defaults

    private static let defaultsSource = DirectionIsolationRules.Source(
        path: DirectionIsolationRules.defaultsFile,
        text: """
            #if DEBUG
            struct DirectionDefaults {
                private let store: UserDefaults
                func bool(forKey key: String) -> Bool? { nil }
                func set(_ value: Bool, forKey key: String) { store.set(value, forKey: key) }
                func reset() { for key in keys { store.removeObject(forKey: key) } }
            }
            #endif
            """)

    private static func writes(_ body: String) throws -> [String] {
        let view = DirectionIsolationRules.Source(path: plantedPath, text: "#if DEBUG\nimport SwiftUI\n\(body)\n#endif\n")
        return try DirectionIsolationRules.writeViolations([defaultsSource, view])
    }

    struct PlantedWrite: Sendable, CustomTestStringConvertible {
        let label: String
        let expected: String
        let body: String

        var testDescription: String { label }
    }

    nonisolated static let userActions: [PlantedWrite] = [
        PlantedWrite(label: "a Button's trailing action", expected: "", body: """
            struct V: View { let store: S; var body: some View { Button { store.reset() } label: { Text(verbatim: "x") } } }
            """),
        PlantedWrite(label: "a Button with a role", expected: "", body: """
            struct V: View { let store: S; var body: some View {
                Button(role: .destructive) { store.reset() } label: { Text(verbatim: "x") } } }
            """),
        PlantedWrite(label: "a Button's action: argument", expected: "", body: """
            struct V: View { let store: S; var body: some View { Button(action: { store.reset() }) { Text(verbatim: "x") } } }
            """),
        PlantedWrite(label: "a Button action that also does other things", expected: "", body: """
            struct V: View { let store: S; @State var leaving = false; var body: some View {
                Button { store.openCurrentApp(); leaving = true } label: { Text(verbatim: "x") } } }
            final class S { let defaults: DirectionDefaults
                func openCurrentApp() { defaults.set(false, forKey: "k") }
                func reset() { defaults.reset() } }
            """),
        PlantedWrite(label: "a helper called from a Button", expected: "", body: """
            struct V: View { let defaults: DirectionDefaults
                func go() { defaults.reset() }
                var body: some View { Button { go() } label: { Text(verbatim: "x") } } }
            """),
    ]

    @Test("Control: a write inside a Button action passes, also through a helper function", arguments: userActions)
    func userActionsPass(_ planted: PlantedWrite) throws {
        let found = try Self.writes(planted.body)
        #expect(found.isEmpty, "\(planted.label): \(found)")
    }

    nonisolated static let notUserActions: [PlantedWrite] = [
        PlantedWrite(label: "an init", expected: "writes the defaults outside a Button action", body: """
            final class S { init(defaults: DirectionDefaults) { defaults.reset() } }
            """),
        PlantedWrite(label: "a property initialiser", expected: "writes the defaults outside a Button action", body: """
            struct S { let defaults: DirectionDefaults
                let done = defaults.set(true, forKey: "k") }
            """),
        PlantedWrite(label: "onAppear", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let defaults: DirectionDefaults; var body: some View { Color.clear.onAppear { defaults.reset() } } }
            """),
        PlantedWrite(label: "task", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let store: S; var body: some View { Color.clear.task { store.reset() } } }
            final class S { let defaults: DirectionDefaults; func reset() { defaults.reset() } }
            """),
        PlantedWrite(label: "onChange", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let defaults: DirectionDefaults; var body: some View {
                Color.clear.onChange(of: x) { defaults.set(true, forKey: "k") } } }
            """),
        PlantedWrite(label: "body", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let defaults: DirectionDefaults; var body: some View { let _ = defaults.reset(); Color.clear } }
            """),
        PlantedWrite(label: "didSet", expected: "writes the defaults outside a Button action", body: """
            final class S { let defaults: DirectionDefaults
                var scenario = 0 { didSet { defaults.set(true, forKey: "k") } } }
            """),
        PlantedWrite(label: "a Button's label", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let store: S; var body: some View { Button { } label: { Text(verbatim: "x").onAppear { store.reset() } } } }
            final class S { let defaults: DirectionDefaults; func reset() { defaults.reset() } }
            """),
        PlantedWrite(label: "viewDidLoad", expected: "viewDidLoad writes the defaults", body: """
            final class C: UIViewController { let defaults: DirectionDefaults
                override func viewDidLoad() { defaults.reset() } }
            """),
        PlantedWrite(label: "viewDidAppear", expected: "viewDidAppear writes the defaults", body: """
            final class C: UIViewController { let defaults: DirectionDefaults
                override func viewDidAppear(_ animated: Bool) { defaults.set(true, forKey: "k") } }
            """),
        PlantedWrite(label: "makeUIViewController", expected: "makeUIViewController writes the defaults", body: """
            struct R: UIViewControllerRepresentable { let defaults: DirectionDefaults
                func makeUIViewController(context: Context) -> C { defaults.reset(); return C() } }
            """),
        PlantedWrite(label: "a helper called from onAppear", expected: "writes the defaults outside a Button action", body: """
            struct V: View { let defaults: DirectionDefaults
                func go() { defaults.reset() }
                var body: some View { Color.clear.onAppear { go() } } }
            """),
    ]

    @Test("Control: a write anywhere but a Button action is caught", arguments: notUserActions)
    func otherWritesAreCaught(_ planted: PlantedWrite) throws {
        let found = try Self.writes(planted.body).joined(separator: "\n")
        #expect(found.contains(planted.expected), "\(planted.label): expected “\(planted.expected)”, got “\(found.isEmpty ? "nothing" : found)”")
    }

    @Test("Control: the write rule has nothing to hold without a writer in DirectionDefaults.swift")
    func theWriteRuleNeedsItsPrimitives() throws {
        let view = DirectionIsolationRules.Source(path: Self.plantedPath, text: "struct V {}")
        let found = try DirectionIsolationRules.writeViolations([view])
        #expect(found.contains { $0.contains("no function that writes the store") }, "\(found)")
    }

    @Test("Control: a Button's action is found, its label is not")
    func buttonActions() throws {
        let source = """
        Button { a() } label: { b() }
        Button(role: .x) { c() } label: { d() }
        Button(action: { e() }) { f() }
        Button { g() }
        DirectionPrimaryButton(title) { store.finishOnboarding() }
        """
        let ranges = try DirectionIsolationRules.buttonActions(in: source)
        let ns = source as NSString
        #expect(ranges.map { ns.substring(with: $0) } == ["{ a() }", "{ c() }", "{ e() }", "{ g() }", "{ store.finishOnboarding() }"])
    }
}
#endif
