import Foundation
import Testing

/// T7 (docs/work/2026-12-12-direction-ui/entry.md §2.5, §3): every Swift file under `Ryft/Direction/` is wrapped whole in
/// `#if DEBUG … #endif`, so a Release build compiles none of the prototype. The rule is a function of a file's text: it begins,
/// after its leading comments, with `#if DEBUG`; the `#endif` that closes it is the file's last line; and no `#else` or `#elseif`
/// at the top level gives Release a branch of its own.
///
/// Not wrapped in `#if DEBUG` itself, because it only reads text: Release test builds, if they ever exist, still run it.
enum DirectionDebugOnlyRules {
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
@Suite("T7: the prototype is Debug only")
struct DirectionDebugOnlyTests {
    @Test("Every Swift file under Ryft/Direction/ is one #if DEBUG … #endif")
    func everyFileIsWrapped() throws {
        let files = try DirectionSources.direction()
        #expect(files.count >= 10, "only \(files.count) Direction sources found")
        let found = files.flatMap { DirectionDebugOnlyRules.problems(path: $0.path, text: $0.text) }
        #expect(found.isEmpty, "\(found.count) problems:\n\(found.joined(separator: "\n"))")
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

    @Test("Control: each way a file can compile in Release is caught", arguments: broken)
    func brokenFilesAreCaught(_ planted: Planted) {
        let found = Self.problems(planted.source).joined(separator: "\n")
        #expect(found.contains(planted.expected), "“\(planted.label)”: expected “\(planted.expected)”, got “\(found.isEmpty ? "nothing" : found)”")
    }
}
