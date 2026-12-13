import Foundation
import Testing

/// The mirror of `PresentedRootTests.everyPresentationHasIt` for the prototype (docs/work/2026-12-12-direction-ui/entry.md §4.1, O2).
/// That gate excludes `Ryft/Direction/` (owner prompt → "Where you may write"), because the app's `presentedRoot()` installs
/// Nocturne's tint and toggle style and cannot carry the prototype's typeface switch. This test keeps the gate's intent for the
/// prototype: every `.sheet`, `.fullScreenCover` and `.popover` content closure in `Ryft/Direction/` ends with
/// `.directionPresented()` (the light scheme, the typeface environment and the Direction tint), and never with the app's
/// `.presentedRoot()`.
///
/// It reuses `PresentationScan`, whose `hasPresentedRoot` is "contains `.presentedRoot()`". So the source is rewritten first: the
/// app's `.presentedRoot()` becomes a name the scan doesn't look for, and `.directionPresented()` becomes the one it does.
@MainActor
@Suite("Direction: every presentation has .directionPresented()")
struct DirectionPresentedRootTests {
    /// What `PresentationScan` should read: `.directionPresented()` counts, the app's `.presentedRoot()` doesn't.
    static func rewritten(_ source: String) -> String {
        source.replacingOccurrences(of: ".presentedRoot()", with: ".appPresentedRoot()")
            .replacingOccurrences(of: ".directionPresented()", with: ".presentedRoot()")
    }

    static func missing(in path: String, source: String) -> [String] {
        PresentationScan.presentations(in: rewritten(source)).filter { !$0.hasPresentedRoot }.map {
            "\(path):\($0.line) \($0.kind)"
        }
    }

    @Test("Every .sheet, .fullScreenCover and .popover content closure in Ryft/Direction/ applies directionPresented()")
    func everyPresentationHasIt() throws {
        let files = try DirectionSources.direction()
        #expect(files.count >= 10, "only \(files.count) Direction sources found")
        var found = 0
        var shellCovers = 0
        var profileCovers = 0
        var missing: [String] = []
        for file in files {
            let presentations = PresentationScan.presentations(in: Self.rewritten(file.text))
            found += presentations.count
            if file.path.hasSuffix("/DirectionAppShell.swift") {
                shellCovers += presentations.filter { $0.kind == "fullScreenCover" && $0.hasPresentedRoot }.count
            }
            if file.path.hasSuffix("/DirectionProfile.swift") {
                profileCovers += presentations.filter { $0.kind == "fullScreenCover" && $0.hasPresentedRoot }.count
            }
            missing += Self.missing(in: file.path, source: file.text)
        }
        #expect(found >= 4, "expected the onboarding controls sheet, shell sheet, shell cover and Plus cover")
        #expect(profileCovers == 1, "Profile presents Plus with the Direction theme")
        #expect(shellCovers >= 1, "the shell must present the detail covers with the Direction theme")
        #expect(missing.isEmpty, "content without .directionPresented():\n\(missing.joined(separator: "\n"))")
    }

    @Test("Control: the scan wants .directionPresented(), not the app's .presentedRoot()")
    func theScanItself() {
        let source = #"""
        Color.clear
            .sheet(isPresented: $a) { A() }
            .sheet(isPresented: $b) { B().directionPresented() }
            .fullScreenCover(item: $c) { C(item: $0).presentedRoot() }
            .popover(isPresented: $d, content: { D().directionPresented() })
            .sheet(item: $e) { setting in
                NavigationStack { E(setting) }
                    .directionPresented()
            }
            .sheet(isPresented: $f) { F().directionPresentedFake() }
        """#
        let found = PresentationScan.presentations(in: Self.rewritten(source))
        #expect(found.map(\.hasPresentedRoot) == [false, true, false, true, true, false], "\(found)")
        #expect(Self.missing(in: "Planted.swift", source: source).count == 3)
    }

    @Test("Control: comments and strings don't count as the modifier")
    func commentsAndStringsDontCount() {
        let source = """
        // .sheet(isPresented: $a) { A() }
        Color.clear.sheet(isPresented: $b) {
            B(label: ".directionPresented()") // .directionPresented()
        }
        """
        #expect(Self.missing(in: "Planted.swift", source: source).count == 1)
    }
}
