#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// T9 (docs/work/2026-12-12-direction-ui/entry.md §1.7, §3, finding B1): the doors the system can open into the process whatever
/// `App` type runs, which T2 and T4 can't see because no `App` type registers or removes them. The prototype's launcher builds
/// none of the app, but iOS performs an App Intent by type, calls a delegate it finds in the scene configuration, and so on.
///
/// This test pins, for everything the Ryft target compiles (`Ryft/` and `Shared/`):
/// 1. the exact list of types that conform to an entry-point protocol (`AppIntent`, `AppShortcutsProvider`, `AppEntity`,
///    `EntityQuery`, `AppIntentsPackage`, `WidgetConfigurationIntent`, `ControlConfigurationIntent`, `LiveActivityIntent`,
///    `UIApplicationDelegate`, `UIWindowSceneDelegate`, `UISceneDelegate`, and any protocol or typealias that refines one), that
///    `.onContinueUserActivity` is used nowhere, and that Info.plist declares no scene delegate, shortcut item or user activity.
///    A new entry point fails the test until §1.7 assesses it and the list below is updated;
/// 2. none of them in `Ryft/Direction/`;
/// 3. the trace of B1 (§1.7), by pattern (not by line number, which moves), each link of it:
///    - `WorkoutLauncher.hasAccount` and `isRestoring` default to `{ false }`, and only `RyftApp.swift` assigns them;
///    - `start` reaches `.shared` only inside `if hasAccount(), tabsVisible`, with nothing before it;
///    - `resume` builds `.shared` before its guard, and nothing else (the known exception, R12: when the app fixes it, this
///      expectation and §1.7 change together);
///    - the three intents name `WorkoutLauncher` and nothing of the app;
///    - `TrainCoordinator.init` evaluates its `sync ?? .shared` first, before `RestActivityController.shared` and `endAll`;
///    - `TrainSyncService.init` does only defaults reads and `ConnectivityMonitor.shared` before `store ?? .shared`;
///    - `TrainStore.shared` keeps `checksLaunchOrder: true`, and the `assert` behind it is the first statement of
///      `TrainStore.init(opening:)`; `opensInLaunchOrder` has the escapes it has today; only `AuthService` sets `resolvedAtLaunch`;
///    - `AppDelegate` and `QuickActionSceneDelegate` are named only where §1.7 says;
/// 4. that Swift assertions are live in the app module as built (a probe compiled into it, not only the build setting that
///    should cause it: a git-ignored xcconfig could override that), because the trap in `TrainStore`'s `assert` is what stops
///    the Resume intent in the prototype.
/// What it can't show: that the intent really traps. That needs the intent run on a device (T8).
enum DirectionEntryPointRules {
    static let protocols = [
        "AppIntent", "AppShortcutsProvider", "AppEntity", "EntityQuery", "AppIntentsPackage", "WidgetConfigurationIntent",
        "ControlConfigurationIntent", "LiveActivityIntent", "UIApplicationDelegate", "UIWindowSceneDelegate", "UISceneDelegate",
    ]

    /// Today's list (entry.md §3 T9), by type name. `AppDelegate` is in `Push/AppDelegate.swift`, the rest in `TrainCoordinator.swift`.
    static let known: [String] = [
        "AppDelegate", "OpenWorkoutIntent", "QuickActionSceneDelegate", "ResumeWorkoutIntent", "RyftShortcuts", "StartStrengthWorkoutIntent",
    ]

    /// What Info.plist must not declare, as of today: a scene delegate, home-screen shortcuts, user activities. Each one is a door
    /// the system opens without any `App` type.
    static let absentInfoPlistKeys = [
        "UIApplicationSceneManifest", "UISceneDelegateClassName", "UIApplicationShortcutItems", "NSUserActivityTypes",
    ]

    struct Conformance: Equatable, CustomStringConvertible {
        let type: String
        let proto: String
        let path: String

        var description: String { "\(type): \(proto) (\(path))" }
    }

