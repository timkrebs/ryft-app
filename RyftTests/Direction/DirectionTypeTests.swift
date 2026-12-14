#if DEBUG
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Plan criterion 2 (docs/work/2026-12-12-direction-ui/plan.md, Slice 1): all 31 `Direction/*` text styles of handover §2 with their
/// size, weight, tracking in % of the size, fixed line height and Figma name; the mapping of each to the `Font.TextStyle` it scales
/// with; and that they really scale with Dynamic Type and carry their tracking and line height when drawn.
///
/// The names of 18 styles are read from `figma/type.md` (the component reads); the other 13 follow the same pattern (`Body/M medium`
/// with a space, `Caption/strong` with a slash …) and are pinned here as written by the design writer, marked below.
@MainActor
@Suite("Direction type")
struct DirectionTypeTests {
    struct Row: Sendable, CustomTestStringConvertible {
        let style: String
        let figmaName: String
        let size: CGFloat
        let weight: String
        /// % of the size.
        let tracking: CGFloat
        let line: CGFloat?
        /// The Dynamic Type style it scales with.
        let relativeTo: String

        var testDescription: String { style }
    }

    /// handover §2, in `DirectionTextStyle`'s declaration order. `inferred`: the name is not among the 18 that figma/type.md lists.
    nonisolated static let rows: [Row] = [
        Row(style: "scoreXL", figmaName: "Direction/Score/XL", size: 52, weight: "semibold", tracking: -3, line: nil, relativeTo: "largeTitle"), // inferred
        Row(style: "scoreL", figmaName: "Direction/Score/L", size: 44, weight: "semibold", tracking: -3, line: nil, relativeTo: "largeTitle"), // inferred
        Row(style: "scoreM", figmaName: "Direction/Score/M", size: 36, weight: "semibold", tracking: -3, line: nil, relativeTo: "largeTitle"),
        Row(style: "scoreS", figmaName: "Direction/Score/S", size: 30, weight: "semibold", tracking: -3, line: nil, relativeTo: "title"),
        Row(style: "titleScreen", figmaName: "Direction/Title/Screen", size: 32, weight: "semibold", tracking: -2, line: nil,
            relativeTo: "largeTitle"), // inferred
        Row(style: "titleLarge", figmaName: "Direction/Title/Large", size: 28, weight: "semibold", tracking: -2, line: 34, relativeTo: "title"), // inferred
        Row(style: "titleSheet", figmaName: "Direction/Title/Sheet", size: 24, weight: "semibold", tracking: -1.5, line: nil, relativeTo: "title2"),
        Row(style: "titleSection", figmaName: "Direction/Title/Section", size: 20, weight: "semibold", tracking: -1, line: nil,
            relativeTo: "title3"), // inferred
        Row(style: "headline", figmaName: "Direction/Headline", size: 18, weight: "semibold", tracking: 0, line: nil, relativeTo: "headline"),
        Row(style: "button", figmaName: "Direction/Button", size: 16, weight: "semibold", tracking: 0, line: nil, relativeTo: "callout"),
        Row(style: "cardTitle", figmaName: "Direction/Card title", size: 15, weight: "semibold", tracking: 0, line: nil, relativeTo: "subheadline"),
        Row(style: "bodyL", figmaName: "Direction/Body/L", size: 15, weight: "regular", tracking: 0, line: nil, relativeTo: "subheadline"), // inferred
        Row(style: "bodyLMedium", figmaName: "Direction/Body/L medium", size: 15, weight: "medium", tracking: 0, line: nil, relativeTo: "subheadline"),
        Row(style: "bodyLParagraph", figmaName: "Direction/Body/L paragraph", size: 15, weight: "regular", tracking: 0, line: 22,
            relativeTo: "subheadline"), // inferred
        Row(style: "bodyM", figmaName: "Direction/Body/M", size: 14, weight: "regular", tracking: 0, line: nil, relativeTo: "subheadline"),
        Row(style: "bodyMMedium", figmaName: "Direction/Body/M medium", size: 14, weight: "medium", tracking: 0, line: nil,
            relativeTo: "subheadline"), // inferred
        Row(style: "bodyMStrong", figmaName: "Direction/Body/M strong", size: 14, weight: "semibold", tracking: 0, line: nil, relativeTo: "subheadline"),
        Row(style: "label", figmaName: "Direction/Label", size: 13, weight: "regular", tracking: 0, line: nil, relativeTo: "footnote"),
        Row(style: "labelMedium", figmaName: "Direction/Label/medium", size: 13, weight: "medium", tracking: 0, line: nil, relativeTo: "footnote"),
        Row(style: "labelStrong", figmaName: "Direction/Label/strong", size: 13, weight: "semibold", tracking: 0, line: nil, relativeTo: "footnote"),
        Row(style: "labelParagraph", figmaName: "Direction/Label/paragraph", size: 13, weight: "regular", tracking: 0, line: 18, relativeTo: "footnote"),
        Row(style: "caption", figmaName: "Direction/Caption", size: 12, weight: "regular", tracking: 0, line: nil, relativeTo: "caption"),
        Row(style: "captionMedium", figmaName: "Direction/Caption/medium", size: 12, weight: "medium", tracking: 0, line: nil, relativeTo: "caption"),
        Row(style: "captionStrong", figmaName: "Direction/Caption/strong", size: 12, weight: "semibold", tracking: 0, line: nil,
            relativeTo: "caption"), // inferred
        Row(style: "small", figmaName: "Direction/Small", size: 11, weight: "regular", tracking: 0, line: nil, relativeTo: "caption2"),
        Row(style: "smallMedium", figmaName: "Direction/Small/medium", size: 11, weight: "medium", tracking: 0, line: nil, relativeTo: "caption2"),
        Row(style: "smallStrong", figmaName: "Direction/Small/strong", size: 11, weight: "semibold", tracking: 0, line: nil, relativeTo: "caption2"),
        Row(style: "micro", figmaName: "Direction/Micro", size: 10, weight: "regular", tracking: 0, line: nil, relativeTo: "caption2"), // inferred
        Row(style: "microMedium", figmaName: "Direction/Micro/medium", size: 10, weight: "medium", tracking: 0, line: nil,
            relativeTo: "caption2"), // inferred
        Row(style: "microStrong", figmaName: "Direction/Micro/strong", size: 10, weight: "semibold", tracking: 0, line: nil,
            relativeTo: "caption2"), // inferred
        Row(style: "tiny", figmaName: "Direction/Tiny", size: 9, weight: "regular", tracking: 0, line: nil, relativeTo: "caption2"), // inferred
    ]

