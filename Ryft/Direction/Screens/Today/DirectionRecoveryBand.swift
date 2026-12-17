enum DirectionRecoveryBand: String {
    case high, moderate, low

    static func from(score: Int) -> Self {
        switch score {
        case 67...: .high
        case 34...: .moderate
        default: .low
        }
    }

    var briefingKey: String {
        switch self {
        case .high: "recovery_is_high_great_day_for_a_workout"
        case .moderate: "recovery_is_moderate_keep_something_in_reserve"
        case .low: "recovery_is_low_keep_today_easy"
        }
    }

    var detailTitleKey: String {
        switch self {
        case .high: "recovery_is_high"
        case .moderate: "recovery_is_moderate"
        case .low: "recovery_is_low"
        }
    }

    var detailSubtitleKey: String {
        switch self {
        case .high: "a_good_day_for_a_hard_session"
        case .moderate: "train_but_keep_something_in_reserve"
        case .low: "an_easy_day_helps_most"
        }
    }
}
