#if DEBUG
import SwiftUI

struct DirectionSettingsRow: View {
    enum DirectionAccessory {
        case chevron(() -> Void)
        case contribution(String, Color)
        case toggle(Binding<Bool>)
    }

    private let title: LocalizedStringKey
    private let subtitle: String?
    private let value: LocalizedStringKey?
    private let formattedValue: String?
    private let icon: DirectionIcon
    private let tint: Color
    private let tile: Color
    private let accessory: DirectionAccessory

    init(_ title: LocalizedStringKey, icon: DirectionIcon, subtitle: String? = nil, value: LocalizedStringKey? = nil,
         formattedValue: String? = nil, tint: Color = DirectionColor.carbon, tile: Color = DirectionColor.cloud, accessory: DirectionAccessory) {
        self.title = title
        self.icon = icon
        self.subtitle = subtitle
        self.value = value
        self.formattedValue = formattedValue
        self.tint = tint
        self.tile = tile
        self.accessory = accessory
    }

    var body: some View {
        control
            .foregroundStyle(DirectionColor.carbon)
            .padding(.horizontal, DirectionSpacing.cardPadding)
            .frame(minHeight: subtitle == nil ? DirectionHeight.listRow : DirectionHeight.listRowTwoLines)
            .background(DirectionColor.pure)
    }

    @ViewBuilder private var control: some View {
        switch accessory {
        case let .chevron(action):
            Button(action: action) {
                HStack(spacing: DirectionSurfaceMetrics.valueChevronGap) {
                    label
                    DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon)
                        .foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
                }
                .frame(minHeight: subtitle == nil ? DirectionHeight.listRow : DirectionHeight.listRowTwoLines)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        case let .contribution(delta, color):
            HStack {
                label
                DirectionDetailState(delta, tint: color, style: .cardTitle)
                    .padding(.trailing, DirectionDetailMetrics.cardInset - DirectionSpacing.cardPadding)
                    .offset(y: -DirectionDetailMetrics.ageFactorLift)
            }.accessibilityElement(children: .combine)
        case let .toggle(isOn):
            Toggle(isOn: isOn) { label }
                .toggleStyle(DirectionToggleStyle())
                .accessibilityLabel(Text(title, tableName: "Direction"))
        }
    }

    private var label: some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            DirectionIconView(icon, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(tint)
                .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                .background(tile, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall, style: .circular))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title, tableName: "Direction").directionText(.bodyLMedium)
                    .frame(minHeight: subtitle == nil ? nil : DirectionSurfaceMetrics.settingsTitleSlot, alignment: .topLeading)
                if let subtitle { Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
            }
            .padding(.vertical, subtitle == nil ? 0 : DirectionSurfaceMetrics.settingsTextTop)
            .frame(maxWidth: .infinity, minHeight: subtitle == nil ? nil : DirectionHeight.listRowTwoLines, alignment: .topLeading)
            if let formattedValue {
                Text(String(formattedValue)).directionText(.bodyM).foregroundStyle(DirectionColor.muted)
            } else if let value {
                Text(value, tableName: "Direction").directionText(.bodyM).foregroundStyle(DirectionColor.muted)
            }
        }
    }
}

#Preview {
    VStack {
        DirectionComponentSpecimen.listRow.preview
        DirectionComponentSpecimen.listRowTwoLines.preview
        DirectionSettingsRow("notifications", icon: .bell, accessory: .toggle(.constant(true)))
    }
    .directionPresented()
}
#endif
