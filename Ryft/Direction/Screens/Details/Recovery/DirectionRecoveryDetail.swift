import SwiftUI

struct DirectionRecoveryDetail: View {
    private let data: DirectionRecoveryData
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    @Environment(\.directionDetailRoute) private var route
    @Environment(\.directionDetailBackdrop) private var backdrop
    @State private var revealed = false
    private let calendar: Calendar
    private let readStatus: DirectionReadStatus?
    private let dayCaption: String?
    private let noNight: DirectionNoNightDay?

    init(data: DirectionRecoveryData, calendar: Calendar = DirectionDetailFormat.utcCalendar, readStatus: DirectionReadStatus? = nil,
         dayCaption: String? = nil, noNight: DirectionNoNightDay? = nil) {
        self.data = data
        self.calendar = calendar
        self.readStatus = readStatus
        self.dayCaption = dayCaption
        self.noNight = noNight
    }

    var body: some View {
        let date = dayCaption ?? format.text("today_date", locale: locale, format.dayLabel(data.day, locale: locale, calendar: calendar))
        DirectionDetailPage("recovery", date: date, refresh: .recovery) {
            if let readStatus { readStatus }
            if let title = data.briefingTitle, noNight == nil {
                DirectionBannerRow(title, subtitle: data.briefingSubtitle ?? "", icon: .sun, tint: DirectionColor.carbon,
                                   tile: DirectionDetailMetrics.sunTile, showsChevron: false, action: nil)
            }
            Group {
                if let noNight { DirectionNoNightRecovery(input: noNight) } else { score }
            }.accessibilityIdentifier("direction.detail.recoveryDetail")
            driverRows
                .directionWeekFade(active: revealed || backdrop || route != .recoveryDetail,
                                   animation: DirectionMotion.Week.followUp)
            if let rate = data.respiratoryRate {
                DirectionMetricTile(.respiration(rate, locale: locale, stable: data.respiratoryStable))
            }
        }
        .onAppear { revealed = true }
    }

