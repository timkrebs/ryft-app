import SwiftUI

struct DirectionSleepDetail: View {
    private let data: DirectionSleepDetailData
    private let format = DirectionDetailFormat.self
    private var night: DirectionNightData { data.night }
    @Environment(\.directionDetailExpanded) private var expansion
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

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
        DirectionDetailPage("sleep", date: dayCaption ?? format.text("last_night_date", locale: locale, format.dayLabel(data.day, locale: locale, calendar: calendar)),
                            refresh: .sleep) {
            if let readStatus { readStatus }
            if let bedBy = night.bedBy, let wake = night.wakeGoal {
                DirectionBannerRow(format.text("bed_by_time", locale: locale, format.clock(bedBy)),
                                   subtitle: format.text("recommended_for_wake_time", locale: locale, format.clock(wake)),
                                   icon: .moon, tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {}
            }
            DirectionTodaySleep(night: night, detail: true, dayCaption: dayCaption).accessibilityIdentifier("direction.detail.sleepDetail")
            if night.score != nil || night.coverage != nil || night.need != nil {
                DirectionDisclosure("sleep_explained", identifier: "direction.sleep.explain", scroll: scroll) {
                    explanation
                }
                .id(data.day.timeIntervalSince1970)
            }
            if !data.stages.isEmpty { stages }
            DirectionDetailPair {
                DirectionMetricTile(efficiencyTile)
                DirectionMetricTile(sleepDebtTile)
            }
            if data.hrv != nil || data.respiratoryRate != nil {
                DirectionDisclosure("sleep_biometrics", identifier: "direction.sleep.biometrics", scroll: scroll, isExpanded: expansion) {
                    DirectionDetailPair {
                        DirectionMetricTile(hrvTile)
                        DirectionMetricTile(.respiration(data.respiratoryRate, locale: locale))
                    }
                }
                .id(data.day)
            } else {
                DirectionDetailHeading("sleep_biometrics", note: format.text("live_not_available", locale: locale), style: .label)
            }
        }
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

    private var totalLabel: String? {
        guard let minutes = data.inBedMinutes, minutes > 0 else { return nil }
        return format.text("time_in_bed", locale: locale) + " · " + format.duration(minutes: minutes, locale: locale)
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
        let debt = data.debtMinutes.map { format.duration(minutes: $0, locale: locale, includeZeroHours: true) }
        let change = data.debtChange.map { ($0 < 0 ? "−" : "+") + format.duration(minutes: abs($0), locale: locale) }
        return .init(title: "sleep_debt", icon: .clock, value: debt ?? "—", unit: "", delta: comparison(change), state: .recovery,
                     numericValue: data.debtMinutes.map(Double.init))
    }

    private func integer(_ value: Int?) -> String {
        value.map { format.integer($0, locale: locale) } ?? "—"
    }

    private func comparison(_ change: String?) -> String {
        change.map { format.text("delta_vs_days", locale: locale, $0, format.integer(data.comparisonDays, locale: locale)) } ?? ""
    }

    private var stages: some View {
        DirectionDetailCard(height: DirectionDetailMetrics.scoreHeight) {
            DirectionDetailHeading("stages", note: totalLabel)
                .frame(minHeight: DirectionDetailMetrics.stagesHeader, alignment: .top)
            ForEach(data.stages.indices, id: \.self) { index in
                let row = data.stages[index]
                DirectionStageRow(row.stage.label, duration: format.duration(minutes: row.minutes, locale: locale),
                                  percentage: row.percent.map { format.percent($0, locale: locale) } ?? "—",
                                  fraction: row.bar, tint: row.stage.color,
                                  trackDrop: DirectionDetailMetrics.stageTrackDrop, trailingPercentColumn: DirectionDetailMetrics.stagePercentColumn,
                                  percentOutset: DirectionDetailMetrics.stagePercentOutset,
                                  minutes: row.minutes, percent: row.percent)
                    .frame(minHeight: DirectionDetailMetrics.stageRow)
            }
        }
    }
}

#if DEBUG
#Preview {
    DirectionSleepDetail(data: DirectionDeviceFixtures.device.sleepData).directionPresented()
}
#endif
