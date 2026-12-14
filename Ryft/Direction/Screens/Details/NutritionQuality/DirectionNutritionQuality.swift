#if DEBUG
import SwiftUI

struct DirectionNutritionQuality: View {
    @Environment(\.locale) private var locale
    private var fixture: DirectionNutritionFixture { DirectionNutritionFixture(locale: locale) }
    private let format = DirectionDetailFormat.self
    private let metrics = DirectionDetailMetrics.self
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        DirectionDetailPage(fixture.nutritionLabel, section: fixture.foodQualityLabel, trailing: .info) {
            contributors
            VStack(spacing: 0) {
                sectionTitle(fixture.trendsLabel, note: format.text(fixture.weekFormat, DirectionDeviceFixtures.device.comparisonDays))
                VStack(spacing: metrics.sectionGap) {
                    DirectionDetailPair {
                        DirectionMetricTile(fixture.nutritionScoreTile)
                        DirectionMetricTile(fixture.proteinTile)
                    }
                    DirectionDetailPair {
                        DirectionMetricTile(fixture.netEnergyTile)
                        DirectionMetricTile(fixture.mealsTile)
                    }
                }
            }
            VStack(spacing: 0) {
                DirectionDetailHeading(fixture.timelineLabel, style: .titleSection)
                    .frame(minHeight: metrics.timelineHeadingSlot, alignment: .top)
                    .padding(.top, metrics.timelineHeadingTop).padding(.horizontal, DirectionTodayMetrics.titleInset)
                timeline
            }
        }
    }

    private func sectionTitle(_ title: LocalizedStringKey, note: String? = nil) -> some View {
        DirectionDetailHeading(title, note: note, style: .titleSection)
            .frame(minHeight: metrics.sectionSlot, alignment: .top)
            .padding(.top, metrics.sectionGap).padding(.horizontal, DirectionTodayMetrics.titleInset)
    }

    private var contributors: some View {
        DirectionCard {
            VStack(spacing: 0) {
                ForEach(fixture.contributors.indices, id: \.self) { index in
                    let data = fixture.contributors[index]
                    let value = format.signed(data.delta, locale: locale)
                    HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                        DirectionIconView(data.icon, size: DirectionSurfaceMetrics.settingsIcon).accessibilityHidden(true)
                        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 0))
                        layout {
                            Text(data.title, tableName: "Direction").directionText(.bodyMMedium)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            DirectionRulerGauge(data.title, value: value, fraction: data.fraction, tint: DirectionColor.recovery, indicator: .fill)
                                .frame(maxWidth: typeSize.isAccessibilitySize ? nil : metrics.contributorGauge)
                            DirectionDetailState(value, tint: data.delta == 0 ? nil : DirectionColor.recovery, style: .labelStrong)
                                .frame(minWidth: metrics.contributorValue, alignment: .trailing)
                        }
                    }
                    .frame(minHeight: metrics.contributorRow)
                    .overlay(alignment: .bottom) {
                        if index < fixture.contributors.count - 1 {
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
                ForEach(fixture.fuel.meals.indices, id: \.self) { index in
                    let meal = fixture.fuel.meals[index]
                    HStack(spacing: 0) {
                        Text(String(DirectionDeviceFixtures.device.clock(fixture.mealTimes[index]))).directionText(.caption)
                            .foregroundStyle(DirectionColor.muted).frame(minWidth: metrics.timeColumn, alignment: .leading)
                        Text(meal.title, tableName: "Direction").directionText(.bodyMMedium)
                        Spacer()
                        Text(String(format.text(fixture.energyKcalFormat, meal.kcal.formatted()))).directionText(.label).foregroundStyle(DirectionColor.muted)
                    }
                    .padding(.top, metrics.timelineTextTop)
                    .frame(minHeight: metrics.timelineRow, alignment: .top).accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, metrics.cardInset).padding(.bottom, DirectionSurfaceMetrics.tileGap)
        }
    }
}

#Preview {
    DirectionNutritionQuality().directionPresented(typeface: .inter)
}
#endif
