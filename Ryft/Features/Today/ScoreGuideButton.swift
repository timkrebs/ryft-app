// The quiet entry from a score on Today to its section of "What shapes your scores?" (RFT-194): an ⓘ after the orbit's
// label row, after each tile's title and after "Scoring your night…". The glyph takes only its own width in the layout;
// the 44 × 44 tap target is an overlay that starts at the glyph's leading edge and reaches trailing, never back over the
// words before it (a tap on a title's last letter opens the tile), so no row grows for it; under the orbit, stacked at
// accessibility sizes, the glyph's line is the target's 44 pt high, so it never reaches the words above. In a 2-up tile the glyph takes
// the room the series had beside the title, so the series sits under the title (the arrangement larger text already had).
import SwiftUI

/// The tap target: at least 44 × 44, the glyph at its leading edge, centred vertically. Its own VoiceOver element,
/// "About Recovery".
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

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Ryft light: the same glyph and 44 × 44 target, in `muted` (7.10:1 on paper; 5.17 or more on every tint).
    private var ryftBody: some View {
        Button(action: action) {
            Image(systemName: "info.circle")
                .font(.ryftType(.bodySmall))
                .foregroundStyle(Theme.Ryft.muted)
                .frame(minWidth: Self.targetSize, minHeight: Self.targetSize, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(Text(verbatim: section.about))
        .accessibilityIdentifier("today.guide.\(section.rawValue)")
    }

    private var existingBody: some View {
        Button(action: action) {
            Self.glyph
                // At least 44: from AX3 the glyph itself is about as wide.
                .frame(minWidth: Self.targetSize, minHeight: Self.targetSize, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(Text(verbatim: section.about))
        .accessibilityIdentifier("today.guide.\(section.rawValue)")
    }
}

extension View {
    /// The guide's button over this glyph-sized frame: their leading edges together, centred vertically, the target
    /// reaching past the frame's trailing edge (and above and below it), never before its leading edge.
    func scoreGuideTarget(_ section: ScoreGuideSection, action: @escaping () -> Void) -> some View {
        overlay(alignment: .leading) { ScoreGuideButton(section: section, action: action) }
    }
}

/// The glyph in a row, with the button laid over it: beside words the row measures the glyph alone. `stacked`: the glyph
/// on its own line under the words (accessibility sizes), which reserves the target's full 44 pt height with the glyph
/// centred in it, so the target never reaches up over the line above.
struct ScoreGuideInlineButton: View {
    let section: ScoreGuideSection
    var stacked = false
    let action: () -> Void

    var body: some View {
        ScoreGuideButton.glyph
            .hidden()
            .frame(minHeight: stacked ? ScoreGuideButton.targetSize : nil)
            .scoreGuideTarget(section, action: action)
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

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Ryft light: the label in Utility Caps, in the tile's text colour (`RyftScoreTile`: `ink`, `forest` on Recovery);
    /// the hidden glyph as wide as the guide button's.
    private var ryftBody: some View {
        HStack(alignment: .firstTextBaseline, spacing: Self.spacing) {
            Text(verbatim: title)
                .ryftType(.utilityCaps)
                .lineLimit(singleLine ? 1 : nil)
                .fixedSize(horizontal: false, vertical: true)
            Image(systemName: "info.circle")
                .font(.ryftType(.bodySmall))
                .hidden()
                .anchorPreference(key: TodayTileGuideAnchor.self, value: .bounds) { isPartner ? nil : $0 }
        }
    }

    private var existingBody: some View {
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
                        // The glyph's frame where the title drew it, the target from its leading edge.
                        Color.clear
                            .frame(width: bounds.width, height: bounds.height)
                            .scoreGuideTarget(section, action: action)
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
    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Ryft light: "Readiness · High" in Utility Caps `muted`, the change against the week and the guide's ⓘ, centred,
    /// 8 under the gauge; stacked at accessibility sizes. The label stays here, not in the orbit's centre (t1 97:504): the
    /// served label with its band ("Readiness · High") wraps in the centre slot and squeezes the value (decision
    /// 2026-12-10, to be checked against t1's read).
    private var ryftBody: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .center, spacing: TodayLayout.pendingLineGap))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Theme.Ryft.space(2)))
        return layout {
            Text(verbatim: label)
                .ryftType(.utilityCaps)
                .foregroundStyle(Theme.Ryft.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            if let delta {
                DeltaLabel(spec: .readiness, delta: delta, reference: String(localized: "vs 7\u{00A0}d"))
                    .accessibilityHidden(true)
            }
            ScoreGuideInlineButton(section: .readiness, stacked: typeSize.isAccessibilitySize, action: explain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, TodayLayout.gaugeToLabel)
    }

    @ViewBuilder private var existingBody: some View {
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
            ScoreGuideInlineButton(section: .readiness, stacked: typeSize.isAccessibilitySize, action: explain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, TodayLayout.gaugeToLabel)
    }
}

/// The pending orbit's "Scoring your night…" and the ⓘ, as the label row has them: side by side, stacked at accessibility
/// sizes. The title is hidden from VoiceOver (the gauge's value says it); the ⓘ is its own element.
struct TodayPendingTitleLine: View {
    let title: String
    let explain: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Ryft light: the title in Body Small `ink`, the ⓘ after it.
    @ViewBuilder private var ryftBody: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .center, spacing: TodayLayout.pendingLineGap))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Theme.Ryft.space(2)))
        layout {
            Text(verbatim: title)
                .ryftType(.bodySmall)
                .foregroundStyle(Theme.Ryft.ink)
                .accessibilityHidden(true)
            ScoreGuideInlineButton(section: .readiness, stacked: typeSize.isAccessibilitySize, action: explain)
        }
    }

    @ViewBuilder private var existingBody: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .center, spacing: TodayLayout.pendingLineGap))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: TodayLayout.labelGap))
        layout {
            Text(verbatim: title)
                .font(.ryft(.label))
                .foregroundStyle(Theme.textPrimary)
                .accessibilityHidden(true)
            ScoreGuideInlineButton(section: .readiness, stacked: typeSize.isAccessibilitySize, action: explain)
        }
    }
}

#Preview("Today pending title and orbit label · Ryft light") {
    VStack(spacing: 40) {
        TodayPendingTitleLine(title: "Scoring your night…") {}
        TodayOrbitLabelRow(label: "Readiness · High", delta: .vsSevenDayMean(MockData.trend(.readiness, range: .week).points)) {}
    }
    .padding(20)
    .ryftDesignPreview()
}

#Preview("Today pending title · default and AX1") {
    DarkPreview {
        VStack(spacing: 40) {
            TodayPendingTitleLine(title: "Scoring your night…") {}
            TodayPendingTitleLine(title: "Scoring your night…") {}
                .environment(\.dynamicTypeSize, .accessibility1)
        }
    }
}

#Preview("Today orbit label") {
    DarkPreview {
        TodayOrbitLabelRow(label: "Readiness · High", delta: .vsSevenDayMean(MockData.trend(.readiness, range: .week).points)) {}
    }
}
