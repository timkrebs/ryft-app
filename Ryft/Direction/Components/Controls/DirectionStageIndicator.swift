import SwiftUI

/// The segmented step indicator of the week onboarding: four segments before sign-in (361:4430), five in the setup chapter
/// (376:4917). Segments up to `current` are Carbon. One element for VoiceOver: "Step 1 of 4".
struct DirectionStageIndicator: View {
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    @Environment(\.locale) private var locale
    private let count: Int
    private let current: Int

    init(count: Int, current: Int) {
        self.count = max(1, count)
        self.current = min(max(current, 1), max(1, count))
    }

    private var spokenStep: String {
        DirectionDetailFormat.text("step_of_total", locale: locale, DirectionDetailFormat.integer(current, locale: locale),
                                   DirectionDetailFormat.integer(count, locale: locale))
    }

    var body: some View {
        let metrics = DirectionWeekMetrics.self
        HStack(spacing: metrics.indicatorGap) {
            ForEach(1...count, id: \.self) { index in
                Capsule(style: .circular)
                    .fill(index <= current ? DirectionColor.carbon : DirectionColor.hairline)
                    .frame(width: metrics.indicatorSegment(count: count), height: metrics.indicatorHeight)
            }
        }
        .animation(reduceMotion ? nil : DirectionMotion.Week.titleCrossfade(reduceMotion: false), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spokenStep)))
        .accessibilityIdentifier("direction.stage.indicator")
    }
}

#if DEBUG
#Preview("Stage indicator") {
    VStack(spacing: DirectionSpacing.controlPadding) {
        ForEach(1...4, id: \.self) { DirectionStageIndicator(count: 4, current: $0) }
        ForEach(1...5, id: \.self) { DirectionStageIndicator(count: 5, current: $0) }
    }
    .padding(DirectionSpacing.titlePadding)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
