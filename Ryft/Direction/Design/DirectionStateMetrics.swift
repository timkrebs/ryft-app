import SwiftUI

struct DirectionSkeletonMark {
    let rect: CGRect
    let radius: CGFloat
    init(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) {
        rect = CGRect(x: x, y: y, width: width, height: height)
        self.radius = radius
    }
}

struct DirectionSkeletonCard {
    let left: CGFloat
    let width: CGFloat
    let radius: CGFloat
    let ground: Bool
    let route: DirectionRoute?
    let marks: [DirectionSkeletonMark]
    init(_ left: CGFloat, _ width: CGFloat, _ radius: CGFloat, ground: Bool = false,
         route: DirectionRoute? = nil, marks: [DirectionSkeletonMark]) {
        self.left = left
        self.width = width
        self.radius = radius
        self.ground = ground
        self.route = route
        self.marks = marks
    }
}

struct DirectionSkeletonRow {
    enum Content {
        case cards([DirectionSkeletonCard]), heading(LocalizedStringKey), edit(LocalizedStringKey)
        case ageUpdate, ageNote, segments, muscleTitle, pager([DirectionSkeletonCard])
    }
    let gap: CGFloat
    let height: CGFloat
    let content: Content
}

enum DirectionStateMetrics {
    static let referenceWidth: CGFloat = 393
    static let coverContentGap: CGFloat = 104 - 96
    static let statusGap: CGFloat = 38 - 22 - DirectionControlMetrics.dot
    static let nightTitleSlot: CGFloat = 36 - 14
    static let nightNumeralWidth: CGFloat = 54 - 14
    static let nightUnitLift: CGFloat = 3
    static let nightBarWidth: CGFloat = 17
    static let nightCountSlot: CGFloat = 112 - 36
    static let nightCountGap: CGFloat = 112 - (36 + 63) // 137:1846 normal line box to 137:1848
    static let nightBarHeight: CGFloat = 6
    static let nightBarGap: CGFloat = 4
    static let nightCaptionTop: CGFloat = 134 - 118
    static let nightDescriptionSlot: CGFloat = 152 - 134
    static let pagerIconGap: CGFloat = 351 - 329
    /// One pass of the placeholders' shimmer: as long as a loading frame lasts (1600 ms).
    static let shimmerSeconds: TimeInterval = 1.6
    // 144:2799 composites the entire CTA at 50% over Cloud, including the text.
    static let loadingPriceFill = DirectionColor.color(hex: 0xE2F696)
    static let loadingPriceInk = DirectionColor.color(hex: 0x848485)
}
