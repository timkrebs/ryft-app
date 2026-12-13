#if DEBUG
import CoreGraphics

enum DirectionNoDeviceMetrics {
    static let dialDiameter: CGFloat = 260 // 139:1394
    static let qualityHeadingSlot: CGFloat = 54 // 139:1376
    static let qualityWidths: [CGFloat] = [60, 49, 65, 65] // 139:1455–1462
    static let introTitleSlot: CGFloat = 40 // 139:1318
    static let introCopySlot: CGFloat = 74 // 139:1335
    static let sorenessWidths: [CGFloat] = [64, 71, 59] // 139:1363–1368
    static let questionTitleSlot: CGFloat = 32 // 139:1336–1337
    static let ratingTrailing: CGFloat = 20 // 139:1345
    static let questionSlot: CGFloat = 136 // 139:1318
    static let chipTop: CGFloat = -2 // 139:1363, 139:1455
    static let entriesHeight: CGFloat = 150 // 139:1652
    static let entriesHeadingSlot: CGFloat = 36 // 139:1652
    static let sleepColumnInset: CGFloat = 15 // 139:1660
    static let sleepColumnOutset: CGFloat = -1 // 139:1663
    static let entryColumnHeight: CGFloat = 80 // 139:1660
    static let ageHeight: CGFloat = 84 // 139:1702
    static let sectionLabelSlot: CGFloat = 24 // 139:1608, 139:1674, 139:1702
    static let ageLineHeight: CGFloat = 16 // 139:1704
    static let sleepValueWidth: CGFloat = 272 - 198 // 139:1663
    static let readinessValueWidth: CGFloat = 60 - 18 // 139:1657
    static let entryValueSlot: CGFloat = 46 // 139:1652
    static let healthBars: CGSize = CGSize(width: 76, height: 28) // 139:1663
    static let barRadius: CGFloat = 3 // 139:1571, 139:1663
    static let healthTrend: CGSize = CGSize(width: 110, height: 30) // 139:1657
    static let metricDividerInset: CGFloat = 58 // 139:1674
    static let consistencyHeight: CGFloat = 92 // 139:1601
    static let consistencyHeadingSlot: CGFloat = 26 // 139:1601
    static let durationHeight: CGFloat = 196 // 139:1565
    static let enteredBadgeWidth: CGFloat = 88 // 139:1505, 139:1565
    static let sleepHeadingSlot: CGFloat = 24 // 139:1502, 139:1565
    static let durationValueWidth: CGFloat = 182 - 16 // 139:1565
    static let durationTimeInset: CGFloat = 64 - 38 // 139:1565
    static let scoreSlot: CGFloat = 70 // 139:1495, 139:1565
    static let nightPlotHeight: CGFloat = 54 // 139:1571
    static let nightBarWidth: CGFloat = 26 // 139:1571
    static let nightBarOpacity: Double = 77.0 / 255 // 139:1571
    static let strainBadgeWidth: CGFloat = 123 // 139:1515
    static let strainHeadingSlot: CGFloat = 30 // 139:1512
    static let savedTileOpacity: Double = 41.0 / 255 // 139:1485
    static let badgeHeight: CGFloat = 20 // 139:1494
    static let readinessHeight: CGFloat = 172 // 139:1258, 139:1491
    static let estimateWidth: CGFloat = 58 // 139:1494
    static let scoreWidth: CGFloat = 92 - 16 // 139:1495–1496
    static let rangeTop: CGFloat = 68 - 34 // 139:1495–1496
    static let bandTitleSlot: CGFloat = 44 // 139:1258
    static let bandLabelsSlot: CGFloat = 28 // 139:1258
    static let sleepHeight: CGFloat = 112 // 139:1270, 139:1502
    static let sleepValueSlot: CGFloat = 133 - 17 // 139:1506–1507
    static let sleepSummaryInset: CGFloat = 54 - 38 // 139:1506–1507
    static let sleepValueOutset: CGFloat = -1 // 139:1506
    static let sleepSummarySlot: CGFloat = 46 // 139:1506–1508
    static let morningSleepHeadingSlot: CGFloat = 26 // 139:1270
    static let sleepActionWidth: CGFloat = 134 // 139:1274
    static let benefitsHeight: CGFloat = 142 // 139:1281
    static let benefitsHeadingSlot: CGFloat = 29 // 139:1281
    static let benefitIcon: CGFloat = 14 // 139:1283
    static let morningReadinessHeadingSlot: CGFloat = 32 // 139:1258
    static let benefitRowHeight: CGFloat = 24 // 139:1283, 139:1287
}
#endif
