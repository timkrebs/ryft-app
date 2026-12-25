import Foundation

/// One local calendar day per profile. Claim at first visibility, even if the animation is interrupted.
@MainActor
struct DirectionSleepIntroStore {
    private let defaults: UserDefaults
    private let key: String?

    init(accountID: String?, isDemo: Bool, defaults: UserDefaults, sync: Bool = false) {
        self.defaults = defaults
        let profile = isDemo ? "demo" : accountID
        key = profile.flatMap { $0.isEmpty ? nil : (sync ? "direction.syncIntro." : "direction.sleepIntro.") + $0 }
    }

    func claim(day: Date, now: Date, calendar: Calendar) -> Bool {
        guard let key, calendar.isDate(day, inSameDayAs: now) else { return false }
        let today = DayFormat.string(from: now, calendar: calendar)
        guard defaults.string(forKey: key) != today else { return false }
        defaults.set(today, forKey: key)
        return true
    }
}
