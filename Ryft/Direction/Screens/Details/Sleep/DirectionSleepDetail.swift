import SwiftUI

struct DirectionSleepDetail: View {
    private let data: DirectionSleepDetailData
    private let format = DirectionDetailFormat.self
    private var night: DirectionNightData { data.night }
    @Environment(\.directionDetailExpanded) private var expansion
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    @Environment(\.directionOpen) private var open
    private let calendar: Calendar
    private let readStatus: DirectionReadStatus?
    private let dayCaption: String?

    init(data: DirectionSleepDetailData, calendar: Calendar = DirectionDetailFormat.utcCalendar, readStatus: DirectionReadStatus? = nil,
         dayCaption: String? = nil) {
        self.data = data
        self.calendar = calendar
        self.readStatus = readStatus
        self.dayCaption = dayCaption
    }

    var body: some View {
        ScrollViewReader { scroll in page(scroll) }
    }

    private func page(_ scroll: ScrollViewProxy) -> some View {
        DirectionDetailPage("sleep", info: "detail_night_info", refresh: .sleep) {
            if let readStatus { readStatus }
            DirectionSleepOverview(night: night, dateLabel: dayCaption ?? format.dayLabel(data.day, locale: locale, calendar: calendar),
                                   awakeMinutes: night.awakeMinutes ?? data.stages.first(where: { $0.stage == .awake })?.minutes)
            if let sourceLine {
                Text(String(sourceLine)).directionText(.captionStrong)
                    .accessibilityIdentifier("direction.sleep.source")
            }
            if data.provisional {
                Text("sleep_provisional", tableName: "Direction").directionText(.bodyM)
                    .accessibilityIdentifier("direction.sleep.provisional")
            }
            if !data.stages.isEmpty || !night.stages.isEmpty {
                DirectionSleepPhases(data: data).id(data.day).directionDetailGroup(0)
            }
            DirectionDetailPair {
                summary(efficiencyTile, name: "detail_night_efficiency")
                summary(sleepDebtTile, name: "sleep_debt_before", period: Self.debtPeriod(day: data.day, calendar: calendar, locale: locale))
            }.directionDetailGroup(1)
            if night.bedBy != nil || data.hrv != nil { links.directionDetailGroup(2) }
            if night.score != nil || night.coverage != nil || night.need != nil || data.debtMinutes != nil {
                DirectionDisclosure("sleep_explained", identifier: "direction.sleep.explain", scroll: scroll) {
                    explanation
                }
                .id(data.day.timeIntervalSince1970)
            }
            if data.hrv != nil || data.respiratoryRate != nil || data.oxygenPercent != nil {
                DirectionDisclosure(data.oxygenPercent == nil ? "sleep_biometrics" : "sleep_night_readings",
                                    identifier: "direction.sleep.biometrics", scroll: scroll, isExpanded: expansion) {
                    if data.hrv != nil || data.respiratoryRate != nil {
                        DirectionDetailPair {
                            DirectionMetricTile(hrvTile)
                            DirectionMetricTile(.respiration(data.respiratoryRate, locale: locale))
                        }
                    }
                    if let oxygen = data.oxygenPercent {
                        DirectionMetricTile("health_week_oxygen", icon: .drop, value: format.percent(oxygen, locale: locale),
                                            unit: "", delta: "", state: nil, numericValue: Double(oxygen))
                            .accessibilityIdentifier("direction.sleep.oxygen")
                    }
                }
                .id(data.day)
            } else {
                DirectionDetailHeading("sleep_biometrics", note: format.text("live_not_available", locale: locale), style: .label)
            }
        }
    }

    private var sourceLine: String? {
        let route = data.directSleep.map { format.text($0 ? "live_direct_source" : "via_apple_health", locale: locale) }
        let parts = [data.sleepSource, route].compactMap { $0 }.filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        return format.text("sleep_record_source", locale: locale, parts.joined(separator: " · "))
    }

