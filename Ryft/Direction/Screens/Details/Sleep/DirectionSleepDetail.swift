#if DEBUG
import SwiftUI

struct DirectionSleepDetail: View {
    private var fixture: DirectionSleepFixture { DirectionSleepFixture(locale: locale) }
    private let format = DirectionDetailFormat.self
    private var device: DirectionDeviceFixtures { fixture.device }
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionDetailPage(fixture.sleepLabel, date: format.text(fixture.lastNightFormat, device.dateLabel(locale: locale))) {
            DirectionBannerRow(format.text(fixture.bedByFormat, device.clock(device.bedBy)),
                               subtitle: format.text(fixture.recommendedWakeFormat, device.clock(device.sleepTicks[2])),
                               icon: .moon, tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {}
            DirectionTodaySleep(fixture: device, detail: true)
            stages
            VStack(spacing: DirectionDetailMetrics.sectionGap) {
                DirectionDetailPair {
                    DirectionMetricTile(fixture.efficiencyTile)
                    DirectionMetricTile(fixture.hrvTile)
                }
                DirectionDetailPair {
                    DirectionMetricTile(DirectionRecoveryFixture(locale: locale).respiration)
                    DirectionMetricTile(fixture.sleepDebtTile)
                }
            }
        }
    }

    private var stages: some View {
        DirectionDetailCard(height: DirectionDetailMetrics.scoreHeight) {
            DirectionDetailHeading(fixture.stagesLabel, note: fixture.totalLabel)
                .frame(minHeight: DirectionDetailMetrics.stagesHeader, alignment: .top)
            ForEach(fixture.stages.indices, id: \.self) { index in
                let row = fixture.stages[index]
                DirectionStageRow(row.stage.label, duration: format.duration(minutes: row.minutes, locale: locale),
                                  percentage: DirectionDeviceFixtures.percent(row.percent, locale: locale),
                                  fraction: row.bar, tint: row.stage.color,
                                  trackDrop: DirectionDetailMetrics.stageTrackDrop, trailingPercentColumn: DirectionDetailMetrics.stagePercentColumn,
                                  percentOutset: DirectionDetailMetrics.stagePercentOutset)
                    .frame(minHeight: DirectionDetailMetrics.stageRow)
            }
        }
    }
}

#Preview {
    DirectionSleepDetail().directionPresented(typeface: .inter)
}
#endif
