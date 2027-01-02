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

    @Environment(\.dynamicTypeSize) private var type
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused }

    var body: some View {
        let date = dayCaption ?? format.text("today_date", locale: locale, format.dayLabel(data.day, locale: locale, calendar: calendar))
        DirectionDetailPage("recovery", info: "score_recovery_info", refresh: .recovery) {
            if let readStatus { readStatus }
            Group {
                if let noNight { DirectionNoNightRecovery(input: noNight) } else { score(date) }
            }.accessibilityIdentifier("direction.detail.recoveryDetail")
            if let title = data.briefingTitle, noNight == nil, data.scoreState == nil {
                briefing(title)
            }
            if noNight == nil {
                readings.directionDetailGroup(0)
                DirectionScoreWeek(data: data.scores, day: data.day, calendar: calendar, strain: false)
                    .directionDetailGroup(1)
                if let title = data.briefingTitle, data.scoreState != nil { briefing(title) }
            }
            driverRows
                .directionWeekFade(active: revealed || backdrop || route != .recoveryDetail,
                                   animation: DirectionMotion.Week.followUp)
        }
        .onAppear { revealed = true }
    }

    private func briefing(_ title: String) -> some View {
        let date = format.dayLabel(data.day, locale: locale, calendar: calendar)
        let subtitle = [date, data.briefingSubtitle].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        return DirectionBannerRow(title, subtitle: subtitle, icon: .sun, tint: DirectionColor.carbon,
                                  tile: DirectionDetailMetrics.sunTile, showsChevron: false, action: nil)
    }

    private func score(_ date: String) -> some View {
        let status = DirectionScoreStatus.recovery(data.recovery, band: data.scoreState)
        let settled = revealed || motion.paused
        return VStack(spacing: DirectionSpacing.cardGap) {
            DirectionScoreHeader(date: date, status: status)
            if let amount = data.recovery, (0...100).contains(amount) {
                let arc = gauge(amount, tint: status?.tint ?? DirectionColor.scoreSecondary)
                    .aspectRatio(230.0 / 117, contentMode: .fit)
                    .frame(maxWidth: 228)
                    .scaleEffect(settled ? 1 : 0.955)
                    .opacity(settled ? 1 : 0.8)
                    .animation(reduceMotion ? nil : DirectionMotion.detailSettle, value: revealed)
                    .accessibilityHidden(true)
                let value = HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(String(format.integer(amount, locale: locale))).directionText(.scoreXL).monospacedDigit()
                    Text(String(NumberFormatter().percentSymbol)).directionText(.titleSection)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(format.percent(amount, locale: locale))))
                if type > .large {
                    arc
                    value
                } else {
                    arc.overlay(alignment: .bottom) { value }
                }
                if let delta = data.change {
                    let key = abs(delta) == 1 ? "score_change_one" : "score_change"
                    let comparison = delta == 0 ? format.text("score_unchanged", locale: locale)
                        : format.text(key, locale: locale, format.signed(delta, locale: locale))
                    Text(String(comparison)).directionText(.captionMedium).foregroundStyle(DirectionColor.scoreSecondary)
                }
            } else {
                Text("live_not_available", tableName: "Direction").directionText(.cardTitle)
            }
        }
        .padding(DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: 206)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .accessibilityElement(children: .combine)
    }

    private func gauge(_ amount: Int, tint: Color) -> some View {
        Canvas { context, size in
            let lit = Int((51 * Double(amount) / 100).rounded())
            let scale = size.width / 230
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: 115, y: 115)
            for i in 0...50 {
                var layer = context
                layer.rotate(by: .degrees(Double(i) * 3.6 - 90))
                var path = Path()
                path.move(to: CGPoint(x: 0, y: -110))
                path.addLine(to: CGPoint(x: 0, y: i.isMultiple(of: 5) ? -92 : -97))
                layer.stroke(path, with: .color(i < lit ? tint : DirectionColor.scoreTrack), style: StrokeStyle(lineWidth: 3.7, lineCap: .round))
            }
        }
    }

    private var readings: some View {
        let week = data.scores.week
        let sleep = data.scores.night
        let minutes = sleep?.duration.map { format.activityDuration($0, locale: locale) }
        let estimate = sleep?.estimated == true ? format.text("estimated", locale: locale) : nil
        let sleepNote = [minutes, estimate].compactMap { $0 }.joined(separator: " · ")
        let sleepValue = sleep?.coverage.map { format.percent($0, locale: locale) }
        return VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            Text("score_body", tableName: "Direction").directionText(.button).accessibilityAddTraits(.isHeader)
                .padding(.leading, DirectionSurfaceMetrics.unitGap)
            DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
                VStack(spacing: 0) {
                    metric("hrv", icon: .pulse, value: data.hrv, delta: data.hrvDelta,
                           unit: UnitDuration.milliseconds.symbol, series: week.map(\.hrv), context: data.hrvContext)
                        .directionRoute(.focusDetail(.hrv), id: "direction.recovery.hrv")
                    Divider()
                    metric("resting_hr", icon: .heart, value: data.restingHeartRate, delta: data.restingDelta,
                           unit: format.text("unit_bpm", locale: locale), series: week.map(\.pulse), carried: data.pulseCarried)
                        .directionRoute(.focusDetail(.rhr), id: "direction.recovery.rhr")
                    Divider()
                    DirectionScoreRow(icon: .moon, title: format.text(sleepValue == nil ? "sleep" : "sleep_need_covered", locale: locale),
                                      note: sleepNote.isEmpty ? nil : sleepNote,
                                      value: sleepValue ?? (minutes == nil ? missing : nil), link: true)
                        .directionRoute(.sleepDetail, id: "direction.recovery.sleep")
                    Divider()
                    let rate = data.respiratoryRate.map { format.breathingRate($0, locale: locale) }
                    DirectionScoreRow(icon: .wind, title: format.text("resp_rate", locale: locale),
                                      note: data.respiratoryStable ? format.text("usual_range_within", locale: locale) : nil,
                                      value: rate ?? missing)
                }
                .padding(.horizontal, DirectionSpacing.cardPadding)
            }
        }
    }

    private var missing: String { format.text("score_no_day", locale: locale) }

    private func metric(_ key: String, icon: DirectionIcon, value: Int?, delta: Int?, unit: String, series: [Double?],
                        context: String? = nil, carried: Bool = false) -> some View {
        let reading = value.map { format.integer($0, locale: locale) + " " + unit }
        let change = delta.map { format.text("live_baseline_delta", locale: locale, format.signed($0, locale: locale) + " " + unit) }
        let notes = [context, change].compactMap { $0 }.joined(separator: " · ")
        let note = carried ? format.text("health_week_carried", locale: locale) : (notes.isEmpty ? nil : notes)
        return DirectionScoreRow(icon: icon, title: format.text(key, locale: locale), note: note,
                                 value: reading ?? (context == nil ? missing : nil), series: series, link: true)
    }

    private func comparisonHeading(_ key: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
            DirectionDetailHeading(key)
            Text(String(format.dayLabel(data.day, locale: locale, calendar: calendar)))
                .directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
                .accessibilityIdentifier("direction.recovery.comparisonDate")
        }
        .frame(minHeight: DirectionDetailMetrics.baselineHeader, alignment: .top)
    }

    @ViewBuilder private var driverRows: some View {
        if let drivers = data.drivers {
            if !drivers.isEmpty {
                DirectionDetailCard(height: DirectionDetailMetrics.baselineHeader + CGFloat(drivers.count) * DirectionDetailMetrics.baselineRow) {
                    comparisonHeading("recovery_usual_range")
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
            comparisonHeading("live_baseline_comparison")
            driver("hrv", value: data.hrv, delta: data.hrvDelta, unit: UnitDuration.milliseconds.symbol, metric: data.hrvMetric)
                .overlay(alignment: .bottom) { DirectionColor.hairline.frame(height: DirectionStroke.hairline) }
            driver("resting_hr", value: data.pulseCarried ? nil : data.restingHeartRate, delta: data.restingDelta,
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
