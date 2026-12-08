import Foundation

struct HydrationDashboardPresentation {
    let totalMl: Int
    var healthMl: Int = 0
    let goal: HydrationStore.Goal

    var fraction: Double {
        guard goal.goalMl > 0 else { return 0 }
        return min(1, max(0, Double(totalMl) / Double(goal.goalMl)))
    }

    func progressText(locale: Locale) -> String {
        Self.progressText(totalMl: totalMl, goalMl: goal.goalMl, locale: locale)
    }

    static func progressText(totalMl: Int, goalMl: Int, locale: Locale) -> String {
        let total = number(totalMl, locale: locale)
        let target = number(goalMl, locale: locale)
        return String(localized: "\(total) of \(target) ml", locale: locale)
    }

    func guideText(locale: Locale) -> String {
        let target = Self.number(goal.goalMl, locale: locale)
        if goal.fallback { return String(localized: "Guide value \(target) ml (no weight)", locale: locale) }
        switch goal.source {
        case .served: return String(localized: "Guide value \(target) ml", locale: locale)
        case .local: return String(localized: "Estimated guide value \(target) ml", locale: locale)
        }
    }

    func trainingText(locale: Locale) -> String? {
        guard goal.sweatMl > 0 else { return nil }
        let base = Self.number(goal.baseMl, locale: locale)
        let training = Self.number(goal.sweatMl, locale: locale)
        return String(localized: "\(base) + \(training) from training", locale: locale)
    }

    func healthText(locale: Locale) -> String? {
        guard healthMl > 0 else { return nil }
        let water = Self.number(healthMl, locale: locale)
        return String(localized: "\(water) ml from Apple Health", locale: locale)
    }

    static func number(_ value: Int, locale: Locale) -> String {
        value.formatted(IntegerFormatStyle(locale: locale))
    }
}
