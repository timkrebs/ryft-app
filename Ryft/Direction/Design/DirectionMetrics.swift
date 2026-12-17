// The Direction prototype's shape tokens (handover §1, checked against figma/tokens.md → "Shape and spacing in
// context"): screen padding, radii, heights and stroke widths, in points. A height that holds text is a minimum.
import CoreGraphics

enum DirectionSpacing {
    /// Screen padding of cards (a 365 pt card on the 393 pt screen).
    static let cardPadding: CGFloat = 14
    /// Screen padding of buttons and fields (361 pt wide).
    static let controlPadding: CGFloat = 16
    /// Screen padding of titles (the sheet header's title starts at x = 22).
    static let titlePadding: CGFloat = 22
    /// The gap between cards.
    static let cardGap: CGFloat = 10
    static let refreshPull: CGFloat = 64
}

enum DirectionRadius {
    static let card: CGFloat = 24
    static let banner: CGFloat = 20
    static let selectRow: CGFloat = 20
    static let field: CGFloat = 18
    /// List rows (32 pt tile).
    static let iconTileSmall: CGFloat = 10
    /// Banner and announcement card (38 and 40 pt tiles).
    static let iconTileLarge: CGFloat = 12

    /// A pill's radius is half its height (button 56 → 28, quiet 44 → 22, chip 32 → 16, tab bar 62 → 31).
    static func pill(height: CGFloat) -> CGFloat {
        height / 2
    }
}

enum DirectionHeight {
    static let primaryButton: CGFloat = 56
    static let secondaryButton: CGFloat = 56
    static let quietButton: CGFloat = 44
    static let actionPill: CGFloat = 40
    /// The visual circle; its hit area is `hitArea`.
    static let circleButton: CGFloat = 40
    static let listRow: CGFloat = 52
    static let listRowTwoLines: CGFloat = 60
    static let chip: CGFloat = 32
    static let tabBar: CGFloat = 62
    static let quickAdd: CGFloat = 56
    static let announcementCard: CGFloat = 130
    static let featureRow: CGFloat = 76
    /// The smallest tap target of any control.
    static let hitArea: CGFloat = 44
}

enum DirectionStroke {
    static let hairline: CGFloat = 1
    /// A selected select row's Carbon edge.
    static let selected: CGFloat = 1.5
    /// Glass's white edge.
    static let glassEdge: CGFloat = 1
    /// An icon's stroke at 20 pt; it scales with the icon (× size / 20).
    static let icon: CGFloat = 1.6
}
