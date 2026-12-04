import Foundation

/// A feature the Plus introduction can name (ui-spec A3), in the order it names them.
enum PlusIntroFeature: CaseIterable, Hashable, Sendable {
    case coachNote, weeklyReview, proposals, ask, photoMeals

    var feature: PlusFeature {
        switch self {
        case .coachNote: return .coachNote
        case .weeklyReview: return .coachWeeklyReview
        case .proposals: return .coachProposals
        case .ask: return .coachAsk
        case .photoMeals: return .nutritionPhoto
        }
    }

    /// Whether this build has the feature's own screen. Proposals and Ask share `coach.enabled` with the note, and photo
    /// meals `nutrition.enabled` with the diary, so their flag can't say "later" for them: until each has a flag of its own
    /// (or the build ships it), the introduction names them only in the Later sentence.
    var ships: Bool {
        switch self {
        case .coachNote, .weeklyReview: return true
        case .proposals, .ask, .photoMeals: return false
        }
    }
}

/// What the introduction lists under "What Plus adds" and in the one "Later" sentence: from the config's `features` and
/// the flags (`PlusStore.access`), never a fixed list (ui-spec A3).
struct PlusIntroFeatures: Equatable, Sendable {
    /// `true` in `features`, its flag on, and shipped in this build.
    var included: [PlusIntroFeature] = []
    /// `true` in `features`, but its flag is off or this build doesn't have it yet. A feature that is `false` in
    /// `features`, or missing from it, is in neither.
    var later: [PlusIntroFeature] = []

    static func resolve(config: PlusConfig?, access: (PlusFeature) -> PlusAccess) -> Self {
        guard let config else { return Self() }
        var result = Self()
        for item in PlusIntroFeature.allCases where config.features[item.feature.key] == true {
            if item.ships, access(item.feature) != .notOffered {
                result.included.append(item)
            } else {
                result.later.append(item)
            }
        }
        return result
    }
}