    static func weightName(_ weight: Font.Weight) -> String {
        switch weight {
        case .regular: "regular"
        case .medium: "medium"
        case .semibold: "semibold"
        default: "other"
        }
    }

    static func textStyleName(_ style: Font.TextStyle) -> String {
        switch style {
        case .largeTitle: "largeTitle"
        case .title: "title"
        case .title2: "title2"
        case .title3: "title3"
        case .headline: "headline"
        case .subheadline: "subheadline"
        case .callout: "callout"
        case .body: "body"
        case .footnote: "footnote"
        case .caption: "caption"
        case .caption2: "caption2"
        default: "other"
        }
    }

    /// The point size iOS gives each style at the default Dynamic Type size (Large).
    nonisolated static let defaultSizes: [String: CGFloat] = [
        "largeTitle": 34, "title": 28, "title2": 22, "title3": 20, "headline": 17, "body": 17, "callout": 16, "subheadline": 15,
        "footnote": 13, "caption": 12, "caption2": 11,
    ]

    // MARK: the table

    @Test("There are 31 styles, in handover §2's order, each with a Direction/ name")
    func thirtyOneStyles() {
        #expect(DirectionTextStyle.allCases.count == 31)
        #expect(DirectionTextStyle.allCases.map(\.rawValue) == Self.rows.map(\.style))
        let names = DirectionTextStyle.allCases.map(\.figmaName)
        #expect(Set(names).count == 31, "duplicate Figma names")
        #expect(names.allSatisfy { $0.hasPrefix("Direction/") })
    }

