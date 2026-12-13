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

    private let focusIcon: AnyView?

    init(_ title: LocalizedStringKey, state: DirectionChipState, dotLabel: LocalizedStringKey = "recovery", action: @escaping () -> Void) {
        focusIcon = nil
        self.title = title
        self.state = state
        self.dotLabel = dotLabel
        self.action = action
    }

    init(_ title: LocalizedStringKey, selected: Bool, action: @escaping () -> Void, @ViewBuilder focusIcon: () -> some View) {
        self.title = title
        state = selected ? .active : .normal
        dotLabel = title
        self.action = action
        self.focusIcon = AnyView(focusIcon())
    }

    var body: some View {
        Button(action: action) {
            if let focusIcon {
                VStack(spacing: 0) {
                    focusIcon.frame(minHeight: DirectionHealthMetrics.chipIconSlot, alignment: .top).accessibilityHidden(true)
                    Text(title, tableName: "Direction").directionText(.microMedium)
                }
                .foregroundStyle(DirectionColor.carbon)
                .padding(.vertical, DirectionHealthMetrics.chipGap)
                .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: DirectionHealthMetrics.chipHeight, alignment: .top)
                .background(state == .active ? DirectionColor.volt : DirectionColor.cloud,
                            in: RoundedRectangle(cornerRadius: DirectionHealthMetrics.chipRadius, style: .circular))
                .contentShape(Rectangle())
            } else { standardChip }
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(dotLabel, tableName: "Direction"), isEnabled: state == .dot)
        .accessibilityAddTraits(state == .active ? .isSelected : [])
    }

    private var standardChip: some View {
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
}

#Preview {
    DirectionComponentSpecimen.chip.preview
}
#endif
