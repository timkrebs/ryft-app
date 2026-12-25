import SwiftUI

/// Motion tokens from screens.md §0.5.
enum DirectionMotion {
    static let detailReveal = Animation.easeOut(duration: 0.37).delay(0.16)
    static let detailSettle = Animation.easeOut(duration: 0.37).delay(0.16)
    static let detailChange = Animation.easeInOut(duration: 0.25)
    static let detailProgress = Animation.easeOut(duration: 0.40)
    static func detailBar(index: Int) -> Animation {
        .easeOut(duration: 0.24).delay(0.18 + Double(index) * 0.02)
    }
    static func detailGroup(index: Int, focus: Bool) -> Animation {
        .easeOut(duration: 0.23).delay((focus ? 0.185 : 0.135) + Double(index) * 0.024)
    }
    static let detailHeader = Animation.easeOut(duration: 0.215).delay(0.065)
    static let select = Animation.easeInOut(duration: 0.15)
    static let setupRoute = Animation.easeOut(duration: 2.4)
    static let presentation = Animation.easeOut(duration: 0.28)
    static let overlay = Animation.easeOut(duration: 0.20)
    static let workoutSlide = Animation.easeOut(duration: 0.30)
    static let stateSwap = Animation.easeInOut(duration: 0.2)
    static let quick = Animation.easeOut(duration: 0.25)
    static let banner = quick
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

extension DirectionMotion {
    /// The reduced lockup and interruptions use real seconds. D3Timeline owns the regular reveal.
    enum Reveal {
        static let reducedFade = 0.2
        static let reducedMinimum = 0.75
        static let shortHold = 0.15
        // Only the reduced lockup has a process-relative removal budget.
        static let reducedLimit = 1.8
        static let readinessTarget = 1.5
        static let shortestLockup = 0.15

        static func unit(_ value: Double) -> Double { min(1, max(0, value)) }

        static func step(_ start: Double, _ end: Double, _ time: Double) -> Double {
            let u = unit((time - start) / (end - start))
            return u * u * (3 - 2 * u)
        }
    }
}

/// Short, user-initiated transitions can also run outside the tab shell (the workout cover).
struct DirectionInteractionMotion: DynamicProperty {
    @Environment(\.directionQuietMotion) private var quiet
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var reduceMotion: Bool { shouldReduce(lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled) }

    func shouldReduce(lowPower: Bool) -> Bool {
        Self.shouldReduce(quiet: quiet, reduced: reduced, voiceOver: voiceOver, lowPower: lowPower)
    }

    static func shouldReduce(quiet: Bool, reduced: Bool, voiceOver: Bool, lowPower: Bool) -> Bool {
        quiet || reduced || voiceOver || lowPower
    }
}
