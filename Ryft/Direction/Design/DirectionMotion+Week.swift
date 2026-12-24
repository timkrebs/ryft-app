// The week onboarding's motion (docs/work/2026-12-23-direction-week/plan.md, decision 2): the owner's recording, in seconds.
// Everything eases out, as the Figma prototype's transitions do. It lives beside DirectionMotion.swift, not in it.
//
// Three rules hold for every piece here:
// - Only drawing moves (opacity, offset, a clip, a shape's path). Layout never changes, and SwiftUI hit-tests the resting
//   values, so a row is tappable at its final place from the first frame.
// - Nothing runs on a timer. A build-up is an animation with a delay on a Bool the caller keys to its stage, so leaving the
//   stage drops it, and a tap during it is handled at once.
// - The reduced form (`DirectionInteractionMotion.reduceMotion`: Reduce Motion, VoiceOver, Low Power, the quiet-motion flag)
//   shows the final state at once: every function returns nil and every modifier draws its content as it rests.
import SwiftUI

extension DirectionMotion {
    enum Week {
        /// A stage's title, lead and content replacing the previous ones.
        static let titleCrossfadeDuration = 0.09
        /// A card's outline and radio, and the primary action turning Volt, in one step.
        static let selectionDuration = 0.105
        /// How far an option rises while it fades in.
        static let riseDistance: CGFloat = 9
        /// The longest a list takes to build up, first row to last.
        static let buildUpDuration = 0.46
        static let riseDuration = 0.18
        static let riseStep = 0.07
        /// An example's chart waits this long, then draws.
        static let chartDelay = 0.19
        /// One mark growing from its baseline, and the shortest a chart takes.
        static let chartMarkDuration = 0.42
        /// A chart revealed left to right, and the longest a chart takes.
        static let chartDuration = 0.78
        /// The explanation fading in once the chart stands.
        static let explanationDuration = 0.24
        /// The chosen days lighting up on the week card.
        static let highlightDuration = 0.32
        /// The first-step card fading in after the days.
        static let firstStepDuration = 0.23

        static func titleCrossfade(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: titleCrossfadeDuration)
        }

        static func selection(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: selectionDuration)
        }

        /// When row `index` of `count` starts: top to bottom, 70 ms apart, closer when more than five rows share the 460 ms.
        static func riseDelay(index: Int, count: Int) -> Double {
            let steps = Double(max(1, count - 1))
            return Double(min(max(0, index), max(0, count - 1))) * min(riseStep, (buildUpDuration - riseDuration) / steps)
        }

        static func rise(index: Int, count: Int, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: riseDuration).delay(riseDelay(index: index, count: count))
        }

        /// When mark `index` of `count` starts after `chartDelay`: staggered so the last one ends with `chartDuration`.
        static func chartMarkDelay(index: Int, count: Int) -> Double {
            let steps = Double(max(1, count - 1))
            return chartDelay + Double(min(max(0, index), max(0, count - 1))) * (chartDuration - chartMarkDuration) / steps
        }

        static func chartMark(index: Int = 0, count: Int = 1, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: chartMarkDuration).delay(chartMarkDelay(index: index, count: count))
        }

        static func chartReveal(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: chartDuration).delay(chartDelay)
        }

        /// The explanation follows a chart that took `chart` seconds (`chartMarkDuration` to `chartDuration`).
        static func explanation(after chart: Double = chartDuration, reduceMotion: Bool) -> Animation? {
            let drawn = min(max(chart, chartMarkDuration), chartDuration)
            return reduceMotion ? nil : .easeOut(duration: explanationDuration).delay(chartDelay + drawn)
        }

        static func highlight(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: highlightDuration)
        }

        static func firstStep(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: firstStepDuration).delay(highlightDuration)
        }
    }
}

/// A rectangle that opens from the leading edge. `progress` animates, so a chart can be revealed left to right.
struct DirectionLeadingRevealShape: Shape {
    var progress: CGFloat
    /// Ink outside the bounds that the clip keeps (a round line cap, a knob).
    var bleed: CGFloat = 0

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var ink = rect.insetBy(dx: -bleed, dy: -bleed)
        ink.size.width *= min(1, max(0, progress))
        return Path(ink)
    }
}

private struct DirectionStaggeredAppear: ViewModifier {
    private var motion = DirectionInteractionMotion()
    let index: Int
    let count: Int
    let active: Bool

    init(index: Int, count: Int, active: Bool) {
        self.index = index
        self.count = count
        self.active = active
    }

