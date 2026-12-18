import SwiftUI

/// Motion tokens from screens.md §0.5.
enum DirectionMotion {
    static let stateSwap = Animation.easeInOut(duration: 0.2)
    static let banner = Animation.easeOut(duration: 0.25)
    static let collapse = Animation.easeInOut(duration: 0.25)

    static func banner(reduceMotion: Bool) -> Animation {
        reduceMotion ? stateSwap : banner
    }

    static func bannerTransition(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity)
    }
}
