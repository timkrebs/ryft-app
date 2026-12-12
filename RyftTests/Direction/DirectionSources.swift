import Foundation

/// What the Direction scan tests (T2, T4, T5, T7, T9, the literal scan and the presentation mirror) read: the repository's
/// sources and docs, from the path of this file, with the repo's existing helpers for comments (`NocturneGateComponentsTests.code`)
/// and for comments plus string literals (`PresentationScan.blanked`). Nothing here asserts; it only finds things.
///
/// Three views of one file, because the scans differ in what they must not see:
/// - `text`: the file as written;
/// - `code`: `//` comments removed (strings stay, so a key or a subsystem literal can be read);
/// - `bare`: comments and string literals turned into spaces, same length and same line breaks as `text` (`blanked` keeps
///   every UTF-16 offset), so a banned API named in a comment or a string never counts, and an offset found in `bare`
///   points at the same place in `text`.
@MainActor
enum DirectionSources {
    struct File {
        /// From the repository root: `Ryft/Direction/Launch/DirectionSwitch.swift`.
        let path: String
        let text: String

        /// `//` comments removed, line for line (the existing helper; `/* */` comments stay, use `bare` where that matters).
        @MainActor var code: String { NocturneGateComponentsTests.code(text) }
        var bare: String { DirectionSources.bare(text) }
    }

    /// A piece of a source: from where a declaration starts to the `}` that closes its body.
    struct Slice {
        let raw: String
        let bare: String
        /// 0-based line of its first character in the file.
        let firstLine: Int
        /// Its UTF-16 range in the text it was cut from (the same in the raw and the blanked text).
        let range: NSRange
    }

    nonisolated static let repo = NocturneGateComponentsTests.repo
    static let directionFolder = "Ryft/Direction"

    // MARK: reading

    static func read(_ path: String) throws -> String {
        try String(contentsOf: repo.appendingPathComponent(path), encoding: .utf8)
    }

    static func file(_ path: String) throws -> File {
        File(path: path, text: try read(path))
    }

    /// Every Swift file under `folder` (from the repo root), sorted by path.
    static func files(under folder: String) throws -> [File] {
        let root = repo.appendingPathComponent(folder)
        let names = try FileManager.default.subpathsOfDirectory(atPath: root.path).filter { $0.hasSuffix(".swift") }.sorted()
        return try names.map { File(path: "\(folder)/\($0)", text: try String(contentsOf: root.appendingPathComponent($0), encoding: .utf8)) }
    }

    /// The prototype's sources, `Ryft/Direction/**`.
    static func direction() throws -> [File] {
        try files(under: directionFolder)
    }

    private static var appCache: [File]?

    /// The folders the Ryft app target compiles: its `fileSystemSynchronizedGroups` in `project.pbxproj` (`Shared` and `Ryft`
    /// today). `Shared/` is compiled into the app and the widget alike, so its types are app types too.
    static func appFolders() throws -> [String] {
        let folders = try synchronizedFolders(pbxproj: read("Ryft.xcodeproj/project.pbxproj"), target: "Ryft")
        for folder in folders where !FileManager.default.fileExists(atPath: repo.appendingPathComponent(folder).path) {
            throw FolderError.missing(folder)
        }
        return folders
    }

    enum FolderError: Error { case missing(String) }

    /// The names of the synchronized groups of the native target `target` (the comment after each group's ID).
    nonisolated static func synchronizedFolders(pbxproj: String, target: String) throws -> [String] {
        let pattern = #"fileSystemSynchronizedGroups = \(([^)]*)\);\s*name = "# + NSRegularExpression.escapedPattern(for: target) + ";"
        guard let list = try captures(pattern, in: pbxproj).first else { return [] }
        return try captures(#"/\* ([^*]+?) \*/"#, in: list)
    }

    /// The app's sources: everything the Ryft target compiles (`appFolders()`) except `Ryft/Direction/`. Read once per test process.
    static func app() throws -> [File] {
        if let appCache { return appCache }
        let found = try appFolders().flatMap { try files(under: $0) }.filter { !$0.path.hasPrefix("\(directionFolder)/") }
        appCache = found
        return found
    }

    // MARK: blanking and searching

    nonisolated static func bare(_ text: String) -> String {
        String(decoding: PresentationScan.blanked(Array(text.utf16)), as: UTF16.self)
    }

    nonisolated static func regex(_ pattern: String, options: NSRegularExpression.Options = []) throws -> NSRegularExpression {
        try NSRegularExpression(pattern: pattern, options: options)
    }

    /// Every match of `pattern` in `text`.
    nonisolated static func matches(_ pattern: String, in text: String, options: NSRegularExpression.Options = []) throws
        -> [NSTextCheckingResult] {
        try regex(pattern, options: options).matches(in: text, range: NSRange(location: 0, length: (text as NSString).length))
    }

    /// The text of capture group `group` of every match.
    nonisolated static func captures(_ pattern: String, group: Int = 1, in text: String, options: NSRegularExpression.Options = []) throws
        -> [String] {
        let ns = text as NSString
        return try matches(pattern, in: text, options: options).compactMap { match in
            match.range(at: group).location == NSNotFound ? nil : ns.substring(with: match.range(at: group))
        }
    }

    nonisolated static func contains(_ pattern: String, in text: String) throws -> Bool {
        try regex(pattern).firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) != nil
    }

