import Foundation
import Testing

/// T7 (docs/work/2026-12-12-direction-ui/entry.md §2.5, §3; Direction F1): the Debug host of the prototype (its scenarios, fixtures,
/// controls, root and launch switch) is wrapped whole in `#if DEBUG … #endif`, so a Release build compiles none of it; the view
/// layer (`Design/`, `Components/` and `Screens/`) is not, so a Release build compiles the screens. The paths are an allowlist:
/// every Swift file under a listed path is wrapped whole, and every other Swift file under `Ryft/Direction/` is not.
///
/// "Wrapped whole" is a function of a file's text: it begins, after its leading comments, with `#if DEBUG`; the `#endif` that
/// closes it is the file's last line; and no `#else` or `#elseif` at the top level gives Release a branch of its own.
///
/// Not wrapped in `#if DEBUG` itself, because it only reads text: Release test builds, if they ever exist, still run it.
enum DirectionDebugOnlyRules {
    /// The Debug-only paths, from the repository root. A folder ends with `/` and covers every file below it; a file is exact.
    static let debugOnly: [String] = [
        "Ryft/Direction/Mock/",
        "Ryft/Direction/Scenario/",
        "Ryft/Direction/Controls/",
        "Ryft/Direction/Root/",
        "Ryft/Direction/Components/Gallery/",
        "Ryft/Direction/Design/DirectionSpecimen.swift",
        "Ryft/Direction/Launch/",
        "Ryft/Direction/Screens/Onboarding/DirectionOnboardingChoices.swift",
        "Ryft/Direction/Screens/Onboarding/DirectionOnboardingPreviews.swift",
    ]

    /// Whether `path` lies under a listed folder or is a listed file.
    static func isDebugOnly(_ path: String, list: [String] = debugOnly) -> Bool {
        list.contains { $0.hasSuffix("/") ? path.hasPrefix($0) : path == $0 }
    }

    /// What is wrong with a file of the view layer: it must not be wrapped whole, or a Release build loses it.
    static func liftedProblems(path: String, text: String) -> [String] {
        let lines = DirectionSources.bare(text).components(separatedBy: "\n")
        // A Release import alone can't preserve a view. Preview companions belong on the Debug-only list.
        let source = lines.filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("import ") }.joined(separator: "\n")
        guard problems(path: path, text: source).isEmpty else { return [] }
        return ["\(path): is wrapped whole in #if DEBUG, but it isn't on the Debug-only list: the view layer compiles in Release"]
    }

    /// What is wrong with a Debug-only file: everything that would let Release compile a part of it.
    static func problems(path: String, text: String) -> [String] {
        // Comments and string literals blanked, so a comment never counts and a `"#endif"` in a string never closes anything.
        let lines = DirectionSources.bare(text).components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let code = lines.enumerated().filter { !$0.element.isEmpty }
        guard let first = code.first, let last = code.last else { return ["\(path): has no code, so no #if DEBUG"] }
        var found: [String] = []
        if first.element != "#if DEBUG" {
            found.append("\(path):\(first.offset + 1): begins with “\(first.element)”, not `#if DEBUG`")
        }
        if last.element != "#endif" {
            found.append("\(path):\(last.offset + 1): ends with “\(last.element)”, not `#endif`")
        }
        var depth = 0
        for (index, line) in code.map({ ($0.offset, $0.element) }) {
            if line.hasPrefix("#if ") || line == "#if" {
                depth += 1
            } else if line.hasPrefix("#endif") {
                depth -= 1
                if depth == 0, index != last.offset { found.append("\(path):\(index + 1): the #if DEBUG closes here, and code follows") }
            } else if line.hasPrefix("#else") || line.hasPrefix("#elseif") {
                if depth == 1 { found.append("\(path):\(index + 1): a top-level \(line): Release would compile a branch of it") }
            }
        }
        if depth != 0 { found.append("\(path): its #if and #endif don't balance (depth \(depth) at the end)") }
        return found
    }
}

@MainActor
@Suite("T7: the prototype's Debug host is Debug only, its view layer is not")
struct DirectionDebugOnlyTests {
    @Test("Every Swift file under a Debug-only path is one #if DEBUG … #endif")
    func debugOnlyFilesAreWrapped() throws {
        let files = try DirectionSources.direction().filter { DirectionDebugOnlyRules.isDebugOnly($0.path) }
        #expect(files.count >= 10, "only \(files.count) Debug-only sources found")
        let found = files.flatMap { DirectionDebugOnlyRules.problems(path: $0.path, text: $0.text) }
        #expect(found.isEmpty, "\(found.count) problems:\n\(found.joined(separator: "\n"))")
    }

