#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// T3 (docs/work/2026-12-12-direction-ui/entry.md §3, finding N1): the one piece of launch work the prototype keeps, the inert
/// background-task handlers. iOS wants a handler for each identifier in Info.plist before launch finishes; the prototype
/// registers one per identifier and each only completes its task with `success: false`. Never `BGTaskScheduler` itself: the
/// registrar is a parameter, and these tests pass a recorder (a second registration in the shared test process would raise).
///
/// What each test proves:
/// - one registration per identifier of `BGTaskSchedulerPermittedIdentifiers`, and exactly the three the app declares;
/// - each handler completes the (fake, `@MainActor`) task once with `success: false`, and sets no expiration handler;
/// - `DirectionHostApp(registerTasks:installTripwire:)` calls its two closures once each;
/// - by source, the live registrar passes `using: .main` and runs the handler inside `MainActor.assumeIsolated`, never `using: nil`.
@MainActor
@Suite("T3: the inert background tasks")
struct InertBackgroundTasksTests {
    // MARK: fakes

    /// A `BGTask` as the seam sees it (`BackgroundTaskHandle` is `@MainActor`, so the fake is too).
    @MainActor
    private final class FakeBackgroundTask: BackgroundTaskHandle {
        var expirationHandler: (() -> Void)?
        private(set) var completions: [Bool] = []

        func setTaskCompleted(success: Bool) {
            completions.append(success)
        }
    }

    /// What `BGTaskScheduler.register` would have been given. Not isolated: the registrar's type is a plain closure.
    private final class RegistrationRecorder {
        private(set) var identifiers: [String] = []
        private(set) var handlers: [String: @MainActor (BackgroundTaskHandle) -> Void] = [:]
        /// What the scheduler would answer (`false` when the identifier is not permitted or already registered).
        var answer = true

        func register(_ identifier: String, _ handler: @escaping @MainActor (BackgroundTaskHandle) -> Void) -> Bool {
            identifiers.append(identifier)
            handlers[identifier] = handler
            return answer
        }
    }

    /// The identifiers Info.plist declares today (`Ryft/Info.plist:5-10`); `BackgroundWork` registers the same three.
    private static let declared = ["dev.timkrebs.ryft.refresh", "dev.timkrebs.ryft.backfill", "dev.timkrebs.ryft.compact"]

    /// The app bundle the tests are hosted in, found through a class of the app, not through `Bundle.main`.
    private static func appBundle() throws -> Bundle {
        let bundle = Bundle(for: DirectionNetworkTripwire.self)
        try #require(bundle.bundleURL.pathExtension == "app", "the class is not in an app bundle: \(bundle.bundleURL.lastPathComponent)")
        return bundle
    }

    /// Read as text: `Ryft/Info.plist` is preprocessed (it has `#if RYFT_LOCAL_NETWORKING` lines), so it is not a valid plist as written.
    private static func infoPlistIdentifiers() throws -> [String] {
        let text = try DirectionSources.read("Ryft/Info.plist")
        let list = try #require(try DirectionSources.captures(
            #"<key>BGTaskSchedulerPermittedIdentifiers</key>\s*<array>([\s\S]*?)</array>"#, in: text).first,
                                "no BGTaskSchedulerPermittedIdentifiers in Info.plist")
        return try DirectionSources.captures(#"<string>([^<]+)</string>"#, in: list)
    }

    // MARK: the identifiers

    @Test("The permitted identifiers are the host bundle's Info.plist list: exactly the three the app declares")
    func permittedIdentifiers() throws {
        let fromBundle = InertBackgroundTasks.permittedIdentifiers(try Self.appBundle())
        #expect(fromBundle.sorted() == Self.declared.sorted(), "\(fromBundle)")
        let source = try Self.infoPlistIdentifiers().sorted()
        #expect(source == Self.declared.sorted(), "Ryft/Info.plist changed: update T3 and entry.md §1 row 33")
        #expect(fromBundle.sorted() == source)
    }

    @Test("A bundle with no list permits nothing")
    func noListNoIdentifiers() {
        #expect(InertBackgroundTasks.permittedIdentifiers(Bundle(for: RegistrationRecorder.self)).isEmpty)
    }

    // MARK: registration

    @Test("One registration per permitted identifier, none twice, none extra")
    func registersEachIdentifierOnce() throws {
        let permitted = InertBackgroundTasks.permittedIdentifiers(try Self.appBundle())
        let recorder = RegistrationRecorder()
        InertBackgroundTasks.register(identifiers: permitted, using: { recorder.register($0, $1) })
        #expect(recorder.identifiers.count == permitted.count)
        #expect(recorder.identifiers.sorted() == Self.declared.sorted())
        #expect(Set(recorder.identifiers).count == recorder.identifiers.count, "an identifier was registered twice: \(recorder.identifiers)")
    }

    @Test("Given other identifiers, it registers those and only those")
    func registersWhatItIsGiven() {
        let recorder = RegistrationRecorder()
        InertBackgroundTasks.register(identifiers: ["a.one", "a.two"], using: { recorder.register($0, $1) })
        #expect(recorder.identifiers == ["a.one", "a.two"])
        let none = RegistrationRecorder()
        InertBackgroundTasks.register(identifiers: [], using: { none.register($0, $1) })
        #expect(none.identifiers.isEmpty)
    }