    /// 0-based line of the UTF-16 offset `offset` in `text`.
    nonisolated static func line(ofOffset offset: Int, in text: String) -> Int {
        text.utf16.prefix(offset).filter { $0 == 0x0A }.count
    }

    /// From the first match of `pattern` (found in the blanked text) to the `}` that closes the first `{` after it.
    /// The header (`struct X: App {`) is part of the slice, so what a type conforms to is in it.
    nonisolated static func slice(in text: String, startingAt pattern: String) throws -> Slice? {
        try slices(in: text, startingAt: pattern).first
    }

    /// One slice for every match of `pattern` that has a `{ … }` after it (a match without a body is left out).
    nonisolated static func slices(in text: String, startingAt pattern: String) throws -> [Slice] {
        let bare = Self.bare(text)
        let units = Array(bare.utf16)
        let open: UInt16 = 0x7B, close: UInt16 = 0x7D
        var found: [Slice] = []
        for match in try regex(pattern).matches(in: bare, range: NSRange(location: 0, length: units.count)) {
            var index = match.range.location + match.range.length
            while index < units.count, units[index] != open { index += 1 }
            guard index < units.count else { continue }
            var depth = 0
            var end = index
            while end < units.count {
                if units[end] == open { depth += 1 } else if units[end] == close {
                    depth -= 1
                    if depth == 0 { break }
                }
                end += 1
            }
            guard end < units.count else { continue }
            let range = NSRange(location: match.range.location, length: end + 1 - match.range.location)
            found.append(Slice(raw: (text as NSString).substring(with: range), bare: (bare as NSString).substring(with: range),
                               firstLine: units[..<match.range.location].filter { $0 == 0x0A }.count, range: range))
        }
        return found
    }

    // MARK: conditional compilation

    /// For each line of `code` (comments and strings already blanked): whether it lies in the active branch of an `#if DEBUG`
    /// (or the `#else` of an `#if !DEBUG`). Other `#if`s inherit what surrounds them. The directive lines count as inside
    /// when the block they open or close is.
    nonisolated static func debugLines(_ code: String) -> [Bool] {
        var stack: [(condition: Bool?, active: Bool)] = []
        var result: [Bool] = []
        for line in code.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let outer = stack.last?.active ?? false
            if trimmed.hasPrefix("#if ") {
                let condition = String(trimmed.dropFirst(4)).trimmingCharacters(in: .whitespaces)
                switch condition {
                case "DEBUG": stack.append((true, true))
                case "!DEBUG": stack.append((false, false))
                default: stack.append((nil, outer))
                }
                result.append(stack.last?.active ?? false)
            } else if trimmed.hasPrefix("#else") || trimmed.hasPrefix("#elseif") {
                if let top = stack.popLast() {
                    switch top.condition {
                    case true?: stack.append((true, false))
                    case false?: stack.append((false, true))
                    case nil: stack.append(top)
                    }
                }
                result.append(stack.last?.active ?? false)
            } else if trimmed.hasPrefix("#endif") {
                result.append(stack.last?.active ?? false)
                _ = stack.popLast()
            } else {
                result.append(stack.last?.active ?? false)
            }
        }
        return result
    }

    // MARK: declarations

    /// The names of the top-level types an app source declares: a `struct`, `class`, `enum`, `protocol`, `actor` or
    /// `typealias` that starts in column 0 (nested types are not reachable by their bare name).
    nonisolated static func topLevelTypeNames(in bare: String) throws -> [String] {
        let modifiers = #"(?:(?:public|internal|private|fileprivate|final|indirect|@\w+(?:\([^)]*\))?)\s+)*"#
        return try captures(#"(?m)^"# + modifiers + #"(?:struct|class|enum|protocol|actor|typealias)\s+(\w+)"#, in: bare)
    }

    /// Every type, typealias, function, variable, constant and case name declared anywhere (any depth) in `bare`.
    nonisolated static func declaredNames(in bare: String) throws -> Set<String> {
        Set(try captures(#"\b(?:struct|class|enum|protocol|actor|typealias|func|var|let|case)\s+(\w+)"#, in: bare))
    }
}
