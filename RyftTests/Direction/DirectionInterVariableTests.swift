#if DEBUG
import CoreText
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite("Direction variable Inter")
struct DirectionInterVariableTests {
    @Test("Inter styles use the bundled variable font at optical size 14 (D-L33)")
    func bundleAndAxes() throws {
        let url = try #require(Bundle.main.url(forResource: "DirectionInterVariable", withExtension: "ttf"))
        _ = try #require(DirectionInterVariable.bundled)
        let scaled = DirectionTextStyle.label.scaledSize(for: .xxxLarge)
        let samples: [(DirectionTextStyle, CGFloat, CGFloat, CGFloat)] = [
            (.labelMedium, 13, 14, 500), (.bodyLMedium, 15, 14, 500), (.titleScreen, 34, 14, 600),
            (.label, scaled, 14, 400),
        ]
        for (style, size, opticalSize, weight) in samples {
            let font = style.uiFont(.inter, scaledSize: size) as CTFont
            #expect(CTFontCopyAttribute(font, kCTFontURLAttribute) as? URL == url)
            #expect(CTFontGetSize(font) == size)
            // Core Text stores axis values as 16.16 fixed point, so a scaled size like 14.76 comes back rounded.
            #expect(try abs(axis(0x6F70737A, in: font) - opticalSize) < 0.01, "\(style) opsz")
            #expect(try axis(0x77676874, in: font) == weight)
        }
    }

    private func axis(_ identifier: Int, in font: CTFont) throws -> CGFloat {
        let variations = CTFontCopyVariation(font) as? [Int: CGFloat]
        if let value = variations?[identifier] { return value }
        // Core Text can omit an axis at its default, including Inter's 14 pt optical size.
        let axes = try #require(CTFontCopyVariationAxes(font) as? [[CFString: Any]])
        let axis = try #require(axes.first { $0[kCTFontVariationAxisIdentifierKey] as? Int == identifier })
        return try #require(axis[kCTFontVariationAxisDefaultValueKey] as? CGFloat)
    }

    @Test("Medium text has the expected shaped advances at zero tracking")
    func mediumAdvances() {
        func width(_ text: String, style: DirectionTextStyle) -> Double {
            let font = style.uiFont(.inter, scaledSize: style.scaledSize(for: .large))
            let run = NSAttributedString(string: text, attributes: [.font: font])
            return CTLineGetTypographicBounds(CTLineCreateWithAttributedString(run), nil, nil, nil)
        }
        let recovery = width("Recovery is ready", style: .bodyLMedium)
        let strain = width("Strain yesterday", style: .labelMedium)
        // D-L33: opsz 14 at every size. HarfBuzz gives 127.84 at opsz 15 and 126.09 with the static 18 pt cut;
        // Core Text measures 128.40 at opsz 14.
        #expect(abs(recovery - 128.40) <= 0.3, "recovery \(recovery)")
        #expect(strain > 100.5, "strain \(strain)")
    }

    @Test("A missing variable font uses the static 18 pt face at the requested size")
    func missingURLFallsBack() throws {
        let missing = DirectionInterVariable(url: nil)
        #expect(missing == nil)
        let font = try #require(DirectionTextStyle.labelMedium.interFont(scaledSize: 13, variable: missing))
        #expect(font.fontName == "Inter18pt-Medium")
        #expect(font.pointSize == 13)
    }
}
#endif
