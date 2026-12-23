import SwiftUI

struct DirectionTrainLoad: View {
    @Environment(\.directionDetailExpanded) private var expansion
    @Environment(\.locale) private var locale
    private let data: DirectionLoadData
    private let format = DirectionDetailFormat.self
    private let metrics = DirectionDetailMetrics.self

    private let day: Date?

    init(data: DirectionLoadData, day: Date? = nil) {
        self.data = data
        self.day = day
    }

    var body: some View {
        ScrollViewReader { scroll in page(scroll) }
    }

    private func page(_ scroll: ScrollViewProxy) -> some View {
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
                if data.vo2 != nil || data.hrRecovery != nil {
                    DirectionDisclosure(data.vo2 == nil ? "hr_recovery" : "load_cardio_details",
                                        identifier: "direction.load.cardioDetails", scroll: scroll, isExpanded: expansion) {
                        DirectionDetailPair {
                            if data.vo2 != nil { DirectionMetricTile(vo2MaxTile) }
                            DirectionMetricTile(hrRecoveryTile)
                        }
                    }
                    .id(day)
                } else {
                    DirectionDetailHeading("hr_recovery", note: format.text("live_not_available", locale: locale), style: .label)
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

    private func delta(_ percent: Int?, coverage: String) -> String {
        percent.map { format.percentChange($0, locale: locale) } ?? coverage
    }

    private func integer(_ value: Int?) -> String {
        value.map { format.integer($0, locale: locale) } ?? "—"
    }

    private var activeTimeTile: DirectionDetailMetric {
        .init(title: "active_time", icon: .clock, value: data.activeTime?.formatted(.time(pattern: .hourMinute)) ?? "—",
              unit: data.activeTime == nil ? "" : format.text("unit_h"), delta: delta(data.timeDelta, coverage: data.timeCoverage),
              state: data.timeDelta == nil ? nil : .recovery)
    }

    private var activeEnergyTile: DirectionDetailMetric {
        .init(title: "active_energy", icon: .flame, value: integer(data.activeEnergy),
              unit: data.activeEnergy == nil ? "" : format.text("unit_kcal"), delta: delta(data.energyDelta, coverage: data.energyCoverage),
              state: data.energyDelta == nil ? nil : .recovery)
    }

    private var vo2MaxTile: DirectionDetailMetric {
        .init(title: "vo2_max", icon: .wind, value: data.vo2.map { format.decimal($0, locale: locale) } ?? "—",
              unit: format.text("oxygen_uptake_unit"), delta: data.vo2Change ?? "", state: nil)
    }

    private var hrRecoveryTile: DirectionDetailMetric {
        .init(title: "hr_recovery", icon: .heart, value: integer(data.hrRecovery), unit: data.hrRecovery == nil ? "" : format.text("unit_bpm"),
              delta: data.hrDelta.map { format.signed($0, locale: locale) } ?? "", state: data.hrDelta == nil ? nil : .recovery)
    }

    private var totalSetsTile: DirectionDetailMetric {
        .init(title: "total_sets", icon: .dumbbell, value: integer(data.sets), unit: "",
              delta: data.sets == nil ? "" : format.text("day_count", data.comparisonDays), state: nil)
    }

    private var volumeTile: DirectionDetailMetric {
        .init(title: "volume", icon: .chart, value: data.volume.map { format.decimal($0, locale: locale) } ?? "—",
              unit: data.volume == nil ? "" : UnitMass.kilograms.symbol,
              delta: delta(data.volumeDelta, coverage: data.volumeCoverage), state: data.volumeDelta == nil ? nil : .recovery)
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
                    DirectionDetailState(dial.status ?? format.text(dial.state), tint: dial.tint, style: .cardTitle)
                }.frame(minHeight: metrics.loadTop - metrics.cardTop, alignment: .top)
                VStack(spacing: 0) {
                    DirectionLoadDial(dial.title, value: dial.value.map { format.decimal($0, locale: locale) } ?? "—", position: dial.position, domain: 0...1,
                                      optimal: dial.band, tint: dial.tint, compact: true)
                    if let optimal = dial.optimal {
                        Text(String(format.text("optimal_load_range", format.decimal(optimal.lowerBound, locale: locale),
                                                format.decimal(optimal.upperBound, locale: locale))))
                            .directionText(.small).foregroundStyle(DirectionColor.muted)
                            .padding(.top, metrics.loadCaptionTop - metrics.loadDiameter)
                    }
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
            if data.freshness.isEmpty {
                DirectionMeasurementText(value: nil).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            Grid(horizontalSpacing: metrics.cardInset, verticalSpacing: 0) {
                ForEach(Array(stride(from: 0, to: data.freshness.count, by: 2)), id: \.self) { first in
                    GridRow {
                        ForEach(first..<min(first + 2, data.freshness.count), id: \.self) { index in
                            let row = data.freshness[index]
                            let value = DirectionDetailFormat.percent(row.percent, locale: locale)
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
