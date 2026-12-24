import SwiftUI

enum DirectionTodayMetrics {
    // 116:494–508. Header insets relative to the 14 pt card margin and 59 pt top safe area.
    static let avatar = DirectionColor.color(hex: 0xE3E3E8)
    static let headerLift: CGFloat = 4
    static let titleInset: CGFloat = 8
    static let avatarInset: CGFloat = 3
    static let headerHeight: CGFloat = 109 // y 55 to first card at 164
    static let dateHeight: CGFloat = 16
    static let headerGap: CGFloat = 1
    static let lightSize = CGSize(width: 300, height: 240)
    static let lightOrigin = CGPoint(x: 120, y: -140)
    static let lightBlur: CGFloat = 20 // 60 pt exported outset
    static let tabBottom: CGFloat = 14
    static let tabTrailing: CGFloat = 16

    // 116:536–686. The three baked lights have different bounds and filter extents.
    static let scoreHeight: CGFloat = 170
    static let arcInset: CGFloat = 15
    static let nightInset: CGFloat = 15
    static let nightHeight: CGFloat = 170
    static let nightMeterHeight: CGFloat = 19
    static let arcCorner: CGFloat = 23
    static let scoreTitleSlot: CGFloat = 23
    static let scoreSlot: CGFloat = 65
    static let scoreTop: CGFloat = 12
    static let titleTop: CGFloat = 2
    // Numeral-to-unit origins in 124:483–485 and 116:575/681/716.
    static let recoveryNumeralWidth: CGFloat = 81 - 14
    static let strainNumeralWidth: CGFloat = 72 - 14
    static let rangeOutline = DirectionColor.color(hex: 0xFFD4C7) // 116:682 composited over Pure
    static let highBadgeTrailing: CGFloat = 14 // 116:541, chip starts at x 124
    static let scoreOutset: CGFloat = 2
    static let darkGreen = DirectionColor.color(hex: 0x0B6135)
    static let limeGreen = DirectionColor.color(hex: 0x75DA49)
    static let lights: [(Color, CGSize, CGPoint, CGFloat)] = [
        (darkGreen, CGSize(width: 190, height: 170), CGPoint(x: -60, y: -60), 46 / 3),
        (limeGreen, CGSize(width: 190, height: 160), CGPoint(x: 60, y: 80), 46 / 3),
        (DirectionColor.volt, CGSize(width: 90, height: 80), CGPoint(x: 120, y: 140), 10),
    ]
    static let chipOpacity = 66.0 / 255
    static let deltaOpacity = 217.0 / 255
    static let barClipWidth: CGFloat = 146 // 116:576 clips the final bar
    static let barSize = CGSize(width: 148, height: 50)
    static let barWidth: CGFloat = 5
    static let barBaselineInset: CGFloat = 0.7
    static let footerGap: CGFloat = 8
    static let minimumDeltaScale: CGFloat = 0.8
    static let rangeTop: CGFloat = 12
    static let rangeHeight: CGFloat = 52
    static let rangeStroke: CGFloat = 4
    static let rangeSegment: CGFloat = 34
    static let rangeLead: CGFloat = 20
    static let rangeDot: CGFloat = 12

    // 236:3055, 238:2546 and 236:3188. Tracker Today without a night.
    static let noNightInset: CGFloat = 16
    static let noNightTitleTop: CGFloat = 13
    static let noNightTitleSlot: CGFloat = 31
    static let noNightCopyGap: CGFloat = 6
    static let estimateTitleSlot: CGFloat = 22
    static let estimateScoreSlot: CGFloat = 91
    static let noNightSleepHeight: CGFloat = 96
    static let noNightSleepTitleSlot: CGFloat = 28

    // 116:687–768. Stage coordinates are relative to the exported 116:722 viewBox.
    static let cardInset: CGFloat = 18
    static let sleepTrailing: CGFloat = 19
    static let bedtimeTrailing: CGFloat = 17 // 116:689 ends at x 348
    static let sleepHeight: CGFloat = 206
    static let sleepTitleSlot: CGFloat = 23
    static let sleepScoreSlot: CGFloat = 57
    static let sleepLabelWidth: CGFloat = 44
    static let plotWidth: CGFloat = 284
    static let plotHeight: CGFloat = 90
    static let firstStageY: CGFloat = 8
    static let stageStep: CGFloat = 21
    static let baselineY: CGFloat = 86
    static let stageStroke: CGFloat = 4.5
    static let stageCap: CGFloat = 2.5
    static let tickGap: CGFloat = 2
    static let tickHeight: CGFloat = 13
    static let focusHeight: CGFloat = 150
    static let focusDockOverlap: CGFloat = 638 + focusHeight - 776 // 116:758 and 131:541 in 116:494
    static let focusTitleSlot: CGFloat = 21
    static let focusSubtitleSlot: CGFloat = 23
    static let focusRowHeight: CGFloat = 48
    static let focusChevronInset: CGFloat = 9
}

enum DirectionQuickAddMetrics {
    // 125:678–760 and 131:500–535.
    static let height: CGFloat = 562
    // The iOS 26+ floating sheet scales its contents about the bottom inset.
    // 393 pt capture: 377 pt visible width, 8 pt of chrome below the sheet.
    static let floatingInset: CGFloat = 8
    static let corner: CGFloat = 34
    static let dim = DirectionColor.carbon.opacity(92.0 / 255)
    static let warmTile = DirectionColor.strain.opacity(33.0 / 255)
    static let subtitleSlot: CGFloat = 33 // header title y 28 to subtitle y 61
    static let fieldTop: CGFloat = 17 // subtitle ends at y 77
    static let fieldHeight: CGFloat = 54
    static let sendInset: CGFloat = 8
    static let fieldTextGap: CGFloat = 10
    static let tileHeight: CGFloat = 96
    static let tileColumnGap: CGFloat = 11
    static let tileTextGap: CGFloat = 12
    static let recentTop: CGFloat = 18
    static let recentTitleHeight: CGFloat = 17
    static let recentHeight: CGFloat = 61
    static let recentRuleInset: CGFloat = 52
}
