// The quiet entry from a score on Today to its section of "What shapes your scores?" (RFT-194): an ⓘ after the orbit's
// label row and after each tile's title. The glyph takes only its own width in the layout; the 44 × 44 tap target is an
// overlay centred on it, so the orbit's label row keeps its height. In a 2-up tile the glyph takes the room the series
// had beside the title, so the series sits under the title (the arrangement larger text already had).
import SwiftUI

/// The tap target: 44 × 44, centred on the glyph it covers. Its own VoiceOver element, "About Recovery".
struct ScoreGuideButton: View {
    let section: ScoreGuideSection
    let action: () -> Void

    static let targetSize: CGFloat = 44

    /// The visible mark: tertiary ink, caption size, no background.
    static var glyph: some View {
        Image(systemName: "info.circle")
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textTertiary)
    }

    var body: some View {
        Button(action: action) {
            Self.glyph
                .frame(width: Self.targetSize, height: Self.targetSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: section.about))
        .accessibilityIdentifier("today.guide.\(section.rawValue)")
    }
}

/// The glyph in a row, with the button laid over it: the row measures the glyph alone.
struct ScoreGuideInlineButton: View {
    let section: ScoreGuideSection
    let action: () -> Void

    var body: some View {
        ScoreGuideButton.glyph
            .hidden()
            .overlay { ScoreGuideButton(section: section, action: action) }
    }
}

#Preview("Score guide button") {
    DarkPreview {
        HStack(alignment: .firstTextBaseline, spacing: TodayTileGuideTitle.spacing) {
            Text(verbatim: "Recovery").ryftGlowLabelStyle()
            ScoreGuideInlineButton(section: .recovery, action: {})
        }
        .padding(40)
    }
}

/// A tile's title with room for the glyph after it on its line. The glyph here is hidden and only publishes where it
/// sits: the tile's button can't hold a second button, so `todayTileGuide` draws the real one over it, beside the tile's.
struct TodayTileGuideTitle: View {
    let title: String
    /// The other tile's title in a 2-up row (measured, never shown): publishes nothing.
    var isPartner = false
    var singleLine = false

    static let spacing: CGFloat = 4

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
            Text(verbatim: title)
                .ryftGlowLabelStyle()
                .lineLimit(singleLine ? 1 : nil)
                .fixedSize(horizontal: false, vertical: true)
            ScoreGuideButton.glyph
                .hidden()
                .anchorPreference(key: TodayTileGuideAnchor.self, value: .bounds) { isPartner ? nil : $0 }
        }
    }
}

private struct TodayTileGuideAnchor: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

extension View {
    /// On the tile's button: the guide's button over the title's glyph, a sibling of the tile's for taps and
    /// VoiceOver (the tile first, then "About Recovery"), and the same as a named action on the tile.
    func todayTileGuide(_ section: ScoreGuideSection, action: @escaping () -> Void) -> some View {
        accessibilityAction(named: Text(verbatim: section.about), action)
            .accessibilitySortPriority(1)
            .overlayPreferenceValue(TodayTileGuideAnchor.self) { anchor in
                if let anchor {
                    GeometryReader { proxy in
                        let bounds = proxy[anchor]
                        ScoreGuideButton(section: section, action: action)
                            .position(x: bounds.midX, y: bounds.midY)
                    }
                }
            }
            .accessibilityElement(children: .contain)
    }
}

/// Row 7: "Readiness · High" and "▲ +11 vs 7 d", 10 apart, centred, then the guide's ⓘ; stacked at accessibility sizes.
/// The label and the delta are hidden from VoiceOver (the gauge says both); the ⓘ is its own element.
struct TodayOrbitLabelRow: View {
    let label: String
    let delta: MetricDelta?
    let explain: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .center, spacing: TodayLayout.pendingLineGap))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: TodayLayout.labelGap))
        layout {
            Text(verbatim: label)
                .font(.ryft(.label))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            if let delta {
                DeltaLabel(spec: .readiness, delta: delta, reference: String(localized: "vs 7\u{00A0}d"), font: .ryft(.label),
                           referenceColor: DeltaLabel.color(delta, spec: .readiness))
                    .accessibilityHidden(true)
            }
            ScoreGuideInlineButton(section: .readiness, action: explain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, TodayLayout.gaugeToLabel)
    }
}

#Preview("Today orbit label") {
    DarkPreview {
        TodayOrbitLabelRow(label: "Readiness · High", delta: .vsSevenDayMean(MockData.trend(.readiness, range: .week).points)) {}
    }
}
