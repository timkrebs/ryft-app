// VoiceOver's escape (two-finger scrub) for a cover or page root (D13 A12).
import SwiftUI

extension View {
    /// Closes the cover from any focused element inside it. VoiceOver walks the focused element's accessibility
    /// containers for an escape action, so the root becomes a container (its children stay separate elements) and
    /// carries the action; on a plain root the action never joins that chain.
    func directionEscape(_ close: @escaping () -> Void) -> some View {
        accessibilityElement(children: .contain)
            .accessibilityAction(.escape, close)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: DirectionSpacing.cardPadding) {
            DirectionCoverHeader(close: {})
            Text("training_load", tableName: "Direction").directionText(.bodyLMedium)
        }
        .directionEscape {}
    }
    .directionCoverSurface()
    .directionEscape {}
}
