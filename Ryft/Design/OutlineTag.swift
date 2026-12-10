// A short state word in an outline capsule (RFT-171, design-spec §7): "Deficit halved today". Never a button, no fill, no
// tint: the capsule is `PillButton.secondary`'s outline (`textPrimary` at 20 %), the words `caption` in `textSecondary`.
import SwiftUI

struct OutlineTag: View {
    nonisolated static let horizontalPadding: CGFloat = 8, verticalPadding: CGFloat = 3
    nonisolated static let outlineWidth: CGFloat = 1
    /// Accessibility sizes, where the tag may wrap: a rounded rectangle (a capsule's ends would cut through a second
    /// line) with room enough inside it.
    nonisolated static let wrappingPadding: CGFloat = 12, wrappingCornerRadius: CGFloat = 12

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let text: String

    init(_ text: String) { self.text = text }

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            RyftChip(label: Text(verbatim: text))
        } else {
            existingBody
        }
    }

    @ViewBuilder private var existingBody: some View {
        let wraps = dynamicTypeSize.isAccessibilitySize
        Text(verbatim: text)
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textSecondary)
            // Wraps at large sizes, never cut.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, wraps ? Self.wrappingPadding : Self.horizontalPadding)
            .padding(.vertical, wraps ? Self.wrappingPadding / 2 : Self.verticalPadding)
            .overlay {
                if wraps {
                    RoundedRectangle(cornerRadius: Self.wrappingCornerRadius, style: .continuous)
                        .strokeBorder(outline, lineWidth: Self.outlineWidth)
                } else {
                    Capsule(style: .continuous).strokeBorder(outline, lineWidth: Self.outlineWidth)
                }
            }
    }

    private var outline: Color { Theme.textPrimary.opacity(PillButton.outlineOpacity) }
}

// MARK: - previews (dark only)

private struct OutlineTagPreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let jonas = MockCoach.presentation(.jonas, locale: locale).fuelRow
        let paused = MockCoach.presentation(.paused, locale: locale).fuelRow
        Card {
            VStack(alignment: .leading, spacing: 12) {
                if let tag = jonas.tag { OutlineTag(tag) }
                if let tag = paused.tag { OutlineTag(tag) }
            }
        }
    }
}

#Preview("OutlineTag", traits: .sizeThatFitsLayout) {
    DarkPreview { OutlineTagPreviewBoard() }.environment(\.locale, MockCoach.locale)
}

#Preview("OutlineTag · German", traits: .sizeThatFitsLayout) {
    DarkPreview { OutlineTagPreviewBoard() }.environment(\.locale, Locale(identifier: "de"))
}

#Preview("OutlineTag · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { OutlineTagPreviewBoard() }
        .environment(\.locale, MockCoach.locale)
        .environment(\.dynamicTypeSize, .accessibility3)
}
