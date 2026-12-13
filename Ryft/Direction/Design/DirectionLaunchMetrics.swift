#if DEBUG
import CoreGraphics

enum DirectionLaunchMetrics {
    // Side, radius and visible wordmark widths of the three tile drawings in 168:1878, 168:2026 and 168:2174.
    static let initialSide: CGFloat = 64
    static let initialRadius: CGFloat = 14
    static let initialWordmark: CGFloat = 42
    static let heldSide: CGFloat = 112
    static let heldRadius: CGFloat = 25
    static let heldWordmark: CGFloat = 74
    static let finalWordmark: CGFloat = 30
    // DirectionWordmark's 56.08 pt view box contains 54.57 pt of visible ink.
    static let wordmarkInkWidth: CGFloat = 54.57
}
#endif
