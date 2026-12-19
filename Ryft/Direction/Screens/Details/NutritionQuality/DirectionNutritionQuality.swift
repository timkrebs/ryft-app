import SwiftUI

struct DirectionNutritionQuality: View {
    @Environment(\.locale) private var locale
    private let data: DirectionNutritionData
    private let format = DirectionDetailFormat.self
    private let metrics = DirectionDetailMetrics.self
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionNutritionData) { self.data = data }

    var body: some View {
        DirectionDetailPage("nutrition", section: "food_quality", trailing: .info) {
            contributors
            VStack(spacing: 0) {
                sectionTitle("trends", note: format.text("last_days", data.comparisonDays))
                VStack(spacing: metrics.sectionGap) {
                    DirectionDetailPair {
                        DirectionMetricTile(nutritionScoreTile)
                        DirectionMetricTile(proteinTile)
                    }
                    DirectionDetailPair {
                        DirectionMetricTile(netEnergyTile)
                        DirectionMetricTile(mealsTile)
                    }
                }
            }
            VStack(spacing: 0) {
                DirectionDetailHeading("timeline", style: .titleSection)
                    .frame(minHeight: metrics.timelineHeadingSlot, alignment: .top)
                    .padding(.top, metrics.timelineHeadingTop).padding(.horizontal, DirectionTodayMetrics.titleInset)
                timeline
            }
        }
    }

    private var nutritionScoreTile: DirectionDetailMetric {
        .init(title: "nutrition_score", icon: .fork, value: data.score.formatted(), unit: "",
              delta: format.signed(data.scoreDelta, locale: locale), state: .recovery)
    }

    private var proteinTile: DirectionDetailMetric {
        .init(title: "protein", icon: .bolt, value: data.protein.formatted(), unit: format.text("g_day"),
              delta: format.percentChange(data.proteinDelta, locale: locale), state: .recovery)
    }

    private var netEnergyTile: DirectionDetailMetric {
        .init(title: "net_energy", icon: .flame, value: format.signed(data.dailyEnergy, locale: locale), unit: format.text("kcal_day"),
              delta: data.dailyEnergyState, state: .stable)
    }

    private var mealsTile: DirectionDetailMetric {
        .init(title: "meals", icon: .clock, value: format.decimal(data.mealsPerDay, locale: locale), unit: format.text("per_day"),
              delta: "", state: nil)
    }

    private func sectionTitle(_ title: LocalizedStringKey, note: String? = nil) -> some View {
        DirectionDetailHeading(title, note: note, style: .titleSection)
            .frame(minHeight: metrics.sectionSlot, alignment: .top)
            .padding(.top, metrics.sectionGap).padding(.horizontal, DirectionTodayMetrics.titleInset)
    }

    private var contributors: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(data.contributors.indices, id: \.self) { index in
                    let row = data.contributors[index]
                    let value = format.signed(row.delta, locale: locale)
                    HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                        DirectionIconView(row.icon, size: DirectionSurfaceMetrics.settingsIcon).accessibilityHidden(true)
                        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 0))
                        layout {
                            Text(row.title, tableName: "Direction").directionText(.bodyMMedium)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            DirectionRulerGauge(row.title, value: value, fraction: row.fraction, tint: DirectionColor.recovery, indicator: .fill)
                                .frame(maxWidth: typeSize.isAccessibilitySize ? nil : metrics.contributorGauge)
                            DirectionDetailState(value, tint: row.delta == 0 ? nil : DirectionColor.recovery, style: .labelStrong)
                                .frame(minWidth: metrics.contributorValue, alignment: .trailing)
                        }
                    }
                    .frame(minHeight: metrics.contributorRow)
                    .overlay(alignment: .bottom) {
                        if index < data.contributors.count - 1 {
                            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                .padding(.leading, DirectionSurfaceMetrics.settingsIcon + DirectionSurfaceMetrics.tileGap)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }.padding(.horizontal, metrics.cardInset)
        }
    }

    private var timeline: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(data.fuel.meals.indices, id: \.self) { index in
                    let meal = data.fuel.meals[index]
                    HStack(spacing: 0) {
                        Text(String(format.clock(data.mealTimes[index]))).directionText(.caption)
                            .foregroundStyle(DirectionColor.muted).frame(minWidth: metrics.timeColumn, alignment: .leading)
                        Text(meal.title, tableName: "Direction").directionText(.bodyMMedium)
                        Spacer()
                        Text(String(format.text("energy_kcal", meal.kcal.map { format.integer($0, locale: locale) } ?? "—"))).directionText(.label).foregroundStyle(DirectionColor.muted)
                    }
                    .padding(.top, metrics.timelineTextTop)
                    .frame(minHeight: metrics.timelineRow, alignment: .top).accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, metrics.cardInset).padding(.bottom, DirectionSurfaceMetrics.tileGap)
        }
    }
}

#if DEBUG
#Preview {
    DirectionNutritionQuality(data: DirectionDeviceFixtures.device.nutritionData).directionPresented()
}
#endif
