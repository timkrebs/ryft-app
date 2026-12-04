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

    var body: some View {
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

    var body: some View {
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

#Preview("MacroMark · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { MacroMarkPreviewBoard() }.environment(\.dynamicTypeSize, .accessibility3)
}
