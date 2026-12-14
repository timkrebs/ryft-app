import SwiftUI

struct DirectionRecoveryDetail: View {
    private let data: DirectionRecoveryData
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    init(data: DirectionRecoveryData) { self.data = data }

    /// 133:841: the four drivers on their gauges, with the values formatted in the page's locale.
    private struct Driver {
        let title: LocalizedStringKey
        let marks: DirectionGaugeMarks
        let tint: Color
        let value: String
    }

    private var drivers: [Driver] {
        [
            .init(title: "hrv", marks: data.hrvGauge, tint: DirectionColor.recovery,
                  value: data.hrv.formatted() + " " + UnitDuration.milliseconds.symbol),
            .init(title: "resting_hr", marks: data.restingGauge, tint: DirectionColor.recovery,
                  value: format.text("heart_rate_bpm", data.restingHeartRate.formatted())),
            .init(title: "sleep", marks: data.sleepGauge, tint: DirectionColor.sleep,
                  value: data.sleepScore.formatted() + " " + NumberFormatter().percentSymbol),
            .init(title: "strain_yesterday", marks: data.strainGauge, tint: DirectionColor.strain,
                  value: format.decimal(data.strainYesterday, locale: locale)),
        ]
    }

    var body: some View {
        DirectionDetailPage("recovery", date: format.text("today_date", format.dayLabel(data.day, locale: locale))) {
            DirectionBannerRow(data.briefingTitle, subtitle: data.briefingSubtitle,
                               icon: .sun, tint: DirectionColor.carbon, tile: DirectionDetailMetrics.sunTile, showsChevron: false) {}
            score
            driverRows
            DirectionDetailPair {
                DirectionMetricTile(.respiration(data.respiratoryRate, status: data.respiratoryStatus, locale: locale))
                DirectionMetricTile(.skinTemperature(data.skinTemperatureDelta, status: data.skinTemperatureStatus, locale: locale))
            }
        }
    }

    private var score: some View {
        let size = DirectionDetailMetrics.recoveryPlot
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("recovery", tableName: "Direction").directionText(.bodyMStrong)
                Spacer()
                Text(String(data.scoreState)).directionText(.microMedium)
                    .padding(.horizontal, DirectionSurfaceMetrics.iconGap).padding(.vertical, DirectionSurfaceMetrics.lineGap)
                    .background(DirectionColor.pure.opacity(DirectionTodayMetrics.chipOpacity), in: Capsule())
            }
            .frame(minHeight: DirectionDetailMetrics.recoveryHeaderSlot, alignment: .top)
            DirectionDetailPair {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionTodayScore(value: data.recovery, style: .scoreXL, numeralWidth: DirectionTodayMetrics.recoveryNumeralWidth,
                                        unitLift: DirectionDetailMetrics.recoveryUnitLift)
                        .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                        .frame(minHeight: DirectionDetailMetrics.recoveryNumberSlot, alignment: .topLeading)
                    Text(String(format.text("increase_from_yesterday", data.increase))).directionText(.smallMedium)
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(String(format.text("recent_day_count", data.days))).directionText(.micro)
                        .frame(minHeight: DirectionDetailMetrics.recoveryPeriodSlot, alignment: .topTrailing)
                    DirectionBars("recovery", fractions: data.bars.map { $0 / size.height }, activeCount: data.days,
                                  value: format.percent(data.recovery, locale: locale), tint: DirectionDetailMetrics.recoveryBars,
                                  size: size, barWidth: DirectionDetailMetrics.recoveryBarWidth)
                }.padding(.top, DirectionSurfaceMetrics.valueChevronGap)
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
    }

    private var driverRows: some View {
        let rows = drivers
        let width = DirectionDetailMetrics.movedGaugeWidth
        return DirectionDetailCard(height: DirectionDetailMetrics.movedHeight) {
            DirectionDetailHeading("what_moved_it", note: format.text("against_your_usual_range"))
                .frame(minHeight: DirectionDetailMetrics.movedHeader, alignment: .top)
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                let gauge = DirectionRulerGauge(row.title, value: row.value, fraction: row.marks.needle / width,
                                                band: (row.marks.band.lowerBound / width)...(row.marks.band.upperBound / width), tint: row.tint)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        Text(row.title, tableName: "Direction").directionText(.labelMedium).fixedSize()
                        Spacer(minLength: 0)
                        gauge
                            .frame(width: width)
                        Text(String(row.value)).directionText(.labelStrong).fixedSize()
                            .frame(minWidth: DirectionDetailMetrics.movedValueWidth, alignment: .trailing)
                    }
                    VStack {
                        DirectionDetailHeading(row.title, note: row.value, style: .labelMedium)
                        gauge
                    }
                }
                .frame(minHeight: DirectionDetailMetrics.movedRow)
                .overlay(alignment: .bottom) {
                    if index < rows.count - 1 { DirectionColor.hairline.frame(height: DirectionStroke.hairline) }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

#if DEBUG
#Preview {
    DirectionRecoveryDetail(data: DirectionDeviceFixtures.device.recoveryData).directionPresented()
}
#endif
