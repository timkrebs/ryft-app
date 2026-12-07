import Foundation

enum MealPhotoAvailability: Equatable, Sendable {
    case hidden
    case plusIntroduction
    case askConsent
    case ready
    case declined

    @MainActor
    static func allowsCapture(env: AppEnvironment, user: User?) -> Bool {
        guard !env.isDemo, !env.auth.isLeaving, !env.auth.isDeletingAccount,
              let account = env.auth.accountID, let user, account == "apikey" || account == user.id.uuidString else {
            return false
        }
        let consent = env.consent
        guard env.mealPhotoGate() == nil, consent.withdrawnAt == nil, consent.withdrawalUnresolvedSince == nil,
              !consent.withdrawalInFlight, !consent.refusals.contains(.consentRequired) else { return false }
        let flags = env.flags
        let recognition = flags.newest(.nutritionRecognition)
        let availability = resolve(recognitionOn: recognition, recognitionNewest: recognition,
                                   nutritionAccess: flags.nutritionAccess, plusConfig: flags.newestPlus, user: user,
                                   plusEnabled: false, canPresentPlusIntroduction: false, now: env.clock.now(),
                                   calendar: Calendar(identifier: .gregorian))
        return availability == .ready || availability == .askConsent
    }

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
        guard let choice = consent.choice else { return .askConsent }
        return choice == .granted ? .ready : .declined
    }
}
