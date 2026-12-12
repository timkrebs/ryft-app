#if DEBUG
import SwiftUI

struct DirectionWeekDay: View {
    private let date: Date
    private let state: LocalizedStringKey
    private let tint: Color
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var zone

    init(date: Date, state: LocalizedStringKey, tint: Color) {
        self.date = date
        self.state = state
        self.tint = tint
    }

    var body: some View {
        let style = Date.FormatStyle(locale: locale, timeZone: zone)
        VStack(spacing: 0) {
            Text(date, format: style.weekday(.narrow)).directionText(.smallMedium)
                .foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionInstrumentMetrics.weekdaySlot, alignment: .top)
            Text(date, format: style.day()).directionText(.cardTitle)
                .foregroundStyle(DirectionColor.carbon)
                .frame(minHeight: DirectionInstrumentMetrics.dayNumberSlot, alignment: .top)
            Circle().fill(tint)
                .frame(width: DirectionInstrumentMetrics.dayDot, height: DirectionInstrumentMetrics.dayDot)
        }
        .padding(.top, DirectionInstrumentMetrics.dayTop)
        .padding(.bottom, DirectionInstrumentMetrics.daySize.height - DirectionInstrumentMetrics.dayTop
            - DirectionInstrumentMetrics.weekdaySlot - DirectionInstrumentMetrics.dayNumberSlot - DirectionInstrumentMetrics.dayDot)
        .frame(minWidth: DirectionInstrumentMetrics.daySize.width, minHeight: DirectionInstrumentMetrics.daySize.height)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionInstrumentMetrics.dayRadius, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(date, format: style.weekday(.wide).month(.wide).day()))
        .accessibilityValue(Text(state, tableName: "Direction"))
    }
}

#Preview {
    DirectionComponentSpecimen.weekDay.preview
}
#endif
