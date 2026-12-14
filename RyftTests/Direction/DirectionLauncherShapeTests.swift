#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// T2 (docs/work/2026-12-12-direction-ui/entry.md §3): the launcher's shape, read from `Ryft/App/RyftApp.swift` as text, so that
/// the proof "the Direction branch never builds the app" holds without running the app. It checks, with comments blanked:
/// - `AppLauncher.main()` tests `isUnitTestHost` first, then the `#if DEBUG` Direction branch, then `RyftApp.main()`, and the
///   Direction branch returns before it;
/// - `DirectionHostApp`, `InertBackgroundTasks` and `DirectionNetworkTripwire` are each declared once, inside `#if DEBUG`;
/// - what those three name: no app type (`BackgroundTaskHandle` is the one the seam needs), no `AppEnvironment`, `RyftApp`,
///   `AppDelegate`, `URLSession`; `.shared` only of `BGTaskScheduler`; no `submit(`, no `@UIApplicationDelegateAdaptor`;
/// - the tripwire's `canInit` asserts and returns `false`, never serves a request (no `startLoading`) and logs only
///   scheme and host.
/// The `using: .main` / `assumeIsolated` shape of the live registrar is T3's (`InertBackgroundTasksTests`).
///
/// The rules are `violations(in:appTypes:directionTypes:)`, a function of the source text, so the control cases can run the same
/// rules over planted sources and show each one is caught.
@MainActor
@Suite("T2: the launcher's shape")
struct DirectionLauncherShapeTests {
    nonisolated static let launcherPath = "Ryft/App/RyftApp.swift"

    /// What the three blocks may name besides what they declare and the prototype's own types (entry.md §3 T2). `URLProtocol`,
    /// `URLRequest` and `assertionFailure` are the tripwire's alone (O7).
    nonisolated static let allowedNames: Set<String> = [
        "DirectionRoot", "DirectionSwitch", "DirectionDefaults", "DirectionHostApp", "InertBackgroundTasks", "DirectionNetworkTripwire",
        "BGTaskScheduler", "BGTask", "BackgroundTaskHandle", "MainActor", "Bundle", "ProcessInfo", "WindowGroup", "App",
        "Scene", "URLProtocol", "URLRequest",
    ]
    /// The capitalised names `AppLauncher.main()` may have: nothing can be added before `if isUnitTestHost` or beside the branches.
    nonisolated static let launcherNames: Set<String> = [
        "TestHostApp", "DirectionSwitch", "ProcessInfo", "DirectionHostApp", "RyftApp", "DirectionDefaults",
    ]
    /// The language's own names every block needs.
    nonisolated static let basics: Set<String> = [
        "String", "Bool", "Int", "Void", "Self", "Any", "Never", "Array", "Optional", "Sendable", "Set", "Dictionary", "Error",
    ]
    /// The names that are in `Ryft/` outside `Ryft/Direction/` and still allowed: the existing background task seam, and the three
    /// types of this very block, which refer to one another.
    nonisolated static let allowedAppTypes: Set<String> = [
        "BackgroundTaskHandle", "DirectionHostApp", "InertBackgroundTasks", "DirectionNetworkTripwire",
    ]

