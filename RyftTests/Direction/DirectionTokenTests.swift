#if DEBUG
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

/// Plan criterion 1 (docs/work/2026-12-12-direction-ui/plan.md, Slice 1): every colour, spacing, radius, height, stroke and effect
/// value of the prototype's Design folder is pinned to handover §1 and `figma/tokens.md`, `figma/effects.md`. The expected values
/// are written here from those tables, and the colours are also read back out of `handover.md` itself, so a changed handover shows
/// as a failing test and not as a silent difference.
@MainActor
@Suite("Direction tokens")
struct DirectionTokenTests {
    @Test func controlAndPresentationMotion() throws {
        #expect(DirectionMotion.quick == Animation.easeOut(duration: 0.25))
        #expect(DirectionMotion.select == Animation.easeInOut(duration: 0.15))
        #expect(DirectionMotion.presentation == Animation.easeOut(duration: 0.28))
        #expect(DirectionMotion.overlay == Animation.easeOut(duration: 0.20))
        #expect(DirectionMotion.workoutSlide == Animation.easeOut(duration: 0.30))
        #expect(DirectionMotion.overlay != DirectionMotion.stateSwap)
        // The switch and the segments moved to the week's 105 ms selection step (DirectionWeekMotionTests pins it).
        for control in ["DirectionToggleStyle", "DirectionSegmentedSwitch"] {
            let code = try DirectionSources.file("Ryft/Direction/Components/Controls/\(control).swift").bare
            #expect(code.contains(".directionSelectionStep(") && !code.contains("DirectionMotion.select"), "\(control)")
        }
    }

    // MARK: colour

    /// handover §1 and the unbound grey; the order is `DirectionColorToken`'s (binding: the specimen strip and the compare script).
    nonisolated static let hexes: [(token: String, hex: UInt32)] = [
        ("cloud", 0xF2F2F4), ("pure", 0xFFFFFF), ("carbon", 0x151515), ("volt", 0xD1FA38), ("recovery", 0x24A567),
        ("sleep", 0x7862E9), ("strain", 0xFF6334), ("muted", 0x6C6C73), ("hairline", 0xE4E4E8), ("inactive", 0xC9C9CF),
    ]

    struct Row: Sendable, CustomTestStringConvertible {
        let token: String
        let hex: UInt32

        var testDescription: String { token }
    }

    nonisolated static let rows: [Row] = hexes.map { Row(token: $0.token, hex: $0.hex) }

