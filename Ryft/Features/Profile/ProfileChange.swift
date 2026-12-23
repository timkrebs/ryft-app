import Foundation

/// Only independently replaceable settings. No general PATCH payload is ever persisted.
enum ProfileChange: Codable, Equatable {
    case year(Int?)
    case sex(Sex?)
    case weight(Double?)
    case heart(Int?)
    case sleep(Int?)
    case zone(String)
    case goal(UserGoal?)
    case detail(String?)
    case category(String, Bool)
    case quiet(QuietHours?)

    enum Field: Hashable, Codable {
        case year, sex, weight, heart, sleep, zone, goal, quiet
        case category(String)
    }

    var field: Field {
        switch self {
        case .year: .year
        case .sex: .sex
        case .weight: .weight
        case .heart: .heart
        case .sleep: .sleep
        case .zone: .zone
        case .goal, .detail: .goal
        case .category(let key, _): .category(key)
        case .quiet: .quiet
        }
    }

    init?(_ patch: UserPatch) {
        guard patch.recognitionMemory == nil else { return nil }
        if let zone = patch.tz { self = .zone(zone) }
        else if let goal = patch.goal { self = .goal(goal) }
        else if let detail = patch.goalDetail { self = .detail(detail) }
        else { return nil }
    }

    init?(_ patch: NotificationPatch) {
        if let hours = patch.quietHours, patch.categories == nil { self = .quiet(hours) }
        else if patch.quietHours == nil, patch.categories?.count == 1, let pair = patch.categories?.first {
            self = .category(pair.key, pair.value)
        } else { return nil }
    }

    var patch: UserPatch? {
        switch self {
        case .year(let year): year.map { UserPatch(birthYear: $0) }
        case .sex(let sex): UserPatch(sex: .some(sex))
        case .weight(let kg): UserPatch(weightKg: .some(kg))
        case .heart(let bpm): bpm.map { UserPatch(maxHr: $0) } ?? UserPatch(maxHrManual: false)
        case .sleep(let minutes): minutes.map { UserPatch(sleepBaseMin: $0) } ?? UserPatch(sleepBaseManual: false)
        case .zone(let zone): UserPatch(tz: zone)
        case .goal(let goal): UserPatch(goal: .some(goal))
        case .detail(let detail): UserPatch(goalDetail: .some(detail))
        case .category, .quiet: nil
        }
    }

    var notification: NotificationPatch? {
        switch self {
        case .category(let key, let enabled): NotificationPatch(categories: [key: enabled])
        case .quiet(let hours): NotificationPatch(quietHours: .some(hours))
        default: nil
        }
    }

    /// Compare manual settings only. A new learned baseline or HealthKit sample isn't a manual edit.
    func current(in user: User) -> ProfileChange? {
        switch self {
        case .year: return .year(user.birthYear)
        case .sex: return user.servesBodyFields ? .sex(user.sex) : nil
        case .weight: return user.servesBodyFields ? .weight(user.weightSource == .manual ? user.weightKg : nil) : nil
        case .heart: return .heart(user.maxHrSource == .manual ? user.maxHr : nil)
        case .sleep: return .sleep(user.sleepBaseSource == .manual ? user.sleepBaseMin : nil)
        case .zone: return .zone(user.tz)
        case .goal: return user.servesBodyFields && !user.servesGoalDetail ? .goal(user.goal) : nil
        case .detail:
            guard user.servesGoalDetail else { return nil }
            if user.goalDetail == nil, let goal = user.goal { return .goal(goal) }
            return .detail(user.goalDetail)
        case .category(let key, _):
            guard NotificationCategory(rawValue: key) != nil else { return nil }
            return user.notifications.categories[key].map { .category(key, $0) }
        case .quiet: return .quiet(user.notifications.quietHours)
        }
    }
}