    private var score: some View {
        let size = DirectionDetailMetrics.recoveryPlot
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
                Spacer()
                if let state = data.scoreState {
                    Text(String(state)).directionText(.microMedium)
                        .padding(.horizontal, DirectionSurfaceMetrics.iconGap).padding(.vertical, DirectionSurfaceMetrics.lineGap)
                        .background(DirectionColor.pure.opacity(DirectionTodayMetrics.chipOpacity), in: Capsule())
                }
            }
            .frame(minHeight: DirectionDetailMetrics.recoveryHeaderSlot, alignment: .top)
            DirectionDetailPair {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionTodayScore(value: data.recovery, style: .scoreXL, numeralWidth: DirectionTodayMetrics.recoveryNumeralWidth,
                                        unitLift: DirectionDetailMetrics.recoveryUnitLift, dayCaption: dayCaption)
                        .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                        .frame(minHeight: DirectionDetailMetrics.recoveryNumberSlot, alignment: .topLeading)
                    if let change = data.change {
                        Text(String(format.text("live_recovery_change", locale: locale, format.signed(change, locale: locale))))
                            .directionText(.smallMedium)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                if !data.bars.isEmpty {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(String(format.text("recent_day_count", locale: locale, data.days))).directionText(.micro)
                            .frame(minHeight: DirectionDetailMetrics.recoveryPeriodSlot, alignment: .topTrailing)
                        DirectionBars("recovery", fractions: data.bars.map { $0 / size.height }, activeCount: data.days,
                                      tint: DirectionDetailMetrics.recoveryBars, size: size, barWidth: DirectionDetailMetrics.recoveryBarWidth)
                            .accessibilityHidden(true)
                    }.padding(.top, DirectionSurfaceMetrics.valueChevronGap)
                }
            }
        }
        .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, DirectionSurfaceMetrics.tileGap)
        .frame(minHeight: DirectionDetailMetrics.scoreHeight, alignment: .top)
        .foregroundStyle(DirectionColor.pure)
        .background {
            DirectionColor.recovery.overlay(alignment: .topLeading) {
                Circle().fill(DirectionDetailMetrics.recoveryLight)
                    .frame(width: DirectionDetailMetrics.recoveryLightSize, height: DirectionDetailMetrics.recoveryLightSize)
                    .blur(radius: DirectionDetailMetrics.recoveryLightBlur)
                    .offset(x: DirectionDetailMetrics.recoveryLightOffset.x, y: DirectionDetailMetrics.recoveryLightOffset.y)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card, style: .circular))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var driverRows: some View {
        if let drivers = data.drivers {
            if !drivers.isEmpty {
                DirectionDetailCard(height: DirectionDetailMetrics.baselineHeader + CGFloat(drivers.count) * DirectionDetailMetrics.baselineRow) {
                    DirectionDetailHeading("recovery_usual_range")
                        .frame(minHeight: DirectionDetailMetrics.baselineHeader, alignment: .top)
                    ForEach(drivers.indices, id: \.self) { index in
                        DirectionRecoveryDriverRow(driver: drivers[index])
                            .overlay(alignment: .bottom) {
                                if index < drivers.count - 1 { DirectionColor.hairline.frame(height: DirectionStroke.hairline) }
                            }
                    }
                }
            }
        } else {
            baselineRows
        }
    }

    private var baselineRows: some View {
        DirectionDetailCard(height: DirectionDetailMetrics.baselineHeader + 2 * DirectionDetailMetrics.baselineRow) {
            DirectionDetailHeading("live_baseline_comparison")
                .frame(minHeight: DirectionDetailMetrics.baselineHeader, alignment: .top)
            driver("hrv", value: data.hrv, delta: data.hrvDelta, unit: UnitDuration.milliseconds.symbol, metric: data.hrvMetric)
                .overlay(alignment: .bottom) { DirectionColor.hairline.frame(height: DirectionStroke.hairline) }
            driver("resting_hr", value: data.restingHeartRate, delta: data.restingDelta,
                   unit: format.text("unit_bpm", locale: locale))
        }
    }

    private func driver(_ title: LocalizedStringKey, value: Int?, delta: Int?, unit: String, metric: String? = nil) -> some View {
        let reading = value.map { [format.integer($0, locale: locale), unit, metric].compactMap { $0 }.joined(separator: " ") }
        let comparison = delta.map { format.text("live_baseline_delta", locale: locale, format.signed($0, locale: locale) + " " + unit) }
        return HStack {
            Text(title, tableName: "Direction").directionText(.labelMedium)
            Spacer()
            VStack(alignment: .trailing, spacing: DirectionSurfaceMetrics.lineGap) {
                DirectionMeasurementText(value: reading, numericValue: value.map(Double.init)).directionText(.labelStrong)
                if let comparison { Text(String(comparison)).directionText(.caption) }
                if value != nil, delta == nil { Text("live_no_baseline", tableName: "Direction").directionText(.caption) }
            }
        }
        .frame(minHeight: DirectionDetailMetrics.baselineRow)
        .accessibilityElement(children: .combine)
    }
}

struct DirectionNoNightRecovery: View {
    let input: DirectionNoNightDay

    var body: some View {
        if input.estimate != nil {
            DirectionTodayNoNightRecovery(input: input, minimumHeight: DirectionDetailMetrics.scoreHeight)
        } else {
            DirectionDetailCard(height: DirectionDetailMetrics.scoreHeight) {
                Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
                Text("no_night_data", tableName: "Direction").directionText(.cardTitle)
                    .padding(.top, DirectionSpacing.cardGap)
                Text(input.offersCheckIn ? "no_night_instruction" : "no_night_wear_device", tableName: "Direction")
                    .directionText(.label)
                    .foregroundStyle(DirectionColor.muted)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

#if DEBUG
#Preview("Recovery without a night") {
    DirectionNoNightRecovery(input: .init(checkIn: .unavailable, estimate: nil)).directionPresented()
}

#Preview {
    DirectionRecoveryDetail(data: DirectionDeviceFixtures.device.recoveryData).directionPresented()
}

#Preview("Recovery · Usual ranges") {
    DirectionRecoveryDetail(data: DirectionPackageRFixtures.recovery(withDrivers: true, locale: .current)).directionPresented()
}
#endif
