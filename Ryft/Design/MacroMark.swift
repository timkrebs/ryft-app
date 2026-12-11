// The macro marks of the coach's fuel plan (RFT-171, design-spec §7): a shape per macro, never a colour. Protein a filled
// square, carbohydrate a ring, fat a filled disc, all in `textPrimary`, so a mark reads without hue.
import SwiftUI

/// The three macros a fuel plan carries, in the order the plan lists them.
enum MacroKind: Sendable, CaseIterable {
    case protein, carbohydrate, fat
}

/// One macro as the brief's components show it: its mark, its name ("Protein"), its value as served ("130") and unit ("g").
struct MacroContent: Equatable, Sendable {
    let kind: MacroKind
    let name: String
    let value: String
    let unit: String
}

/// 8 pt at the default size, scaled with `.caption` up to 14; hidden from VoiceOver (the row speaks the macro).
struct MacroMark: View {
    nonisolated static let baseSize: CGFloat = 8, maxSize: CGFloat = 14
    nonisolated static let ringWidth: CGFloat = 1.5, squareRadius: CGFloat = 1

    private let kind: MacroKind
    @ScaledMetric(relativeTo: .caption) private var scaledSize: CGFloat = MacroMark.baseSize

    init(_ kind: MacroKind) { self.kind = kind }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Brief macro marks, square and `ink` (Figma's own sizes): protein 7 × 7 solid (97:613), carbohydrate 8 × 8 with a
    /// 1.6 pt outline (97:8962), fat 8 × 8 solid (97:8963). The label beside it names the macro.
    nonisolated static let ryftProteinSide: CGFloat = 7, ryftSide: CGFloat = 8, ryftOutline: CGFloat = 1.6

    @ViewBuilder private var ryftBody: some View {
        switch kind {
        case .protein:
            Rectangle().fill(Theme.Ryft.ink)
                .frame(width: Self.ryftProteinSide, height: Self.ryftProteinSide)
                .accessibilityHidden(true)
        case .carbohydrate:
            Rectangle().strokeBorder(Theme.Ryft.ink, lineWidth: Self.ryftOutline)
                .frame(width: Self.ryftSide, height: Self.ryftSide)
                .accessibilityHidden(true)
        case .fat:
            Rectangle().fill(Theme.Ryft.ink)
                .frame(width: Self.ryftSide, height: Self.ryftSide)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var existingBody: some View {
        let size = min(Self.maxSize, scaledSize)
        Group {
            switch kind {
            case .protein: RoundedRectangle(cornerRadius: Self.squareRadius, style: .continuous).fill(Theme.textPrimary)
            case .carbohydrate: Circle().strokeBorder(Theme.textPrimary, lineWidth: Self.ringWidth)
            case .fat: Circle().fill(Theme.textPrimary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The value and its unit on one baseline: "130" (`callout`, `textPrimary`) then "g" (`caption`, `textTertiary`).
struct MacroValue: View {
    let macro: MacroContent

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(verbatim: macro.value)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
            Text(verbatim: macro.unit)
                .font(.ryft(.caption))
                .foregroundStyle(Theme.textTertiary)
        }
        .fixedSize()
    }
}

/// The Fuel row's macros (design-spec §4.2): three cells side by side (mark and value, the name under them); when they do not
/// fit (German "Kohlenhydrate" at large text), and always from AX1, one per line as `mark name … value`.
struct MacroCells: View {
    let macros: [MacroContent]

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// Makros 97:611, a three-line table: per row (97:612 / 616 / 620) the mark, 4 pt, the name in Utility Caps `muted`
    /// taking the room, and the value with its unit in Body Small `ink` trailing ("112 g", as typed); 6 pt between rows.
    /// At every size one row per macro; a long name wraps, the value never does.
    private var ryftBody: some View {
        VStack(alignment: .leading, spacing: Self.ryftRowGap) {
            ForEach(Array(macros.enumerated()), id: \.offset) { _, macro in
                HStack(alignment: .center, spacing: Theme.Ryft.grid) {
                    MacroMark(macro.kind)
                    Text(verbatim: macro.name)
                        .ryftType(.utilityCaps)
                        .foregroundStyle(Theme.Ryft.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: "\(macro.value)\u{00A0}\(macro.unit)")
                        .ryftType(.bodySmall)
                        .foregroundStyle(Theme.Ryft.ink)
                        .fixedSize()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }

    /// 97:616 at y 26 after a 20 pt row: 6.
    nonisolated static let ryftRowGap: CGFloat = 6

    private var existingBody: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    inline
                    stacked
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var inline: some View {
        HStack(alignment: .top, spacing: Theme.Metrics.itemSpacing) {
            ForEach(Array(macros.enumerated()), id: \.offset) { _, macro in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .center, spacing: 6) {
                        MacroMark(macro.kind)
                        MacroValue(macro: macro)
                    }
                    Text(verbatim: macro.name)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(macros.enumerated()), id: \.offset) { _, macro in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    MacroMark(macro.kind)
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                    Text(verbatim: macro.name)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    MacroValue(macro: macro)
                }
            }
        }
    }
}

// MARK: - previews (dark only)

private struct MacroMarkPreviewBoard: View {
    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    ForEach(MacroKind.allCases, id: \.self) { MacroMark($0) }
                }
                MacroCells(macros: MockCoach.macros)
            }
        }
    }
}

#Preview("MacroMark", traits: .sizeThatFitsLayout) { DarkPreview { MacroMarkPreviewBoard() } }

#Preview("MacroMark · Ryft light", traits: .sizeThatFitsLayout) {
    MacroMarkPreviewBoard().padding(20).frame(width: 393).ryftDesignPreview()
}

#Preview("MacroMark · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { MacroMarkPreviewBoard() }.environment(\.dynamicTypeSize, .accessibility3)
}
