#if DEBUG
import SwiftUI

struct DirectionTrainLoad: View {
    @Environment(\.locale) private var locale
    private var fixture: DirectionLoadFixture { DirectionLoadFixture(locale: locale) }
    private let format = DirectionDetailFormat.self
    private let metrics = DirectionDetailMetrics.self

    var body: some View {
        DirectionDetailPage(fixture.trainLabel, section: fixture.trainingLoadLabel, calendarBack: true, trailing: .more) {
            DirectionDetailPair {
                dial(fixture.cardio)
                dial(fixture.muscular).directionRoute(.muscleGroups, id: "direction.load.muscular")
            }
            section(fixture.cardioLabel) {
                DirectionDetailPair {
                    DirectionMetricTile(fixture.activeTimeTile)
                    DirectionMetricTile(fixture.activeEnergyTile)
                }
                DirectionDetailPair {
                    DirectionMetricTile(fixture.vo2MaxTile)
                    DirectionMetricTile(fixture.hrRecoveryTile)
                }
            }
            section(fixture.strengthLabel) {
                DirectionDetailPair {
                    DirectionMetricTile(fixture.totalSetsTile)
                    DirectionMetricTile(fixture.volumeTile)
                }
            }
            freshness.directionRoute(.muscleGroups, id: "direction.load.freshness")
        }
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                Spacer()
                Text(fixture.editLabel, tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
                    .padding(.leading, DirectionSurfaceMetrics.tileGap)
                    .frame(minWidth: DirectionHeight.hitArea, minHeight: DirectionHeight.hitArea, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .padding(.horizontal, DirectionTodayMetrics.titleInset)
            .padding(.top, -DirectionTodayMetrics.scoreOutset)
            .padding(.bottom, -DirectionTodayMetrics.scoreOutset)
            VStack(spacing: metrics.sectionGap) { content() }
        }
    }

    private func dial(_ data: DirectionLoadFixture.DirectionDial) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(data.title, tableName: "Direction").directionText(.labelStrong)
                        Spacer()
                        DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
                    }
                    DirectionDetailState(format.text(data.state), tint: data.tint, style: .cardTitle)
                }.frame(minHeight: metrics.loadTop - metrics.cardTop, alignment: .top)
                VStack(spacing: 0) {
                    DirectionLoadDial(data.title, value: data.value.formatted(), position: data.position, domain: 0...1,
                                      optimal: data.band, tint: data.tint, compact: true)
                    Text(String(format.text(fixture.optimalLoadRangeFormat, data.optimal.lowerBound.formatted(), data.optimal.upperBound.formatted())))
                        .directionText(.small).foregroundStyle(DirectionColor.muted)
                        .padding(.top, metrics.loadCaptionTop - metrics.loadDiameter)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding).padding(.top, metrics.cardTop)
            .frame(minHeight: metrics.loadHeight, alignment: .top)
        }
    }

    private var freshness: some View {
        DirectionDetailCard(height: metrics.freshnessHeight) {
            HStack {
                Text(fixture.muscleFreshnessLabel, tableName: "Direction").directionText(.cardTitle)
                Spacer()
                DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
            }.padding(.bottom, DirectionSurfaceMetrics.tileGap)
            Grid(horizontalSpacing: metrics.cardInset, verticalSpacing: 0) {
                ForEach([0, 2], id: \.self) { first in
                    GridRow {
                        ForEach(first..<(first + 2), id: \.self) { index in
                            let row = fixture.freshness[index]
                            let value = row.percent.formatted() + " " + NumberFormatter().percentSymbol
                            VStack(spacing: 0) {
                                // 133:1063 / 133:1068: the percentages are Inter Regular 11 (Direction/Small).
                                DirectionDetailHeading(row.title, note: value, style: .labelMedium, noteStyle: .small)
                                DirectionRulerGauge(row.title, value: value, fraction: CGFloat(row.percent) / 100, tint: row.tint, indicator: .fill)
                            }
                            .frame(minHeight: metrics.freshnessRow, alignment: .top)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    DirectionTrainLoad().directionPresented(typeface: .inter)
}
#endif