    /// sRGB components of a SwiftUI colour, 0 to 1.
    static func rgba(_ color: Color) -> (r: Double, g: Double, b: Double, a: Double) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (Double(red), Double(green), Double(blue), Double(alpha))
    }

    static func components(_ hex: UInt32) -> (r: Double, g: Double, b: Double) {
        (Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
    }

    /// Within half a step of an 8-bit channel.
    static func expectColor(_ color: Color, equals hex: UInt32, _ name: String, sourceLocation: SourceLocation = #_sourceLocation) {
        let actual = rgba(color), expected = components(hex)
        let close = abs(actual.r - expected.r) < 0.5 / 255 + 1e-6 && abs(actual.g - expected.g) < 0.5 / 255 + 1e-6
            && abs(actual.b - expected.b) < 0.5 / 255 + 1e-6 && abs(actual.a - 1) < 1e-6
        #expect(close, "\(name) is not #\(String(hex, radix: 16, uppercase: true)): \(actual)", sourceLocation: sourceLocation)
    }

    @Test("The ten tokens are in the binding order and have their raw names")
    func tokenOrder() {
        #expect(DirectionColorToken.allCases.map(\.rawValue) == Self.hexes.map(\.token))
        #expect(DirectionColorToken.allCases.count == 10)
    }

    @Test("Each token's hex is handover §1's, and its Color is that hex, opaque", arguments: rows)
    func tokenHex(_ row: Row) throws {
        let token = try #require(DirectionColorToken(rawValue: row.token))
        #expect(token.hex == row.hex, "\(row.token): \(String(token.hex, radix: 16, uppercase: true))")
        Self.expectColor(token.color, equals: row.hex, row.token)
    }

    @Test("Each DirectionColor constant is its token's colour")
    func colorConstants() {
        let constants: [(String, Color)] = [
            ("cloud", DirectionColor.cloud), ("pure", DirectionColor.pure), ("carbon", DirectionColor.carbon), ("volt", DirectionColor.volt),
            ("recovery", DirectionColor.recovery), ("sleep", DirectionColor.sleep), ("strain", DirectionColor.strain),
            ("muted", DirectionColor.muted), ("hairline", DirectionColor.hairline), ("inactive", DirectionColor.inactive),
        ]
        for (name, color) in constants {
            guard let hex = Self.hexes.first(where: { $0.token == name })?.hex else {
                Issue.record("no expected hex for \(name)")
                continue
            }
            Self.expectColor(color, equals: hex, "DirectionColor.\(name)")
        }
        #expect(constants.map(\.0) == DirectionColorToken.allCases.map(\.rawValue), "a token has no constant, or the order differs")
    }

    @Test("The shadow ink is #14141F, which every exported shadow uses")
    func shadowInk() {
        Self.expectColor(DirectionColor.shadowInk, equals: 0x14141F, "DirectionColor.shadowInk")
        for effect in [DirectionEffect.glass, .sheet, .notificationFloat] {
            #expect(effect.shadow.ink == 0x14141F, "\(effect)")
        }
    }

    @Test("handover.md's table of variables and the code agree, token by token")
    func handoverTable() throws {
        let handover = try DirectionSources.read("docs/work/2026-12-12-direction-ui/handover.md")
        let found = try DirectionSources.matches(#"(?m)^\|\s*`(\w+)`\s*\|\s*`#([0-9A-Fa-f]{6})`"#, in: handover)
        let ns = handover as NSString
        var documented: [String: UInt32] = [:]
        for match in found {
            documented[ns.substring(with: match.range(at: 1))] = UInt32(ns.substring(with: match.range(at: 2)), radix: 16)
        }
        // Nine variables are in the table; the tenth, #C9C9CF, is stated below it as "not a variable yet".
        #expect(documented.count == 9, "found \(documented.keys.sorted()) in handover §1")
        for token in DirectionColorToken.allCases where token != .inactive {
            let says = documented[token.rawValue].map { String($0, radix: 16) } ?? "nothing"
            #expect(documented[token.rawValue] == token.hex, "\(token.rawValue): handover says \(says)")
        }
        #expect(handover.contains("#C9C9CF"), "the unbound grey is no longer in the handover")
        #expect(DirectionColorToken.inactive.hex == 0xC9C9CF)
    }

    /// WCAG relative luminance of an sRGB hex.
    static func luminance(_ hex: UInt32) -> Double {
        let c = components(hex)
        func linear(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b)
    }

    static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    @Test("The contrast figures the handover states hold for the colours as coded: muted 4.66 on cloud, 5.21 on pure; carbon above 4.5")
    func contrastFigures() {
        for surface in [DirectionColorToken.pure, .cloud] {
            // D13 A16: a navigation chevron holds 3:1 on its surface; the inactive grey stays for disabled marks.
            #expect(Self.contrast(DirectionColor.chevronToken.hex, surface.hex) >= 3)
            #expect(Self.contrast(DirectionColorToken.carbon.hex, surface.hex) >= 4.5)
            #expect(Self.contrast(DirectionColorToken.muted.hex, surface.hex) >= 4.5)
        }
        #expect(abs(Self.contrast(DirectionColorToken.muted.hex, DirectionColorToken.cloud.hex) - 4.66) < 0.02)
        #expect(abs(Self.contrast(DirectionColorToken.muted.hex, DirectionColorToken.pure.hex) - 5.21) < 0.02)
        #expect(Self.contrast(DirectionColorToken.carbon.hex, DirectionColorToken.cloud.hex) > 4.5)
        #expect(Self.contrast(DirectionColorToken.carbon.hex, DirectionColorToken.volt.hex) > 4.5, "carbon label on a volt button")
    }

    // MARK: spacing, radius, height, stroke

    @Test("Spacing: 14 cards, 16 buttons and fields, 22 titles, 10 between cards")
    func spacing() {
        #expect(DirectionSpacing.cardPadding == 14)
        #expect(DirectionSpacing.controlPadding == 16)
        #expect(DirectionSpacing.titlePadding == 22)
        #expect(DirectionSpacing.cardGap == 10)
    }

    @Test("Radii: card 24, banner and select row 20, field 18, icon tiles 10 and 12, pill half the height")
    func radii() {
        #expect(DirectionRadius.card == 24)
        #expect(DirectionRadius.banner == 20)
        #expect(DirectionRadius.selectRow == 20)
        #expect(DirectionRadius.field == 18)
        #expect(DirectionRadius.iconTileSmall == 10)
        #expect(DirectionRadius.iconTileLarge == 12)
        // tokens.md: button 56/28, quiet button 44/22, chip 32/16, action pill 40/20, tab bar 62/31.
        for (height, radius) in [(56, 28), (44, 22), (32, 16), (40, 20), (62, 31)] as [(CGFloat, CGFloat)] {
            #expect(DirectionRadius.pill(height: height) == radius, "pill at \(height)")
        }
    }

    @Test("Heights of handover §1 and tokens.md")
    func heights() {
        let expected: [(String, CGFloat, CGFloat)] = [
            ("primaryButton", DirectionHeight.primaryButton, 56), ("secondaryButton", DirectionHeight.secondaryButton, 56),
            ("quietButton", DirectionHeight.quietButton, 44), ("actionPill", DirectionHeight.actionPill, 40),
            ("circleButton", DirectionHeight.circleButton, 40), ("listRow", DirectionHeight.listRow, 52),
            ("listRowTwoLines", DirectionHeight.listRowTwoLines, 60), ("chip", DirectionHeight.chip, 32),
            ("tabBar", DirectionHeight.tabBar, 62), ("quickAdd", DirectionHeight.quickAdd, 56),
            ("announcementCard", DirectionHeight.announcementCard, 130), ("featureRow", DirectionHeight.featureRow, 76),
            ("hitArea", DirectionHeight.hitArea, 44),
        ]
        for (name, actual, wanted) in expected {
            #expect(actual == wanted, "\(name): \(actual), expected \(wanted)")
        }
    }

    @Test("Stroke widths: hairline 1, selected 1.5, glass edge 1, icon 1.6 at 20 pt")
    func strokes() {
        #expect(DirectionStroke.hairline == 1)
        #expect(DirectionStroke.selected == 1.5)
        #expect(DirectionStroke.glassEdge == 1)
        #expect(DirectionStroke.icon == 1.6)
    }

    // MARK: effects

    private static func expectShadow(_ shadow: DirectionShadow, opacity: Double, x: CGFloat, y: CGFloat, blur: CGFloat, _ name: String,
                                     sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(shadow.ink == 0x14141F, "\(name) ink", sourceLocation: sourceLocation)
        #expect(abs(shadow.opacity - opacity) < 0.005, "\(name) opacity \(shadow.opacity), expected \(opacity)", sourceLocation: sourceLocation)
        #expect(shadow.x == x, "\(name) x", sourceLocation: sourceLocation)
        #expect(shadow.y == y, "\(name) y \(shadow.y), expected \(y)", sourceLocation: sourceLocation)
        #expect(shadow.blur == blur, "\(name) blur \(shadow.blur), expected \(blur)", sourceLocation: sourceLocation)
    }

    @Test("Direction/Glass: pure 72 %, 1 pt edge at 90 %, background blur 24, shadow y 10 blur 28 at 14 %")
    func glass() throws {
        let glass = DirectionEffect.glass
        #expect(glass.fill == .pure)
        #expect(abs(glass.fillOpacity - 0.72) < 0.005, "\(glass.fillOpacity)")
        let edge = try #require(glass.edgeOpacity, "glass has no edge")
        #expect(abs(edge - 0.90) < 0.005, "\(edge)")
        #expect(glass.backgroundBlur == 24)
        Self.expectShadow(glass.shadow, opacity: 0.14, x: 0, y: 10, blur: 28, "glass")
    }

    @Test("Direction/Sheet: cloud 94 %, no edge, background blur 30, shadow y −10 blur 36 at 16 %")
    func sheet() {
        let sheet = DirectionEffect.sheet
        #expect(sheet.fill == .cloud)
        #expect(abs(sheet.fillOpacity - 0.94) < 0.005, "\(sheet.fillOpacity)")
        #expect(sheet.edgeOpacity == nil)
        #expect(sheet.backgroundBlur == 30)
        Self.expectShadow(sheet.shadow, opacity: 0.16, x: 0, y: -10, blur: 36, "sheet")
    }

    @Test("Direction/Float (D-L7: the notification layer's own values): pure 90 %, no blur, no edge, shadow y 6 blur 18 at 10 %")
    func float() {
        let float = DirectionEffect.notificationFloat
        #expect(float.fill == .pure)
        #expect(abs(float.fillOpacity - 0.90) < 0.005, "\(float.fillOpacity)")
        #expect(float.edgeOpacity == nil)
        #expect(float.backgroundBlur == 0)
        Self.expectShadow(float.shadow, opacity: 0.10, x: 0, y: 6, blur: 18, "float")
    }

    @Test("The three effects differ, and an effect equals itself")
    func effectsAreDistinct() {
        #expect(DirectionEffect.glass != DirectionEffect.sheet)
        #expect(DirectionEffect.glass != DirectionEffect.notificationFloat)
        #expect(DirectionEffect.sheet != DirectionEffect.notificationFloat)
        #expect(DirectionEffect.glass == DirectionEffect.glass)
    }

    @Test("The exported effects values are the ones figma/effects.md lists")
    func effectsDocument() throws {
        let effects = try DirectionSources.read("docs/work/2026-12-12-direction-ui/figma/effects.md")
        for needle in ["#14141F24", "#14141F1A", "#FFFFFFB8", "#FFFFFFE6"] {
            #expect(effects.contains(needle), "effects.md no longer lists \(needle)")
        }
    }
}
#endif
