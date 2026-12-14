#if DEBUG
import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionEnteredSleep: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private let fixture = DirectionNoDeviceFixtures.self

    var body: some View {
        DirectionDetailPage("sleep", date: DirectionDetailFormat.text("last_night_sat_dec_12", DirectionDeviceFixtures.device.dateLabel(locale: locale))) {
            duration.directionRoute(.addSleep, id: "direction.enteredSleep.duration")
            DirectionDetailPair {
                DirectionMetricTile("sleep_need", icon: .moon, value: DirectionDetailFormat.duration(minutes: fixture.need, locale: locale), unit: "",
                                    delta: DirectionDetailFormat.text("estimated"), state: .stable, stateLabel: "estimated")
                DirectionMetricTile("sleep_debt", icon: .clock, value: debt, unit: "",
                                    delta: DirectionDetailFormat.text("in_range"), state: .recovery, stateLabel: "in_range")
            }
            DirectionDetailCard(height: Metrics.consistencyHeight) {
                Text("consistency", tableName: "Direction").directionText(.cardTitle).offset(y: -1)
                    .frame(minHeight: Metrics.consistencyHeadingSlot, alignment: .top)
                Text(String(fixture.consistency)).directionText(.label).foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: Metrics.badgeHeight, alignment: .top)
                DirectionRulerGauge("consistency", value: fixture.consistency, fraction: fixture.consistencyFill, tint: DirectionColor.sleep, indicator: .fill)
            }
            DirectionUnavailableMetrics(health: false)
        }
    }

    private var debt: String {
        let minutes = fixture.debt % 60
        let style = IntegerFormatStyle<Int>(locale: locale)
        let padding = minutes < 10 ? 0.formatted(style) : ""
        return DirectionDetailFormat.text("compact_hours_minutes", (fixture.debt / 60).formatted(style), padding + minutes.formatted(style))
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
                Text(String(DirectionDetailFormat.duration(minutes: fixture.asleep, locale: locale))).directionText(.scoreL)
                    .frame(minWidth: Metrics.durationValueWidth, alignment: .leading)
                Text(String(fixture.times)).directionText(.label).foregroundStyle(DirectionColor.muted)
                    .padding(.top, typeSize.isAccessibilitySize ? 0 : Metrics.durationTimeInset)
            }.padding(.leading, -DirectionTodayMetrics.scoreOutset).frame(minHeight: Metrics.scoreSlot, alignment: .topLeading)
            GeometryReader { proxy in
                DirectionBars("time_asleep", fractions: fixture.sleepBars.map { $0 / Metrics.nightPlotHeight }, activeCount: fixture.nights,
                              value: DirectionDetailFormat.duration(minutes: fixture.asleep, locale: locale), tint: DirectionColor.sleep,
                              size: CGSize(width: proxy.size.width, height: Metrics.nightPlotHeight),
                              barWidth: Metrics.nightBarWidth, radius: Metrics.barRadius,
                              opacities: Array(repeating: Metrics.nightBarOpacity, count: fixture.nights - 1) + [1])
            }.padding(.horizontal, DirectionOnboardingMetrics.smallGap).frame(height: Metrics.nightPlotHeight)
            HStack(spacing: 0) {
                ForEach(fixture.days.indices, id: \.self) { index in
                    if index > 0 { Spacer(minLength: 0) }
                    Text(fixture.days[index], tableName: "Direction").directionText(index == fixture.days.count - 1 ? .microStrong : .micro)
                        .foregroundStyle(index == fixture.days.count - 1 ? DirectionColor.carbon : DirectionColor.muted)
                }
            }.padding(.horizontal, DirectionSurfaceMetrics.iconGap).padding(.top, DirectionDetailMetrics.sectionGap)
        }
    }
}

#Preview("Entered sleep") { DirectionEnteredSleep().directionPresented(typeface: .inter) }
#endif
