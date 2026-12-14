import SwiftUI

struct DirectionFuel: View {
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.locale) private var locale
    private let data: DirectionFuelData
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionFuelData) { self.data = data }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            balance
                .directionRoute(.nutritionScore, id: "direction.fuel.balance", comingSoon: comingSoon.contains(.nutrition))
            meals
            shortcuts
        }
    }

    private var balance: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("daily_balance", tableName: "Direction").directionText(.cardTitle)
                    .padding(.leading, DirectionTodayMetrics.cardInset)
                    .padding(.bottom, typeSize.isAccessibilitySize ? DirectionSurfaceMetrics.tileGap : 0)
                    .frame(minHeight: DirectionFuelMetrics.titleSlot, alignment: .topLeading)
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
                layout {
                    total("eaten", value: data.eaten, first: true)
                    total("burned", value: data.burned, first: false)
                    total("remaining", value: data.remaining, first: false)
                }
                // 116:1061–1068. Three 124 pt columns, with the unused end of the last outside the 365 pt background.
                .padding(.trailing, typeSize.isAccessibilitySize ? 0 : -DirectionFuelMetrics.columnOverflow)
                .frame(minHeight: DirectionFuelMetrics.numbersSlot, alignment: .top)
                VStack(spacing: DirectionFuelMetrics.macroGap) {
                    ForEach(data.macros.indices, id: \.self) { index in
                        let macro = data.macros[index]
                        let amount = String.localizedStringWithFormat(String(localized: "macro_grams", table: "Direction"),
                                                                      macro.grams.formatted(), macro.goal.formatted())
                        DirectionMacroRow(macro.title, amount: amount, fraction: macro.fill, tint: macro.tint)
                    }
                }
                .padding(.horizontal, DirectionTodayMetrics.cardInset)
            }
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionFuelMetrics.balanceHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func total(_ title: LocalizedStringKey, value: Int, first: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title, tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionTodayMetrics.dateHeight - DirectionStroke.hairline, alignment: .topLeading)
            Text(String(DirectionDetailFormat.integer(value, locale: locale))).directionText(.scoreS)
                .padding(.leading, typeSize.isAccessibilitySize ? 0 : -DirectionStroke.hairline)
        }
        .padding(.leading, first || typeSize.isAccessibilitySize ? DirectionTodayMetrics.cardInset : DirectionSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .overlay(alignment: .topLeading) {
            if !first, !typeSize.isAccessibilitySize {
                DirectionColor.hairline.frame(width: DirectionStroke.hairline, height: DirectionFuelMetrics.ruleHeight)
                    .padding(.top, DirectionTodayMetrics.scoreOutset)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func energy(_ kcal: Int) -> String {
        String.localizedStringWithFormat(String(localized: "energy_kcal", table: "Direction"), DirectionDetailFormat.integer(kcal, locale: locale))
    }

    private var meals: some View {
        DirectionCard {
            VStack(spacing: 0) {
                HStack {
                    Text("meals", tableName: "Direction").directionText(.cardTitle)
                    Spacer()
                    DirectionJournalBadge(energy(data.eaten))
                }
                .frame(minHeight: DirectionFuelMetrics.mealsTitleSlot, alignment: .top)
                ForEach(data.meals.indices, id: \.self) { index in
                    mealRow(data.meals[index])
                        .overlay(alignment: .bottom) {
                            if index != data.meals.indices.last {
                                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                                    .padding(.leading, DirectionFuelMetrics.mealIconSlot)
                            }
                        }
                }
            }
            .padding(.horizontal, DirectionTodayMetrics.cardInset)
            .padding(.top, DirectionTrainMetrics.badgeTop)
            .frame(minHeight: DirectionFuelMetrics.mealsHeight, alignment: .top)
        }
    }

    private func mealRow(_ meal: DirectionMeal) -> some View {
        HStack(spacing: 0) {
            DirectionIconView(meal.icon)
                .offset(y: -DirectionTodayMetrics.scoreOutset)
                .padding(.leading, DirectionFuelMetrics.mealIconInset)
                .frame(width: DirectionFuelMetrics.mealIconSlot, alignment: .leading)
                .accessibilityHidden(true)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap))
                : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.unitGap))
            layout {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    Text(meal.title, tableName: "Direction").directionText(.bodyMStrong)
                    Text(meal.foods, tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                }
                .offset(y: -DirectionTodayMetrics.scoreOutset)
                .frame(maxWidth: .infinity, alignment: .leading)
                DirectionJournalBadge(energy(meal.kcal), energyMinWidth: meal.badgeMinWidth)
                    .fixedSize(horizontal: true, vertical: false)
            }
            DirectionIconView(.right).padding(.leading, DirectionSurfaceMetrics.iconGap).accessibilityHidden(true)
        }
        .frame(minHeight: DirectionHeight.listRow)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var shortcuts: some View {
        let grid = GridItem(.flexible(), spacing: DirectionSurfaceMetrics.iconGap)
        return LazyVGrid(columns: Array(repeating: grid, count: typeSize.isAccessibilitySize ? 2 : 4), spacing: DirectionSurfaceMetrics.iconGap) {
            shortcut("scan") { DirectionIconView(.camera, size: DirectionControlMetrics.tabIcon) }
            shortcut("search") { DirectionIconView(.search, size: DirectionControlMetrics.tabIcon) }
            shortcut("add_food") { DirectionGlyph.addFoodBag.frame(width: DirectionControlMetrics.tabIcon, height: DirectionControlMetrics.tabIcon) }
            shortcut("ai_log") { DirectionIconView(.sparkle, size: DirectionControlMetrics.tabIcon) }
        }
    }

    private func shortcut(_ title: LocalizedStringKey, @ViewBuilder icon: () -> some View) -> some View {
        DirectionCard(radius: DirectionRadius.banner) {
            VStack(spacing: 0) {
                icon().frame(minHeight: DirectionFuelMetrics.shortcutIconSlot, alignment: .top).accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.captionMedium)
            }
            .padding(.top, DirectionSpacing.controlPadding)
            .frame(maxWidth: .infinity, minHeight: DirectionFuelMetrics.shortcutHeight, alignment: .top)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    DirectionTabPage(.fuel, day: DirectionDeviceFixtures.device.day) { DirectionFuel(data: DirectionDeviceFixtures.device.fuelData) }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