    /// The entry-point protocols and every protocol or typealias that refines one of them, found in `files` (repeated until nothing
    /// new): `protocol Entry: AppIntent` and `typealias Door = AppIntent & Sendable` make `Entry` and `Door` entry points too.
    static func entryProtocols(in files: [(path: String, text: String)]) throws -> [String] {
        var found = protocols
        var changed = true
        while changed {
            changed = false
            for file in files {
                let bare = DirectionSources.bare(file.text)
                let ns = bare as NSString
                let declarations = [#"\bprotocol\s+(\w+)\s*(?:<[^>]*>)?\s*:\s*([^{]*)\{"#, #"\btypealias\s+(\w+)\s*=\s*([^\n;{]*)"#]
                for pattern in declarations {
                    for match in try DirectionSources.matches(pattern, in: bare) {
                        let name = ns.substring(with: match.range(at: 1))
                        let clause = ns.substring(with: match.range(at: 2)).components(separatedBy: " where ")[0]
                        guard !found.contains(name), try names(found, in: clause) else { continue }
                        found.append(name)
                        changed = true
                    }
                }
            }
        }
        return found
    }

    private static func names(_ protocols: [String], in clause: String) throws -> Bool {
        try protocols.contains { try DirectionSources.contains(#"(?<![\w.])"# + $0 + #"\b"#, in: clause) }
    }

    /// Every `struct`, `class`, `enum`, `actor` or `extension` whose inheritance clause names one of `protocols`.
    static func conformances(path: String, text: String, protocols: [String] = DirectionEntryPointRules.protocols) throws -> [Conformance] {
        let bare = DirectionSources.bare(text)
        let ns = bare as NSString
        var found: [Conformance] = []
        let header = #"\b(?:struct|class|enum|actor|extension)\s+(\w+)\s*(?:<[^>{]*>)?\s*:\s*([^{]*)\{"#
        for match in try DirectionSources.matches(header, in: bare) {
            let type = ns.substring(with: match.range(at: 1))
            let clause = ns.substring(with: match.range(at: 2)).components(separatedBy: " where ")[0]
            for proto in protocols where try DirectionSources.contains(#"(?<![\w.])"# + proto + #"\b"#, in: clause) {
                found.append(Conformance(type: type, proto: proto, path: path))
            }
        }
        return found
    }

    /// The `SWIFT_OPTIMIZATION_LEVEL` values of the Debug build configurations in a `project.pbxproj`, one per configuration that
    /// sets it.
    static func debugOptimisation(pbxproj: String) throws -> [String] {
        var levels: [String] = []
        let blocks = try DirectionSources.regex(#"(?s)isa = XCBuildConfiguration;(.*?)\};\s*name = (\w+);"#)
        let ns = pbxproj as NSString
        for match in blocks.matches(in: pbxproj, range: NSRange(location: 0, length: ns.length)) {
            guard ns.substring(with: match.range(at: 2)) == "Debug" else { continue }
            levels += try DirectionSources.captures(#"SWIFT_OPTIMIZATION_LEVEL = "?([^";\s]+)"?;"#, in: ns.substring(with: match.range(at: 1)))
        }
        return levels
    }

    /// The keys of `absentInfoPlistKeys` an Info.plist (as text: it is preprocessed, so not a valid plist) declares.
    static func declaredDoors(infoPlist: String) -> [String] {
        absentInfoPlistKeys.filter { infoPlist.contains("<key>\($0)</key>") }
    }

    /// The capitalised names in a source text, strings and comments blanked, after a dot or an `@` excluded: the types it names.
    static func typeNames(in text: String) throws -> Set<String> {
        Set(try DirectionSources.captures(#"(?<![\w.$@])[A-Z]\w*"#, group: 0, in: DirectionSources.bare(text)))
    }

    /// What follows the first `{` of a slice: a function's body and its closing brace.
    static func afterFirstBrace(_ text: String) -> String {
        let ns = text as NSString
        let brace = ns.range(of: "{")
        return brace.location == NSNotFound ? "" : ns.substring(from: brace.location + 1)
    }

    /// Collapses the whitespace of a code text to single spaces.
    static func normalised(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// Files that assign `pattern` (a regex for the assignment's left side), by path.
    static func assigning(_ pattern: String, in files: [(path: String, text: String)]) throws -> [String] {
        try files.filter { try DirectionSources.contains(pattern + #"\s*=(?!=)"#, in: DirectionSources.bare($0.text)) }.map(\.path).sorted()
    }
}

@MainActor
@Suite("T9: the system's entry points into the process")
struct DirectionSystemEntryPointsTests {
    private static func appFiles() throws -> [(path: String, text: String)] {
        try DirectionSources.app().map { (path: $0.path, text: $0.text) }
    }

    private static func appConformances() throws -> [DirectionEntryPointRules.Conformance] {
        let files = try appFiles()
        let all = try DirectionEntryPointRules.entryProtocols(in: files)
        return try files.flatMap { try DirectionEntryPointRules.conformances(path: $0.path, text: $0.text, protocols: all) }
    }

    // MARK: 1 and 2: the list

    @Test("Exactly today's entry points conform, nothing else in Ryft/ and Shared/")
    func theListIsExact() throws {
        let found = try Self.appConformances()
        let names = Set(found.map(\.type))
        let known = Set(DirectionEntryPointRules.known)
        let change = "new: \(names.subtracting(known).sorted()), gone: \(known.subtracting(names).sorted())"
        #expect(names == known, "\(change). Assess a new one in entry.md §1.7 first, then update this list")
        let byType = Dictionary(grouping: found, by: \.type).mapValues { Set($0.map(\.path)) }
        #expect(byType["AppDelegate"] == ["Ryft/Push/AppDelegate.swift"], "\(byType["AppDelegate"] ?? [])")
        for type in DirectionEntryPointRules.known where type != "AppDelegate" {
            #expect(byType[type] == ["Ryft/Features/Train/TrainCoordinator.swift"], "\(type): \(byType[type] ?? [])")
        }
    }

    @Test("The kinds of conformance are the ones §1.7 assesses, and no protocol or typealias refines an entry-point protocol")
    func theKindsAreKnown() throws {
        let found = try Self.appConformances()
        let kinds = Set(found.map { "\($0.type):\($0.proto)" })
        let expected: Set<String> = [
            "AppDelegate:UIApplicationDelegate", "QuickActionSceneDelegate:UIWindowSceneDelegate", "StartStrengthWorkoutIntent:AppIntent",
            "ResumeWorkoutIntent:AppIntent", "OpenWorkoutIntent:AppIntent", "RyftShortcuts:AppShortcutsProvider",
        ]
        #expect(kinds == expected, "\(kinds.sorted())")
        let refining = try DirectionEntryPointRules.entryProtocols(in: Self.appFiles())
        #expect(refining == DirectionEntryPointRules.protocols, "refining protocols: \(Set(refining).subtracting(DirectionEntryPointRules.protocols).sorted())")
    }

    @Test(".onContinueUserActivity is used nowhere in the app's sources")
    func noContinueUserActivity() throws {
        let using = try DirectionSources.app().filter { try DirectionSources.contains(#"\bonContinueUserActivity\b"#, in: $0.bare) }.map(\.path)
        #expect(using.isEmpty, "\(using)")
    }

    @Test("Info.plist declares no scene delegate, no home-screen shortcut and no user activity, as of today")
    func infoPlistHasNoDoors() throws {
        let plist = try DirectionSources.read("Ryft/Info.plist")
        #expect(DirectionEntryPointRules.declaredDoors(infoPlist: plist).isEmpty,
                "Info.plist declares \(DirectionEntryPointRules.declaredDoors(infoPlist: plist)): assess it in entry.md §1.7, then update this pin")
        #expect(plist.contains("<key>BGTaskSchedulerPermittedIdentifiers</key>"), "the plist read is not the app's")
    }

    @Test("None of the entry-point protocols is adopted, and no activity continued, under Ryft/Direction/")
    func directionHasNone() throws {
        let files = try DirectionSources.direction()
        #expect(!files.isEmpty)
        let own = files.map { (path: $0.path, text: $0.text) }
        let all = try DirectionEntryPointRules.entryProtocols(in: Self.appFiles() + own)
        let found = try files.flatMap { try DirectionEntryPointRules.conformances(path: $0.path, text: $0.text, protocols: all) }
        #expect(found.isEmpty, "\(found)")
        let continuing = try files.filter { try DirectionSources.contains(#"\bonContinueUserActivity\b"#, in: $0.bare) }.map(\.path)
        #expect(continuing.isEmpty, "\(continuing)")
    }

    @Test("Control: the conformance scan finds each protocol, with generics and where clauses, and ignores comments and strings")
    func theScanItself() throws {
        func found(_ source: String) throws -> [String] {
            try DirectionEntryPointRules.conformances(path: "Planted.swift", text: source).map { "\($0.type):\($0.proto)" }
        }
        #expect(try found("struct A: AppIntent {}") == ["A:AppIntent"])
        #expect(try found("struct A: Sendable, AppEntity {\n}") == ["A:AppEntity"])
        #expect(try found("final class B: NSObject, UIWindowSceneDelegate {}") == ["B:UIWindowSceneDelegate"])
        #expect(try found("extension C: UIApplicationDelegate {}") == ["C:UIApplicationDelegate"])
        #expect(try found("struct D: AppShortcutsProvider {}") == ["D:AppShortcutsProvider"])
        #expect(try found("struct E: AppIntentsPackage {}") == ["E:AppIntentsPackage"])
        #expect(try found("struct F: WidgetConfigurationIntent, LiveActivityIntent {}") == ["F:WidgetConfigurationIntent", "F:LiveActivityIntent"])
        #expect(try found("struct G<T>: ControlConfigurationIntent where T: Sendable {}") == ["G:ControlConfigurationIntent"])
        #expect(try found("final class H: NSObject, UISceneDelegate {}") == ["H:UISceneDelegate"])
        #expect(try found("struct I: EntityQuery {}") == ["I:EntityQuery"])
        #expect(try found("struct J: App {}").isEmpty)
        #expect(try found("struct K: Sendable where T: AppIntent {}").isEmpty)
        #expect(try found("// struct L: AppIntent {}\nlet s = \"struct M: AppIntent {}\"").isEmpty)
        #expect(try found("enum N: String, AppEnum {}").isEmpty, "AppEnum is a value type, not an entry point")
    }

    @Test("Control: a protocol or a typealias that refines an entry-point protocol is one too, through several steps")
    func refinementsAreFollowed() throws {
        let source = """
            protocol Door: AppIntent {}
            protocol Gate: Door, Sendable {}
            typealias Entry = Gate & Hashable
            typealias Both = UIApplicationDelegate & NSObject
            protocol Plain: Sendable {}
            struct A: Door {}
            struct B: Entry {}
            final class C: Both {}
            struct D: Plain {}
            """
        let all = try DirectionEntryPointRules.entryProtocols(in: [("Planted.swift", source)])
        #expect(Set(all).isSuperset(of: ["Door", "Gate", "Entry", "Both"]), "\(all)")
        #expect(!all.contains("Plain"))
        let found = try DirectionEntryPointRules.conformances(path: "Planted.swift", text: source, protocols: all).map(\.type)
        #expect(Set(found) == ["A", "B", "C"], "\(found)")
    }

    @Test("Control: Info.plist's doors are found by key")
    func theInfoPlistScan() {
        let plist = "<dict><key>CFBundleName</key><string>x</string><key>UIApplicationShortcutItems</key><array/>"
            + "<key>NSUserActivityTypes</key><array/><key>UIApplicationSceneManifest</key><dict/></dict>"
        #expect(DirectionEntryPointRules.declaredDoors(infoPlist: plist) == ["UIApplicationSceneManifest", "UIApplicationShortcutItems", "NSUserActivityTypes"])
        #expect(DirectionEntryPointRules.declaredDoors(infoPlist: "<dict><key>UISceneDelegateClassName</key></dict>") == ["UISceneDelegateClassName"])
        #expect(DirectionEntryPointRules.declaredDoors(infoPlist: "<dict><key>CFBundleName</key></dict>").isEmpty)
    }

    // MARK: 3: the trace of B1

    private static func file(containing pattern: String, _ what: String) throws -> DirectionSources.File {
        try #require(try DirectionSources.app().first { try DirectionSources.contains(pattern, in: $0.bare) }, "\(what) moved: update T9 and entry.md §1.7")
    }

    private static func launcherFile() throws -> DirectionSources.File {
        try #require(try DirectionSources.app().first { $0.path == "Ryft/Features/Train/TrainCoordinator.swift" },
                     "TrainCoordinator.swift (WorkoutLauncher and the intents) moved: update T9's path and entry.md §1.7")
    }

    @Test("WorkoutLauncher.hasAccount and isRestoring default to { false }, and only RyftApp.swift assigns them")
    func launcherDefaults() throws {
        let launcher = try #require(try DirectionSources.slice(in: try Self.launcherFile().text, startingAt: #"\benum\s+WorkoutLauncher\b"#))
        for name in ["hasAccount", "isRestoring"] {
            let pattern = #"static\s+var\s+"# + name + #"\s*:\s*\(\)\s*->\s*Bool\s*=\s*\{\s*false\s*\}"#
            #expect(try DirectionSources.contains(pattern, in: launcher.bare), "\(name) no longer defaults to { false }: the intents are no longer inert")
            let assigning = try DirectionEntryPointRules.assigning(#"\bWorkoutLauncher\s*\.\s*"# + name, in: Self.appFiles())
            #expect(assigning == ["Ryft/App/RyftApp.swift"], "\(name) is assigned in \(assigning)")
        }
    }

    @Test("Control: an assignment of WorkoutLauncher.hasAccount is found in whichever file makes it, and a comparison is not")
    func assignmentScan() throws {
        let files: [(path: String, text: String)] = [
            ("A.swift", "WorkoutLauncher.hasAccount = { true }"), ("B.swift", "if WorkoutLauncher.hasAccount == nil {}"),
            ("C.swift", "// WorkoutLauncher.hasAccount = { true }"), ("D.swift", "WorkoutLauncher.isRestoring = { false }"),
        ]
        #expect(try DirectionEntryPointRules.assigning(#"\bWorkoutLauncher\s*\.\s*hasAccount"#, in: files) == ["A.swift"])
    }

    @Test("start reaches .shared only inside `if hasAccount(), tabsVisible`, and nothing comes before that")
    func startIsGated() throws {
        let start = try #require(try DirectionSources.slice(in: try Self.launcherFile().text, startingAt: #"static\s+func\s+start\s*\("#))
        let gate = try #require(try DirectionSources.slice(in: start.bare, startingAt: #"\bif\s+hasAccount\(\)\s*,\s*tabsVisible\b"#),
                                "start no longer has `if hasAccount(), tabsVisible`")
        let all = try DirectionSources.matches(#"\.shared\b"#, in: start.bare).count
        let gated = try DirectionSources.matches(#"\.shared\b"#, in: gate.bare).count
        #expect(all >= 1 && all == gated, ".shared in start: \(all), of which gated: \(gated)")
        let body = DirectionEntryPointRules.afterFirstBrace(start.bare)
        #expect(DirectionEntryPointRules.normalised(body).hasPrefix("if hasAccount(), tabsVisible {"), "something now comes before start's gate")
    }

    @Test("resume still builds .shared before its guard, and does nothing else before it: the known exception (R12, finding B1)")
    func resumeIsTheKnownException() throws {
        let resume = try #require(try DirectionSources.slice(in: try Self.launcherFile().text, startingAt: #"static\s+func\s+resume\s*\("#))
        let shared = (resume.bare as NSString).range(of: ".shared")
        let guarded = try #require(try DirectionSources.regex(#"\bguard\s+hasAccount\(\)\s*,\s*tabsVisible\b"#)
            .firstMatch(in: resume.bare, range: NSRange(location: 0, length: (resume.bare as NSString).length)), "resume has no guard")
        #expect(shared.location != NSNotFound, "resume no longer touches .shared at all")
        #expect(shared.location < guarded.range.location,
                "resume's .shared now comes after its guard: B1 is fixed on main. Update entry.md §1.7, R12 and the README note, then this test")
        // Everything before the guard: this statement, and no other name of the app (an `AppEnvironment.live`, an `Analytics` call).
        let open = (resume.bare as NSString).range(of: "{").location
        let before = (resume.bare as NSString).substring(with: NSRange(location: open + 1, length: guarded.range.location - open - 1))
        #expect(DirectionEntryPointRules.normalised(before) == "let c = coordinator ?? .shared", "before resume's guard: \(before)")
        #expect(try DirectionEntryPointRules.typeNames(in: before).isEmpty)
    }

    /// The names an intent may have: the framework's, `WorkoutChoice` (a plain enum of three cases) and the one launcher.
    nonisolated static let intentNames: Set<String> = [
        "AppIntent", "LocalizedStringResource", "IntentDescription", "IntentAuthenticationPolicy", "IntentResult", "ProvidesDialog",
        "WorkoutChoice", "WorkoutLauncher",
    ]

    @Test("The intents hand over to WorkoutLauncher and name nothing else of the app")
    func intentsOnlyCallTheLauncher() throws {
        let source = try Self.launcherFile().text
        let calls = [
            ("StartStrengthWorkoutIntent", "WorkoutLauncher.start("), ("OpenWorkoutIntent", "WorkoutLauncher.start("),
            ("ResumeWorkoutIntent", "WorkoutLauncher.resume("),
        ]
        for (name, call) in calls {
            let intent = try #require(try DirectionSources.slice(in: source, startingAt: #"struct\s+"# + name + #"\b"#), "\(name) not found")
            #expect(intent.bare.contains(call), "\(name) no longer calls \(call)")
            for word in [".shared", "TrainCoordinator", "TrainStore", "AuthService", "APIClient"] {
                #expect(!intent.bare.contains(word), "\(name) now names \(word): its trace in entry.md §1.7 no longer holds")
            }
            let named = try DirectionEntryPointRules.typeNames(in: intent.raw).subtracting(Self.intentNames).subtracting([name])
            #expect(named.isEmpty, "\(name) now names \(named.sorted()): assess it in entry.md §1.7")
        }
    }

    @Test("TrainCoordinator.init evaluates its sync `.shared` first, before RestActivityController.shared and endAll")
    func coordinatorInitOrder() throws {
        let file = try Self.file(containing: #"final\s+class\s+TrainCoordinator\b"#, "TrainCoordinator")
        let initializer = try #require(try DirectionSources.slice(in: file.text, startingAt: #"\binit\s*\(\s*sync\s*:"#), "TrainCoordinator.init(sync:) moved")
        let body = initializer.bare
        let first = (body as NSString).range(of: "self.sync = sync ?? .shared")
        let activity = (body as NSString).range(of: "RestActivityController.shared")
        let end = (body as NSString).range(of: "endAll(")
        #expect(first.location != NSNotFound && activity.location != NSNotFound && end.location != NSNotFound,
                "TrainCoordinator.init no longer reads as §1.7 traces it")
        #expect(first.location < activity.location && activity.location < end.location, "the order of TrainCoordinator.init changed")
        // And it is the first statement: nothing runs before the chain that §1.7 follows to the assertion.
        let afterBrace = DirectionEntryPointRules.afterFirstBrace(body)
        #expect(DirectionEntryPointRules.normalised(afterBrace).hasPrefix("self.sync = sync ?? .shared"),
                "something now runs before `self.sync = sync ?? .shared`")
    }

    @Test("TrainSyncService.init does only defaults reads and ConnectivityMonitor.shared before `store ?? .shared`")
    func syncServiceInitOrder() throws {
        let file = try Self.file(containing: #"final\s+class\s+TrainSyncService\b"#, "TrainSyncService")
        let initializer = try #require(try DirectionSources.slice(in: file.text, startingAt: #"\binit\s*\(\s*store\s*:\s*TrainStore\?"#),
                                       "TrainSyncService.init(store:) moved")
        let body = DirectionEntryPointRules.afterFirstBrace(initializer.bare) as NSString
        let storeAt = body.range(of: "self.store = store ?? .shared")
        try #require(storeAt.location != NSNotFound, "TrainSyncService.init no longer assigns `self.store = store ?? .shared`")
        let before = body.substring(to: storeAt.location)
        #expect(try DirectionSources.matches(#"\.shared\b"#, in: before).count == 1 && before.contains("connectivity ?? .shared"),
                ".shared before `store ?? .shared`: only `connectivity ?? .shared` may be there")
        let defaultsCalls = Set(try DirectionSources.captures(#"\bdefaults\s*\.\s*(\w+)"#, in: before))
        #expect(defaultsCalls.isSubset(of: ["stringArray", "dictionary"]), "defaults calls before the store: \(defaultsCalls.sorted())")
        for word in ["AppEnvironment", "AuthService", "Task", "Analytics", "URLSession", ".live", "Settings"] {
            #expect(!before.contains(word), "TrainSyncService.init names \(word) before the store")
        }
        let named = try DirectionEntryPointRules.typeNames(in: before).subtracting(["Self", "UUID", "ServerHold", "Date", "String"])
        #expect(named.isEmpty, "TrainSyncService.init names \(named.sorted()) before the store: assess it in entry.md §1.7")
    }

    @Test("TrainStore.shared keeps checksLaunchOrder: true, and the assert is the first statement of TrainStore.init(opening:)")
    func trainStoreKeepsItsAssert() throws {
        let declaration = #"static\s+let\s+shared\s*=\s*TrainStore\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)"#
        let store = try Self.file(containing: declaration, "TrainStore.shared")
        let shared = try #require(try DirectionSources.matches(declaration, in: store.bare).first.map { (store.bare as NSString).substring(with: $0.range) })
        #expect(try DirectionSources.contains(#"checksLaunchOrder\s*:\s*true\b"#, in: shared), "TrainStore.shared no longer checks the launch order")
        let initializer = try #require(try DirectionSources.slice(in: store.text, startingAt: #"\binit\s*\(\s*opening\s+config\b"#),
                                       "TrainStore.init(opening:) moved")
        let body = DirectionEntryPointRules.afterFirstBrace(initializer.bare)
        #expect(try DirectionSources.contains(#"^\s*assert\s*\(\s*!checksLaunchOrder\b"#, in: body),
                "the launch-order assert is no longer the first statement of TrainStore.init(opening:) in \(store.path)")
    }

    @Test("opensInLaunchOrder has exactly the escapes it has today: a resolved ledger, XCTest, and Xcode's previews")
    func opensInLaunchOrderEscapes() throws {
        let store = try Self.file(containing: #"static\s+let\s+shared\s*=\s*TrainStore\("#, "TrainStore.shared")
        let function = try #require(try DirectionSources.slice(in: store.text, startingAt: #"func\s+opensInLaunchOrder\b"#), "opensInLaunchOrder moved")
        let body = String(DirectionEntryPointRules.afterFirstBrace(function.raw).dropLast())
        let expected = #"ledgerResolved || environment["XCTestConfigurationFilePath"] != nil || environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1""#
        let actual = DirectionEntryPointRules.normalised(body)
        #expect(actual == expected, "the escapes of the launch-order assert changed: \(actual)")
    }

    @Test("Only AuthService sets resolvedAtLaunch")
    func onlyAuthServiceResolves() throws {
        let files = try Self.appFiles()
        let setting = try DirectionEntryPointRules.assigning(#"\.\s*resolvedAtLaunch"#, in: files)
        #expect(setting == ["Ryft/Auth/AuthService.swift"], "resolvedAtLaunch is set in \(setting)")
        let passing = try files.filter { try DirectionSources.contains(#"\bresolvedAtLaunch\s*:"#, in: DirectionSources.bare($0.text)) }.map(\.path)
        #expect(passing.isEmpty, "resolvedAtLaunch is passed as an argument in \(passing)")
    }

    @Test("AppDelegate and QuickActionSceneDelegate are named only where §1.7 says")
    func delegatesAreNamedInOnePlace() throws {
        let files = try DirectionSources.app()
        func naming(_ type: String) throws -> [String] {
            try files.filter { try DirectionSources.contains(#"\b"# + type + #"\b"#, in: $0.bare) }.map(\.path).sorted()
        }
        let delegate = try naming("AppDelegate")
        let sceneDelegate = try naming("QuickActionSceneDelegate")
        #expect(delegate == ["Ryft/App/RyftApp.swift", "Ryft/Push/AppDelegate.swift"], "\(delegate)")
        #expect(sceneDelegate == ["Ryft/Features/Train/TrainCoordinator.swift", "Ryft/Push/AppDelegate.swift"], "\(sceneDelegate)")
    }

    // MARK: 4: assertions are live

    @Test("Swift assertions are evaluated in the app module as built (a probe compiled into it)")
    func assertionsAreLive() {
        #expect(DirectionAssertionProbe.assertionsAreLive,
                "assert() is compiled out of the app module: TrainStore's launch-order assert would not stop the Resume intent")
    }

    @Test("The Debug configuration keeps SWIFT_OPTIMIZATION_LEVEL = \"-Onone\" in project.pbxproj")
    func debugIsNotOptimised() throws {
        let pbxproj = try DirectionSources.read("Ryft.xcodeproj/project.pbxproj")
        let levels = try DirectionEntryPointRules.debugOptimisation(pbxproj: pbxproj)
        #expect(!levels.isEmpty, "no Debug configuration sets SWIFT_OPTIMIZATION_LEVEL")
        #expect(levels.allSatisfy { $0 == "-Onone" }, "Debug sets \(levels): the launch-order assert would not stop the Resume intent")
    }

    @Test("Control: the build-setting scan reads Debug and Release apart")
    func theBuildSettingScan() throws {
        func project(debug: String, release: String) -> String {
            """
            /* Debug */ = {
                isa = XCBuildConfiguration;
                buildSettings = {
                    SWIFT_OPTIMIZATION_LEVEL = \(debug);
                    SWIFT_VERSION = 5.10;
                };
                name = Debug;
            };
            /* Release */ = {
                isa = XCBuildConfiguration;
                buildSettings = {
                    SWIFT_OPTIMIZATION_LEVEL = \(release);
                };
                name = Release;
            };
            """
        }
        #expect(try DirectionEntryPointRules.debugOptimisation(pbxproj: project(debug: "\"-Onone\"", release: "\"-O\"")) == ["-Onone"])
        #expect(try DirectionEntryPointRules.debugOptimisation(pbxproj: project(debug: "\"-O\"", release: "\"-Onone\"")) == ["-O"])
        #expect(try DirectionEntryPointRules.debugOptimisation(pbxproj: project(debug: "\"-Osize\"", release: "\"-O\"")) == ["-Osize"])
        #expect(try DirectionEntryPointRules.debugOptimisation(pbxproj: "isa = XCBuildConfiguration;\nbuildSettings = {\n};\nname = Debug;\n").isEmpty)
    }
}
#endif
