import SwiftUI

struct DirectionSleepDetail: View {
    private let data: DirectionSleepDetailData
    private let format = DirectionDetailFormat.self
    private var night: DirectionNightData { data.night }
    @Environment(\.locale) private var locale

    init(data: DirectionSleepDetailData) { self.data = data }

    var body: some View {
        DirectionDetailPage("sleep", date: format.text("last_night_date", format.dayLabel(data.day, locale: locale))) {
            DirectionBannerRow(format.text("bed_by_time", format.clock(night.bedBy)),
                               subtitle: format.text("recommended_for_wake_time", format.clock(night.ticks[2])),
                               icon: .moon, tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {}
            DirectionTodaySleep(night: night, detail: true)
            stages
            VStack(spacing: DirectionDetailMetrics.sectionGap) {
                DirectionDetailPair {
                    DirectionMetricTile(efficiencyTile)
                    DirectionMetricTile(hrvTile)
                }
                DirectionDetailPair {
                    DirectionMetricTile(.respiration(data.respiratoryRate, status: data.respiratoryStatus, locale: locale))
                    DirectionMetricTile(sleepDebtTile)
                }
            }
        }
    }

    private var totalLabel: String {
        let minutes = Int(night.duration.components.seconds / 60)
        let duration = format.text("stage_total_duration", (minutes / 60).formatted(), (minutes % 60).formatted())
        return format.text("duration_total", duration)
    }

    private var efficiencyTile: DirectionDetailMetric {
        .init(title: "efficiency", icon: .gauge, value: data.efficiency.formatted(), unit: NumberFormatter().percentSymbol,
              delta: comparison(format.percentChange(data.efficiencyChange, locale: locale)), state: .recovery)
    }

    private var hrvTile: DirectionDetailMetric {
        .init(title: "hrv", icon: .pulse, value: data.hrv.formatted(), unit: UnitDuration.milliseconds.symbol,
              delta: comparison(format.percentChange(data.hrvDelta, locale: locale)), state: .recovery)
    }

    private var sleepDebtTile: DirectionDetailMetric {
        .init(title: "sleep_debt", icon: .clock, value: format.duration(minutes: data.debtMinutes, locale: locale, includeZeroHours: true), unit: "",
              delta: comparison("−" + format.duration(minutes: abs(data.debtChange), locale: locale)), state: .recovery)
    }

    private func comparison(_ change: String) -> String {
        format.text("delta_vs_days", change, data.comparisonDays.formatted())
    }

    private var stages: some View {
        DirectionDetailCard(height: DirectionDetailMetrics.scoreHeight) {
            DirectionDetailHeading("stages", note: totalLabel)
                .frame(minHeight: DirectionDetailMetrics.stagesHeader, alignment: .top)
            ForEach(data.stages.indices, id: \.self) { index in
                let row = data.stages[index]
                DirectionStageRow(row.stage.label, duration: format.duration(minutes: row.minutes, locale: locale),
                                  percentage: format.percent(row.percent, locale: locale),
                                  fraction: row.bar, tint: row.stage.color,
                                  trackDrop: DirectionDetailMetrics.stageTrackDrop, trailingPercentColumn: DirectionDetailMetrics.stagePercentColumn,
                                  percentOutset: DirectionDetailMetrics.stagePercentOutset)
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
