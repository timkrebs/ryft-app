import SwiftUI

private typealias Metrics = DirectionNoDeviceMetrics

struct DirectionEnteredSleep: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private let prototype: DirectionNoDeviceData?
    private let live: DirectionNoDeviceReadings?

    init(data: DirectionNoDeviceData) {
        prototype = data
        live = nil
    }

    init(live: DirectionNoDeviceReadings) {
        prototype = nil
        self.live = live
    }

    var body: some View {
        if let live {
            livePage(live)
        } else if let prototype {
            prototypePage(prototype)
        }
    }

    private func prototypePage(_ data: DirectionNoDeviceData) -> some View {
        DirectionDetailPage("sleep", date: DirectionDetailFormat.text("last_night_date", DirectionDetailFormat.dayLabel(data.day, locale: locale))) {
            duration(data).directionRoute(.addSleep, id: "direction.enteredSleep.duration")
            DirectionDetailPair {
                DirectionMetricTile("sleep_need", icon: .moon, value: DirectionDetailFormat.duration(minutes: data.need, locale: locale), unit: "",
                                    delta: DirectionDetailFormat.text("estimated"), state: .stable, stateLabel: "estimated")
                DirectionMetricTile("sleep_debt", icon: .clock, value: debt(data.debt), unit: "",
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

    private func livePage(_ input: DirectionNoDeviceReadings) -> some View {
        let day = DirectionDetailFormat.dayLabel(input.day, locale: locale, calendar: input.calendar)
        return DirectionDetailPage("sleep", date: DirectionDetailFormat.text("last_night_date", day)) {
            if input.canAddSleep {
                liveDuration(input).directionRoute(.addSleep, id: "direction.enteredSleep.duration")
            } else {
                liveDuration(input)
            }
            DirectionDetailPair {
                DirectionMetricTile("sleep_need", icon: .moon, value: input.need.map { DirectionDetailFormat.duration(minutes: $0, locale: locale) } ?? "—",
                                    unit: "", delta: input.need == nil ? "" : DirectionDetailFormat.text("estimated"), state: nil)
                DirectionMetricTile("sleep_debt", icon: .clock, value: input.debt.map(debt) ?? "—", unit: "", delta: "", state: nil)
            }
            if let consistency = input.consistency {
                DirectionDetailCard(height: Metrics.consistencyHeight) {
                    Text("consistency", tableName: "Direction").directionText(.cardTitle)
                        .frame(minHeight: Metrics.consistencyHeadingSlot, alignment: .top)
                    let value = DirectionDetailFormat.integer(consistency, locale: locale) + "%"
                    DirectionRulerGauge("consistency", value: value, fraction: CGFloat(consistency) / 100, tint: DirectionColor.sleep, indicator: .fill)
                }
            }
            DirectionUnavailableMetrics(health: false)
        }
    }

    private func liveDuration(_ input: DirectionNoDeviceReadings) -> some View {
        DirectionDetailCard(height: Metrics.durationHeight) {
            HStack(alignment: .top) {
                Text("time_in_bed", tableName: "Direction").directionText(.cardTitle)
                Spacer(minLength: 0)
                Text("entered_by_you", tableName: "Direction").directionText(.microMedium)
                    .padding(.horizontal, DirectionSurfaceMetrics.iconGap).frame(minHeight: Metrics.badgeHeight)
                    .background(DirectionColor.cloud, in: Capsule())
            }.frame(minHeight: Metrics.sleepHeadingSlot, alignment: .top)
            if let night = input.night {
                HStack(alignment: .firstTextBaseline, spacing: DirectionSpacing.cardGap) {
                    Text(String(DirectionDetailFormat.duration(minutes: night.minutes, locale: locale))).directionText(.scoreL)
                    Text(String(Self.times(night, locale: locale, calendar: input.calendar))).directionText(.label)
                        .foregroundStyle(DirectionColor.muted)
                }
                if let quality = night.quality { Text(String(quality)).directionText(.caption) }
                GeometryReader { proxy in
                    DirectionBars("time_in_bed", fractions: input.week.map { CGFloat($0?.minutes ?? 0) / 960 },
                                  activeCount: input.week.count, tint: DirectionColor.sleep, size: .init(width: proxy.size.width,
                                                                                                       height: Metrics.nightPlotHeight),
                                  barWidth: Metrics.nightBarWidth, radius: Metrics.barRadius)
                }.frame(height: Metrics.nightPlotHeight).accessibilityHidden(true)
                HStack {
                    ForEach(input.week.indices, id: \.self) { index in
                        if index > 0 { Spacer(minLength: 0) }
                        if let day = input.calendar.date(byAdding: .day, value: index - input.week.count + 1, to: input.day) {
                            Text(day, format: Date.FormatStyle(locale: locale, calendar: input.calendar,
                                                               timeZone: input.calendar.timeZone).weekday(.abbreviated))
                                .directionText(index == input.week.count - 1 ? .microStrong : .micro)
                        }
                    }
                }.accessibilityHidden(true)
            } else {
                Text("nothing_recorded_for_last_night", tableName: "Direction").directionText(.label)
            }
        }
    }

    static func times(_ night: DirectionNoDeviceReadings.Night, locale: Locale, calendar: Calendar) -> String {
        let style = Date.FormatStyle(time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        return DirectionDetailFormat.text("sleep_time_range", night.bedtime.formatted(style), night.wake.formatted(style))
    }

    private func debt(_ duration: Int) -> String {
        let minutes = duration % 60
        let style = IntegerFormatStyle<Int>(locale: locale)
        let padding = minutes < 10 ? 0.formatted(style) : ""
        return DirectionDetailFormat.text("compact_hours_minutes", (duration / 60).formatted(style), padding + minutes.formatted(style))
    }

    private func duration(_ data: DirectionNoDeviceData) -> some View {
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
