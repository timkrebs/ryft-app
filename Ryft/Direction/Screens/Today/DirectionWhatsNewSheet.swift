import SwiftUI

struct DirectionWhatsNewInput {
    let versionTitle: String
    let highlights: [DirectionReleaseNotes.Highlight]
    let onContinue: () -> Void
    let close: () -> Void

    // Explicit for the live and prototype producers.
    // swiftlint:disable:next unneeded_synthesized_initializer
    init(versionTitle: String, highlights: [DirectionReleaseNotes.Highlight], onContinue: @escaping () -> Void, close: @escaping () -> Void) {
        self.versionTitle = versionTitle
        self.highlights = highlights
        self.onContinue = onContinue
        self.close = close
    }
}

struct DirectionWhatsNewSheet: View {
    @Environment(\.locale) private var locale
    let input: DirectionWhatsNewInput

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DirectionSheetHeader("what_s_new", subtitle: Text(String(input.versionTitle)), close: input.close)
                    .frame(minHeight: DirectionAnnouncementMetrics.featuresTop, alignment: .top)
                VStack(spacing: DirectionAnnouncementMetrics.buttonGap) {
                    DirectionCard {
                        VStack(spacing: 0) {
                            ForEach(input.highlights.indices, id: \.self) { index in
                                let highlight = input.highlights[index]
                                let copy = highlight.localized(in: locale)
                                DirectionFeatureRow(title: Text(String(copy.title)), detail: Text(String(copy.detail)), icon: highlight.icon)
                                    .directionProfileDivider(after: index < input.highlights.count - 1, leading: DirectionAnnouncementMetrics.dividerInset)
                            }
                        }
                    }
                    DirectionPrimaryButton("continue", action: input.onContinue)
                        .accessibilityIdentifier("direction.whatsNew.continue")
                }
                .padding(.horizontal, DirectionSpacing.controlPadding)
            }
        }
        .scrollIndicators(.hidden)
    }
}

#if DEBUG
#Preview {
    DirectionRoot(arguments: ["RYFT", "-DirectionStart", "app", "-DirectionScenario", "whatsNew"])
        .directionPresented()
}
#endif