    @Test("Every other Swift file under Ryft/Direction/ is not wrapped whole: the view layer compiles in Release")
    func viewLayerIsLifted() throws {
        let files = try DirectionSources.direction().filter { !DirectionDebugOnlyRules.isDebugOnly($0.path) }
        #expect(files.count >= 50, "only \(files.count) view-layer sources found")
        for folder in ["Ryft/Direction/Design/", "Ryft/Direction/Components/", "Ryft/Direction/Screens/"] {
            #expect(files.contains { $0.path.hasPrefix(folder) }, "no view-layer file under \(folder)")
        }
        let found = files.flatMap { DirectionDebugOnlyRules.liftedProblems(path: $0.path, text: $0.text) }
        #expect(found.isEmpty, "\(found.count) problems:\n\(found.joined(separator: "\n"))")
    }

    @Test("Every Debug-only path exists, so the list can't go stale")
    func everyListedPathExists() throws {
        let paths = try DirectionSources.direction().map(\.path)
        for entry in DirectionDebugOnlyRules.debugOnly {
            #expect(paths.contains { entry.hasSuffix("/") ? $0.hasPrefix(entry) : $0 == entry }, "\(entry) matches no Swift file")
        }
    }

    @Test func trainingImportEntryIsDebugOnly() throws {
        for path in ["Ryft/Direction/Screens/Profile/DirectionProfile.swift", "Ryft/Direction/Screens/Profile/DirectionProfileLivePages.swift",
                     "Ryft/DirectionLive/DirectionLiveProfile.swift"] {
            let file = try DirectionSources.file(path)
            let flags = DirectionSources.debugLines(file.bare)
            let lines = file.code.components(separatedBy: "\n")
            let entry = lines.indices.filter { lines[$0].contains("debugImport") || lines[$0].contains("Training import (debug)") }
            #expect(!entry.isEmpty && entry.allSatisfy { flags[$0] }, "\(path) must guard the import entry with #if DEBUG")
        }
    }

    // MARK: control cases

    private static func problems(_ text: String) -> [String] {
        DirectionDebugOnlyRules.problems(path: "Planted.swift", text: text)
    }

    @Test("Control: a wrapped file passes, with leading comments, blank lines, nested conditions and a trailing comment")
    func wrappedFilesPass() {
        #expect(Self.problems("#if DEBUG\nimport SwiftUI\nstruct A {}\n#endif\n").isEmpty)
        #expect(Self.problems("// The header.\n/// A doc comment.\n/* block */\n\n#if DEBUG\nstruct A {}\n#endif // DEBUG\n").isEmpty)
        #expect(Self.problems("#if DEBUG\n#if os(iOS)\nstruct A {}\n#else\nstruct B {}\n#endif\n#endif\n").isEmpty)
        #expect(Self.problems("#if DEBUG\nlet s = \"#endif\"\n#endif").isEmpty)
    }

    struct Planted: Sendable, CustomTestStringConvertible {
        let label: String
        let source: String
        let expected: String

        var testDescription: String { label }
    }

    nonisolated static let broken: [Planted] = [
        Planted(label: "no wrapper", source: "import SwiftUI\nstruct A {}\n", expected: "not `#if DEBUG`"),
        Planted(label: "an import before the wrapper", source: "import SwiftUI\n#if DEBUG\nstruct A {}\n#endif\n", expected: "not `#if DEBUG`"),
        Planted(label: "another condition", source: "#if DEBUG || TESTING\nstruct A {}\n#endif\n", expected: "not `#if DEBUG`"),
        Planted(label: "the negation", source: "#if !DEBUG\nstruct A {}\n#endif\n", expected: "not `#if DEBUG`"),
        Planted(label: "code after the #endif", source: "#if DEBUG\nstruct A {}\n#endif\nstruct B {}\n", expected: "not `#endif`"),
        Planted(label: "a second block after the first", source: "#if DEBUG\nstruct A {}\n#endif\n#if DEBUG\nstruct B {}\n#endif\n",
                expected: "closes here, and code follows"),
        Planted(label: "a Release branch", source: "#if DEBUG\nstruct A {}\n#else\nstruct B {}\n#endif\n", expected: "a top-level #else"),
        Planted(label: "an #elseif at the top", source: "#if DEBUG\nstruct A {}\n#elseif TESTING\nstruct B {}\n#endif\n", expected: "a top-level #elseif"),
        Planted(label: "no #endif", source: "#if DEBUG\nstruct A {}\n", expected: "not `#endif`"),
        Planted(label: "a file of comments only", source: "// nothing\n/* here */\n", expected: "no #if DEBUG"),
        Planted(label: "an empty file", source: "", expected: "no #if DEBUG"),
        Planted(label: "the directive only in a comment", source: "// #if DEBUG\nstruct A {}\n// #endif\n", expected: "not `#if DEBUG`"),
    ]

