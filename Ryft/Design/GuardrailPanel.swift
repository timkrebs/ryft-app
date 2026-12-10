// "Fuel first" (RFT-171, design-spec §8): a fuel guardrail in force, inside the brief card under Fuel. The card's only raised
// surface: `surfaceRaised`, radius 14, padding 12, no outline, no icon, no tint, and on it only `textPrimary` and
// `textSecondary` (never `textTertiary`, 3.9:1 there).
import SwiftUI

struct GuardrailPanelContent: Equatable, Sendable {
    /// "Fuel first".
    let title: String
    /// "Since Sat 16 Jan"; `nil` when the day does not parse.
    let since: String?
    /// "What changed"; `nil` when no change code is known (the group is dropped).
    let changesTitle: String?
    /// One sentence per known `changed` code, served order.
    let changes: [String]
    /// "What brings it back"; `nil` when the lever is unknown.
    let clearsTitle: String?
    /// "Eat to your plan for 2 days."
    let clears: String?
    /// "Fuel first. Since Saturday 16 January. Today's range is the lighter one. … What brings it back: Eat to your plan."
    let accessibilityLabel: String
}

struct GuardrailPanel: View {
    nonisolated static let radius: CGFloat = CardSpec.radius - 8, padding: CGFloat = 12
    nonisolated static let groupGap: CGFloat = 10, lineGap: CGFloat = 4

    private let content: GuardrailPanelContent

    @Environment(\.usesRyftScope) private var designRyft
    @Environment(\.ryftCardDepth) private var ryftCardDepth

    init(_ content: GuardrailPanelContent) { self.content = content }

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// The Ryft light system (ADR 0031, "Cards"): a nested surface, `panel` without a line inside a card (`paper` with a
    /// 1 pt `line` on the ground, `RyftCardSurface`), square; the title Card Title 18 `ink`, the date Utility 11 `muted`,
    /// the group labels Utility Caps 11 `muted`, the sentences Body 15 `ink` (the brief card's styles, 97:523).
    private var ryftBody: some View {
        let surface = RyftCardSurface(depth: ryftCardDepth)
        return VStack(alignment: .leading, spacing: Self.groupGap) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: content.title)
                    .ryftType(.cardTitle)
                    .foregroundStyle(Theme.Ryft.ink)
                if let since = content.since {
                    Text(verbatim: since)
                        .ryftType(.utility)
                        .foregroundStyle(Theme.Ryft.muted)
                }
            }
            if let title = content.changesTitle, !content.changes.isEmpty {
                ryftGroup(title, lines: content.changes)
            }
            if let title = content.clearsTitle, let clears = content.clears {
                ryftGroup(title, lines: [clears])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Self.padding)
        .background(surface.fill)
        .overlay {
            if surface.hasLine { Rectangle().strokeBorder(Theme.Ryft.line, lineWidth: Theme.Ryft.lineWidth) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
    }

    private func ryftGroup(_ title: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: Self.lineGap) {
            Text(verbatim: title)
                .ryftType(.utilityCaps)
                .foregroundStyle(Theme.Ryft.muted)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(verbatim: line)
                    .ryftType(.body)
                    .foregroundStyle(Theme.Ryft.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var existingBody: some View {
        VStack(alignment: .leading, spacing: Self.groupGap) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: content.title)
                    .font(.ryft(.headline))
                    .foregroundStyle(Theme.textPrimary)
                if let since = content.since {
                    Text(verbatim: since)
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            if let title = content.changesTitle, !content.changes.isEmpty {
                group(title, lines: content.changes)
            }
            if let title = content.clearsTitle, let clears = content.clears {
                group(title, lines: [clears])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Self.padding)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
    }

    private func group(_ title: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: Self.lineGap) {
            Text(verbatim: title)
                .font(.ryft(.label))
                .foregroundStyle(Theme.textSecondary)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(verbatim: line)
                    .font(.ryft(.callout))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - previews (dark only)

private struct GuardrailPanelPreviewBoard: View {
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(MockCoach.guardrailBriefs.enumerated()), id: \.offset) { _, brief in
                if let panel = MockCoach.presentation(brief, strainSoFar: nil, locale: locale).guardrail {
                    Card { GuardrailPanel(panel) }
                }
            }
        }
    }
}

#Preview("GuardrailPanel", traits: .sizeThatFitsLayout) {
    DarkPreview { GuardrailPanelPreviewBoard() }.environment(\.locale, MockCoach.locale)
}

#Preview("GuardrailPanel · German", traits: .sizeThatFitsLayout) {
    DarkPreview { GuardrailPanelPreviewBoard() }.environment(\.locale, Locale(identifier: "de"))
}

#Preview("GuardrailPanel · Ryft light", traits: .sizeThatFitsLayout) {
    GuardrailPanelPreviewBoard().padding(Theme.Ryft.screenPadding).frame(width: 390)
        .ryftDesignPreview()
        .environment(\.locale, MockCoach.locale)
}

#Preview("GuardrailPanel · AX3") {
    ScrollView {
        DarkPreview { GuardrailPanelPreviewBoard() }
    }
    .background(Theme.background)
    .environment(\.locale, MockCoach.locale)
    .environment(\.dynamicTypeSize, .accessibility3)
}
