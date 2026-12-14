#if DEBUG
import SwiftUI

struct DirectionNutritionScore: View {
    private var fixture: DirectionNutritionFixture { DirectionNutritionFixture(locale: locale) }
    private let metrics = DirectionDetailMetrics.self
    private let format = DirectionDetailFormat.self
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionDetailPage(fixture.nutritionLabel, date: format.text(fixture.todayFormat, DirectionDeviceFixtures.device.dateLabel(locale: locale)),
                            trailing: .calendar) {
            score.directionRoute(.nutritionQuality, id: "direction.nutrition.score")
            targets
            energy
            DirectionCard {
                VStack(spacing: 0) {
                    DirectionSettingsRow(fixture.myFoodsLabel, icon: .book, formattedValue: format.text(fixture.foodCountFormat, fixture.foods),
                                         accessory: .chevron {})
                        .overlay(alignment: .bottom) {
                            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding).padding(.trailing, DirectionSpacing.controlPadding)
                        }
                    DirectionSettingsRow(fixture.dailyTargetsLabel, icon: .target, value: fixture.maintainLabel, accessory: .chevron {})
                }
            }
        }
    }

    private var score: some View {
        DirectionCard {
            DirectionDetailPair {
                DirectionScoreRing(fixture.nutritionScoreLabel, score: fixture.score, fraction: Double(fixture.score) / 100,
                                   tint: DirectionColor.carbon, state: fixture.scoreState)
                    .padding(.trailing, metrics.nutritionRingGap - DirectionSpacing.cardGap)
                VStack(spacing: metrics.nutritionGaugeGap) {
                    VStack(spacing: metrics.nutritionLabelGap) {
                        HStack {
                            Text(fixture.foodQualityLabel, tableName: "Direction").directionText(.labelMedium)
                            Spacer()
                            Text(String(fixture.quality.formatted())).directionText(.labelStrong)
                        }
                        DirectionRulerGauge(fixture.foodQualityLabel, value: fixture.quality.formatted(), fraction: CGFloat(fixture.quality) / 100,
                                            tint: DirectionColor.carbon, indicator: .fill)
                    }
                    VStack(spacing: metrics.nutritionLabelGap) {
                        HStack {
                            Text(fixture.glucoseImpactLabel, tableName: "Direction").directionText(.labelMedium)
                            Spacer()
                            DirectionDetailState(fixture.glucoseState, tint: DirectionColor.recovery, style: .labelStrong)
                        }
                        DirectionRulerGauge(fixture.glucoseImpactLabel, value: fixture.glucoseState, fraction: fixture.glucose, band: fixture.glucoseBand,
                                            tint: DirectionColor.recovery)
                    }
                }
                .padding(.top, DirectionSurfaceMetrics.iconGap)
            }
            .padding(.horizontal, metrics.cardInset)
            .frame(maxWidth: .infinity, minHeight: metrics.scoreHeight)
        }
    }

    private var targets: some View {
        let fuel = fixture.fuel
        let amount = format.text(fixture.targetEnergyFormat, DirectionDeviceFixtures.integer(fuel.eaten, locale: locale),
                                 DirectionDeviceFixtures.integer(fuel.burned, locale: locale))
        return DirectionDetailCard(height: metrics.targetsHeight) {
            DirectionDetailHeading(fixture.targetsLabel, note: amount).frame(minHeight: metrics.targetsHeader, alignment: .top)
            DirectionRulerGauge(fixture.targetsLabel, value: amount, fraction: fixture.targetFill, tint: DirectionColor.carbon, indicator: .fill)
            VStack(spacing: 0) {
                ForEach(fuel.macros.indices, id: \.self) { index in
                    let macro = fuel.macros[index]
                    DirectionMacroRow(macro.title, amount: format.text(fixture.macroGramsFormat, macro.grams.formatted(), macro.goal.formatted()),
                                      fraction: macro.fill, tint: macro.tint)
                        .frame(minHeight: metrics.macroRow)
                }
            }.padding(.top, metrics.macroTop)
        }
    }

    private var energy: some View {
        let value = format.text(fixture.energyKcalFormat, format.signed(fixture.energy, locale: locale))
        let note = format.text(fixture.energyBalanceFormat, DirectionDeviceFixtures.integer(fixture.fuel.eaten, locale: locale),
                               DirectionDeviceFixtures.integer(fixture.fuel.burned, locale: locale))
        return DirectionDetailCard(height: metrics.energyHeight) {
            DirectionDetailHeading(fixture.netEnergyLabel).frame(minHeight: metrics.energyHeader, alignment: .top)
            HStack(alignment: .firstTextBaseline) {
                Text(String(value)).directionText(.headline)
                Spacer(minLength: 0)
                Text(String(note)).directionText(.caption).foregroundStyle(DirectionColor.muted).multilineTextAlignment(.trailing)
            }.frame(minHeight: metrics.energyValueSlot, alignment: .top)
            DirectionRulerGauge(fixture.netEnergyLabel, value: value, fraction: fixture.energyGauge, band: fixture.energyBand, tint: DirectionColor.recovery)
            HStack {
                ForEach(fixture.energyTicks, id: \.self) { tick in
                    if tick != fixture.energyTicks.first { Spacer(minLength: 0) }
                    Text(String(format.signed(tick, locale: locale))).directionText(.micro).foregroundStyle(DirectionColor.muted)
                }
            }.padding(.top, DirectionSurfaceMetrics.valueChevronGap)
        }
    }
}

#Preview {
    DirectionNutritionScore().directionPresented(typeface: .inter)
}
#endif
