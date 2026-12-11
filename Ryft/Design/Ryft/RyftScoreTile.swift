import SwiftUI

extension RyftTopic {
    static func topic(forMetric color: Color) -> Self? {
        switch color {
        case Theme.recovery: .recovery
        case Theme.metricSleep: .sleep
        case Theme.metricStrain: .strain
        default: nil
        }
    }
}

struct RyftScoreTile<Content: View>: View {
    let topic: RyftTopic?
    /// nil: the Figma score card's 106. A `GlowTile` passes its own kind's height, so screen layouts keep their rows.
    var minHeight: CGFloat?
    var inset = Theme.Ryft.space(4)
    @ViewBuilder var content: () -> Content

    // Score Card 96:746 / 96:756 (140 × 106 is the sample's size: the width follows the row, the height is a minimum so
    // the content can wrap).
    static var minimumHeight: CGFloat { 106 }

    var body: some View {
        content()
            .environment(\.ryftSurface, true)
            .foregroundStyle(topic.map(Theme.Ryft.textOnTint) ?? Theme.Ryft.ink)
            .padding(inset + Theme.Ryft.lineWidth)
            .frame(maxWidth: .infinity, minHeight: minHeight ?? Self.minimumHeight, alignment: .topLeading)
            .background(topic.map(Theme.Ryft.tint) ?? Theme.Ryft.paper)
            .overlay { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
    }
}

struct RyftScoreValue: View {
    let label: Text
    let value: Text
    var unit: Text?

    /// Score Card 96:748, between the bottom-aligned value and unit.
    private static let unitGap: CGFloat = 6

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Ryft.space(5)) {
            label.ryftType(.utilityCaps)
            HStack(alignment: .bottom, spacing: Self.unitGap) {
                value.ryftType(.heroSmall)
                if let unit { unit.ryftType(.utility) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Score tile and value") {
    RyftScoreTile(topic: .recovery) {
        RyftScoreValue(label: Text(verbatim: "Recovery"), value: Text(verbatim: "72"), unit: Text(verbatim: "%"))
    }.ryftDesignPreview()
}
#endif
