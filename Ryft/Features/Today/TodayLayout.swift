// Today's measurements in Nocturne (docs/work/2026-11-16-nocturne/design.md §P4-1; plan.md "Measurements from the Today
// board"): every gap is from the bottom of the element above to the top of the next, so the content is one
// `VStack(spacing: 0)` with these between its rows. Plain values, so the layout tests assert numbers, not pixels.
import SwiftUI

enum TodayLayout {
    // MARK: rows, top to bottom (§P4-1)

    /// Row 1: `ScreenHeaderSpec.height`.
    static let header: CGFloat = ScreenHeaderSpec.height
    /// Clears the status line's expanded tap target and the header's button overhang.
    static let headerToStatus: CGFloat = 18
    /// The import row (after the first score), when there is one.
    static let statusToImportRow: CGFloat = 12
    /// From the status row (or the import row) to the hero.
    static let statusToGauge: CGFloat = 14
    static let gaugeToLabel: CGFloat = 8
    /// Between "Readiness · High" and "▲ +11 vs 7 d".
    static let labelGap: CGFloat = 10
    static let labelToNote: CGFloat = 8
    /// From the hero to an attention card and between cards.
    static let cardGap = Theme.Metrics.itemSpacing
    /// From the last label or note to the tiles when there is no attention card.
    static let heroToTiles = Theme.Metrics.sectionSpacing
    static let tileGap: CGFloat = 12
    static let tilesToStrain: CGFloat = 12
    /// From the previous block to the cards below.
    static let glowToCards = Theme.Metrics.sectionSpacing

    // MARK: sizes

    /// L14: the hero gauge's dial, and its frame (dial + 12).
    static let heroDial: CGFloat = 248
    static let heroFrame: CGFloat = 260
    /// The halo's reach from the gauge's centre: 3 pt past the frame's 130.
    static let heroHaloRadius: CGFloat = 133
    static let twoUpHeight: CGFloat = 124
    static let strainHeight: CGFloat = 96
    /// The strain tile's compact ruler: in from the sides (the tile's padding) and up from the bottom.
    static let strainRowInset: CGFloat = 16
    static let strainRulerBottom: CGFloat = 12
    /// The 2-up tile's content height at the board's size (124 − 14 top − 12 bottom padding).
    static let twoUpContentHeight: CGFloat = 98
    /// The strain tile's (96 − 14 − 12): the row on top, the 32 pt compact ruler on the bottom padding.
    static let strainContentHeight: CGFloat = 70

    /// A 2-up tile's width in a content column of `width`: (350 − 12) / 2 = 169; 161.5 at 335, 194 at 400.
    static func twoUpWidth(contentWidth width: CGFloat) -> CGFloat {
        (width - tileGap) / 2
    }

    // MARK: inside the tiles (derived, not measured)

    /// The least space between a 2-up tile's label and its series, and between its two rows.
    static let tileRowGap: CGFloat = 8
    /// Keeps the label clear of the series it shares the row with (the dots are 66 wide, the sparkline 58).
    static let seriesClearance: CGFloat = 74
    /// Between a value and its unit ("82 %", "7:48 h").
    static let unitGap: CGFloat = 3
    /// "12.4" to "of 21 · moderate".
    static let strainCaptionGap: CGFloat = 6
    /// The strain value: 30 pt Light.
    static let strainNumeral: CGFloat = 30

    // MARK: the pending block (§P4-5), in the label row's place

    static let pendingLineGap: CGFloat = 2

    // MARK: data

    /// The tiles' series: the last seven days, the shown day last.
    static let weekDays = 7

    enum Compact {
        static let heroDial: CGFloat = 236
        static let heroToTiles: CGFloat = 16
        static let tileHeight: CGFloat = 92
        static let tileGap: CGFloat = 12
        static let tileGuideInset: CGFloat = 8
        static let tileTitleTrailingInset = Theme.Metrics.minHitTarget + tileGuideInset - GlowTileSpec.padding(for: .twoUp).trailing
        static let tileTitleBelowGuideInset = Theme.Metrics.minHitTarget - GlowTileSpec.padding(for: .twoUp).top
        static let tilesToBrief: CGFloat = 16
        static let briefToStatus: CGFloat = 4
        static let tileCount = 3

        static func tileWidth(contentWidth: CGFloat) -> CGFloat {
            max(0, (contentWidth - CGFloat(tileCount - 1) * tileGap) / CGFloat(tileCount))
        }

        static func stacksTiles(at typeSize: DynamicTypeSize) -> Bool {
            typeSize.isAccessibilitySize
        }
    }
}