    nonisolated static let typePatterns: [(name: String, pattern: String)] = [
        ("DirectionHostApp", #"\bstruct\s+DirectionHostApp\b"#),
        ("InertBackgroundTasks", #"\benum\s+InertBackgroundTasks\b"#),
        ("DirectionNetworkTripwire", #"\bclass\s+DirectionNetworkTripwire\b"#),
    ]

    /// Words the three blocks never contain (`AppEnvironment` and every app type are caught by `appTypes` too).
    nonisolated static let bannedWords: [String] = [
        "AppEnvironment", "RyftApp", "AppDelegate", "URLSession", "UIApplicationDelegateAdaptor", "scenePhase", "onOpenURL",
        "backgroundTask", "cancelAllTaskRequests", "UIApplication", "NotificationCenter", "UNUserNotificationCenter",
    ]

    // MARK: the rules

    nonisolated static func violations(in source: String, appTypes: Set<String>, directionTypes: Set<String>) throws -> [String] {
        var found: [String] = []
        let bare = DirectionSources.bare(source)
        let debug = DirectionSources.debugLines(bare)

        found += try launcher(in: source, bare: bare, debug: debug)

        var blocks: [(name: String, slice: DirectionSources.Slice)] = []
        for (name, pattern) in typePatterns {
            let declarations = try DirectionSources.matches(pattern, in: bare).count
            guard declarations == 1, let slice = try DirectionSources.slice(in: source, startingAt: pattern) else {
                found.append("\(name) is declared \(declarations) times in \(launcherPath), expected once")
                continue
            }
            if !(debug.indices.contains(slice.firstLine) && debug[slice.firstLine]) {
                found.append("\(name) is declared outside #if DEBUG (line \(slice.firstLine + 1))")
            }
            blocks.append((name, slice))
        }

        for (name, slice) in blocks {
            found += try names(in: slice, of: name, appTypes: appTypes, directionTypes: directionTypes)
        }
        if let host = blocks.first(where: { $0.name == "DirectionHostApp" })?.slice { found += try hostApp(host.bare) }
        if let tasks = blocks.first(where: { $0.name == "InertBackgroundTasks" })?.slice { found += try inertTasks(tasks.bare) }
        // The raw text, not the blanked one: the message's interpolation, where a path or query would be named, is a string.
        if let wire = blocks.first(where: { $0.name == "DirectionNetworkTripwire" })?.slice { found += try tripwireProblems(wire.raw) }
        return found
    }

    /// `AppLauncher.main()`: unit-test host first, then the Debug-only Direction branch that returns, then `RyftApp.main()`.
    private nonisolated static func launcher(in source: String, bare: String, debug: [Bool]) throws -> [String] {
        guard let main = try DirectionSources.slice(in: source, startingAt: #"static\s+func\s+main\s*\(\s*\)"#) else {
            return ["AppLauncher.main() not found in \(launcherPath)"]
        }
        let body = main.bare as NSString
        var found: [String] = []
        let withoutDirectives = main.bare.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }
        let named = Set(try DirectionSources.captures(#"(?<![\w.$@])[A-Z]\w*"#, group: 0, in: withoutDirectives.joined(separator: "\n")))
        for other in named.subtracting(launcherNames).sorted() {
            found.append("AppLauncher.main() names \(other): only \(launcherNames.sorted().joined(separator: ", ")) may be in it")
        }
        func position(_ pattern: String, after start: Int = 0) throws -> Int? {
            guard start <= body.length else { return nil }
            let range = NSRange(location: start, length: body.length - start)
            return try DirectionSources.regex(pattern).firstMatch(in: main.bare, range: range)?.range.location
        }
        // The order, each step after the one before.
        let steps = [
            ("the unit-test host check", #"\bisUnitTestHost\b"#), ("TestHostApp.main()", #"\bTestHostApp\.main\(\)"#),
            ("#if DEBUG", #"#if\s+DEBUG\b"#), ("the DirectionSwitch decision", #"\bDirectionSwitch\.isOn\("#),
            ("DirectionHostApp.main()", #"\bDirectionHostApp\.main\(\)"#), ("a return", #"\breturn\b"#), ("#endif", #"#endif\b"#),
            ("RyftApp.main()", #"\bRyftApp\.main\(\)"#),
        ]
        var at = 0
        for (name, pattern) in steps {
            guard let hit = try position(pattern, after: at) else {
                found.append("AppLauncher.main(): \(name) is missing or comes out of order (the order is: \(steps.map(\.0).joined(separator: ", ")))")
                break
            }
            at = hit + 1
        }
        let decision = #"DirectionSwitch\.isOn\(\s*arguments:\s*ProcessInfo\.processInfo\.arguments\s*,\s*defaults:\s*(?:DirectionDefaults)?\.standard\s*\)"#
        if try !DirectionSources.contains(decision, in: main.bare) {
            found.append("AppLauncher.main() does not decide with DirectionSwitch.isOn(arguments: ProcessInfo.processInfo.arguments, defaults: .standard)")
        }
        // Release compiles RyftApp.main() unconditionally; the Direction call is Debug-only.
        if let hit = try position(#"\bRyftApp\.main\(\)"#) {
            let line = main.firstLine + body.substring(to: hit).filter { $0 == "\n" }.count
            if debug.indices.contains(line), debug[line] { found.append("RyftApp.main() sits inside #if DEBUG: Release would have no app") }
        }
        if let hit = try position(#"\bDirectionHostApp\.main\(\)"#) {
            let line = main.firstLine + body.substring(to: hit).filter { $0 == "\n" }.count
            if debug.indices.contains(line), !debug[line] { found.append("DirectionHostApp.main() is called outside #if DEBUG") }
        }
        return found
    }

    /// What one block names.
    private nonisolated static func names(in slice: DirectionSources.Slice, of name: String, appTypes: Set<String>,
                                          directionTypes: Set<String>) throws -> [String] {
        var found: [String] = []
        let code = slice.bare.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#") }
            .joined(separator: "\n")
        let declared = Set(try DirectionSources.captures(#"\b(?:struct|class|enum|protocol|actor|typealias)\s+(\w+)"#, in: code))
        let uppercase = Set(try DirectionSources.captures(#"(?<![\w.$@])[A-Z]\w*"#, group: 0, in: code))

        for word in bannedWords where try DirectionSources.contains(#"(?<![\w])"# + word + #"\b"#, in: code) {
            found.append("\(name) names \(word)")
        }
        for type in uppercase.intersection(appTypes).subtracting(declared).subtracting(allowedAppTypes).sorted() {
            found.append("\(name) names the app type \(type)")
        }
        let permitted = allowedNames.union(basics).union(declared).union(directionTypes)
        for other in uppercase.subtracting(permitted).subtracting(appTypes).sorted() {
            found.append("\(name) names \(other), which entry.md §3 T2 does not allow")
        }
        for receiver in try DirectionSources.captures(#"(\w+)\s*\.\s*shared\b"#, in: code) where receiver != "BGTaskScheduler" {
            found.append("\(name) uses \(receiver).shared")
        }
        if try DirectionSources.contains(#"\bsubmit\s*\("#, in: code) { found.append("\(name) calls submit(: nothing may be scheduled") }
        if try DirectionSources.contains(#"\bcancel\w*\s*\("#, in: code) { found.append("\(name) calls cancel…(: it may not change the app's schedule") }
        return found
    }

    private nonisolated static func hostApp(_ block: String) throws -> [String] {
        var found: [String] = []
        let needs: [(String, String)] = [
            ("WindowGroup { DirectionRoot", #"WindowGroup\s*\{\s*DirectionRoot\b"#),
            ("InertBackgroundTasks.register() in init()", #"init\s*\(\s*\)\s*\{[^}]*\bInertBackgroundTasks\.register\(\s*\)"#),
            ("DirectionNetworkTripwire.install() in init()", #"init\s*\(\s*\)\s*\{[^}]*\bDirectionNetworkTripwire\.install\(\s*\)"#),
            ("init(registerTasks:installTripwire:)", #"init\s*\(\s*registerTasks\s*:[\s\S]*?installTripwire\s*:"#),
            ("static func root(defaults:arguments:)", #"static\s+func\s+root\s*\(\s*defaults\s*:[\s\S]*?arguments\s*:"#),
        ]
        for (what, pattern) in needs where try !DirectionSources.contains(pattern, in: block) {
            found.append("DirectionHostApp has no \(what)")
        }
        return found
    }

    private nonisolated static func inertTasks(_ block: String) throws -> [String] {
        var found: [String] = []
        for word in ["Task.detached", "expirationHandler", "success: true", "cancelAllTaskRequests"] where block.contains(word) {
            found.append("InertBackgroundTasks contains \(word)")
        }
        // `handle` completes the task with `success: false` once and does nothing else with it.
        if let handle = try DirectionSources.slice(in: block, startingAt: #"static\s+func\s+handle\b"#) {
            let completions = handle.bare.components(separatedBy: "setTaskCompleted(").count - 1
            if completions != 1 || !handle.bare.contains("setTaskCompleted(success: false)") {
                found.append("InertBackgroundTasks.handle must call setTaskCompleted(success: false) exactly once (found \(completions))")
            }
        } else {
            found.append("InertBackgroundTasks has no static func handle")
        }
        return found
    }

    /// `block` is the class's text as written: the rules on code read its blanked form, the message check the raw one.
    private nonisolated static func tripwireProblems(_ block: String) throws -> [String] {
        var found: [String] = []
        let bareBlock = DirectionSources.bare(block)
        if bareBlock.contains("startLoading") { found.append("DirectionNetworkTripwire defines startLoading: it must never serve a request") }
        if bareBlock.components(separatedBy: "registerClass(").count - 1 != 1 {
            found.append("DirectionNetworkTripwire must call URLProtocol.registerClass once")
        }
        if try !DirectionSources.contains(#"URLProtocol\.registerClass\(\s*DirectionNetworkTripwire\.self\s*\)"#, in: bareBlock) {
            found.append("DirectionNetworkTripwire.install() must call URLProtocol.registerClass(DirectionNetworkTripwire.self)")
        }
        guard let canInit = try DirectionSources.slice(in: block, startingAt: #"func\s+canInit\s*\(\s*with\s+\w+\s*:\s*URLRequest\s*\)"#) else {
            return found + ["DirectionNetworkTripwire has no canInit(with: URLRequest)"]
        }
        let asserted = (canInit.bare as NSString).range(of: "assertionFailure(")
        let returnedFalse = (canInit.bare as NSString).range(of: "return false")
        if asserted.location == NSNotFound { found.append("canInit does not call assertionFailure") }
        if returnedFalse.location == NSNotFound { found.append("canInit does not return false") }
        if asserted.location != NSNotFound, returnedFalse.location != NSNotFound, asserted.location > returnedFalse.location {
            found.append("canInit returns before it asserts")
        }
        if canInit.bare.contains("return true") { found.append("canInit returns true: the tripwire would take over requests") }
        if try DirectionSources.matches(#"\bcanInit\b"#, in: bareBlock).count != 1 {
            found.append("DirectionNetworkTripwire has more than one canInit: another overload could do more than assert")
        }
        // The body is the assertion and `return false`, nothing else (the blanked text: the message is a string).
        let text = canInit.bare as NSString
        let open = text.range(of: "{"), close = text.range(of: "}", options: .backwards)
        if open.location == NSNotFound || close.location == NSNotFound {
            found.append("canInit has no body")
        } else {
            let body = text.substring(with: NSRange(location: open.location + 1, length: close.location - open.location - 1))
            if try !DirectionSources.contains(#"^\s*assertionFailure\([^)]*\)\s*return false\s*$"#, in: body) {
                found.append("canInit's body must be exactly the assertionFailure and `return false`")
            }
        }
        // The message names the scheme and the host and nothing else: `\(request.url?.scheme ?? "?")://\(request.url?.host ?? "?")`.
        let interpolations = try DirectionSources.captures(#"\\\(([^()]*)\)"#, in: canInit.raw)
        let allowedInterpolation = #"^\s*request\.url\?\.(scheme|host)\s*(?:\?\?\s*"[^"]*")?\s*$"#
        let fields = try interpolations.compactMap { try DirectionSources.captures(allowedInterpolation, in: $0).first }
        if fields.count != interpolations.count || Set(fields) != ["scheme", "host"] {
            found.append("canInit's message may interpolate request.url?.scheme and request.url?.host, nothing else: \(interpolations)")
        }
        // Scheme and host only: never the path, the query, the fragment or the whole URL (finding N2, entry.md §2.3).
        for part in [".path", ".query", ".fragment", "absoluteString", ".relativeString", "URLComponents", "httpBody", "allHTTPHeaderFields"]
        where canInit.raw.contains(part) {
            found.append("canInit uses \(part): the message may name scheme and host only")
        }
        return found
    }

    // MARK: the real file

    /// The names of the app's top-level types, minus what this file declares for the prototype itself.
    static func appTypeNames() throws -> Set<String> {
        try Set(DirectionSources.app().flatMap { try DirectionSources.topLevelTypeNames(in: $0.bare) })
    }

    static func directionTypeNames() throws -> Set<String> {
        try Set(DirectionSources.direction().flatMap { try DirectionSources.declaredNames(in: $0.bare) })
    }

    @Test("RyftApp.swift's launcher and its three Debug types have the shape entry.md §2.3 gives")
    func theRealLauncher() throws {
        let source = try DirectionSources.read(Self.launcherPath)
        let found = try Self.violations(in: source, appTypes: try Self.appTypeNames(), directionTypes: try Self.directionTypeNames())
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    @Test("The three types live in RyftApp.swift only, never under Ryft/Direction/")
    func theTypesAreNotUnderDirection() throws {
        let files = try DirectionSources.direction()
        #expect(!files.isEmpty, "no Direction sources found")
        for (name, pattern) in Self.typePatterns {
            let declaring = try files.filter { try DirectionSources.contains(pattern, in: $0.bare) }.map(\.path)
            #expect(declaring.isEmpty, "\(name) is declared under Ryft/Direction/: \(declaring)")
        }
    }

    @Test("Under Ryft/ only RyftApp.swift declares the three types")
    func onlyRyftAppDeclaresThem() throws {
        for (name, pattern) in Self.typePatterns {
            let declaring = try DirectionSources.app().filter { try DirectionSources.contains(pattern, in: $0.bare) }.map(\.path)
            #expect(declaring == [Self.launcherPath], "\(name) is declared in \(declaring)")
        }
    }

    // MARK: control cases: the same rules over planted sources

    private static let directionTypes: Set<String> = ["DirectionRoot", "DirectionSwitch", "DirectionDefaults"]
    private static let appTypes: Set<String> = ["AppEnvironment", "Settings", "AuthService", "BackgroundTaskHandle", "RyftApp", "AppLauncher"]

    private static let goodMain = """
        static func main() {
            if isUnitTestHost {
                TestHostApp.main()
                return
            }
            #if DEBUG
            if DirectionSwitch.isOn(arguments: ProcessInfo.processInfo.arguments, defaults: .standard) {
                DirectionHostApp.main()
                return
            }
            #endif
            RyftApp.main()
        }
        """

    private static let goodTypes = """
        #if DEBUG
        struct DirectionHostApp: App {
            init() {
                InertBackgroundTasks.register()
                DirectionNetworkTripwire.install()
            }

            init(registerTasks: () -> Void, installTripwire: () -> Void) {
                registerTasks()
                installTripwire()
            }

            static func root(defaults: DirectionDefaults, arguments: [String]) -> DirectionRoot {
                DirectionRoot(defaults: defaults, arguments: arguments)
            }

            var body: some Scene {
                WindowGroup { DirectionRoot() }
            }
        }

        enum InertBackgroundTasks {
            typealias Register = (String, @escaping @MainActor (BackgroundTaskHandle) -> Void) -> Bool

            static func register(identifiers: [String] = permittedIdentifiers(Bundle.main), using register: Register = live) {
                for identifier in identifiers { _ = register(identifier) { handle($0) } }
            }

            static func permittedIdentifiers(_ bundle: Bundle) -> [String] {
                bundle.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String] ?? []
            }

            static let live: Register = { identifier, handler in
                BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
                    MainActor.assumeIsolated { handler(task) }
                }
            }

            static func handle(_ task: BackgroundTaskHandle) {
                task.setTaskCompleted(success: false)
            }
        }

        final class DirectionNetworkTripwire: URLProtocol {
            static func install() {
                URLProtocol.registerClass(DirectionNetworkTripwire.self)
            }

            override class func canInit(with request: URLRequest) -> Bool {
                assertionFailure("Direction prototype made a request: \\(request.url?.scheme ?? "?")://\\(request.url?.host ?? "?")")
                return false
            }
        }
        #endif
        """

    private static func launcherSource(main: String? = nil, types: String? = nil) -> String {
        let main = main ?? goodMain, types = types ?? goodTypes
        return """
        import SwiftUI

        @main
        enum AppLauncher {
            static var isUnitTestHost: Bool { ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil }

        \(main.components(separatedBy: "\n").map { "    " + $0 }.joined(separator: "\n"))
        }

        private struct TestHostApp: App {
            var body: some Scene { WindowGroup { Color.clear } }
        }

        \(types)

        struct RyftApp: App {
            var body: some Scene { WindowGroup { Color.clear } }
        }
        """
    }

    private static func found(_ source: String) throws -> String {
        try violations(in: source, appTypes: appTypes, directionTypes: directionTypes).joined(separator: "\n")
    }

    @Test("Control: the planted good launcher passes every rule")
    func goodLauncherPasses() throws {
        #expect(try Self.found(Self.launcherSource()) == "")
    }

    @Test("Control: each way to break the launcher is caught")
    func brokenLaunchersAreCaught() throws {
        let good = Self.goodMain
        let swapped = good.replacingOccurrences(of: "RyftApp.main()", with: "")
            .replacingOccurrences(of: "if isUnitTestHost {", with: "RyftApp.main()\n    if isUnitTestHost {")
        let noReturn = good.replacingOccurrences(of: "DirectionHostApp.main()\n        return", with: "DirectionHostApp.main()")
        let noDebug = good.replacingOccurrences(of: "#if DEBUG\n", with: "").replacingOccurrences(of: "#endif\n", with: "")
        let wrongDecision = good.replacingOccurrences(of: "defaults: .standard", with: "defaults: DirectionDefaults(store: .standard)")
        let appInDebug = good.replacingOccurrences(of: "#endif\n    RyftApp.main()", with: "    RyftApp.main()\n    #endif")
        let cases: [(String, String, String)] = [
            ("RyftApp.main() before the unit-test check", swapped, "out of order"),
            ("no return after DirectionHostApp.main()", noReturn, "out of order"),
            ("the Direction call outside #if DEBUG", noDebug, "outside #if DEBUG"),
            ("another decision", wrongDecision, "does not decide with DirectionSwitch.isOn"),
            ("RyftApp.main() inside #if DEBUG", appInDebug, "RyftApp.main() sits inside #if DEBUG"),
            ("an app singleton before the unit-test check",
             good.replacingOccurrences(of: "if isUnitTestHost {", with: "_ = Settings.shared\n    if isUnitTestHost {"), "names Settings"),
            ("a name beside the branches", good.replacingOccurrences(of: "RyftApp.main()", with: "RyftApp.main()\n    Analytics.flush()"),
             "names Analytics"),
        ]
        for (what, main, expected) in cases {
            let found = try Self.found(Self.launcherSource(main: main))
            #expect(found.contains(expected), "\(what): expected “\(expected)”, got “\(found)”")
        }
    }

    @Test("Control: each way to break the three Debug types is caught")
    func brokenTypesAreCaught() throws {
        func edit(_ old: String, _ new: String) -> String { Self.goodTypes.replacingOccurrences(of: old, with: new) }
        let unguarded = Self.goodTypes.replacingOccurrences(of: "#if DEBUG\n", with: "").replacingOccurrences(of: "#endif", with: "")
        let completed = "task.setTaskCompleted(success: false)"
        let scheduled = "\n        BGTaskScheduler.shared.submit(BGAppRefreshTaskRequest(identifier: \"x\"))"
        let cases: [(String, String, String)] = [
            ("types outside #if DEBUG", unguarded, "outside #if DEBUG"),
            ("a tripwire that takes requests over", edit("return false", "return true"), "returns true"),
            ("a tripwire that never asserts", edit("assertionFailure(", "print("), "does not call assertionFailure"),
            ("a tripwire that serves", edit("override class func canInit", "override func startLoading() {}\n    override class func canInit"),
             "startLoading"),
            ("a tripwire that logs the path", edit("request.url?.host", "request.url?.path"), ".path"),
            ("a tripwire that logs something else", edit("request.url?.host", "request.httpMethod"), "may interpolate request.url?.scheme"),
            ("a tripwire that logs only the scheme", edit("\\(request.url?.host ?? \"?\")", "x"), "may interpolate request.url?.scheme"),
            ("a tripwire that does more than assert", edit("return false", "record(request)\n        return false"), "must be exactly the assertionFailure"),
            ("a second canInit", edit("override class func canInit(", "override class func canInit(with other: Int) -> Bool { true }\n"
                                      + "    override class func canInit("), "more than one canInit"),
            ("a task that cancels", edit(completed, completed + "\n        task.cancel()"), "calls cancel"),
            ("a host that names UserDefaults", edit("registerTasks()", "registerTasks()\n        _ = UserDefaults.standard"), "UserDefaults"),
            ("a tripwire that is never installed", edit("URLProtocol.registerClass(DirectionNetworkTripwire.self)", ""), "registerClass"),
            ("a task that is scheduled", edit(completed, completed + scheduled), "submit"),
            ("a task that succeeds", edit("success: false", "success: true"), "setTaskCompleted(success: false) exactly once"),
            ("the app environment", edit("WindowGroup { DirectionRoot() }", "WindowGroup { DirectionRoot() }\n    let env = AppEnvironment.live"),
             "AppEnvironment"),
            ("an app type", edit("InertBackgroundTasks.register()", "InertBackgroundTasks.register()\n        _ = AuthService.shared"), "AuthService"),
            ("a session", edit("registerTasks()", "registerTasks()\n        _ = URLSession.shared"), "URLSession"),
            ("an app delegate", edit("struct DirectionHostApp: App {", "struct DirectionHostApp: App {\n    @UIApplicationDelegateAdaptor var delegate"),
             "UIApplicationDelegateAdaptor"),
            ("a name entry.md does not allow", edit("registerTasks()", "registerTasks()\n        _ = Keychain.read()"), "Keychain"),
            ("a missing host registrar", edit("InertBackgroundTasks.register()", ""), "InertBackgroundTasks.register() in init()"),
        ]
        for (what, types, expected) in cases {
            let found = try Self.found(Self.launcherSource(types: types))
            #expect(found.contains(expected), "\(what): expected “\(expected)”, got “\(found)”")
        }
    }

    @Test("Control: debugLines follows #if, #else and #endif")
    func debugLinesFollowDirectives() {
        let source = "a\n#if DEBUG\nb\n#if os(iOS)\nc\n#endif\n#else\nd\n#endif\ne\n#if !DEBUG\nf\n#else\ng\n#endif"
        let expected = [false, true, true, true, true, true, false, false, false, false, false, false, true, true, true]
        #expect(DirectionSources.debugLines(source) == expected)
    }
}
#endif
