import Foundation
import Testing

/// Plan criterion 1 (docs/work/2026-12-12-direction-ui/plan.md, Slice 1): no literal colour and no literal font size in
/// `Ryft/Direction/` outside `Ryft/Direction/Design/`. Colours and sizes live in the tokens and the type styles, so a value that
/// Figma changes changes in one place, and a screen can't drift from the design by a hex typed into it.
///
/// A colour literal is any of the forms that build a colour from components or a hex number (`Color(red:`, `Color(.sRGB`,
/// `Color(white:`, `Color(hex`, `UIColor(red:`, `CGColor(red:`, `.init(red:`, `#colorLiteral`) or a six- or eight-digit hex
/// integer. A font-size literal is a `.system(size:`, `Font.custom(`, `.custom(`, `UIFont(name:` or `UIFont.…(ofSize:`.
/// `Color.clear`, a named token, `UIColor.systemBackground` and a Dynamic Type style (`.font(.body)`) are not literals.
/// Comments and strings are blanked first, so a hex named in a comment or a string is fine.
enum DirectionLiteralRules {
    static let designFolder = "Ryft/Direction/Design/"

    static let colourForms: [(label: String, pattern: String)] = [
        ("Color(red:", #"\bColor\s*\(\s*red\s*:"#),
        ("Color(.sRGB …)", #"\bColor\s*\(\s*\.(?:sRGB|sRGBLinear|displayP3)\b"#),
        ("Color(white:", #"\bColor\s*\(\s*white\s*:"#),
        ("Color(hue:", #"\bColor\s*\(\s*hue\s*:"#),
        ("Color(hex", #"\bColor\s*\(\s*hex\b"#),
        ("Color(cgColor:", #"\bColor\s*\(\s*cgColor\s*:"#),
        ("UIColor(red:", #"\bUIColor\s*\(\s*(?:red|white|hue|displayP3Red)\s*:"#),
        ("CGColor(red:", #"\bCGColor\s*\(\s*(?:red|srgbRed|gray|genericGray)\s*:"#),
        (".init(red:", #"\.init\s*\(\s*(?:red|white|hue)\s*:"#),
        ("#colorLiteral", #"#colorLiteral\b"#),
        ("a hex colour number", #"\b0[xX][0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?\b"#),
    ]

    static let fontForms: [(label: String, pattern: String)] = [
        (".system(size:", #"\.system\s*\(\s*size\s*:"#),
        ("Font.custom(", #"\bFont\s*\.\s*custom\s*\("#),
        (".custom(", #"\.custom\s*\("#),
        ("UIFont(name:", #"\bUIFont\s*\(\s*name\s*:"#),
        ("UIFont.…(ofSize:", #"\bUIFont\s*\.\s*\w+\s*\(\s*ofSize\s*:"#),
    ]

    /// The literals in a source, or none when it is under `Ryft/Direction/Design/`, where they live.
    static func violations(path: String, text: String) throws -> [String] {
        if path.hasPrefix(designFolder) { return [] }
        let bare = DirectionSources.bare(text)
        var found: [String] = []
        for (label, pattern) in colourForms + fontForms {
            for match in try DirectionSources.matches(pattern, in: bare) {
                found.append("\(path):\(DirectionSources.line(ofOffset: match.range.location, in: bare) + 1): literal \(label)")
            }
        }
        return found
    }
}

@MainActor
@Suite("Direction: no literal colour or font size outside Design/")
struct DirectionLiteralScanTests {
    @Test("No file under Ryft/Direction/ outside Design/ spells a colour or a font size")
    func noLiterals() throws {
        let files = try DirectionSources.direction().filter { !$0.path.hasPrefix(DirectionLiteralRules.designFolder) }
        #expect(files.count >= 5, "only \(files.count) sources outside Design/ found")
        let found = try files.flatMap { try DirectionLiteralRules.violations(path: $0.path, text: $0.text) }
        #expect(found.isEmpty, "\(found.count) literals:\n\(found.joined(separator: "\n"))")
    }

    @Test("The literals do live in Design/: the scan's patterns see the tokens' hex numbers and Color(.sRGB …)")
    func designHoldsThem() throws {
        let design = try DirectionSources.direction().filter { $0.path.hasPrefix(DirectionLiteralRules.designFolder) }
        #expect(!design.isEmpty)
        var seen: Set<String> = []
        for file in design {
            for (label, pattern) in DirectionLiteralRules.colourForms + DirectionLiteralRules.fontForms
            where try DirectionSources.contains(pattern, in: file.bare) {
                seen.insert(label)
            }
        }
        #expect(seen.contains("a hex colour number"), "no hex number in Design/: the tokens moved? \(seen.sorted())")
        #expect(seen.contains("Color(.sRGB …)"), "no Color(.sRGB …) in Design/: \(seen.sorted())")
        #expect(seen.contains(".system(size:"), "no .system(size:) in Design/: the type styles moved? \(seen.sorted())")
    }

    // MARK: control cases

    private static func found(_ body: String, path: String = "Ryft/Direction/Root/Planted.swift") throws -> [String] {
        try DirectionLiteralRules.violations(path: path, text: body)
    }

    struct Planted: Sendable, CustomTestStringConvertible {
        let snippet: String
        let expected: String

        var testDescription: String { snippet }
    }

    nonisolated static let forbidden: [Planted] = [
        Planted(snippet: "let c = Color(red: 0.2, green: 0.3, blue: 0.4)", expected: "Color(red:"),
        Planted(snippet: "let c = Color(.sRGB, red: 0.2, green: 0.3, blue: 0.4, opacity: 1)", expected: "Color(.sRGB"),
        Planted(snippet: "let c = Color(.displayP3, red: 1, green: 0, blue: 0)", expected: "Color(.sRGB"),
        Planted(snippet: "let c = Color(white: 0.9)", expected: "Color(white:"),
        Planted(snippet: "let c = Color(hue: 0.5, saturation: 1, brightness: 1)", expected: "Color(hue:"),
        Planted(snippet: "let c = Color(hex: 0xD1FA38)", expected: "Color(hex"),
        Planted(snippet: "let c = Color(hex: \"D1FA38\")", expected: "Color(hex"),
        Planted(snippet: "let c = Color(cgColor: cg)", expected: "Color(cgColor:"),
        Planted(snippet: "let c = UIColor(red: 1, green: 0, blue: 0, alpha: 1)", expected: "UIColor(red:"),
        Planted(snippet: "let c = UIColor(white: 0.5, alpha: 1)", expected: "UIColor(red:"),
        Planted(snippet: "let c = CGColor(red: 1, green: 0, blue: 0, alpha: 1)", expected: "CGColor(red:"),
        Planted(snippet: "let c: Color = .init(red: 1, green: 0, blue: 0)", expected: ".init(red:"),
        Planted(snippet: "let c = #colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)", expected: "#colorLiteral"),
        Planted(snippet: "let hex: UInt32 = 0xD1FA38", expected: "hex colour number"),
        Planted(snippet: "let hex = 0xD1FA38FF", expected: "hex colour number"),
        Planted(snippet: "Text(verbatim: \"x\").font(.system(size: 14, weight: .semibold))", expected: ".system(size:"),
        Planted(snippet: "let f = Font.system(size: 14)", expected: ".system(size:"),
        Planted(snippet: "let f = Font.custom(\"Inter\", size: 14)", expected: "Font.custom("),
        Planted(snippet: "Text(verbatim: \"x\").font(.custom(\"Inter18pt-Regular\", size: 14))", expected: ".custom("),
        Planted(snippet: "let f = UIFont(name: \"Inter\", size: 14)", expected: "UIFont(name:"),
        Planted(snippet: "let f = UIFont.systemFont(ofSize: 14)", expected: "UIFont.…(ofSize:"),
        Planted(snippet: "let f = UIFont.monospacedSystemFont(ofSize: 12, weight: .regular)", expected: "UIFont.…(ofSize:"),
    ]

    @Test("Control: each literal colour and font size is caught outside Design/", arguments: forbidden)
    func forbiddenFormsAreCaught(_ planted: Planted) throws {
        let found = try Self.found(planted.snippet).joined(separator: "\n")
        #expect(found.contains(planted.expected), "“\(planted.snippet)” was not caught as “\(planted.expected)”: \(found.isEmpty ? "nothing" : found)")
    }

    @Test("Control: the same literals pass under Design/")
    func designMayHaveThem() throws {
        for planted in Self.forbidden {
            #expect(try Self.found(planted.snippet, path: "Ryft/Direction/Design/DirectionColor.swift").isEmpty, "\(planted.snippet)")
        }
        #expect(try Self.found("let c = Color(red: 1, green: 0, blue: 0)", path: "Ryft/Direction/Design/Generated/DirectionBodyFigure.swift").isEmpty)
    }

    nonisolated static let allowed: [String] = [
        "let c = DirectionColor.cloud",
        "Color.clear.foregroundStyle(DirectionColor.carbon)",
        "let c = DirectionColorToken.volt.color",
        "Text(verbatim: \"x\").directionText(.bodyL)",
        "Text(verbatim: \"x\").font(.body)",
        "Text(verbatim: \"x\").font(.caption2.weight(.semibold))",
        "let c = UIColor.systemBackground",
        "let c = Color(uiColor: .label)",
        "let mask = 0xFF",
        "let flags = 0x7B",
        "let i: UInt32 = 0x1234",
        "let c = 0b1010",
        "let r = DirectionRadius.card",
        "// Color(red: 1, green: 0, blue: 0), 0xD1FA38, .system(size: 14) and UIFont(name: \"x\", size: 1)",
        "/// #colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)\nlet x = 1",
        "let s = \"Color(red: 1) 0xD1FA38 .system(size: 14)\"",
        "Text(verbatim: \"0xD1FA38\")",
        "let size = UIFontMetrics.default.scaledValue(for: style.size)",
    ]

    @Test("Control: tokens, Dynamic Type styles, system colours, short hex integers, comments and strings pass", arguments: allowed)
    func allowedFormsPass(_ snippet: String) throws {
        let found = try Self.found(snippet)
        #expect(found.isEmpty, "“\(snippet)” was caught: \(found)")
    }
}