    private var explanation: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                if let need = night.need {
                    term("sleep_need", need.minutes, total: true)
                    if let parts = need.parts {
                        term("sleep_base_term", parts.base)
                        term("sleep_strain_term", parts.strain, sign: "+")
                        term("sleep_debt_term", parts.debt, sign: "+")
                        term("sleep_nap_term", parts.napCredit, sign: "−")
                    }
                }
                if data.debtMinutes != nil {
                    Text("sleep_debt_window", tableName: "Direction").directionText(.bodyM)
                }
                if let coverage = night.coverage {
                    let value = format.percent(coverage, locale: locale)
                    Text(String(format.text("sleep_coverage_value", locale: locale, value))).directionText(.bodyMStrong)
                    Text("sleep_coverage_info", tableName: "Direction").directionText(.bodyM)
                }
                if night.score != nil {
                    Text("sleep_quality_title", tableName: "Direction").directionText(.bodyMStrong)
                    Text("sleep_factors", tableName: "Direction").directionText(.bodyM)
                    Text("sleep_efficiency_info", tableName: "Direction").directionText(.bodyM)
                    Text(data.stages.isEmpty ? "sleep_no_stages_info" : "sleep_rest_info", tableName: "Direction")
                        .directionText(.bodyM)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DirectionSpacing.cardPadding)
        }
    }

    private func term(_ title: LocalizedStringKey, _ minutes: Int, sign: String = "", total: Bool = false) -> some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text(title, tableName: "Direction").directionText(total ? .cardTitle : .bodyM)
            if !stacked { Spacer(minLength: DirectionSpacing.cardGap) }
            let prefix = minutes == 0 ? "" : sign
            Text(String(prefix + format.duration(minutes: minutes, locale: locale)))
                .directionText(total ? .cardTitle : .bodyMStrong).fixedSize(horizontal: !stacked, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var links: some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(spacing: 0) {
                if let bed = night.bedBy {
                    let wake = night.wakeGoal.map { format.text("detail_night_wake", locale: locale, format.clock($0)) }
                    DirectionSettingsRow.detailLink("detail_night_next", icon: .bed, subtitle: wake, formattedValue: format.clock(bed),
                                                    size: typeSize) { open(.bedtime) }
                        .accessibilityIdentifier("direction.sleep.bedtime")
                }
                if let hrv = data.hrv {
                    if night.bedBy != nil { Divider().padding(.horizontal, DirectionSpacing.controlPadding) }
                    let subtitle = [format.text("detail_night_last", locale: locale), data.hrvMetric].compactMap { $0 }.joined(separator: " · ")
                    let value = format.integer(hrv, locale: locale) + " " + UnitDuration.milliseconds.symbol
                    DirectionSettingsRow.detailLink("hrv", icon: .pulse, subtitle: subtitle, formattedValue: value,
                                                    size: typeSize) { open(.focusDetail(.hrv)) }
                        .accessibilityLabel(Text(String([subtitle, format.text("hrv", locale: locale), value].joined(separator: ", "))))
                        .accessibilityIdentifier("direction.sleep.hrv")
                }
            }
        }
    }

    static func debtPeriod(day: Date, calendar: Calendar, locale: Locale) -> String? {
        guard let first = calendar.date(byAdding: .day, value: -7, to: day),
              let last = calendar.date(byAdding: .day, value: -1, to: day) else { return nil }
        let formatter = DateIntervalFormatter()
        formatter.locale = DirectionDetailFormat.dateLocale(locale)
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateTemplate = "MMMd"
        return formatter.string(from: first, to: last)
    }

    private func summary(_ metric: DirectionDetailMetric, name: LocalizedStringKey, period: String? = nil) -> some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                Text(name, tableName: "Direction").directionText(.bodyMMedium)
                    .accessibilityLabel(Text(metric.title, tableName: "Direction"))
                if let period {
                    Text(String(period)).directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
                }
                Text(String(metric.value + (metric.unit.isEmpty ? "" : " " + metric.unit)))
                    .directionText(.titleLarge).monospacedDigit()
                if !metric.delta.isEmpty {
                    Text(String(metric.delta)).directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(DirectionSpacing.cardPadding)
            .frame(minHeight: 98, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }

    private var efficiencyTile: DirectionDetailMetric {
        .init(title: "efficiency", icon: .gauge, value: integer(data.efficiency), unit: data.efficiency == nil ? "" : NumberFormatter().percentSymbol,
              delta: comparison(data.efficiencyChange.map { format.percentChange($0, locale: locale) }), state: .recovery,
              numericValue: data.efficiency.map(Double.init))
    }

    private var hrvTile: DirectionDetailMetric {
        let unit = [UnitDuration.milliseconds.symbol, data.hrvMetric].compactMap { $0 }.joined(separator: " ")
        return .init(title: "hrv", icon: .pulse, value: integer(data.hrv), unit: data.hrv == nil ? "" : unit,
                     delta: comparison(data.hrvDelta.map { format.percentChange($0, locale: locale) }), state: .recovery,
                     numericValue: data.hrv.map(Double.init))
    }

    private var sleepDebtTile: DirectionDetailMetric {
        let debt = data.debtMinutes.map { format.activityDuration(.seconds(Double($0) * 60), locale: locale) }
        let change = data.debtChange.map { ($0 < 0 ? "−" : "+") + format.duration(minutes: abs($0), locale: locale) }
        let delta = change.map { format.text("sleep_debt_change", locale: locale, $0, format.integer(data.comparisonDays, locale: locale)) }
        return .init(title: "sleep_debt_before", icon: .clock, value: debt ?? "—", unit: "", delta: delta ?? "", state: .recovery,
                     numericValue: data.debtMinutes.map(Double.init))
    }

    private func integer(_ value: Int?) -> String {
        value.map { format.integer($0, locale: locale) } ?? "—"
    }

    private func comparison(_ change: String?) -> String {
        change.map { format.text("delta_vs_days", locale: locale, $0, format.integer(data.comparisonDays, locale: locale)) } ?? ""
    }
}

