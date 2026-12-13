#if DEBUG
import SwiftUI

extension View {
    /// Movement uses the caller's Reduce Motion guard. Its replacement animates only this opacity.
    func directionFade(_ opacity: Double, duration: Double) -> some View {
        modifier(DirectionFade(opacity: opacity, duration: duration))
    }
}

private struct DirectionFade: ViewModifier {
    let opacity: Double
    let duration: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var fadedOpacity: Double

    init(opacity: Double, duration: Double) {
        self.opacity = opacity
        self.duration = duration
        _fadedOpacity = State(initialValue: opacity)
    }

    func body(content: Content) -> some View {
        content.opacity(reduceMotion ? fadedOpacity : opacity)
            .onChange(of: opacity) { _, value in
                let fade = Transaction(animation: reduceMotion ? .linear(duration: duration) : nil)
                $fadedOpacity.transaction(fade).wrappedValue = value
            }
    }
}

#Preview("Launch fade") {
    DirectionLaunchOverlay(sequence: DirectionLaunchSequence(still: .handoff(0.5)), clock: .live, target: nil)
        .directionPresented()
}
#endif
