#if DEBUG
import SwiftUI

enum DirectionDetailMetrics {
    // All six detail frames: 40 pt disk at y54, text at y100/116 or centered at y64.
    static let headerLift: CGFloat = 3
    static let largeHeader: CGFloat = 112
    static let compactHeader: CGFloat = 94
    static let dateInset: CGFloat = 4
    static let compactTitleInset: CGFloat = 112 - 96 // 133:981, 134:1047
    static let sectionGap: CGFloat = 8
    static let sectionSlot: CGFloat = 32
    static let cardInset: CGFloat = 18
    static let cardTop: CGFloat = 14

    // 133:867–930 and 125:965–1018.
    static let scoreHeight: CGFloat = 150
    static let recoveryHeaderSlot: CGFloat = 34 - 12 // 133:870, 872
    static let recoveryNumberSlot: CGFloat = 120 - 34 // 133:872, 874
    static let recoveryUnitLift: CGFloat = 4 // 133:873 at y66, independent of the numeral baseline
    static let recoveryPeriodSlot: CGFloat = 66 - 40 // 133:875, 890
    static let recoveryPlot = CGSize(width: 161, height: 64)
    static let recoveryBarWidth: CGFloat = 6
    // The unclipped center samples #8CD84B in 133:841: Volt at 60% over Recovery.
    static let recoveryLight = DirectionColor.volt.opacity(0.6)
    static let recoveryLightSize: CGFloat = 220
    static let recoveryLightOffset = CGPoint(x: 210, y: 60)
    static let recoveryLightBlur: CGFloat = 20
    static let recoveryBars = DirectionColor.pure.opacity(140.0 / 255)
    static let sunTile = DirectionColor.volt.opacity(128.0 / 255)
    static let movedHeight: CGFloat = 226
    static let movedHeader: CGFloat = 26
    static let movedRow: CGFloat = 42
    static let movedGaugeWidth: CGFloat = 130
    static let movedValueWidth: CGFloat = 81
    static let stageTrackDrop: CGFloat = 4.0 / 3 // 125:968–986, track tops at 51, 76, 101 and 126 in the card
    static let stagesHeader: CGFloat = 26
    static let stagePercentColumn: CGFloat = 347 - 305 // 125:970–989, duration ends at x305 within the card
    static let stagePercentOutset: CGFloat = 1 // 125:971, 977, 983, 989 (right ink edge)
    static let stageRow: CGFloat = 25

    // 133:976–1081; 134:1039–1160.
    static let loadHeight: CGFloat = 188
    static let loadDiameter: CGFloat = 120
    static let loadTop: CGFloat = 62
    static let loadCaptionTop: CGFloat = 160 - loadTop // 133:993, 1005
    static let loadNumberOffset: CGFloat = -6
    static let freshnessHeight: CGFloat = 130
    static let freshnessRow: CGFloat = 40
    static let contributorRow: CGFloat = 46
    static let contributorGauge: CGFloat = 100
    static let contributorValue: CGFloat = 43
    static let timelineHeadingTop: CGFloat = 652 - 632 - 10 // 134:1135, after the card gap
    static let timelineHeadingSlot: CGFloat = 686 - 652
    static let timelineTextTop: CGFloat = 14 // 134:1138/1141/1144
    static let timelineRow: CGFloat = 40
    static let timeColumn: CGFloat = 52

    // 134:938–1004 and 134:1181–1246.
    static let nutritionDiameter: CGFloat = 110
    static let nutritionRingGap: CGFloat = 22
    static let nutritionGaugeGap: CGFloat = 86 - 46 - 20 // 134:946, 949, less the ruler height
    static let nutritionLabelGap: CGFloat = 46 - 28 - 16 // 134:944, 946
    static let nutritionNumberOffset: CGFloat = 4 // 134:942, top 50 inside the card
    static let targetsHeight: CGFloat = 196
    static let targetsHeader: CGFloat = 30
    static let macroTop: CGFloat = 17
    static let macroRow: CGFloat = 34
    static let energyHeight: CGFloat = 118
    static let energyHeader: CGFloat = 40 - cardTop // 134:975
    static let energyValueSlot: CGFloat = 70 - 40 // 134:975, 977
    static let ageHeight: CGFloat = 186
    static let ageScoreInset: CGFloat = 15 // 134:1190
    static let ageUnitLift: CGFloat = 4 // 134:1191 at top 46, ink at screen y216
    static let agePillInset: CGFloat = 16 // 134:1193
    static let ageDotGap: CGFloat = 22 - 12 - 6 // 134:1192 and 137:1029
    static let ageFactorLift: CGFloat = 2 // 134:1213, 1220, 1227, 1237
    static let ageNumberSlot: CGFloat = 74
    static let agePillHeight: CGFloat = 26
    static let ageRulerInset: CGFloat = 14
    static let ageMarker = CGSize(width: 2, height: 14)
    static let ageUpdateSlot: CGFloat = 388 - 360 - 10 // 134:1202–1203, less the card gap
    static let ageNoteSlot: CGFloat = 712 - 672 - 20 // 134:1238–1239, between two card gaps
    static let ageNoteInset: CGFloat = 684 - 672 - 10
    static let ageShapesHeader: CGFloat = 44
}
#endif
