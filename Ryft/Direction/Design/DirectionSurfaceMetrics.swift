import SwiftUI

enum DirectionSurfaceMetrics {
    // Shared tile-to-copy and line gaps in 131:807, 131:818, 131:829 and 157:1780.
    static let tileGap: CGFloat = 12
    static let lineGap: CGFloat = 3
    static let smallIcon: CGFloat = 16
    static let iconGap: CGFloat = 8

    // Banner 131:807 and list rows 131:818/829.
    static let bannerHeight: CGFloat = 58
    static let bannerTextInset: CGFloat = 1 // title y 11, tile y 10
    static let bannerTile: CGFloat = 38
    static let bannerSpinnerTurn: TimeInterval = 1
    // 236:2545–3015. N15's trailing marks end 16 pt from the edge and the track is 3 pt high.
    static let syncTileOpacity = 36.0 / 255
    static let syncProgressTrailing: CGFloat = 6
    static let syncProgressBottom: CGFloat = 4
    static let syncProgressHeight: CGFloat = 3
    static let syncBannerDuration: TimeInterval = 0.25
    static let sleepTint = DirectionColor.sleep.opacity(41.0 / 255)
    static let settingsTile: CGFloat = 32
    static let settingsIcon: CGFloat = 18
    static let settingsTextTop: CGFloat = 11 // 131:836
    static let settingsTitleSlot: CGFloat = 32 - 11 // 131:836/837
    static let factorTileOpacity = 36.0 / 255 // 134:1206, 1214, 1222
    static let recoveryTint = DirectionColor.recovery.opacity(36.0 / 255)
    static let valueChevronGap: CGFloat = 6

    // Metric tile 131:841, including the two baseline-aligned figures 131:848/849.
    static let metricHeight: CGFloat = 76
    static let metricTop: CGFloat = 11
    static let metricLineGap: CGFloat = 12 // y 39 minus the header at 11 and its 16 pt height
    static let unitGap: CGFloat = 3

    // Stage and macro rows 131:851/858. The track absorbs changes in available width.
    static let barRowHeight: CGFloat = 16
    static let stageDot: CGFloat = 8
    static let stageLabelColumn: CGFloat = 74
    static let stageTrackHeight: CGFloat = 6
    static let stageValuesColumn: CGFloat = 105
    static let stageDurationColumn: CGFloat = 304 - 245
    static let stagePercentWidth: CGFloat = 329 - 304
    // 131:856–857: the native Inter run needs up to 2 pt of tightening inside the 25 pt slot.
    static let stagePercentFit: CGFloat = 2
    static let stagePercentColumn: CGFloat = 45 // spacing in the stacked accessibility layout
    static let macroLabelColumn: CGFloat = 66
    static let macroTrackHeight: CGFloat = 9
    static let macroValueColumn: CGFloat = 87
    static let macroAmountWidth: CGFloat = 329 - 273 // 131:862

    // Notification 131:863.
    static let notificationHeight: CGFloat = 64
    static let notificationIcon: CGFloat = 36
    static let notificationIconRadius: CGFloat = 9
    static let notificationTextTop: CGFloat = 13

    // Empty state 144:3515.
    static let emptyHeight: CGFloat = 250
    static let emptyInset: CGFloat = 30
    static let emptyIcon: CGFloat = 24
    static let emptyDisc: CGFloat = 56
    static let emptyMessageWidth: CGFloat = 280
    static let emptyMessageGap: CGFloat = 6
    static let actionWidth: CGFloat = 95
    static let actionGap: CGFloat = 16

    // Announcement 157:1769 and feature 157:1780.
    static let featureTile: CGFloat = 40
    static let announcementTop: CGFloat = 13
    static let badgeSlot: CGFloat = 16
    static let titleSlot: CGFloat = 22
    static let announcementLinkGap: CGFloat = 9
    static let announcementClose: CGFloat = 28
    static let closeTopInset: CGFloat = 12
    static let linkChevronGap: CGFloat = 2
}
