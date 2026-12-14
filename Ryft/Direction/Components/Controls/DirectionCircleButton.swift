import SwiftUI

extension EnvironmentValues {
    @Entry var directionSheetHitArea = DirectionHeight.hitArea
}

struct DirectionCircleButton<Backdrop: View>: View {
    @Environment(\.directionSheetHitArea) private var hitArea
    private let icon: DirectionIcon
    private let label: LocalizedStringKey
    private let backdrop: Backdrop?
    private let diameter: CGFloat
    private let iconSize: CGFloat
    private let fill: Color
    private let action: () -> Void

    init(_ icon: DirectionIcon, label: LocalizedStringKey, backdrop: Backdrop, action: @escaping () -> Void) {
        self.icon = icon
        self.label = label
        self.backdrop = backdrop
        diameter = DirectionHeight.circleButton
        iconSize = DirectionControlMetrics.circleIcon
        fill = DirectionColor.pure
        self.action = action
    }

    // 131:913 uses the same opaque white disk as 125:744, exported under the same SVG hash.
    init(closeLabel: LocalizedStringKey, diameter: CGFloat = DirectionControlMetrics.closeDiameter,
         iconSize: CGFloat = DirectionControlMetrics.circleIcon, fill: Color = DirectionColor.pure, action: @escaping () -> Void) where Backdrop == EmptyView {
        icon = .x
        label = closeLabel
        backdrop = nil
        self.diameter = diameter
        self.iconSize = iconSize
        self.fill = fill
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            DirectionIconView(icon, size: iconSize)
                .frame(width: diameter, height: diameter)
                .background {
                    if let backdrop {
                        Color.clear.directionGlass(backdrop: backdrop, in: Circle(), shadowUnderFill: true)
                    } else {
                        Circle().fill(fill)
                    }
                }
                .foregroundStyle(DirectionColor.carbon)
                .frame(minWidth: hitArea, minHeight: hitArea)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label, tableName: "Direction"))
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.circleButton.preview
}
#endif
