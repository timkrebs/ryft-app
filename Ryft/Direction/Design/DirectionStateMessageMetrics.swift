#if DEBUG
import CoreGraphics

struct DirectionStateMessageMetrics {
    let height: CGFloat
    let iconTop: CGFloat
    let actionWidth: CGFloat
    var actionFill = DirectionColorToken.volt

    // 144:2848, 144:2899, 144:2966, 144:3038, 144:3074, 144:3269.
    static let train = Self(height: 262, iconTop: 48, actionWidth: 123)
    static let fuel = Self(height: 256, iconTop: 46, actionWidth: 93)
    static let sleep = Self(height: 292, iconTop: 30, actionWidth: 98)
    static let results = Self(height: 240, iconTop: 0, actionWidth: 100, actionFill: .pure)
    static let health = Self(height: 280, iconTop: 34, actionWidth: 129, actionFill: .cloud)
    static let error = Self(height: 250, iconTop: 30, actionWidth: 95)
}

extension DirectionStateMetrics {
    static let resultsGap: CGFloat = 220 - 144
    static let trendHeight: CGFloat = 110
    static let trendTitleSlot: CGFloat = 44 - 14
    static let trendBodySlot: CGFloat = 77 - 44
    static let signedOutTop: CGFloat = 104 - 59
    static let signedOutIDTop: CGFloat = 770 - 750
    static let signedOutIDSlot: CGFloat = 818 - 770
    static let busyTrack: CGFloat = 240
    static let busyInitialFill: CGFloat = 84 / 240
    static let busyTrackGap: CGFloat = 187 - 164
}
#endif
