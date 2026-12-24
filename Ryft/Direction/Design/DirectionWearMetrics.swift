// The numbers of the device pages in the setup chapter: Figma S14 `377:4952` (chooser), S15 `377:5008` (no watch), S16 `377:5044`
// (crash reports) and S22 `377:5311` (Apple Health instead), read into build/scratch/week/figma/spec-s.md on 2026-12-23. Points in
// the 393 x 852 frame. The page chrome is `DirectionWeekMetrics`. A height that holds text is a minimum. Where the frames drift
// (text inset 18 or 20, row 72 or 73), one value is chosen and named.
import SwiftUI

enum DirectionWearMetrics {
    // The five-segment indicator of the setup chapter: 2 is "Datenquelle" (S14, S15), 3 is "Verbindung" and "Diagnose" (S22, S16).
    static let steps = 5
    static let sourceStep = 2
    static let connectionStep = 3

    // The chooser's title has one line and its lead follows at 209 (S14); S15, S16 and S22 keep the chrome's two lines.
    static let chooserTitleLines = 1

    // Rows, S14: six of 73 at a pitch of 82. Title 13 to 35 and the path line 39 to 57 in the row; chevron 20, 15 from the edge.
    static let rowGap = DirectionWeekMetrics.choiceGap
    static let rowHeight: CGFloat = 73
    static let textInset = DirectionControlMetrics.textInset
    static let textTop: CGFloat = 13
    static let textBottom: CGFloat = 16
    static let titleLine: CGFloat = 22
    static let pathLine: CGFloat = 18
    static let chevron = DirectionControlMetrics.navigateIcon
    static let chevronGap: CGFloat = 12
    static let chevronTrailing: CGFloat = 15

    // Cards, S15: three of 72 with 10 between them; the note 45 under them. A fourth card (a feature Figma does not draw)
    // leaves the note less room, so the page still fits 393 x 852.
    static let cardHeight: CGFloat = 72
    static let cardGap = DirectionSpacing.cardGap
    static let drawnCards = 3
    static let noteTop: CGFloat = 45
    static let noteTopCompact: CGFloat = 24

    static func noteTop(cards: Int) -> CGFloat {
        cards > drawnCards ? noteTopCompact : noteTop
    }

    // The Apple Health card, S22: 204 high; heading 20 to 47; body from 72 in lines of 20.
    static let alternativeHeight: CGFloat = 204
    static let alternativeTop: CGFloat = 20
    static let alternativeHeadingLine: CGFloat = 27
    static let alternativeBodyTop: CGFloat = 25
    static let alternativeBodyLine: CGFloat = 20
    static let alternativeParagraphGap: CGFloat = 12
    static let alternativeBottom: CGFloat = 20

    // Crash reports, S16: the body 43 under the two-line title (the page gives 38), the second paragraph 59 under the body.
    static let crashBodyTop: CGFloat = 5
    static let crashParagraphGap: CGFloat = 59
}
