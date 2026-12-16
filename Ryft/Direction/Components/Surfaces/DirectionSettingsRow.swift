import SwiftUI

struct DirectionSettingsRow: View {
    enum DirectionAccessory {
        case readout
        case chevron(() -> Void)
        case contribution(String, Color)
        case toggle(Binding<Bool>)
    }

    private let title: Text
    private let subtitle: String?
    private let value: LocalizedStringKey?
    private let stateDot: Color?
    private let formattedValue: String?
    private let icon: DirectionIcon?
    private let iconSize: CGFloat
    private let tint: Color
    private let tile: Color
    private let accessory: DirectionAccessory
    private let comingSoon: Bool

    init(_ title: LocalizedStringKey, icon: DirectionIcon? = nil, subtitle: String? = nil, value: LocalizedStringKey? = nil,
         formattedValue: String? = nil, stateDot: Color? = nil, tint: Color = DirectionColor.carbon, tile: Color = DirectionColor.cloud,
         accessory: DirectionAccessory, comingSoon: Bool = false, iconSize: CGFloat = DirectionSurfaceMetrics.settingsIcon) {
        self.init(text: Text(title, tableName: "Direction"), icon: icon, subtitle: subtitle, value: value,
                  formattedValue: formattedValue, stateDot: stateDot, tint: tint, tile: tile, accessory: accessory, comingSoon: comingSoon,
                  iconSize: iconSize)
    }

    init(text: Text, icon: DirectionIcon? = nil, subtitle: String? = nil, value: LocalizedStringKey? = nil,
         formattedValue: String? = nil, stateDot: Color? = nil, tint: Color = DirectionColor.carbon, tile: Color = DirectionColor.cloud,
         accessory: DirectionAccessory, comingSoon: Bool = false, iconSize: CGFloat = DirectionSurfaceMetrics.settingsIcon) {
        self.stateDot = stateDot
        title = text
        self.icon = icon
        self.iconSize = iconSize
        self.subtitle = subtitle
        self.value = value
        self.formattedValue = formattedValue
        self.tint = tint
        self.tile = tile
        self.accessory = accessory
        self.comingSoon = comingSoon
    }

    var body: some View {
        control
            .foregroundStyle(DirectionColor.carbon)
            .padding(.leading, icon == nil ? DirectionSpacing.controlPadding : DirectionSpacing.cardPadding)
            .padding(.trailing, DirectionSpacing.cardPadding)
            .frame(minHeight: subtitle == nil ? DirectionHeight.listRow : DirectionHeight.listRowTwoLines)
            .background(DirectionColor.pure)
    }

    @ViewBuilder private var control: some View {
        switch accessory {
        case .readout:
            label.padding(.trailing, DirectionSpacing.controlPadding - DirectionSpacing.cardPadding)
                .accessibilityElement(children: .combine)
        case let .chevron(action):
            if comingSoon {
                label.accessibilityElement(children: .combine)
            } else {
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
            }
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
                .accessibilityLabel(title)
        }
    }

    private var label: some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            if let icon {
                DirectionIconView(icon, size: iconSize).foregroundStyle(tint)
                    .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                    .background(tile, in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall, style: .circular))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 0) {
                title.directionText(.bodyLMedium)
                    .frame(minHeight: subtitle == nil ? nil : DirectionSurfaceMetrics.settingsTitleSlot, alignment: .topLeading)
                if let subtitle { Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
                if comingSoon, case .chevron = accessory { DirectionComingSoonTag() }
            }
            .padding(.vertical, subtitle == nil ? 0 : DirectionSurfaceMetrics.settingsTextTop)
            .frame(maxWidth: .infinity, minHeight: subtitle == nil ? nil : DirectionHeight.listRowTwoLines, alignment: .topLeading)
            if let formattedValue {
                Text(String(formattedValue)).directionText(.bodyM).foregroundStyle(DirectionColor.muted)
            } else if let value {
                HStack(spacing: DirectionControlMetrics.dotGap) {
                    if let stateDot { DirectionStateDot(stateDot, alignedTo: .bodyM) }
                    Text(value, tableName: "Direction").directionText(.bodyM)
                        .foregroundStyle(stateDot == nil ? DirectionColor.muted : DirectionColor.carbon)
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    VStack {
        DirectionComponentSpecimen.listRow.preview
        DirectionComponentSpecimen.listRowTwoLines.preview
        DirectionSettingsRow("notifications", icon: .bell, accessory: .toggle(.constant(true)))
    }
    .directionPresented()
}
#endif
