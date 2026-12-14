#if DEBUG
import Foundation
import Testing

/// The Profile row that leads back to the prototype (docs/work/2026-12-12-direction-ui/entry.md §2.4, security review): the one
/// line outside `Ryft/Direction/` that writes a prototype key, in the current app's Debug group
/// (`Ryft/Features/Profile/ProfileDeveloperGroup.swift`). It runs in the normal app, with its session, so it is read as text and
/// held to what §2.4 promises: it stores `direction.prototype = true` and nothing else, it names no other type of the prototype
/// or of the app but the accessibility announcement, it never calls `exit` (a swipe-away first takes the app to the background,
/// which saves pending writes and finishes uploads in flight), and it lies inside `#if DEBUG`.
enum DirectionProfileRowRules {
    static let label = "Open the Direction prototype"
    static let path = "Ryft/Features/Profile/ProfileDeveloperGroup.swift"
    /// The types the row's action may name: the prototype's defaults, and the system's announcement for VoiceOver.
    static let allowedNames: Set<String> = ["DirectionDefaults", "AccessibilityNotification", "Self"]

    static func problems(_ source: String) throws -> [String] {
        let bare = DirectionSources.bare(source)
        let debug = DirectionSources.debugLines(bare)
        let rows = try DirectionSources.slices(in: source, startingAt: #"GroupedRow\.action\("#).filter { $0.raw.contains("\"\(label)\"") }
        guard let row = rows.first, rows.count == 1 else { return ["found \(rows.count) rows labelled “\(label)” in \(path), expected one"] }
        var found: [String] = []
        if !(debug.indices.contains(row.firstLine) && debug[row.firstLine]) { found.append("the row is outside #if DEBUG") }
        if try DirectionSources.contains(#"\bexit\s*\("#, in: row.bare) { found.append("the row calls exit: it must only say how to relaunch") }
        // The action: exactly this one write, to this one key.
        let write = #"DirectionDefaults\s*\.\s*standard\s*\.\s*set\s*\(\s*true\s*,\s*forKey\s*:\s*DirectionDefaults\s*\.\s*prototypeKey\s*\)"#
        if try DirectionSources.matches(write, in: row.bare).count != 1 {
            found.append("the row must call exactly DirectionDefaults.standard.set(true, forKey: DirectionDefaults.prototypeKey) once")
        }
        let members = try DirectionSources.captures(#"DirectionDefaults\s*\.\s*(\w+)"#, in: row.bare)
        for member in members where !["standard", "prototypeKey", "set"].contains(member) {
            found.append("the row uses DirectionDefaults.\(member)")
        }
        let body = DirectionEntryPointRules.afterFirstBrace(row.bare)
        let named = try DirectionEntryPointRules.typeNames(in: body).subtracting(allowedNames)
        if !named.isEmpty { found.append("the row's action names \(named.sorted()): only \(allowedNames.sorted()) may be there") }
        for call in try DirectionSources.captures(#"\.\s*(reset|set|removeObject|removePersistentDomain)\s*\("#, in: body) where call != "set" {
            found.append("the row's action calls .\(call)(")
        }
        return found
    }
}

@MainActor
@Suite("The Profile row to the prototype")
struct DirectionProfileRowTests {
    @Test("The row stores direction.prototype = true, names nothing else, never exits, and is Debug only")
    func theRealRow() throws {
        let found = try DirectionProfileRowRules.problems(try DirectionSources.read(DirectionProfileRowRules.path))
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    private nonisolated static let write = "DirectionDefaults.standard.set(true, forKey: DirectionDefaults.prototypeKey)"

    private static func source(action: String? = nil, debug: Bool = true) -> String {
        let action = action ?? write
        let row = """
            struct G { func f() {
                GroupedRow.action(Text(verbatim: "Open the Direction prototype"),
                                  detail: shown ? Text(verbatim: Self.note) : nil) {
                    \(action)
                    shown = true
                    AccessibilityNotification.Announcement(Self.note).post()
                }
            } }
            """
        return debug ? "#if DEBUG\n\(row)\n#endif\n" : row
    }

    @Test("Control: the planted good row passes")
    func goodRowPasses() throws {
        #expect(try DirectionProfileRowRules.problems(Self.source()).isEmpty)
    }

    @Test("Control: each way the row could do more is caught")
    func badRowsAreCaught() throws {
        let cases: [(String, String, String)] = [
            ("an exit", Self.source(action: "DirectionDefaults.standard.set(true, forKey: DirectionDefaults.prototypeKey)\n exit(0)"), "calls exit"),
            ("a reset", Self.source(action: "DirectionDefaults.standard.reset()"), "exactly DirectionDefaults.standard.set"),
            ("a second key", Self.source(action: "DirectionDefaults.standard.set(true, forKey: DirectionDefaults.onboardedKey)"),
             "exactly DirectionDefaults.standard.set"),
            ("false instead of true", Self.source(action: "DirectionDefaults.standard.set(false, forKey: DirectionDefaults.prototypeKey)"),
             "exactly DirectionDefaults.standard.set"),
            ("an app type", Self.source(action: "DirectionDefaults.standard.set(true, forKey: DirectionDefaults.prototypeKey)\n AuthService.shared.signOut()"),
             "AuthService"),
            ("another prototype type", Self.source(action: Self.write + "\n DirectionLog.logger(\"x\")"), "DirectionLog"),
            ("a write by hand", Self.source(action: Self.write + "\n store.removeObject(forKey: k)"), "calls .removeObject"),
            ("outside #if DEBUG", Self.source(debug: false), "outside #if DEBUG"),
        ]
        for (what, source, expected) in cases {
            let found = try DirectionProfileRowRules.problems(source).joined(separator: "\n")
            #expect(found.contains(expected), "\(what): expected “\(expected)”, got “\(found.isEmpty ? "nothing" : found)”")
        }
        #expect(try DirectionProfileRowRules.problems("#if DEBUG\nstruct G {}\n#endif").first?.contains("found 0 rows") == true)
    }
}
#endif
