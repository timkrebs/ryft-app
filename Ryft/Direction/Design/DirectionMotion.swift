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
    /// The drawing uses the original artwork timeline. Stretch that entire timeline, including the
    /// exit, once in LaunchSequence. Reduced fades and interruptions always use real seconds.
    enum Reveal {
        static let timeScale = 2.0
        static let rings = 0.30
        static let morph = 0.50
        static let hold = 0.38
        static let exit = 0.30
        static let reducedFade = 0.2
        static let reducedMinimum = 0.75
        static let shortHold = 0.15
        // Only the reduced lockup has a process-relative removal budget.
        static let reducedLimit = 1.8
        static let readinessTarget = 1.5
        static let shortestLockup = 0.15
        static let minimum = rings + morph + hold
        static let wipe = 0.22
        static let stagger = 0.065

        static func unit(_ value: Double) -> Double { min(1, max(0, value)) }

        static func step(_ start: Double, _ end: Double, _ time: Double) -> Double {
            let u = unit((time - start) / (end - start))
            return u * u * (3 - 2 * u)
        }

        static func ease(_ value: Double) -> Double { 1 - pow(1 - unit(value), 4) }

        static func sweep(_ value: Double) -> Double { 1 - pow(1 - unit(value), 3) }
        static func entrance(_ time: Double, reduced: Bool) -> Double {
            reduced ? step(0, reducedFade, time) : ease(time / rings)
        }

        static func exitOpacity(_ time: Double, overSplash: Bool) -> (word: Double, ground: Double) {
            let split = 0.42
            return (1 - step(0, overSplash ? split : 1, time), 1 - step(overSplash ? split : 0, 1, time))
        }

        static func fold(_ time: Double) -> Double { step(rings, rings + morph * 0.5, time) }
        static func spread(_ time: Double) -> Double { step(rings + morph * 0.2, rings + morph * 0.86, time) }

        static func letter(_ index: Int, at time: Double) -> Double {
            let end = rings + morph - Double(2 - index) * stagger
            return step(end - wipe, end, time)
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
