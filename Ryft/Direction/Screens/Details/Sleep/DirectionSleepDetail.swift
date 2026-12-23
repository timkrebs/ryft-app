import SwiftUI

struct DirectionSleepDetail: View {
    private let data: DirectionSleepDetailData
    private let format = DirectionDetailFormat.self
    private var night: DirectionNightData { data.night }
    @Environment(\.directionDetailExpanded) private var expansion
    @Environment(\.locale) private var locale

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
        DirectionDetailPage("sleep", date: dayCaption ?? format.text("last_night_date", format.dayLabel(data.day, locale: locale, calendar: calendar)),
                            refresh: .sleep) {
            if let readStatus { readStatus }
            if let bedBy = night.bedBy, let wake = night.wakeGoal {
                DirectionBannerRow(format.text("bed_by_time", format.clock(bedBy)),
                                   subtitle: format.text("recommended_for_wake_time", format.clock(wake)),
                                   icon: .moon, tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {}
            }
            DirectionTodaySleep(night: night, detail: true, dayCaption: dayCaption).accessibilityIdentifier("direction.detail.sleepDetail")
            stages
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

    private var totalLabel: String? {
        guard let measured = night.duration else { return nil }
        let minutes = Int(measured.components.seconds / 60)
        let duration = format.text("stage_total_duration", (minutes / 60).formatted(), (minutes % 60).formatted())
        return format.text("duration_total", duration)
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
        change.map { format.text("delta_vs_days", $0, data.comparisonDays.formatted()) } ?? ""
    }

    private var stages: some View {
        DirectionDetailCard(height: DirectionDetailMetrics.scoreHeight) {
            DirectionDetailHeading("stages", note: totalLabel)
                .frame(minHeight: DirectionDetailMetrics.stagesHeader, alignment: .top)
            if data.stages.isEmpty { DirectionMeasurementText(value: nil).directionText(.label) }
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
