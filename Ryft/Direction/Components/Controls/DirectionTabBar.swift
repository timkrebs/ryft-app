#if DEBUG
import SwiftUI

enum DirectionTab: String, CaseIterable {
    case today, train, fuel, health

    @ViewBuilder var icon: some View {
        let size = DirectionControlMetrics.tabIcon
        switch self {
        case .today: DirectionIconView(.home, size: size)
        case .train: DirectionGlyph.trainTab.frame(width: size, height: size)
        case .fuel: DirectionIconView(.bowl, size: size)
        case .health: DirectionIconView(.heart, size: size)
        }
    }

    var label: Text { Text(LocalizedStringKey(rawValue), tableName: "Direction") }
}

struct DirectionTabBar<Backdrop: View>: View {
    @Binding private var active: DirectionTab
    private let backdrop: Backdrop
    private let quickAdd: () -> Void

    init(active: Binding<DirectionTab>, backdrop: Backdrop, quickAdd: @escaping () -> Void) {
        _active = active
        self.backdrop = backdrop
        self.quickAdd = quickAdd
    }

    var body: some View {
        HStack(spacing: DirectionControlMetrics.quickAddGap) {
            HStack(spacing: DirectionControlMetrics.tabGap) {
                ForEach(DirectionTab.allCases, id: \.self) { tab in
                    Button { active = tab } label: {
                        VStack(spacing: DirectionControlMetrics.tabLabelGap) {
                            tab.icon
                                .background {
                                    if tab == .today, active == tab {
                                        DirectionIconShape(icon: .home).fill()
                                    }
                                }
                                .accessibilityHidden(true)
                            tab.label.directionText(active == tab ? .smallStrong : .smallMedium)
                        }
                        .padding(.top, DirectionControlMetrics.tabIconTop)
                        .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity, minHeight: DirectionControlMetrics.tabItemHeight, alignment: .top)
                        .background(active == tab ? DirectionControlMetrics.activeTab : .clear, in: Capsule(style: .circular))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.label)
                    .accessibilityAddTraits(active == tab ? .isSelected : [])
                }
            }
            .padding(.horizontal, DirectionControlMetrics.tabInsetX)
            .padding(.vertical, DirectionControlMetrics.tabInsetY)
            .directionGlass(backdrop: backdrop, in: Capsule(style: .circular), shadowUnderFill: true)

            Button(action: quickAdd) {
                DirectionIconView(.plus, size: DirectionControlMetrics.quickAddIcon)
                    .frame(width: DirectionHeight.quickAdd, height: DirectionHeight.quickAdd)
                    .background {
                        let shadow = DirectionEffect.glass.shadow
                        Circle().fill(DirectionColor.volt)
                            .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("quick_add", tableName: "Direction"))
        }
        .foregroundStyle(DirectionColor.carbon)
    }
}

#Preview {
    DirectionComponentSpecimen.tabBar.preview
}
#endif