    func body(content: Content) -> some View {
        let reduceMotion = motion.reduceMotion
        let shown = active || reduceMotion
        content
            .offset(y: shown ? 0 : DirectionMotion.Week.riseDistance)
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? nil : DirectionMotion.Week.rise(index: index, count: count, reduceMotion: false), value: shown)
    }
}

/// A bar standing on the bottom edge, `progress` of the height tall. Its corners keep their radius while it grows, which a
/// scale would squash.
struct DirectionRisingBarShape: Shape {
    var progress: CGFloat
    let radius: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let height = rect.height * min(1, max(0, progress))
        guard height > 0, rect.width > 0 else { return Path() }
        let bar = CGRect(x: rect.minX, y: rect.maxY - height, width: rect.width, height: height)
        return Path(roundedRect: bar, cornerRadius: min(radius, height / 2, rect.width / 2), style: .circular)
    }
}

/// A chart bar that grows from its baseline 190 ms after `active`. Bar `index` of `count` is staggered, so the chart is done
/// within 780 ms. The bar fills the frame it is given; only its drawing grows.
struct DirectionRisingBar: View {
    private var motion = DirectionInteractionMotion()
    private let active: Bool
    private let index: Int
    private let count: Int
    private let radius: CGFloat
    private let fill: Color

    init(active: Bool, index: Int = 0, count: Int = 1, radius: CGFloat, fill: Color) {
        self.active = active
        self.index = index
        self.count = count
        self.radius = radius
        self.fill = fill
    }

    var body: some View {
        let reduceMotion = motion.reduceMotion
        let shown = active || reduceMotion
        DirectionRisingBarShape(progress: shown ? 1 : 0, radius: radius)
            .fill(fill)
            .animation(reduceMotion ? nil : DirectionMotion.Week.chartMark(index: index, count: count, reduceMotion: false), value: shown)
    }
}

private struct DirectionLeadingReveal: ViewModifier {
    private var motion = DirectionInteractionMotion()
    let active: Bool
    let bleed: CGFloat
    let mark: (index: Int, count: Int)?

    init(active: Bool, bleed: CGFloat, mark: (index: Int, count: Int)?) {
        self.active = active
        self.bleed = bleed
        self.mark = mark
    }

    func body(content: Content) -> some View {
        let reduceMotion = motion.reduceMotion
        let shown = active || reduceMotion
        let animation = mark.map { DirectionMotion.Week.chartMark(index: $0.index, count: $0.count, reduceMotion: reduceMotion) }
            ?? DirectionMotion.Week.chartReveal(reduceMotion: reduceMotion)
        content
            .clipShape(DirectionLeadingRevealShape(progress: shown ? 1 : 0, bleed: bleed))
            .animation(reduceMotion ? nil : animation, value: shown)
    }
}

private struct DirectionMarkFade: ViewModifier {
    private var motion = DirectionInteractionMotion()
    let active: Bool
    let animation: (Bool) -> Animation?

    init(active: Bool, animation: @escaping (Bool) -> Animation?) {
        self.active = active
        self.animation = animation
    }

    func body(content: Content) -> some View {
        let reduceMotion = motion.reduceMotion
        let shown = active || reduceMotion
        content
            .opacity(shown ? 1 : 0)
            .animation(reduceMotion ? nil : animation(false), value: shown)
    }
}

extension View {
    /// Row `index` of a list of `count` that first appears: it rises 9 pt and fades in, top to bottom, the whole list within
    /// 460 ms. Set `active` once the list is on screen; key it to the stage that shows the list.
    func directionStaggeredAppear(index: Int, count: Int, active: Bool) -> some View {
        modifier(DirectionStaggeredAppear(index: index, count: count, active: active))
    }

    /// A chart revealed left to right 190 ms after `active`, over 780 ms. `bleed` keeps ink that leaves the bounds.
    func directionLeadingReveal(active: Bool, bleed: CGFloat = 0) -> some View {
        modifier(DirectionLeadingReveal(active: active, bleed: bleed, mark: nil))
    }

    /// Line `index` of `count` revealed left to right, 420 ms each, the last one done within 780 ms.
    func directionLeadingReveal(active: Bool, index: Int, count: Int, bleed: CGFloat = 0) -> some View {
        modifier(DirectionLeadingReveal(active: active, bleed: bleed, mark: (index, count)))
    }

    /// Opacity alone, with one of the week's animations (`chartMark`, `explanation`, `highlight`, `firstStep`), which gets
    /// the reduced flag. Nothing moves, so it is also the form for text that follows a chart.
    func directionWeekFade(active: Bool, animation: @escaping (_ reduceMotion: Bool) -> Animation?) -> some View {
        modifier(DirectionMarkFade(active: active, animation: animation))
    }
}
