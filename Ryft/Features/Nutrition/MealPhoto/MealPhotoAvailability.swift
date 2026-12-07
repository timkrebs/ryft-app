import Foundation

enum MealPhotoAvailability: Equatable, Sendable {
    case hidden
    case plusIntroduction
    case askConsent(revision: String)
    case ready
    case declined

    /// Use the shown and newest recognition flags so a newly disabled feature disappears immediately.
    static func resolve(recognitionOn: Bool, recognitionNewest: Bool, nutritionAccess: NutritionAccess,
                        plusConfig: PlusConfig?, user: User?, plusEnabled: Bool, canPresentPlusIntroduction: Bool,
                        now: Date, calendar: Calendar) -> Self {
        guard recognitionOn, recognitionNewest, nutritionAccess != .unavailable,
              let user, let birthYear = user.birthYear, let zone = TimeZone(identifier: user.tz),
              let consent = user.mealPhotoConsent else { return .hidden }

        var accountCalendar = calendar
        accountCalendar.timeZone = zone
        guard birthYear <= accountCalendar.component(.year, from: now) - 19 else { return .hidden }

        switch PlusAccess.resolve(.nutritionPhoto, flagOn: recognitionOn, config: plusConfig, plus: user.plus, now: now) {
        case .notOffered: return .hidden
        case .needsPlus: return plusEnabled && canPresentPlusIntroduction ? .plusIntroduction : .hidden
        case .usable: break
        }
        guard let choice = consent.choice else { return .askConsent(revision: consent.revision) }
        return choice == .granted ? .ready : .declined
    }
}
