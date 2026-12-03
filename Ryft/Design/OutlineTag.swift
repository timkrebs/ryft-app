// A short state word in an outline capsule (RFT-171, design-spec §7): "Deficit halved today". Never a button, no fill, no
// tint: the capsule is `PillButton.secondary`'s outline (`textPrimary` at 20 %), the words `caption` in `textSecondary`.
import SwiftUI

struct OutlineTag: View {
    nonisolated static let horizontalPadding: CGFloat = 8, verticalPadding: CGFloat = 3
    nonisolated static let outlineWidth: CGFloat = 1

    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(verbatim: text)
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textSecondary)
            // Wraps at large sizes, never cut.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Self.horizontalPadding)
            .padding(.vertical, Self.verticalPadding)
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(Theme.textPrimary.opacity(PillButton.outlineOpacity), lineWidth: Self.outlineWidth)
            }
    }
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
