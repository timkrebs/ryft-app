// The RYFT Plus outline panel (docs/work/2026-12-03-plus-storekit/ui-spec.md A9): what takes the product rows' place while a
// purchase waits for a family organiser, or while RYFT turns Plus on. An outline, not a card: nothing here is a result yet.
import SwiftUI

enum PlusOutlinePanelSpec {
    /// The product row's outline: 1 pt `textPrimary` at 20 %, radius 22, no fill.
    static let radius = PlusProductRowSpec.radius
    static let outlineOpacity = PlusProductRowSpec.outlineOpacity
    static let padding: CGFloat = 16
    /// Title → body.
    static let gap: CGFloat = 6
}

/// A title (`headline`) and a sentence (`callout`, `textSecondary`) in an outline. No spinner, no check mark, no glyph. One
/// VoiceOver element; the caller announces it when it appears.
struct PlusOutlinePanel: View {
    let title: Text
    let message: Text

    init(_ title: Text, message: Text) {
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PlusOutlinePanelSpec.gap) {
            title
                .font(.ryft(.headline))
                .foregroundStyle(Theme.textPrimary)
            message
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(PlusOutlinePanelSpec.padding)
        .overlay {
            RoundedRectangle(cornerRadius: PlusOutlinePanelSpec.radius, style: .continuous)
                .strokeBorder(Theme.textPrimary.opacity(PlusOutlinePanelSpec.outlineOpacity), lineWidth: Theme.Metrics.hairline)
        }
        .accessibilityElement(children: .combine)
    }
}

extension PlusOutlinePanel {
    /// Ask to Buy: the purchase waits for a family organiser (A9).
    static var pending: PlusOutlinePanel {
        PlusOutlinePanel(
            Text("Waiting for approval",
                 comment: "RYFT Plus: title while a purchase needs approval from a family organiser (Ask to Buy). Also Profile row detail."),
            message: Text("A family organiser has to approve this purchase. Plus turns on here once they do.",
                          comment: "Body under \"Waiting for approval\". \"Family organiser\" is Apple's term in Family Sharing (Familienorganisator)."))
    }

    /// The purchase is done; RYFT is confirming it with its server. Never reads as on (A9).
    static var activating: PlusOutlinePanel {
        PlusOutlinePanel(
            Text("Activating Plus…",
                 comment: "Title while RYFT confirms a completed purchase with its server. Also Profile row detail and VoiceOver announcement. Never implies Plus is already on."),
            message: Text("Your purchase is complete. RYFT is turning Plus on.", comment: "Body under \"Activating Plus…\"."))
    }
}

// MARK: - previews (dark)

#Preview("PlusOutlinePanel", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 12) {
            PlusOutlinePanel.pending
            PlusOutlinePanel.activating
        }
    }
}

#Preview("PlusOutlinePanel · German", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 12) {
            PlusOutlinePanel.pending
            PlusOutlinePanel.activating
        }
    }
    .environment(\.locale, Locale(identifier: "de_DE"))
}

#Preview("PlusOutlinePanel · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 12) {
            PlusOutlinePanel.pending
            PlusOutlinePanel.activating
        }
    }
    .environment(\.dynamicTypeSize, .accessibility3)
}
