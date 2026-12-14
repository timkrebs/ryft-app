#if DEBUG
import SwiftUI

enum DirectionTrainMetrics {
    // 116:804–946. Vertical slots start at the text layer's top.
    static let tileHeight: CGFloat = 176
    static let badgeTop: CGFloat = 12
    static let titleSlot: CGFloat = 29
    static let scoreSlot: CGFloat = 51
    static let plotSlot: CGFloat = 58
    static let trackHeight: CGFloat = 10
    static let stepFill: CGFloat = 45 / 146
    static let minuteUnitGap: CGFloat = 11 // 116:899/900: unit starts at x 61
    static let minutePlot = CGSize(width: 146, height: 44)
    static let minuteWidth: CGFloat = 6
    static let minutePitch: CGFloat = 12.4
    static let minuteOpacities = [1, 0.88, 0.76, 0.64] + Array(repeating: 0.14, count: 8)

    // 116:947–966.
    static let activitiesHeight: CGFloat = 172
    static let activityTitleSlot: CGFloat = 34
    static let activityTextGap: CGFloat = 4
    static let activityRuleTop: CGFloat = 12
    static let activityRuleBottom: CGFloat = 9
    static let runTile = DirectionColor.color(hex: 0xECFDAC) // 116:960, Volt on Pure
    static let checkSize: CGFloat = 28

    // 116:967–1023, including the SVG 116:1013.
    static let performanceHeight: CGFloat = 232
    static let performanceScoreSlot: CGFloat = 63
    static let trendSize = CGSize(width: 334, height: 88)
    static let trendBaseline: CGFloat = 84
    static let trendOpacity = 0.22
    static let trendStroke: CGFloat = 1.8
    static let trendDot: CGFloat = 9
    static let trendDotStroke: CGFloat = 2.2
    static let periodSlot: CGFloat = 73 // card width 365 minus 16 pt trailing padding and x 276
    static let weekdayAnchors: [CGFloat] = [13, 63, 116, 166, 219, 273.5, 340]
    static let cardWidth: CGFloat = 365
}

enum DirectionFuelMetrics {
    // 116:1058–1289. Balance totals start at x 18, 138 and 262 in the 365 pt card.
    static let balanceHeight: CGFloat = 204
    static let titleSlot: CGFloat = 30
    static let numbersSlot: CGFloat = 69
    static let columnOverflow: CGFloat = 7 // 3 × 124 minus the card width
    static let ruleHeight: CGFloat = 40
    static let macroGap: CGFloat = 11
    static let fat = DirectionColor.color(hex: 0xB9B9C2)
    static let mealsHeight: CGFloat = 206
    static let mealsTitleSlot: CGFloat = 31
    // 116:1253/1262/1271. All three pills end at x 319, 8 pt before the chevron.
    static let breakfastBadgeWidth: CGFloat = 319 - 252
    static let lunchBadgeWidth: CGFloat = 319 - 251
    static let dinnerBadgeWidth: CGFloat = 319 - 253
    static let mealBadgeHeight: CGFloat = 23
    static let mealIconSlot: CGFloat = 40
    static let mealIconInset: CGFloat = 4
    static let shortcutHeight: CGFloat = 78
    static let shortcutIconSlot: CGFloat = 32
}

enum DirectionHealthMetrics {
    // 116:1325–1377.
    static let focusHeight: CGFloat = 116
    static let focusChevronInset: CGFloat = 18 - 12 // 116:1332 relative to the header
    static let focusHeader: CGFloat = 58
    static let focusLabelSlot: CGFloat = 22
    static let chipHeight: CGFloat = 48
    static let chipRadius: CGFloat = 16
    static let chipIconSlot: CGFloat = 24
    static let chipGap: CGFloat = 6
    // 116:1384–1469.
    static let heartHeight: CGFloat = 140
    static let firstHeartRow: CGFloat = 72
    static let heartTitleSlot: CGFloat = 21
    // 116:1394/1404: ink at y 321/412 in the frame, relative to the compact metric rows.
    static let heartPlotLift: CGFloat = 2
    static let metricHeight: CGFloat = 88
    // 116:1456/1457: the chevron begins 6 pt above its label, 11.5 pt from the trailing edge.
    static let trendsIconTop: CGFloat = 34
    static let trendsLabelTop: CGFloat = 40
    static let trendsTrailing: CGFloat = 11.5
    static let metricTitleSlot: CGFloat = 27
    static let metricValueSlot: CGFloat = 26
    static let barsWidth: CGFloat = 4
    static let barsPitch: CGFloat = 6.4
    static let barsRadius: CGFloat = 1.5
    static let oxygenOpacity = 0.35
    static let temperaturePlot = CGSize(width: 66, height: 26)
    static let timelineHeight: CGFloat = 132
    static let timelineTitleSlot: CGFloat = 28
    static let timelineTile: CGFloat = 24
}
#endif
