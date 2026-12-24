import SwiftUI

/// Signal Hell has its own black type and illustration proportions on Today.
enum DirectionSignalMetrics {
    static let ink = DirectionColor.color(hex: 0x000000)
    static let height: CGFloat = 109
    static let referenceWidth: CGFloat = 350
    static let numberSize: CGFloat = 33
    static let tracking: CGFloat = -1.3
    static let titleGap: CGFloat = 7
    static let numberGap: CGFloat = 4
    static let comparisonGap: CGFloat = 2
    static let chevron: CGFloat = 14
    static let still = 0.61

    static func illustrationShare(_ typeSize: DynamicTypeSize) -> CGFloat {
        if typeSize.isAccessibilitySize { return 0.24 }
        return typeSize > .large ? 0.38 : 0.49
    }
}
