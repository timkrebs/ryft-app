import Foundation

struct PlusFeature: Hashable, Sendable {
    let key: String
    let flag: FeatureFlag

    static let coachNote = Self(key: "coach.note", flag: .coachEnabled)
    static let coachWeeklyReview = Self(key: "coach.weekly_review", flag: .coachEnabled)
    static let coachProposals = Self(key: "coach.proposals", flag: .coachEnabled)
    static let coachAsk = Self(key: "coach.ask", flag: .coachEnabled)
    static let nutritionPhoto = Self(key: "nutrition.photo", flag: .nutritionRecognition)
}

enum PlusAccess: Equatable, Sendable {
    case usable, needsPlus, notOffered

    static func resolve(_ feature: PlusFeature, flagOn: Bool, config: PlusConfig?, plus: Plus?, now: Date) -> Self {
        guard flagOn, let requiresPlus = config?.features[feature.key] else { return .notOffered }
        return !requiresPlus || plus?.isFreshAndActive(at: now) == true ? .usable : .needsPlus
    }
}
