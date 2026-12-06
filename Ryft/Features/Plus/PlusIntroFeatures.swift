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

    /// The features this build has a screen for: the one list the introduction sells from (App Review 3.1.2(c): nothing
    /// that isn't in the app is "Included now"). A feature outside it is named only in the Later sentence, whatever the
    /// config and the flags say (proposals and Ask share `coach.enabled` with the note, photo meals `nutrition.enabled` with
    /// the diary, so their flag can't say "later" for them). Empty, so the introduction can't open: the coach's note joins
    /// once the brief card puts it on Today (#184).
    static let shippedInThisBuild: Set<PlusIntroFeature> = []
}

/// What the introduction lists under "What Plus adds" and in the one "Later" sentence: from the config's `features` and
/// the flags (`PlusStore.access`), never a fixed list (ui-spec A3).
struct PlusIntroFeatures: Equatable, Sendable {
    /// `true` in `features`, its flag on, and shipped in this build.
    var included: [PlusIntroFeature] = []
    /// `true` in `features`, but its flag is off or this build doesn't have it yet. A feature that is `false` in
    /// `features`, or missing from it, is in neither.
    var later: [PlusIntroFeature] = []

    /// `shipped` is this build's (`PlusIntroFeature.shippedInThisBuild`); tests and previews pass their own.
    static func resolve(config: PlusConfig?, shipped: Set<PlusIntroFeature> = PlusIntroFeature.shippedInThisBuild,
                        access: (PlusFeature) -> PlusAccess) -> Self {
        guard let config else { return Self() }
        var result = Self()
        for item in PlusIntroFeature.allCases where config.features[item.feature.key] == true {
            if shipped.contains(item), access(item.feature) != .notOffered {
                result.included.append(item)
            } else {
                result.later.append(item)
            }
        }
        return result
    }
}