    @Test("Each style's name, size, weight, tracking, line height and scaling style", arguments: rows)
    func style(_ row: Row) throws {
        let style = try #require(DirectionTextStyle(rawValue: row.style))
        #expect(style.figmaName == row.figmaName, "\(style.figmaName)")
        #expect(style.size == row.size, "size \(style.size)")
        #expect(Self.weightName(style.weight) == row.weight, "weight \(Self.weightName(style.weight))")
        #expect(style.trackingPercent == row.tracking, "tracking \(style.trackingPercent)")
        #expect(style.lineHeight == row.line, "line height \(String(describing: style.lineHeight))")
        #expect(Self.textStyleName(style.relativeTo) == row.relativeTo, "scales with \(Self.textStyleName(style.relativeTo))")
    }

    @Test("The only fixed line heights are Title/Large 34, Body/L paragraph 22 and Label/paragraph 18")
    func fixedLineHeights() {
        let fixed = DirectionTextStyle.allCases.filter { $0.lineHeight != nil }
        #expect(Set(fixed.map(\.rawValue)) == ["titleLarge", "bodyLParagraph", "labelParagraph"])
        #expect(fixed.compactMap(\.lineHeight).sorted() == [18, 22, 34])
    }

    @Test("Tracking comes in the five values of handover §2: −3, −2, −1.5, −1 and 0")
    func trackingValues() {
        #expect(Set(DirectionTextStyle.allCases.map(\.trackingPercent)) == [-3, -2, -1.5, -1, 0])
    }

