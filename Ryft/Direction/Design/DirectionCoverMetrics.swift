import SwiftUI

enum DirectionCoverMetrics {
    // All three frames place the 40 pt Close at (16, 54), inside a 44 pt hit area.
    static let headerLift: CGFloat = 7
    static let filterTop: CGFloat = 4
    static let filterGap: CGFloat = 8

    // 133:1129, 1188, 1228–1255. The 25 pt gap centers a pair of 150 × 360 figures.
    static let bodyWidth: CGFloat = 150
    static let bodyHeight: CGFloat = 360
    static let bodyGap: CGFloat = 25
    static let bodyTop: CGFloat = 8
    static let chipsTop: CGFloat = 8
    static let muscleListHeight: CGFloat = 220
    static let muscleGauge: CGFloat = 102
    static let pagerLeading: CGFloat = 56 - 44 // 133:1242, after the previous-day target
    static let pagerTrailing: CGFloat = 8
    static let muscleTextInset: CGFloat = 42
    static let muscleRowDot: CGFloat = 12 // 133:1233

    // 133:1295–1413.
    static let chipHeight: CGFloat = 36
    static let groupTop: CGFloat = 18
    static let groupLabel: CGFloat = 24
    static let searchBottom: CGFloat = 28
    static let searchInset: CGFloat = 18 // 133:1409, including the pill border
    static let searchGap: CGFloat = 10
    static let searchHeight: CGFloat = 52
    static let search = DirectionEffect(fill: .pure, fillOpacity: 0.72, edgeOpacity: 0.9, backgroundBlur: 24, shadow: .searchPill)

    // 133:1431–1454. Slots are differences between successive text or control origins.
    static let questionTop: CGFloat = 32
    static let questionSlot: CGFloat = 44
    static let sessionSlot: CGFloat = 90
    static let scoreSlot: CGFloat = 64
    static let maximumSlot: CGFloat = 46
    static let labelSlot: CGFloat = 36
    static let descriptionSlot: CGFloat = 74
    static let stepWidth: CGFloat = 28
    static let scaleWidth: CGFloat = 329
    static let scaleInset: CGFloat = 32
    static let stepPitch: CGFloat = 33.4
    static let stepHeight: CGFloat = 44
    static let selectedHeight: CGFloat = 64
    static let stepRadius: CGFloat = 9
    static let selectedStroke: CGFloat = 2
    static let endsTop: CGFloat = 8
    static let endsSlot: CGFloat = 40
    // 133:1438–1444. Subsequent steps have no drawn filled alpha; retain the last observed one.
    static let stepAlphas: [Double] = [64, 92, 120, 148, 176, 204, 232].map { $0 / 255 }
}
