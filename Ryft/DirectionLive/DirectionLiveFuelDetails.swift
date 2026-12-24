import SwiftUI

extension DirectionLiveFuelModel {
    func displayDay(locale: Locale) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.wide).day().month(.wide).year())
    }

    static func mealRow(_ meal: NutritionMeal, locale: Locale) -> DirectionFuelMeals.Entry {
        let calendar = NutritionDay.calendar(meal.timezone)
        let time = meal.consumedAt.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).hour().minute())
        let title = meal.name.isEmpty ? time : "\(time) · \(meal.name)"
        let rows = meal.items.map { item in
            let amount = NutritionDisplay.number(item.quantity, digits: 6, locale: locale)
            let unit: String = switch item.unit {
            case "portion": item.portionLabel ?? item.portionShortLabel ?? DirectionUnwiredNotice.localized("fuel_live_snapshot", locale: locale)
            case "serving": item.portionLabel ?? item.portionShortLabel ?? DirectionUnwiredNotice.localized("fuel_live_serving", locale: locale)
            default: item.unit
            }
            var detail = "\(item.foodName) · \(amount) \(unit)"
            if let value = item.nutrients[NutritionNutrient.energy.rawValue], value.unit == "kcal" {
                detail += " · \(NutritionDisplay.number(value.amount, locale: locale)) kcal"
            }
            return detail
        }
        let energy: String
        if let total = NutritionDayLayout.energy(meal), total.complete,
           meal.items.allSatisfy({ $0.nutrients[NutritionNutrient.energy.rawValue]?.unit == "kcal" }) {
            energy = "\(NutritionDisplay.number(total.kcal, locale: locale)) kcal"
        } else {
            energy = DirectionUnwiredNotice.localized("fuel_live_unknown", locale: locale)
        }
        return .init(id: meal.id, heading: title, items: rows, energy: energy)
    }

    func goalFields(locale: Locale) -> [DirectionFuelGoals.Field] {
        guard let goals else { return [] }
        return NutritionDayLayout.intakeNutrients.map { nutrient in
            let title: LocalizedStringKey = switch nutrient {
            case .protein: "fuel_live_protein"
            case .carbs: "fuel_live_carbs"
            case .fat: "fuel_live_fat"
            default: "fuel_live_energy"
            }
            let value = goals.targets[nutrient.rawValue].map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? ""
            return .init(id: nutrient.rawValue, title: title, value: value, unit: nutrient.unit)
        }
    }

    func scores(quality: Bool, locale: Locale) -> [DirectionFuelScores.Row] {
        guard dayReady, let diary, let daily = diary.daily else { return [] }
        func score(_ key: String, _ amount: Double?, max: Int = 100) -> DirectionFuelScores.Row {
            let text = amount.map { "\(NutritionDisplay.number($0, locale: locale)) / \(max)" } ?? "—"
            return .init(id: "fuel_live_" + key, value: text)
        }
        let qualityRow = score("quality", daily.qualityScore)
        var rows = quality ? [qualityRow] : [score("score", daily.nutritionScore), qualityRow]
        if diary.hasFullAccess {
            if let glucose = daily.glucoseScore { rows.append(score("glucose", glucose)) }
            if let recovery = daily.n2r?.n2rScore { rows.append(score("recovery", recovery)) }
            if daily.chrononutritionPenalty > 0 {
                rows.append(.init(id: "fuel_live_late", value: "−" + NutritionDisplay.number(daily.chrononutritionPenalty, locale: locale)))
            }
        }
        let parts = [
            ("veg", "non_starchy_veg_g"), ("fruit", "whole_fruit_g"), ("fiber", "fiber_g"), ("nuts", "nuts_legumes_g"),
            ("omega", "omega3_epa_dha_mg"), ("unsaturated", "unsaturated_fat_kcal_pct"), ("sugar", "added_sugar_g"),
            ("meat", "red_processed_meat_g"), ("sodium", "sodium_mg"), ("trans", "trans_fat_kcal_pct"),
        ]
        rows += parts.map { score($0.0, daily.breakdown[$0.1], max: 10) }
        return rows
    }
}
