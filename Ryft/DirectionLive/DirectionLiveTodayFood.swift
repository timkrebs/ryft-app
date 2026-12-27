import SwiftUI

extension TodaySummary.Food {
    static func matchesWaterDay(_ day: String, now: Date, zone: String) -> Bool {
        TimeZone(identifier: zone) != nil && NutritionDay.key(now, timezone: zone) == day
    }

    static func total(_ nutrient: NutritionNutrient, in totals: [String: NutritionTotal]) -> Double? {
        guard let item = totals[nutrient.rawValue], item.unit == nutrient.unit, item.completeForLoggedItems,
              item.knownItems > 0, item.knownSubtotal.isFinite, item.knownSubtotal >= 0 else { return nil }
        return item.knownSubtotal
    }
}

struct DirectionLiveTodayFood: ViewModifier {
    let summary: TodaySummary?
    let enabled: Bool
    let zone: String
    @Environment(\.appEnvironment) private var env
    @Environment(ScreenModels.self) private var screens

    func body(content: Content) -> some View {
        content.environment(\.todaySummary, resolved)
    }

    private var resolved: TodaySummary? {
        guard var summary, enabled else { return summary }
        typealias Food = TodaySummary.Food
        var food = Food()
        if let (daily, saved) = env.todayDiarySummary(timezone: zone) {
            food = Food(energy: Food.total(.energy, in: daily.nutrients), protein: Food.total(.protein, in: daily.nutrients),
                        carbs: Food.total(.carbs, in: daily.nutrients), fat: Food.total(.fat, in: daily.nutrients), saved: saved)
        }
        let day = screens.hydration.today
        if screens.hydration.canReadFromDiary, Food.matchesWaterDay(day, now: env.clock.now(), zone: zone) {
            let water = screens.hydration.diaryTotalMl
            if water > 0 {
                food.water = water
                let goal = screens.hydration.goal(for: day).goalMl
                if goal > 0 { food.goal = goal }
            }
        }
        summary.food = food
        return summary
    }
}
