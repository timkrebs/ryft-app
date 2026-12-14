import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionEnteredSleep: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private let data: DirectionNoDeviceData

    init(data: DirectionNoDeviceData) { self.data = data }

    var body: some View {
        DirectionDetailPage("sleep", date: DirectionDetailFormat.text("last_night_sat_dec_12", DirectionDetailFormat.dayLabel(data.day, locale: locale))) {
            duration.directionRoute(.addSleep, id: "direction.enteredSleep.duration")
            DirectionDetailPair {
                DirectionMetricTile("sleep_need", icon: .moon, value: DirectionDetailFormat.duration(minutes: data.need, locale: locale), unit: "",
                                    delta: DirectionDetailFormat.text("estimated"), state: .stable, stateLabel: "estimated")
                DirectionMetricTile("sleep_debt", icon: .clock, value: debt, unit: "",
                                    delta: DirectionDetailFormat.text("in_range"), state: .recovery, stateLabel: "in_range")
            }
            DirectionDetailCard(height: Metrics.consistencyHeight) {
                Text("consistency", tableName: "Direction").directionText(.cardTitle).offset(y: -1)
                    .frame(minHeight: Metrics.consistencyHeadingSlot, alignment: .top)
                Text(String(data.consistency)).directionText(.label).foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: Metrics.badgeHeight, alignment: .top)
                DirectionRulerGauge("consistency", value: data.consistency, fraction: data.consistencyFill, tint: DirectionColor.sleep, indicator: .fill)
            }
            DirectionUnavailableMetrics(health: false)
        }
    }

    private var debt: String {
        let minutes = data.debt % 60
        let style = IntegerFormatStyle<Int>(locale: locale)
        let padding = minutes < 10 ? 0.formatted(style) : ""
        return DirectionDetailFormat.text("compact_hours_minutes", (data.debt / 60).formatted(style), padding + minutes.formatted(style))
    }

    private var duration: some View {
        DirectionDetailCard(height: Metrics.durationHeight) {
            HStack(alignment: .top) {
                Text("time_asleep", tableName: "Direction").directionText(.cardTitle).offset(y: -1)
                Spacer()
                Text("entered_by_you", tableName: "Direction").directionText(.microMedium).foregroundStyle(DirectionColor.muted)
                    .padding(.horizontal, DirectionSurfaceMetrics.iconGap).frame(minWidth: Metrics.enteredBadgeWidth, minHeight: Metrics.badgeHeight)
                    .background(DirectionColor.cloud, in: Capsule())
            }.frame(minHeight: Metrics.sleepHeadingSlot, alignment: .top)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
            layout {
                Text(String(DirectionDetailFormat.duration(minutes: data.asleep, locale: locale))).directionText(.scoreL)
                    .frame(minWidth: Metrics.durationValueWidth, alignment: .leading)
                Text(String(data.times)).directionText(.label).foregroundStyle(DirectionColor.muted)
                    .padding(.top, typeSize.isAccessibilitySize ? 0 : Metrics.durationTimeInset)
            }.padding(.leading, -DirectionTodayMetrics.scoreOutset).frame(minHeight: Metrics.scoreSlot, alignment: .topLeading)
            GeometryReader { proxy in
                DirectionBars("time_asleep", fractions: data.sleepBars.map { $0 / Metrics.nightPlotHeight }, activeCount: data.nights,
                              value: DirectionDetailFormat.duration(minutes: data.asleep, locale: locale), tint: DirectionColor.sleep,
                              size: CGSize(width: proxy.size.width, height: Metrics.nightPlotHeight),
                              barWidth: Metrics.nightBarWidth, radius: Metrics.barRadius,
                              opacities: Array(repeating: Metrics.nightBarOpacity, count: data.nights - 1) + [1])
            }.padding(.horizontal, DirectionOnboardingMetrics.smallGap).frame(height: Metrics.nightPlotHeight)
            HStack(spacing: 0) {
                ForEach(data.days.indices, id: \.self) { index in
                    if index > 0 { Spacer(minLength: 0) }
                    Text(data.days[index], tableName: "Direction").directionText(index == data.days.count - 1 ? .microStrong : .micro)
                        .foregroundStyle(index == data.days.count - 1 ? DirectionColor.carbon : DirectionColor.muted)
                }
            }.padding(.horizontal, DirectionSurfaceMetrics.iconGap).padding(.top, DirectionDetailMetrics.sectionGap)
        }
    }
}

#if DEBUG
#Preview("Entered sleep") { DirectionEnteredSleep(data: DirectionNoDeviceFixtures.data).directionPresented() }
#endif
