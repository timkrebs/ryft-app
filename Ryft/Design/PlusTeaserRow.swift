// The RYFT Plus teaser row (docs/work/2026-12-03-plus-storekit/ui-spec.md A2): the brief card's `note` slot for a free user
// who hasn't seen the introduction. The same grammar as the coach's `NoteBlock`, so the real note takes exactly its place.
import SwiftUI

enum PlusTeaserRowSpec {
    /// The hairline over the row: 24 pt (`NoteBlock.ruleWidth`), 1 pt, `textTertiary`.
    static let ruleWidth: CGFloat = 24
    /// Hairline → the button.
    static let ruleGap: CGFloat = 6
    /// The verbatim separator between the label and the link words.
    static let separator = " · "
}

/// The hairline and one button, the whole width tappable: "The coach's note · see an example". No icon, chevron, colour, glow,
/// badge or lock. From AX1 the link words go on their own line under the label, the separator dropped. The caller removes it
/// once the introduction is seen (a 250 ms fade, none under Reduce Motion), never while the sheet is open.
struct PlusTeaserRow: View {
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: PlusTeaserRowSpec.ruleGap) {
            Rectangle()
                .fill(Theme.textTertiary)
                .frame(width: PlusTeaserRowSpec.ruleWidth, height: Theme.Metrics.hairline)
                .accessibilityHidden(true)
            Button(action: action) {
                label
                    .font(.ryft(.callout))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("The coach's note. See an example.",
                                     comment: "VoiceOver label of the RYFT Plus teaser row in the brief card (no middle dot)."))
            .accessibilityHint(Text("Opens an introduction to RYFT Plus", comment: "VoiceOver hint of the RYFT Plus teaser row."))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("plus.teaser")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var label: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                title
                link
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    title
                    Text(verbatim: PlusTeaserRowSpec.separator).foregroundStyle(Theme.textTertiary)
                    link
                }
                VStack(alignment: .leading, spacing: 2) {
                    title
                    link
                }
            }
        }
    }

    private var title: some View {
        Text("The coach's note",
             comment: "RYFT Plus. The teaser row's label in the brief card on Today, and the first heading of the Plus introduction. The coach is RYFT's guidance on Today.")
            .foregroundStyle(Theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var link: some View {
        Text("see an example",
             comment: "RYFT Plus teaser row. The link words after the label \"The coach's note ·\"; they open the introduction. Lower case on purpose (it follows a middle dot).")
            .foregroundStyle(InlineLink.ink)
            .underline(true, pattern: .solid, color: InlineLink.ink.opacity(InlineLink.underlineOpacity))
            .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - previews (dark; the row owns its words, so German reads German)

/// The row in a stub brief card, after a confidence line, as Today will place it. A neutral brief: the row never sits on a
/// card that tells the user to ease off or eat (A2). The previews and `PlusIntroductionShotsTests` draw it.
struct PlusTeaserRowInCard: View {
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: "A usual day")
                    .font(.ryft(.title))
                    .foregroundStyle(Theme.textPrimary)
                Text(verbatim: "Confidence: high · 7 of 7 nights")
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                PlusTeaserRow {}
            }
        }
    }
}

#Preview("PlusTeaserRow", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusTeaserRowInCard() }
}

#Preview("PlusTeaserRow · German", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusTeaserRowInCard() }
        .environment(\.locale, Locale(identifier: "de_DE"))
}

#Preview("PlusTeaserRow · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusTeaserRowInCard() }
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("PlusTeaserRow · German · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { PlusTeaserRowInCard() }
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.dynamicTypeSize, .accessibility3)
}
