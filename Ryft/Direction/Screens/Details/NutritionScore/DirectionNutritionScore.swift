import SwiftUI

struct DirectionNutritionScore: View {
    private let data: DirectionNutritionData
    private let metrics = DirectionDetailMetrics.self
    private let format = DirectionDetailFormat.self
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.locale) private var locale

    init(data: DirectionNutritionData) { self.data = data }

    var body: some View {
        DirectionDetailPage("nutrition", date: format.text("today_date", format.dayLabel(data.day, locale: locale)),
                            trailing: .calendar) {
            score.directionRoute(.nutritionQuality, id: "direction.nutrition.score", comingSoon: comingSoon.contains(.nutrition))
            targets
            energy
            DirectionCard {
                VStack(spacing: 0) {
                    DirectionSettingsRow("my_foods", icon: .book, formattedValue: format.text("food_count", data.foods),
                                         accessory: .chevron {})
                        .overlay(alignment: .bottom) {
                            DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding).padding(.trailing, DirectionSpacing.controlPadding)
                        }
                    DirectionSettingsRow("daily_targets", icon: .target, value: data.targetGoal, accessory: .chevron {})
                }
            }
        }
    }

    private var score: some View {
        DirectionCard {
            DirectionDetailPair {
                DirectionScoreRing("nutrition_score", score: data.score, fraction: Double(data.score) / 100,
                                   tint: DirectionColor.carbon, state: data.scoreState)
                    .padding(.trailing, metrics.nutritionRingGap - DirectionSpacing.cardGap)
                VStack(spacing: metrics.nutritionGaugeGap) {
                    VStack(spacing: metrics.nutritionLabelGap) {
                        HStack {
                            Text("food_quality", tableName: "Direction").directionText(.labelMedium)
                            Spacer()
                            Text(String(data.quality.formatted())).directionText(.labelStrong)
                        }
                        DirectionRulerGauge("food_quality", value: data.quality.formatted(), fraction: CGFloat(data.quality) / 100,
                                            tint: DirectionColor.carbon, indicator: .fill)
                    }
                    VStack(spacing: metrics.nutritionLabelGap) {
                        HStack {
                            Text("glucose_impact", tableName: "Direction").directionText(.labelMedium)
                            Spacer()
                            DirectionDetailState(data.glucoseState, tint: DirectionColor.recovery, style: .labelStrong)
                        }
                        DirectionRulerGauge("glucose_impact", value: data.glucoseState, fraction: data.glucose, band: data.glucoseBand,
                                            tint: DirectionColor.recovery)
                    }
                }
                .padding(.top, DirectionSurfaceMetrics.iconGap)
            }
            .padding(.horizontal, metrics.cardInset)
            .frame(maxWidth: .infinity, minHeight: metrics.scoreHeight)
        }
    }

    /// A value Fuel doesn't serve (Coming soon) reads "—", never a sample number.
    private func optional(_ value: Int?) -> String {
        value.map { format.integer($0, locale: locale) } ?? "—"
    }

    private var targets: some View {
        let fuel = data.fuel
        let amount = format.text("kcal_of_target", optional(fuel.eaten), optional(fuel.burned))
        return DirectionDetailCard(height: metrics.targetsHeight) {
            DirectionDetailHeading("targets", note: amount).frame(minHeight: metrics.targetsHeader, alignment: .top)
            DirectionRulerGauge("targets", value: amount, fraction: data.targetFill, tint: DirectionColor.carbon, indicator: .fill)
            VStack(spacing: 0) {
                ForEach(fuel.macros.indices, id: \.self) { index in
                    let macro = fuel.macros[index]
                    DirectionMacroRow(macro.title, amount: format.text("macro_grams", optional(macro.grams), optional(macro.goal)),
                                      fraction: macro.fill, tint: macro.tint)
                        .frame(minHeight: metrics.macroRow)
                }
            }.padding(.top, metrics.macroTop)
        }
    }

    private var energy: some View {
        let value = format.text("energy_kcal", format.signed(data.energy, locale: locale))
        let note = format.text("eaten_and_used_energy", optional(data.fuel.eaten), optional(data.fuel.burned))
        return DirectionDetailCard(height: metrics.energyHeight) {
            DirectionDetailHeading("net_energy").frame(minHeight: metrics.energyHeader, alignment: .top)
            HStack(alignment: .firstTextBaseline) {
                Text(String(value)).directionText(.headline)
                Spacer(minLength: 0)
                Text(String(note)).directionText(.caption).foregroundStyle(DirectionColor.muted).multilineTextAlignment(.trailing)
            }.frame(minHeight: metrics.energyValueSlot, alignment: .top)
            DirectionRulerGauge("net_energy", value: value, fraction: data.energyGauge, band: data.energyBand, tint: DirectionColor.recovery)
            HStack {
                ForEach(data.energyTicks, id: \.self) { tick in
                    if tick != data.energyTicks.first { Spacer(minLength: 0) }
                    Text(String(format.signed(tick, locale: locale))).directionText(.micro).foregroundStyle(DirectionColor.muted)
                }
            }.padding(.top, DirectionSurfaceMetrics.valueChevronGap)
        }
    }
}

#if DEBUG
#Preview {
    DirectionNutritionScore(data: DirectionDeviceFixtures.device.nutritionData).directionPresented()
}
#endif
