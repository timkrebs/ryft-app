// The Fuel tab's values. The producers build these in other files, so each keeps an explicit init (ci-quality trap 12:
// memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

struct DirectionMeal {
    let title: LocalizedStringKey
    let foods: LocalizedStringKey?
    let kcal: Int?
    let badgeMinWidth: CGFloat
    let icon: DirectionIcon

    init(title: LocalizedStringKey, foods: LocalizedStringKey? = nil, kcal: Int? = nil, badgeMinWidth: CGFloat = 0, icon: DirectionIcon) {
        self.title = title
        self.foods = foods
        self.kcal = kcal
        self.badgeMinWidth = badgeMinWidth
        self.icon = icon
    }
}

struct DirectionMacro {
    let title: LocalizedStringKey
    let grams: Int?
    let goal: Int?
    let fill: CGFloat
    let tint: Color

    init(title: LocalizedStringKey, grams: Int? = nil, goal: Int? = nil, fill: CGFloat = 0, tint: Color) {
        self.title = title
        self.grams = grams
        self.goal = goal
        self.fill = fill
        self.tint = tint
    }
}

/// What the Fuel tab shows: the day's energy balance, the macros and the meals.
struct DirectionFuelData {
    let eaten: Int?
    let burned: Int?
    let remaining: Int?
    let meals: [DirectionMeal]
    let macros: [DirectionMacro]

    init(eaten: Int?, burned: Int?, remaining: Int?, meals: [DirectionMeal], macros: [DirectionMacro]) {
        self.eaten = eaten
        self.burned = burned
        self.remaining = remaining
        self.meals = meals
        self.macros = macros
    }

    static var comingSoon: Self {
        Self(eaten: nil, burned: nil, remaining: nil, meals: [
            .init(title: "breakfast", icon: .bowl), .init(title: "lunch", icon: .fork), .init(title: "dinner", icon: .bowl),
        ], macros: [
            .init(title: "protein", tint: DirectionColor.strain), .init(title: "carbs", tint: DirectionColor.carbon),
            .init(title: "fat", tint: DirectionFuelMetrics.fat),
        ])
    }
}

// swiftlint:enable unneeded_synthesized_initializer
