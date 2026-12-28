import SwiftUI

/// Edit elapsed minutes without rounding an existing value to a preset.
struct DirectionDurationPicker: View {
    @Binding var total: Int
    let range: ClosedRange<Int>
    let title: Text
    let idPrefix: String
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let value = min(range.upperBound, max(range.lowerBound, total))
        let base = value / 60 * 60
        let minuteRange = max(0, range.lowerBound - base)...min(59, range.upperBound - base)
        let hours = Binding(get: { value / 60 }, set: {
            total = min(range.upperBound, max(range.lowerBound, $0 * 60 + value % 60))
        })
        let minutes = Binding(get: { value % 60 }, set: { total = base + $0 })
        // At accessibility sizes two menus and their units don't fit side by side: the minutes wrapped and clipped (AX5).
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            durationPart(hours, values: (range.lowerBound / 60)...(range.upperBound / 60), hours: true)
            durationPart(minutes, values: minuteRange, hours: false)
        }
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionRadius.field))
    }

    private func durationPart(_ selection: Binding<Int>, values: ClosedRange<Int>, hours: Bool) -> some View {
        let unit = hours ? DirectionUnwiredNotice.localized("unit_h", locale: locale) : UnitDuration.minutes.symbol
        let duration = Duration.seconds(selection.wrappedValue * (hours ? 3600 : 60))
        let allowed: Set<Duration.UnitsFormatStyle.Unit> = hours ? [.hours] : [.minutes]
        let spoken = duration.formatted(.units(allowed: allowed, width: .wide).locale(locale))
        return HStack(spacing: DirectionControlMetrics.tickGap) {
            Picker(selection: selection) {
                ForEach(values, id: \.self) { value in Text(String(value)).tag(value) }
            } label: { Text(String(unit)) }
                .pickerStyle(.menu)
                .tint(DirectionColor.carbon)
                .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea)
                // Menu pickers supply their own numeric value. Give VoiceOver an adjustable control with the full unit.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(Text(String(spoken)))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: selection.wrappedValue = min(values.upperBound, selection.wrappedValue + 1)
                    case .decrement: selection.wrappedValue = max(values.lowerBound, selection.wrappedValue - 1)
                    @unknown default: break
                    }
                }
                .accessibilityIdentifier(idPrefix + (hours ? ".hours" : ".minutes"))
            Text(String(unit)).directionText(.label).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Duration") {
    @Previewable @State var minutes = 45
    DirectionDurationPicker(total: $minutes, range: 1...1440, title: Text("workout_duration", tableName: "Direction"),
                            idPrefix: "addActivity.duration")
        .directionPresented()
}
#endif
