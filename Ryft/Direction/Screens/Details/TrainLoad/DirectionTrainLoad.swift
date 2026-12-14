import SwiftUI

struct DirectionTrainLoad: View {
    @Environment(\.locale) private var locale
    private let data: DirectionLoadData
    private let format = DirectionDetailFormat.self
    private let metrics = DirectionDetailMetrics.self

    init(data: DirectionLoadData) { self.data = data }

    var body: some View {
        DirectionDetailPage("train", section: "training_load", calendarBack: true, trailing: .more) {
            DirectionDetailPair {
                dial(data.cardio)
                dial(data.muscular).directionRoute(.muscleGroups, id: "direction.load.muscular")
            }
            section("cardio") {
                DirectionDetailPair {
                    DirectionMetricTile(activeTimeTile)
                    DirectionMetricTile(activeEnergyTile)
                }
                DirectionDetailPair {
                    DirectionMetricTile(vo2MaxTile)
                    DirectionMetricTile(hrRecoveryTile)
                }
            }
            section("strength") {
                DirectionDetailPair {
                    DirectionMetricTile(totalSetsTile)
                    DirectionMetricTile(volumeTile)
                }
            }
            freshness.directionRoute(.muscleGroups, id: "direction.load.freshness")
        }
    }

    private var activeTimeTile: DirectionDetailMetric {
        .init(title: "active_time", icon: .clock, value: data.activeTime.formatted(.time(pattern: .hourMinute)),
              unit: format.text("unit_h"), delta: format.percentChange(data.timeDelta, locale: locale), state: .recovery)
    }

    private var activeEnergyTile: DirectionDetailMetric {
        .init(title: "active_energy", icon: .flame, value: format.integer(data.activeEnergy, locale: locale),
              unit: format.text("unit_kcal"), delta: format.percentChange(data.energyDelta, locale: locale), state: .recovery)
    }

    private var vo2MaxTile: DirectionDetailMetric {
        .init(title: "vo2_max", icon: .wind, value: data.vo2.formatted(), unit: format.text("oxygen_uptake_unit"), delta: "", state: nil)
    }

    private var hrRecoveryTile: DirectionDetailMetric {
        .init(title: "hr_recovery", icon: .heart, value: data.hrRecovery.formatted(), unit: format.text("unit_bpm"),
              delta: format.signed(data.hrDelta, locale: locale), state: .recovery)
    }

    private var totalSetsTile: DirectionDetailMetric {
        .init(title: "total_sets", icon: .dumbbell, value: data.sets.formatted(), unit: "",
              delta: format.text("day_count", data.comparisonDays), state: nil)
    }

    private var volumeTile: DirectionDetailMetric {
        .init(title: "volume", icon: .chart, value: format.integer(data.volume, locale: locale), unit: UnitMass.kilograms.symbol,
              delta: format.percentChange(data.volumeDelta, locale: locale), state: .recovery)
    }

    private func section(_ title: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title, tableName: "Direction").directionText(.titleSection).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("edit", tableName: "Direction").directionText(.label).foregroundStyle(DirectionColor.muted)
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

    private func dial(_ dial: DirectionLoadDialData) -> some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(dial.title, tableName: "Direction").directionText(.labelStrong)
                        Spacer()
                        DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
                    }
                    DirectionDetailState(format.text(dial.state), tint: dial.tint, style: .cardTitle)
                }.frame(minHeight: metrics.loadTop - metrics.cardTop, alignment: .top)
                VStack(spacing: 0) {
                    DirectionLoadDial(dial.title, value: dial.value.formatted(), position: dial.position, domain: 0...1,
                                      optimal: dial.band, tint: dial.tint, compact: true)
                    Text(String(format.text("optimal_load_range", dial.optimal.lowerBound.formatted(), dial.optimal.upperBound.formatted())))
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
                Text("muscle_freshness", tableName: "Direction").directionText(.cardTitle)
                Spacer()
                DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
            }.padding(.bottom, DirectionSurfaceMetrics.tileGap)
            Grid(horizontalSpacing: metrics.cardInset, verticalSpacing: 0) {
                ForEach([0, 2], id: \.self) { first in
                    GridRow {
                        ForEach(first..<(first + 2), id: \.self) { index in
                            let row = data.freshness[index]
                            let value = row.percent.formatted() + " " + NumberFormatter().percentSymbol
                            VStack(spacing: 0) {
                                // 133:1063 / 133:1068: the percentages are Direction/Small.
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

#if DEBUG
#Preview {
    DirectionTrainLoad(data: DirectionDeviceFixtures.device.loadData).directionPresented()
}
#endif
