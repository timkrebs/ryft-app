import SwiftUI

/// Motion tokens from screens.md §0.5.
enum DirectionMotion {
    static let select = Animation.easeInOut(duration: 0.15)
    static let stateSwap = Animation.easeInOut(duration: 0.2)
    static let banner = Animation.easeOut(duration: 0.25)
    static let collapse = Animation.easeInOut(duration: 0.25)

    /// The banner appearing or leaving, and the cards below it moving: `banner`, or nothing under Reduce Motion
    /// (§0.5 rule 2), so no card shifts.
    static func bannerChange(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : banner
    }

    static func workoutChange(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.2)
    }

    static func bannerTransition(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }
}
