#if DEBUG
import SwiftUI

struct DirectionRecoveryDetail: View {
    private var fixture: DirectionRecoveryFixture { DirectionRecoveryFixture(locale: locale) }
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionDetailPage(fixture.recoveryLabel, date: format.text(fixture.todayFormat, fixture.device.dateLabel(locale: locale))) {
            DirectionBannerRow(fixture.briefingTitle, subtitle: fixture.briefingSubtitle,
                               icon: .sun, tint: DirectionColor.carbon, tile: DirectionDetailMetrics.sunTile, showsChevron: false) {}
            score
            drivers
            DirectionDetailPair {
                DirectionMetricTile(fixture.respiration)
                DirectionMetricTile(fixture.skinTempTile)
            }
        }
    }

    private var score: some View {
        let size = DirectionDetailMetrics.recoveryPlot
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(fixture.recoveryLabel, tableName: "Direction").directionText(.bodyMStrong)
                Spacer()
                Text(String(fixture.scoreState)).directionText(.microMedium)
                    .padding(.horizontal, DirectionSurfaceMetrics.iconGap).padding(.vertical, DirectionSurfaceMetrics.lineGap)
                    .background(DirectionColor.pure.opacity(DirectionTodayMetrics.chipOpacity), in: Capsule())
            }
            .frame(minHeight: DirectionDetailMetrics.recoveryHeaderSlot, alignment: .top)
            DirectionDetailPair {
                VStack(alignment: .leading, spacing: 0) {
                    DirectionTodayScore(value: fixture.device.recovery, style: .scoreXL, numeralWidth: DirectionTodayMetrics.recoveryNumeralWidth,
                                        unitLift: DirectionDetailMetrics.recoveryUnitLift)
                        .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                        .frame(minHeight: DirectionDetailMetrics.recoveryNumberSlot, alignment: .topLeading)
                    Text(String(format.text(fixture.increaseFormat, fixture.increase))).directionText(.smallMedium)
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(String(format.text(fixture.periodFormat, fixture.days))).directionText(.micro)
                        .frame(minHeight: DirectionDetailMetrics.recoveryPeriodSlot, alignment: .topTrailing)
                    DirectionBars(fixture.recoveryLabel, fractions: fixture.bars.map { $0 / size.height }, activeCount: fixture.days,
                                  value: DirectionDeviceFixtures.percent(fixture.device.recovery, locale: locale), tint: DirectionDetailMetrics.recoveryBars,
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

    private var drivers: some View {
        let rows = fixture.drivers
        let width = DirectionDetailMetrics.movedGaugeWidth
        return DirectionDetailCard(height: DirectionDetailMetrics.movedHeight) {
            DirectionDetailHeading(fixture.whatMovedItLabel, note: fixture.rangeNote)
                .frame(minHeight: DirectionDetailMetrics.movedHeader, alignment: .top)
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                let gauge = DirectionRulerGauge(row.title, value: row.value, fraction: row.needle / width,
                                                band: (row.band.lowerBound / width)...(row.band.upperBound / width), tint: row.tint)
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

#Preview {
    DirectionRecoveryDetail().directionPresented(typeface: .inter)
}
#endif
