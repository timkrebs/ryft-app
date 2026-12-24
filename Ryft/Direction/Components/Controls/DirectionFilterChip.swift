import SwiftUI

enum DirectionChipState: CaseIterable {
    case normal, active, dot
}

struct DirectionFilterChip: View {
    @Environment(\.displayScale) private var displayScale
    private let title: Text
    private let state: DirectionChipState
    private let dotLabel: Text
    private let action: () -> Void

    private let frameWidth: CGFloat?
    private let dotColor: Color?
    private let chipHeight: CGFloat
    private let large: Bool
    private let focusIcon: AnyView?

    init(_ title: LocalizedStringKey, state: DirectionChipState, dotLabel: LocalizedStringKey = "recovery", action: @escaping () -> Void) {
        frameWidth = nil
        dotColor = state == .dot ? DirectionColor.recovery : nil
        chipHeight = DirectionHeight.chip
        large = false
        focusIcon = nil
        self.title = Text(title, tableName: "Direction")
        self.state = state
        self.dotLabel = Text(dotLabel, tableName: "Direction")
        self.action = action
    }

    init(_ title: LocalizedStringKey, selected: Bool, action: @escaping () -> Void, @ViewBuilder focusIcon: () -> some View) {
        self.title = Text(title, tableName: "Direction")
        state = selected ? .active : .normal
        dotLabel = self.title
        self.action = action
        frameWidth = nil
        dotColor = nil
        chipHeight = DirectionHeight.chip
        large = false
        self.focusIcon = AnyView(focusIcon())
    }

    init(_ title: LocalizedStringKey, selected: Bool, width: CGFloat, dot: Color? = nil, large: Bool = false,
         height: CGFloat? = nil, action: @escaping () -> Void) {
        self.init(Text(title, tableName: "Direction"), selected: selected, width: width, dot: dot, large: large, height: height, action: action)
    }

    init(_ title: Text, selected: Bool, width: CGFloat, dot: Color? = nil, large: Bool = false,
         height: CGFloat? = nil, action: @escaping () -> Void) {
        self.title = title
        state = selected ? .active : .normal
        dotLabel = title
        dotColor = dot
        frameWidth = width
        chipHeight = height ?? (large ? DirectionCoverMetrics.chipHeight : DirectionHeight.chip)
        self.large = large
        self.action = action
        focusIcon = nil
    }

    var body: some View {
        Button(action: action) {
            if let focusIcon {
                VStack(spacing: 0) {
                    focusIcon.frame(minHeight: DirectionHealthMetrics.chipIconSlot, alignment: .top).accessibilityHidden(true)
                    title.directionText(.microMedium)
                }
                .foregroundStyle(DirectionColor.carbon)
                .padding(.vertical, DirectionHealthMetrics.chipGap)
                .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: DirectionHealthMetrics.chipHeight, alignment: .top)
                .background(state == .active ? DirectionColor.volt : DirectionColor.cloud,
                            in: RoundedRectangle(cornerRadius: DirectionHealthMetrics.chipRadius, style: .circular))
                .contentShape(Rectangle())
                .directionSelectionStep(state)
            } else if chipHeight == DirectionHeight.actionPill {
                standardChip.contentShape([.interaction, .accessibility], Rectangle())
            } else {
                standardChip.contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .accessibilityValue(dotLabel, isEnabled: state == .dot)
        .accessibilityAddTraits(state == .active ? .isSelected : [])
    }

    private var horizontalInset: CGFloat {
        // 139:1455–1462. Unselected entry chips inset their text by 13 pt, including the border.
        if chipHeight == DirectionHeight.actionPill { return 13 }
        return dotColor != nil ? DirectionControlMetrics.dotChipInset : DirectionControlMetrics.chipInset
    }

    private var standardChip: some View {
        HStack(spacing: DirectionControlMetrics.dotGap) {
            if let dotColor {
                Circle().fill(dotColor)
                    .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot)
                    .accessibilityHidden(true)
            }
            title.directionText(large ? .bodyMMedium : .labelMedium)
                .foregroundStyle(state == .active && dotColor == nil ? DirectionColor.pure : DirectionColor.carbon)
        }
        .padding(.horizontal, horizontalInset)
        .frame(minWidth: frameWidth ?? (state == .dot ? DirectionControlMetrics.dotChipWidth : DirectionControlMetrics.chipWidth),
               minHeight: chipHeight, alignment: frameWidth == nil ? .leading : .center)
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
        // The chip's face only: its fill, its label's ink and its outline.
        .directionSelectionStep(state)
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.chip.preview
}
#endif
