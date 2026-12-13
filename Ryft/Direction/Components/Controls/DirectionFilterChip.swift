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

    private let frameWidth: CGFloat?
    private let dotColor: Color?
    private let large: Bool
    private let focusIcon: AnyView?

    init(_ title: LocalizedStringKey, state: DirectionChipState, dotLabel: LocalizedStringKey = "recovery", action: @escaping () -> Void) {
        frameWidth = nil
        dotColor = state == .dot ? DirectionColor.recovery : nil
        large = false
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
        frameWidth = nil
        dotColor = nil
        large = false
        self.focusIcon = AnyView(focusIcon())
    }

    init(_ title: LocalizedStringKey, selected: Bool, width: CGFloat, dot: Color? = nil, large: Bool = false, action: @escaping () -> Void) {
        self.title = title
        state = selected ? .active : .normal
        dotLabel = title
        dotColor = dot
        frameWidth = width
        self.large = large
        self.action = action
        focusIcon = nil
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
            if let dotColor {
                Circle().fill(dotColor)
                    .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
                    .accessibilityHidden(true)
            }
            Text(title, tableName: "Direction").directionText(large ? .bodyMMedium : .labelMedium)
                .foregroundStyle(state == .active && dotColor == nil ? DirectionColor.pure : DirectionColor.carbon)
        }
        .padding(.horizontal, dotColor != nil ? DirectionControlMetrics.dotChipInset : DirectionControlMetrics.chipInset)
        .frame(minWidth: frameWidth ?? (state == .dot ? DirectionControlMetrics.dotChipWidth : DirectionControlMetrics.chipWidth),
               minHeight: large ? DirectionCoverMetrics.chipHeight : DirectionHeight.chip, alignment: frameWidth == nil ? .leading : .center)
        .background(state == .active && dotColor == nil ? DirectionColor.carbon : DirectionColor.pure, in: Capsule(style: .circular))
        .overlay {
            if state != .active || dotColor != nil {
                Capsule(style: .circular).strokeBorder(state == .active ? DirectionColor.carbon : DirectionColor.hairline,
                                                      lineWidth: state == .active ? DirectionStroke.selected : DirectionStroke.hairline)
            }
        }
        .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
        // Avoid losing a fraction of a point when UIKit converts the target to screen coordinates.
        .padding(.bottom, frameWidth == nil ? 1 / displayScale : 0)
        .contentShape(Rectangle())
    }
}

#Preview {
    DirectionComponentSpecimen.chip.preview
}
#endif