    @Test("A refused registration is not retried and does not trap")
    func aRefusalIsNotRetried() {
        let recorder = RegistrationRecorder()
        recorder.answer = false
        InertBackgroundTasks.register(identifiers: Self.declared, using: { recorder.register($0, $1) })
        #expect(recorder.identifiers.sorted() == Self.declared.sorted())
    }

    // MARK: the handlers

    @Test("Every handler completes its task once with success false and sets no expiration handler")
    func everyHandlerCompletesItsTask() throws {
        let recorder = RegistrationRecorder()
        InertBackgroundTasks.register(identifiers: Self.declared, using: { recorder.register($0, $1) })
        for identifier in Self.declared {
            let handler = try #require(recorder.handlers[identifier], "no handler for \(identifier)")
            let task = FakeBackgroundTask()
            handler(task)
            #expect(task.completions == [false], "\(identifier): \(task.completions)")
            #expect(task.expirationHandler == nil, "\(identifier) set an expiration handler")
        }
    }

    @Test("A handler given a second task completes that one too, and the first is left alone")
    func handlersKeepNoState() throws {
        let recorder = RegistrationRecorder()
        InertBackgroundTasks.register(identifiers: [Self.declared[0]], using: { recorder.register($0, $1) })
        let handler = try #require(recorder.handlers[Self.declared[0]])
        let first = FakeBackgroundTask(), second = FakeBackgroundTask()
        handler(first)
        handler(second)
        #expect(first.completions == [false])
        #expect(second.completions == [false])
    }

    @Test("handle completes with success false, once, and nothing else")
    func handleCompletesOnce() {
        let task = FakeBackgroundTask()
        InertBackgroundTasks.handle(task)
        #expect(task.completions == [false])
        #expect(task.expirationHandler == nil)
    }

    // MARK: the host app's two closures

    @Test("DirectionHostApp calls its registrar and its tripwire installer once each, and nothing else is touched")
    func hostAppCallsItsSpies() {
        var registered = 0
        var installed = 0
        _ = DirectionHostApp(registerTasks: { registered += 1 }, installTripwire: { installed += 1 })
        #expect(registered == 1, "registerTasks ran \(registered) times")
        #expect(installed == 1, "installTripwire ran \(installed) times")
    }

    // MARK: isolation by source (finding N1)

    /// What the live registrar must look like, from the text of `enum InertBackgroundTasks`.
    nonisolated static func liveRegistrarProblems(_ block: String) throws -> [String] {
        var found: [String] = []
        let bare = DirectionSources.bare(block)
        let using = (bare as NSString).range(of: "using: .main")
        let isolated = (bare as NSString).range(of: "MainActor.assumeIsolated")
        if using.location == NSNotFound { found.append("the live registrar does not pass `using: .main`") }
        if try DirectionSources.contains(#"using:\s*nil\b"#, in: bare) {
            found.append("a registration passes `using: nil`: the handler would run off the main actor")
        }
        if isolated.location == NSNotFound { found.append("the launch handler does not run inside MainActor.assumeIsolated") }
        if using.location != NSNotFound, isolated.location != NSNotFound, using.location > isolated.location {
            found.append("`using: .main` must come before the handler closure that assumes the main actor")
        }
        if try !DirectionSources.contains(#"MainActor\.assumeIsolated\s*\{[^{}]*\("#, in: bare) {
            found.append("MainActor.assumeIsolated does not wrap a call of the handler")
        }
        if try !DirectionSources.contains(#"static\s+let\s+live\b"#, in: bare) { found.append("there is no `static let live` registrar") }
        return found
    }

    @Test("By source: the live registrar uses `using: .main` and MainActor.assumeIsolated, never `using: nil`")
    func theLiveRegistrarIsMainIsolated() throws {
        let source = try DirectionSources.read(DirectionLauncherShapeTests.launcherPath)
        let block = try #require(try DirectionSources.slice(in: source, startingAt: #"\benum\s+InertBackgroundTasks\b"#))
        let found = try Self.liveRegistrarProblems(block.raw)
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    private static let goodRegistrar = """
        enum InertBackgroundTasks {
            static let live: Register = { identifier, handler in
                BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
                    MainActor.assumeIsolated { handler(task) }
                }
            }
        }
        """

    @Test("Control: the live registrar's shape check passes the good form and catches each bad one")
    func theShapeCheckItself() throws {
        #expect(try Self.liveRegistrarProblems(Self.goodRegistrar).isEmpty)
        let bad: [(String, String, String)] = [
            ("a nil queue", Self.goodRegistrar.replacingOccurrences(of: "using: .main", with: "using: nil"), "using: nil"),
            ("a global queue", Self.goodRegistrar.replacingOccurrences(of: "using: .main", with: "using: .global()"), "using: .main"),
            ("no isolation hop", Self.goodRegistrar.replacingOccurrences(of: "MainActor.assumeIsolated { handler(task) }", with: "handler(task)"),
             "assumeIsolated"),
            ("a handler outside the hop",
             Self.goodRegistrar.replacingOccurrences(of: "MainActor.assumeIsolated { handler(task) }", with: "MainActor.assumeIsolated { }\n handler(task)"),
             "does not wrap a call"),
            ("a comment is not code", Self.goodRegistrar.replacingOccurrences(of: "using: .main", with: "using: nil // using: .main"), "using: nil"),
        ]
        for (what, block, expected) in bad {
            let found = try Self.liveRegistrarProblems(block).joined(separator: "\n")
            #expect(found.contains(expected), "\(what): expected “\(expected)”, got “\(found)”")
        }
    }
}
#endif