#if DEBUG
#Preview {
    DirectionSleepDetail(data: DirectionDeviceFixtures.device.sleepData).directionPresented()
}

#Preview("Overnight readings") {
    let night = DirectionNightData(score: 83, duration: .seconds(425 * 60), bedBy: nil, ticks: [], stages: [])
    DirectionSleepDetail(data: .init(day: DirectionDeviceFixtures.device.day, night: night, stages: [], efficiency: nil,
                                     efficiencyChange: nil, hrv: 55, hrvDelta: nil, hrvMetric: "RMSSD", respiratoryRate: 14.2,
                                     debtMinutes: nil, debtChange: nil, comparisonDays: 7, oxygenPercent: 97,
                                     sleepSource: "Garmin", directSleep: true, provisional: true))
        .environment(\.directionDetailExpanded, .constant(true))
        .directionPresented()
}

#Preview("Estimated duration") {
    let night = DirectionNightData(score: nil, duration: .seconds(425 * 60), bedBy: nil, ticks: [], stages: [], estimated: true, coverage: 81)
    DirectionSleepDetail(data: .init(day: DirectionDeviceFixtures.device.day, night: night, stages: [], efficiency: nil,
                                     efficiencyChange: nil, hrv: nil, hrvDelta: nil, respiratoryRate: nil, debtMinutes: nil,
                                     debtChange: nil, comparisonDays: 7)).directionPresented()
}

#Preview("No night") {
    let night = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
    DirectionSleepDetail(data: .init(day: DirectionDeviceFixtures.device.day, night: night, stages: [], efficiency: nil,
                                     efficiencyChange: nil, hrv: nil, hrvDelta: nil, respiratoryRate: nil, debtMinutes: nil,
                                     debtChange: nil, comparisonDays: 7)).directionPresented()
}
#endif