    @Test("Each style scales with the Dynamic Type style whose default size is nearest to its own")
    func scalesWithTheNearestStyle() {
        for style in DirectionTextStyle.allCases {
            let chosen = Self.textStyleName(style.relativeTo)
            guard let chosenSize = Self.defaultSizes[chosen] else {
                Issue.record("\(style.rawValue) scales with \(chosen), which is not a text style of the default scale")
                continue
            }
            let nearest = Self.defaultSizes.values.map { abs($0 - style.size) }.min() ?? 0
            #expect(abs(chosenSize - style.size) == nearest,
                    "\(style.rawValue) is \(style.size) pt and scales with \(chosen) (\(chosenSize) pt); a style at \(nearest) pt away exists")
        }
    }

    @Test("Where two styles are equally near, the writer's choice is pinned: 14 pt with subheadline, 18 pt with headline")
    func tiesArePinned() {
        // 14 is 1 pt from subheadline (15) and from footnote (13); 18 is 1 pt from headline and body (17), and 2 from title3.
        #expect(DirectionTextStyle.bodyM.relativeTo == .subheadline)
        #expect(DirectionTextStyle.headline.relativeTo == .headline)
    }

    // MARK: the figma/type.md reads

    @Test("The 18 styles figma/type.md lists match, in name, size, weight, tracking and line")
    func typeMdAgrees() throws {
        let doc = try DirectionSources.read("docs/work/2026-12-12-direction-ui/figma/type.md")
        let pattern = #"(?m)^\|\s*`(Direction/[^`]+)`\s*\|\s*Inter [A-Za-z ]+\((\d+)\)\s*\|\s*(\d+)\s*\|\s*(-?[\d.]+)%[^|]*\|"#
            + #"\s*[^|]*→\s*(normal|\d+)(?:px)?\s*\|"#
        let ns = doc as NSString
        let matches = try DirectionSources.matches(pattern, in: doc)
        #expect(matches.count == 18, "found \(matches.count) styles in type.md")
        let byName = Dictionary(uniqueKeysWithValues: DirectionTextStyle.allCases.map { ($0.figmaName, $0) })
        for match in matches {
            let name = ns.substring(with: match.range(at: 1))
            guard let style = byName[name] else {
                Issue.record("type.md names \(name), which no style has")
                continue
            }
            let weightNumber = Int(ns.substring(with: match.range(at: 2))) ?? 0
            let expectedWeight = [400: "regular", 500: "medium", 600: "semibold"][weightNumber] ?? "?"
            #expect(Self.weightName(style.weight) == expectedWeight, "\(name) weight")
            #expect(style.size == CGFloat(Double(ns.substring(with: match.range(at: 3))) ?? 0), "\(name) size")
            #expect(style.trackingPercent == CGFloat(Double(ns.substring(with: match.range(at: 4))) ?? 99), "\(name) tracking")
            let line = ns.substring(with: match.range(at: 5))
            #expect(style.lineHeight == (line == "normal" ? nil : CGFloat(Double(line) ?? 0)), "\(name) line height")
        }
    }

    // MARK: the typeface switch

    @Test("The typeface switch has two values, system and inter, and the environment defaults to system")
    func typefaceSwitch() {
        #expect(DirectionTypeface.allCases == [.system, .inter])
        #expect(DirectionTypeface.system.rawValue == "system")
        #expect(DirectionTypeface.inter.rawValue == "inter")
        #expect(EnvironmentValues().directionTypeface == .system)
        #expect(DirectionTheme.colorScheme == .light)
    }

    @Test("Every style builds a font in both typefaces")
    func fontsBuild() {
        for style in DirectionTextStyle.allCases {
            for typeface in DirectionTypeface.allCases { _ = style.font(typeface) }
        }
    }

    // MARK: drawn

    /// The size of `text` set in `style`, as a hosting controller lays it out.
    static func size(of text: String, _ style: DirectionTextStyle, typeface: DirectionTypeface = .system, at size: DynamicTypeSize = .large)
        -> CGSize {
        let view = Text(verbatim: text).directionText(style).fixedSize()
            .environment(\.directionTypeface, typeface).environment(\.dynamicTypeSize, size)
        let host = UIHostingController(rootView: view)
        return host.sizeThatFits(in: CGSize(width: 2_000, height: 2_000))
    }

    @Test("Every style gets taller at accessibility 3 than at Large, in both typefaces", arguments: DirectionTypeface.allCases)
    func scalesWithDynamicType(_ typeface: DirectionTypeface) {
        for style in DirectionTextStyle.allCases {
            let large = Self.size(of: "Hxg", style, typeface: typeface, at: .large).height
            let accessible = Self.size(of: "Hxg", style, typeface: typeface, at: .accessibility3).height
            #expect(accessible > large * 1.2, "\(style.rawValue) (\(typeface)): \(large) pt at Large, \(accessible) pt at AX3")
        }
    }

    @Test("A fixed line height is the height of one line, and of two lines twice that, at Large (±1.5 pt)")
    func fixedLineHeightIsApplied() {
        for style in DirectionTextStyle.allCases {
            guard let line = style.lineHeight else { continue }
            let one = Self.size(of: "Hxg", style).height
            let two = Self.size(of: "Hxg\nHxg", style).height
            #expect(abs(one - line) <= 1.5, "\(style.rawValue): one line is \(one) pt, expected \(line)")
            #expect(abs(two - 2 * line) <= 2, "\(style.rawValue): two lines are \(two) pt, expected \(2 * line)")
        }
    }

    @Test("A fixed line height grows with Dynamic Type in proportion")
    func fixedLineHeightScales() {
        let large = Self.size(of: "Hxg", .titleLarge).height
        let accessible = Self.size(of: "Hxg", .titleLarge, at: .accessibility3).height
        #expect(accessible > large * 1.5, "34 pt line: \(large) → \(accessible)")
    }

    @Test("Tracking is applied: Score/L's numerals are narrower than the same font untracked, by 3 % of the size per character")
    func trackingIsApplied() {
        let digits = "0000"
        let tracked = Self.size(of: digits, .scoreL).width
        let plain = UIHostingController(rootView: Text(verbatim: digits).font(.system(size: 44, weight: .semibold)).fixedSize())
            .sizeThatFits(in: CGSize(width: 2_000, height: 2_000)).width
        let expected = Double(digits.count) * 0.03 * 44
        #expect(abs((plain - tracked) - expected) < 1.5, "plain \(plain), tracked \(tracked): the difference should be \(expected)")
    }

    @Test("Styles without tracking are as wide as the plain font")
    func untrackedStylesAreUntouched() {
        let tracked = Self.size(of: "Hxg Hxg", .bodyM).width
        let plain = UIHostingController(rootView: Text(verbatim: "Hxg Hxg").font(.system(size: 14, weight: .regular)).fixedSize())
            .sizeThatFits(in: CGSize(width: 2_000, height: 2_000)).width
        #expect(abs(plain - tracked) < 0.5, "plain \(plain), Body/M \(tracked)")
    }
}
#endif
