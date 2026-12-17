import SwiftUI

enum DirectionGaugeMotion {
    static let reveal = Animation.easeOut(duration: 0.4)
}

enum DirectionInstrumentMetrics {
    // Ruler 131:871–875. The band paint has alpha 0x52.
    static let rulerHeight: CGFloat = 20
    static let rulerTrack: CGFloat = 6
    static let needle = CGSize(width: 4, height: 18)
    static let bandOpacity = 82.0 / 255

    // Recovery's usual-range ruler, 133:895–919.
    static let recoveryRulerWidth: CGFloat = 130
    static let needleCornerRadius = needle.width / 2
    static let recoveryRangeMargin = 0.2
    static let recoveryRangeMinimumScaleSpan = 1.0
    static let recoveryRangeMinimumBandRadius = 0.02
    static let recoveryNeedleClearance: CGFloat = 0.05
    static let recoveryNeedleStartInset: CGFloat = 0.025

    // The 131:876 / 131:881 PNGs both have ten solid pixels of stroke at noon.
    static let scoreDiameter: CGFloat = 120
    static let loadDiameter: CGFloat = 140
    static let arcWidth: CGFloat = 10
    static let numeralOffset: CGFloat = -2 // ink centre y 58 / 68
    static let optimalOpacity = 0.28 // 133:988, same band paint as 131:882

    // Sleep dial 138:1857–1902. Track, ticks and shadow share the geometry of 138:1445/1449/1478.
    static let sleepDiameter: CGFloat = 250
    static let sleepTrack: CGFloat = 30
    static let sleepRadius = (sleepDiameter - sleepTrack) / 2
    // 138:1859 reuses the 138:1445 SVG. Its two round ends overlap at noon.
    static let sleepTrackPath = Path { path in
        path.move(to: CGPoint(x: 125, y: 15))
        path.addCurve(to: CGPoint(x: 202.737, y: 47.2686), control1: CGPoint(x: 154.166, y: 15.0252), control2: CGPoint(x: 182.127, y: 26.6321))
        path.addCurve(to: CGPoint(x: 234.905, y: 125.047), control1: CGPoint(x: 223.347, y: 67.9051), control2: CGPoint(x: 234.918, y: 95.8819))
        path.addCurve(to: CGPoint(x: 202.67, y: 202.798), control1: CGPoint(x: 234.892, y: 154.213), control2: CGPoint(x: 223.298, y: 182.18))
        path.addCurve(to: CGPoint(x: 124.905, y: 235), control1: CGPoint(x: 182.042, y: 223.417), control2: CGPoint(x: 154.071, y: 235))
        path.addCurve(to: CGPoint(x: 47.14, y: 202.798), control1: CGPoint(x: 95.7394, y: 235), control2: CGPoint(x: 67.7677, y: 223.417))
        path.addCurve(to: CGPoint(x: 14.905, y: 125.047), control1: CGPoint(x: 26.5124, y: 182.18), control2: CGPoint(x: 14.9176, y: 154.213))
        path.addCurve(to: CGPoint(x: 47.0729, y: 47.2686), control1: CGPoint(x: 14.8924, y: 95.8819), control2: CGPoint(x: 26.4631, y: 67.9051))
        path.addCurve(to: CGPoint(x: 124.81, y: 15), control1: CGPoint(x: 67.6827, y: 26.6321), control2: CGPoint(x: 95.6444, y: 15.0252))
    }

    static let tickRadius: CGFloat = 89
    static let majorTick: CGFloat = 8
    static let minorTick: CGFloat = 4
    static let tickStroke: CGFloat = 1.5
    static let clockLabelRadius: CGFloat = 69
    static let sleepTextGap: CGFloat = 2 // 138:1901/1902, 38 pt between the text tops
    static let handleIcon: CGFloat = 16
    static let handleShadow = DirectionShadow(ink: DirectionColor.shadowInkHex, opacity: 0.2, x: 0, y: 2, blur: 6)

    // Trend 131:887 and its 124 × 30 HRV counterpart 116:1394.
    static let trendSize = CGSize(width: 124, height: 30)
    static let trendInset: CGFloat = 3
    static let trendVerticalInset: CGFloat = 4
    static let trendStroke: CGFloat = 1.5
    static let trendDotRadius: CGFloat = 2.4
    // Standalone polyline 131:888: its stroke spans two pixels, the endpoint spans five.
    static let straightTrendStroke: CGFloat = 2
    static let straightTrendDotRadius: CGFloat = 2.5

    // Bars 131:891–903 and Week day 131:904–908.
    static let barsSize = CGSize(width: 70, height: 30)
    static let barWidth: CGFloat = 3
    static let daySize = CGSize(width: 46, height: 68)
    static let dayRadius: CGFloat = 16
    static let dayTop: CGFloat = 8
    static let weekdaySlot: CGFloat = 16
    static let dayNumberSlot: CGFloat = 26
    static let dayDot: CGFloat = 8
}
