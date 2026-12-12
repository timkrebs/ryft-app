#if DEBUG
import SwiftUI

enum DirectionChipState: CaseIterable {
    case normal, active, dot
}

struct DirectionFilterChip: View {
    @Environment(\.displayScale) private var displayScale
    private let title: LocalizedStringKey
    private let state: DirectionChipState
    private let dotLabel: LocalizedStringKey
    private let action: () -> Void

    init(_ title: LocalizedStringKey, state: DirectionChipState, dotLabel: LocalizedStringKey = "recovery", action: @escaping () -> Void) {
        self.title = title
        self.state = state
        self.dotLabel = dotLabel
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: DirectionControlMetrics.dotGap) {
                if state == .dot {
                    Circle().fill(DirectionColor.recovery)
                        .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
                        .accessibilityHidden(true)
                }
                Text(title, tableName: "Direction").directionText(.labelMedium)
                    .foregroundStyle(state == .active ? DirectionColor.pure : DirectionColor.carbon)
            }
            .padding(.horizontal, state == .dot ? DirectionControlMetrics.dotChipInset : DirectionControlMetrics.chipInset)
            .frame(minWidth: state == .dot ? DirectionControlMetrics.dotChipWidth : DirectionControlMetrics.chipWidth,
                   minHeight: DirectionHeight.chip, alignment: .leading)
            .background(state == .active ? DirectionColor.carbon : DirectionColor.pure, in: Capsule(style: .circular))
            .overlay {
                if state != .active { Capsule(style: .circular).strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
            }
            .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
            // Avoid losing a fraction of a point when UIKit converts the target to screen coordinates.
            .padding(.bottom, 1 / displayScale)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(dotLabel, tableName: "Direction"), isEnabled: state == .dot)
        .accessibilityAddTraits(state == .active ? .isSelected : [])
    }
}

#Preview {
    DirectionComponentSpecimen.chip.preview
}
#endif