    @Test("Control: each way a Debug-only file can compile in Release is caught", arguments: broken)
    func brokenFilesAreCaught(_ planted: Planted) {
        let found = Self.problems(planted.source).joined(separator: "\n")
        #expect(found.contains(planted.expected), "“\(planted.label)”: expected “\(planted.expected)”, got “\(found.isEmpty ? "nothing" : found)”")
    }

    /// View-layer files: what stays lifted, and what would drop out of Release.
    nonisolated static let lifted: [Planted] = [
        Planted(label: "no condition at all", source: "import SwiftUI\nstruct A {}\n", expected: ""),
        Planted(label: "previews in their own #if DEBUG", source: "import SwiftUI\nstruct A {}\n\n#if DEBUG\n#Preview { A() }\n#endif\n",
                expected: ""),
        Planted(label: "a file of previews after its import", source: "// header\nimport SwiftUI\n\n#if DEBUG\n#Preview { A() }\n#endif\n",
                expected: "isn't on the Debug-only list"),
        Planted(label: "only an import in Release", source: "import SwiftUI\n#if DEBUG\nstruct A {}\n#endif\n",
                expected: "isn't on the Debug-only list"),
        Planted(label: "wrapped whole", source: "#if DEBUG\nimport SwiftUI\nstruct A {}\n#endif\n", expected: "isn't on the Debug-only list"),
        Planted(label: "wrapped whole behind a header comment", source: "// The view.\n#if DEBUG\nimport SwiftUI\nstruct A {}\n#endif // DEBUG\n",
                expected: "isn't on the Debug-only list"),
    ]

    @Test("Control: a view-layer file that is wrapped whole is caught; one with Debug-only previews passes", arguments: lifted)
    func liftedFilesStayLifted(_ planted: Planted) {
        let found = DirectionDebugOnlyRules.liftedProblems(path: "Ryft/Direction/Screens/Planted.swift", text: planted.source)
            .joined(separator: "\n")
        if planted.expected.isEmpty {
            #expect(found.isEmpty, "“\(planted.label)” was caught: \(found)")
        } else {
            #expect(found.contains(planted.expected), "“\(planted.label)”: expected “\(planted.expected)”, got “\(found.isEmpty ? "nothing" : found)”")
        }
    }

    @Test("Control: a listed folder covers the files below it, a listed file only itself", arguments: [
        ("Ryft/Direction/Mock/DirectionDeviceFixtures.swift", true),
        ("Ryft/Direction/Scenario/Nested/A.swift", true),
        ("Ryft/Direction/Components/Gallery/DirectionComponentCatalog.swift", true),
        ("Ryft/Direction/Design/DirectionSpecimen.swift", true),
        ("Ryft/Direction/Launch/DirectionSwitch.swift", true),
        ("Ryft/Direction/MockData/A.swift", false),
        ("Ryft/Direction/Components/Controls/DirectionTabBar.swift", false),
        ("Ryft/Direction/Design/DirectionSpecimenSample.swift", false),
        ("Ryft/Direction/Design/DirectionTheme.swift", false),
        ("Ryft/Direction/Launch/DirectionOther.swift", true),
        ("Ryft/Direction/Screens/DirectionAppShell.swift", false),
        ("Ryft/Other/Direction/Mock/A.swift", false),
    ])
    func allowlistMatching(_ path: String, _ debugOnly: Bool) {
        #expect(DirectionDebugOnlyRules.isDebugOnly(path) == debugOnly, "\(path)")
    }
}
