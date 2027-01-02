import SwiftUI

struct DirectionFuel: View {
    #if DEBUG
    @Environment(\.ritualInput) private var rituals
    #endif
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.locale) private var locale
    private let data: DirectionFuelData
    private let isComingSoon: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionFuelData, isComingSoon: Bool = false) {
        self.data = data
        self.isComingSoon = isComingSoon
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            #if DEBUG
            if let rituals { RitualHero(input: rituals, scene: .nutrition) }
            #endif
            if isComingSoon {
                previewCard
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("direction.fuel.comingSoon")
            } else {
                balance.directionRoute(.nutritionScore, id: "direction.fuel.balance", comingSoon: comingSoon.contains(.nutrition))
                meals
            }
            shortcuts
        }
    }

    // Keep the landscape when the diary is unavailable, without implying a calorie target or a way to log.
    private var previewCard: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(.bowl, size: 22).accessibilityHidden(true)
                    Text("coming_soon", tableName: "Direction").directionText(.titleSection)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(DirectionColor.carbon)
                .padding(DirectionSpacing.cardPadding)
                #if DEBUG
                .orchardHeader(stacked: typeSize > .large, hasRitual: rituals != nil)
                #else
                .orchardHeader(stacked: typeSize > .large)
                #endif
                Text("log_meals_and_follow_your_targets", tableName: "Direction")
                    .directionText(.bodyM)
                    .foregroundStyle(DirectionColor.carbon)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(DirectionSpacing.cardPadding)
            }
        }
    }

    private var balance: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("daily_balance", tableName: "Direction").directionText(.cardTitle)
                    .padding(DirectionSpacing.cardPadding)
                    #if DEBUG
                    .orchardHeader(stacked: typeSize > .large, hasRitual: rituals != nil)
                    #else
                    .orchardHeader(stacked: typeSize > .large)
                    #endif
                    .padding(.bottom, DirectionSpacing.cardPadding)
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
                        DirectionMacroRow(macro.title, amount: macroAmount(macro), fraction: macro.fill, tint: macro.tint)
                    }
                }
                .padding(.horizontal, DirectionTodayMetrics.cardInset)
            }
            .frame(minHeight: DirectionFuelMetrics.balanceHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func macroAmount(_ macro: DirectionMacro) -> String? {
        guard let grams = macro.grams, let goal = macro.goal else { return nil }
        return DirectionDetailFormat.text("macro_grams", locale: locale, DirectionDetailFormat.integer(grams, locale: locale),
                                          DirectionDetailFormat.integer(goal, locale: locale))
    }

    private func total(_ title: LocalizedStringKey, value: Int?, first: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title, tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                .frame(minHeight: DirectionTodayMetrics.dateHeight - DirectionStroke.hairline, alignment: .topLeading)
            DirectionMeasurementText(value: value.map { DirectionDetailFormat.integer($0, locale: locale) }).directionText(.scoreS)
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
                    if let eaten = data.eaten { DirectionJournalBadge(energy(eaten)) }
                }
                .frame(minHeight: DirectionFuelMetrics.mealsTitleSlot, alignment: .top)
                ForEach(data.meals.indices, id: \.self) { index in
                    disabledControl { mealRow(data.meals[index]) }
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
                    if let foods = meal.foods {
                        Text(foods, tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                    }
                }
                .offset(y: -DirectionTodayMetrics.scoreOutset)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let kcal = meal.kcal {
                    DirectionJournalBadge(energy(kcal), energyMinWidth: meal.badgeMinWidth)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            DirectionIconView(.right).padding(.leading, DirectionSurfaceMetrics.iconGap).accessibilityHidden(true)
        }
        .frame(minHeight: DirectionHeight.listRow)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var shortcuts: some View {
        // Three tiles (owner D12 removed "AI log"): one row of three, or one per row at accessibility sizes, so no row
        // carries an empty slot or an orphan.
        let grid = GridItem(.flexible(), spacing: DirectionSurfaceMetrics.iconGap)
        return LazyVGrid(columns: Array(repeating: grid, count: typeSize.isAccessibilitySize ? 1 : 3), spacing: DirectionSurfaceMetrics.iconGap) {
            shortcut("scan") { DirectionIconView(.camera, size: DirectionControlMetrics.tabIcon) }
            shortcut("search") { DirectionIconView(.search, size: DirectionControlMetrics.tabIcon) }
            shortcut("add_food") { DirectionGlyph.addFoodBag.frame(width: DirectionControlMetrics.tabIcon, height: DirectionControlMetrics.tabIcon) }
        }
    }

    private func shortcut(_ title: LocalizedStringKey, @ViewBuilder icon: () -> some View) -> some View {
        disabledControl {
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

    @ViewBuilder private func disabledControl(@ViewBuilder label: () -> some View) -> some View {
        if isComingSoon {
            Button(action: {}, label: label).buttonStyle(.plain).disabled(true)
        } else {
            label()
        }
    }
}

#if DEBUG
#Preview("Coming soon") {
    DirectionTabPage(.fuel, day: DirectionDeviceFixtures.device.day) { DirectionFuel(data: .comingSoon, isComingSoon: true) }
        .directionTabScroll().directionPresented()
}

#Preview {
    DirectionTabPage(.fuel, day: DirectionDeviceFixtures.device.day) { DirectionFuel(data: DirectionDeviceFixtures.device.fuelData) }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
