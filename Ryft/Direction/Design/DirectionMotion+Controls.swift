// The week's motion (DirectionMotion+Week.swift) on the app's shared controls (docs/work/2026-12-23-direction-week/plan.md,
// ticket T6; what uses it is listed in motion-coverage.md there). The rules of that file hold here: only drawing moves, nothing
// runs on a timer, and the reduced form (`DirectionInteractionMotion.reduceMotion`) shows the final state at once.
import SwiftUI

extension DirectionMotion.Week {
    /// A follow-up that a tap opens (a disclosure's group, and the rows below it making room): the first step's 230 ms with
    /// no wait, because nothing draws before it.
    static func followUp(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: firstStepDuration)
    }
}

private struct DirectionSelectionStep<Value: Equatable>: ViewModifier {
    private var motion = DirectionInteractionMotion()
    let value: Value

    init(value: Value) {
        self.value = value
    }

    func body(content: Content) -> some View {
        let reduceMotion = motion.reduceMotion
        // `reduceMotion ? nil : …` is the form ReduceMotionScanTests can prove, so the helper is asked for its animation only.
        content.animation(reduceMotion ? nil : DirectionMotion.Week.selection(reduceMotion: false), value: value)
    }
}

extension View {
    /// The 105 ms step of a selection on a control's own drawing: when `value` changes, what the control draws for it (a fill,
    /// an outline, a mark, a thumb's place) eases to the new look. It is keyed to `value` alone, so nothing plays when the
    /// control appears or scrolls back into view, and a change of anything else stays as it was.
    func directionSelectionStep(_ value: some Equatable) -> some View {
        modifier(DirectionSelectionStep(value: value))
    }
}
