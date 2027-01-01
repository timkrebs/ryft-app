import SwiftUI

/// Where Quick Add sits in the tab bar: the launch tile lands on it.
struct DirectionQuickAddAnchor: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        if let next = nextValue() { value = next }
    }
}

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

struct DirectionTabBar: View {
    @Binding private var active: DirectionTab
    @Environment(\.locale) private var locale
    private let comingSoon: Set<DirectionTab>
    private let quickAdd: () -> Void

    init(active: Binding<DirectionTab>, comingSoon: Set<DirectionTab> = [], quickAdd: @escaping () -> Void) {
        _active = active
        self.comingSoon = comingSoon
        self.quickAdd = quickAdd
    }

    var body: some View {
        let shadow = DirectionEffect.notificationFloat.shadow
        HStack(spacing: DirectionControlMetrics.quickAddGap) {
            ViewThatFits(in: .horizontal) {
                tabRow(DirectionTab.allCases)
                VStack(spacing: DirectionControlMetrics.tabGap) {
                    tabRow([.today, .train])
                    tabRow([.fuel, .health])
                }
            }
            .padding(.horizontal, DirectionControlMetrics.tabInsetX)
            .padding(.vertical, DirectionControlMetrics.tabInsetY)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isTabBar)
            .background {
                // A fixed light surface keeps the navigation readable as dark charts scroll underneath.
                RoundedRectangle(cornerRadius: DirectionHeight.tabBar / 2, style: .circular)
                    .fill(DirectionColor.pure)
                    .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
            }

            Button(action: quickAdd) {
                DirectionIconView(.plus, size: DirectionControlMetrics.quickAddIcon)
                    .frame(width: DirectionHeight.quickAdd, height: DirectionHeight.quickAdd)
                    .background {
                        Circle().fill(DirectionColor.volt)
                            .shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(DirectionPressStyle())
            .contentShape(Rectangle())
            .anchorPreference(key: DirectionQuickAddAnchor.self, value: .bounds) { $0 }
            .accessibilityIdentifier("direction.quick-add")
            .accessibilityLabel(Text("quick_add", tableName: "Direction"))
            .accessibilityShowsLargeContentViewer {
                DirectionIconView(.plus)
                Text("quick_add", tableName: "Direction")
            }
        }
        .foregroundStyle(DirectionColor.carbon)
    }

    private func tabRow(_ tabs: [DirectionTab]) -> some View {
        HStack(spacing: DirectionControlMetrics.tabGap) {
            ForEach(tabs, id: \.self) { tab in
                tabItem(tab)
                    .accessibilityIdentifier("direction.tab.\(tab.rawValue)")
                    .accessibilityAddTraits(active == tab ? .isSelected : [])
                    .accessibilityShowsLargeContentViewer {
                        tab.icon
                        tab.label
                    }
            }
        }
    }

    @ViewBuilder private func tabItem(_ tab: DirectionTab) -> some View {
        if comingSoon.contains(tab) {
            let name = Bundle.main.localizedString(forKey: tab.rawValue, value: nil, table: "Direction", localizations: [locale.language])
            Button { active = tab } label: { tabFace(tab, comingSoon: true) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(DirectionComingSoonTag.accessibilityLabel(for: name, locale: locale))))
        } else {
            Button { active = tab } label: { tabFace(tab, comingSoon: false) }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.label)
        }
    }

    private func tabFace(_ tab: DirectionTab, comingSoon: Bool) -> some View {
        VStack(spacing: comingSoon ? 0 : DirectionControlMetrics.tabLabelGap) {
            tab.icon
                .background {
                    if tab == .today, active == tab {
                        // Keep the mountain detail visible when Today is selected.
                        DirectionIconShape(icon: .home).fill(DirectionColor.volt)
                    }
                }
                .accessibilityHidden(true)
            VStack(spacing: 0) {
                tab.label.directionText(active == tab ? .smallStrong : .smallMedium)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .fixedSize(horizontal: true, vertical: false)
                if comingSoon {
                    // Capped like the label, and shrunk rather than spilling past its item ("Demnächst" at AX sizes).
                    DirectionComingSoonTag().multilineTextAlignment(.center)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .lineLimit(1).minimumScaleFactor(0.5)
                }
            }
        }
        .padding(.top, DirectionControlMetrics.tabIconTop)
        .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionControlMetrics.tabItemHeight, alignment: .top)
        .frame(maxWidth: .infinity)
        .background(active == tab ? DirectionControlMetrics.activeTab : .clear, in: Capsule(style: .circular))
        .contentShape(Rectangle())
    }
}

#if DEBUG
#Preview {
    DirectionComponentSpecimen.tabBar.preview
}
#endif
