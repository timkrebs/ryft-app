// A number inside a coach note (RFT-171, design-spec §11.2, Plus): the number as served in an outline capsule that opens
// the Why sheet at its section. Not a VoiceOver element of its own: the note speaks the paragraph.
import SwiftUI

struct NumberChip: View {
    nonisolated static let horizontalPadding: CGFloat = 8, verticalPadding: CGFloat = 2
    /// `textPrimary` at 50 %, as `DotRow`'s missed dot.
    nonisolated static let outlineOpacity = 0.5, outlineWidth: CGFloat = 1

    private let text: String
    private let action: () -> Void

    init(_ text: String, action: @escaping () -> Void) {
        self.text = text
        self.action = action
    }

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            Button(action: action) { RyftChip(label: Text(verbatim: text)) }
                .buttonStyle(RyftButtonPressStyle())
                .accessibilityHidden(true)
        } else {
            existingBody
        }
    }

    private var existingBody: some View {
        Button(action: action) {
            Text(verbatim: text)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, Self.horizontalPadding)
                .padding(.vertical, Self.verticalPadding)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Theme.textPrimary.opacity(Self.outlineOpacity), lineWidth: Self.outlineWidth)
                }
                // About 24 tall, but the target is at least 44 × 44; the layout keeps the visible size.
                .contentShape(MinimumTargetShape())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityHidden(true)
    }
}

/// The view's rect grown around its centre to at least `Theme.Metrics.minHitTarget` each way.
struct MinimumTargetShape: Shape {
    func path(in rect: CGRect) -> Path {
        let target = Theme.Metrics.minHitTarget
        return Path(rect.insetBy(dx: min(0, (rect.width - target) / 2), dy: min(0, (rect.height - target) / 2)))
    }
}

// MARK: - previews (dark only; synthetic numbers, the note's words are not the app's)

#Preview("NumberChip", traits: .sizeThatFitsLayout) {
    DarkPreview {
        HStack(spacing: 8) {
            NumberChip("810") {}
            NumberChip("52") {}
            NumberChip("−640") {}
        }
    }
}

#Preview("NumberChip · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview {
        HStack(spacing: 8) {
            NumberChip("810") {}
            NumberChip("52") {}
        }
    }
    .environment(\.dynamicTypeSize, .accessibility3)
}
