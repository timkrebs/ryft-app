import SwiftUI

enum DirectionControlMetrics {
    // Component set 131:617 (and the five sibling sets), discovery/components-page.xml and set PNGs.
    static let canvas = DirectionColor.color(hex: 0xF5F5F5)
    static let setRadius: CGFloat = 16
    static let setInset: CGFloat = 20
    static let variantGap: CGFloat = 24
    static let rowWidth: CGFloat = 361

    // Tab bar 131:541, including the active surface 131:543.
    static let activeTab = DirectionColor.color(hex: 0xE9E9ED)
    static let tabBarWidth: CGFloat = 363
    // 131:558 is a dedicated 22 pt SVG with a measured 16 pt ink span. The shared plus
    // path spans 13.6 units with stroke in its 20-unit view box.
    static let quickAddIcon: CGFloat = 16 * 20 / (12 + DirectionStroke.icon)
    static let quickAddGap: CGFloat = 11
    static let tabIcon: CGFloat = 22
    static let tabGap: CGFloat = 6
    static let tabInsetX: CGFloat = 7
    static let tabInsetY: CGFloat = 6
    static let tabItemHeight: CGFloat = 50
    static let tabIconTop: CGFloat = 4 // (9 + the inside border) minus the 6 pt tab inset
    static let tabLabelGap: CGFloat = 5

    // Progress 131:680 and toggle 131:724/727. The toggle PNG resolves the baked thumb.
    static let tickWidth: CGFloat = 24
    static let tickHeight: CGFloat = 4
    static let tickGap: CGFloat = 4
    static let switchWidth: CGFloat = 51
    static let switchHeight: CGFloat = 31
    static let thumbInset: CGFloat = 2
    static let thumbSize = switchHeight - 2 * thumbInset
    // 131:724 uses the small-control shadow for On.
    static let thumbShadow = DirectionShadow.segmentedActive
    // 131:727. Fit the Off shadow against the 1× thumb annulus, including #B4B4BC at set (110, 49).
    static let offThumbShadow = DirectionShadow(ink: 0x141428, opacity: 0.18, x: 0, y: 1, blur: 2.4)

    // Select row 131:732/736 and input field 131:782. TSX offsets exclude the inside border.
    static let textInset: CGFloat = 18
    static let supportingGap: CGFloat = 5
    // 131:734. Centre the single-line ink at y 28.5 (Figma y 20...36 in the row).
    static let singleLineInkOffset: CGFloat = -1
    static let selectHeight: CGFloat = 56
    static let selectTwoLinesHeight: CGFloat = 68
    static let navigateIcon: CGFloat = 20 // 208:2019 and 208:2027
    static let mark: CGFloat = 24
    static let checkRadius: CGFloat = 7
    static let checkIcon: CGFloat = 16
    static let fieldHeight: CGFloat = 60
    // 131:784/785. The read places the line origins 18 pt apart. A native plain field
    // adds 2 pt above its ink (capture y 33, master y 31), unlike a static label.
    static let fieldLabelSlot: CGFloat = 16
    static let fieldLabelTop: CGFloat = 10
    static let fieldReadoutTop: CGFloat = 28 // 132:876, including the field border.

    // Chip 131:787/790/793.
    static let chipWidth: CGFloat = 62
    static let dotChipWidth: CGFloat = 72
    static let chipInset: CGFloat = 14
    static let dotChipInset: CGFloat = 12
    static let dotGap: CGFloat = 6
    static let dot: CGFloat = 6

    // Segmented 131:799.
    static let segmentInset: CGFloat = 3
    static let segmentHeight: CGFloat = 30
    static let segmentTrackHeight = segmentHeight + 2 * segmentInset
    static let segmentHitInset = (DirectionHeight.hitArea - segmentHeight) / 2

    // Confirmation sheets 253:3640, 253:3741 and 253:3853. Title padding plus the content stack gap.
    static let confirmGap: CGFloat = 12
    static let confirmTitleBottom: CGFloat = 8 + confirmGap
    // A height detent excludes the frame's 34 pt home-indicator inset.
    static let confirmDetent: CGFloat = 223 - 34
    static let confirmMessageDetent: CGFloat = 352 - 34
    static let dangerFill = DirectionColor.strain.opacity(36.0 / 255)

    // Sheet header 131:910–913.
    static let headerHeight: CGFloat = 76
    static let headerTitleTop: CGFloat = 28
    static let grabberTop: CGFloat = 8
    static let grabberWidth: CGFloat = 36
    static let grabberHeight: CGFloat = 5
    static let grabberOpacity = 46.0 / 255
    static let circleIcon: CGFloat = 20 // 131:632 and 131:913
    static let closeDiameter: CGFloat = 36
}
