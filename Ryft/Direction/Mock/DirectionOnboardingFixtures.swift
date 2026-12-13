#if DEBUG
import SwiftUI

enum DirectionOnboardingFixtures {
    // 132:591. Heights and x positions are the thirteen bars in the sample Recovery card.
    static let recovery = 82
    static let sleep = 91
    static let strain = 12.4
    // The colored strokes in 132:623 and 132:629 start at twelve o’clock.
    static let sleepArc: CGFloat = 0.91
    static let strainArc: CGFloat = 0.58
    static let efficiency = 94
    static let wakeTime = 7 * 60 + 10

    static func bars(for page: DirectionWelcomePage) -> [(x: CGFloat, height: CGFloat)] {
        let positions: [CGFloat] = [0, 9, 19, 28, 38, 47, 57, 66, 75, 85, 94, 104, 113]
        let heights: [CGFloat] = switch page {
        case .recovery: [10, 11, 10, 14, 13, 18, 16, 21, 19, 24, 22, 27, 32]
        case .sleep: [14, 18, 12, 20, 16, 22, 15, 24, 19, 26, 21, 28, 30]
        case .strain: [8, 12, 10, 16, 9, 20, 14, 24, 11, 18, 26, 22, 30]
        }
        return Array(zip(positions, heights))
    }

    // 132:850 shares the frozen values from Body and baselines.
    static let birthYear = DirectionProfileFixtures.birthYear
    static let weight = DirectionProfileFixtures.weight
    static func estimate(locale: Locale) -> String {
        let minutes = DirectionProfileFixtures.sleepNeed
        let duration = DirectionDetailFormat.text("onboarding_estimate_duration", DirectionDeviceFixtures.integer(minutes / 60, locale: locale),
                                                  DirectionDeviceFixtures.integer(minutes % 60, locale: locale))
        return DirectionDetailFormat.text("max_heart_rate_188_bpm_sleep_need_7h_45m", DirectionProfileFixtures.heartRate.formatted(), duration)
    }

    struct DirectionRow {
        let title: LocalizedStringKey
        let icon: DirectionIcon
        let subtitle: String?
        let count: Int?
        let tint: Color?

        init(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String.LocalizationValue? = nil, count: Int? = nil, tint: Color? = nil) {
            self.title = title
            self.icon = icon
            subtitle = detail.map { String(localized: $0, table: "Direction") }
            self.count = count
            self.tint = tint
        }
    }

    static let promises: [DirectionRow] = [
        .init("never_sold", .lock, "not_shared_for_advertising_ever"),
        .init("you_decide_what_syncs", .sliders, "nothing_leaves_your_iphone_before_you_agree"),
        .init("export_or_delete_at_any_time", .download, "both_are_two_taps_away_in_profile"),
    ]
    static let garmin: [DirectionRow] = [
        .init("read_only", .lock, "ryft_never_writes_to_your_garmin_account"),
        .init("only_what_your_scores_need", .target, "sleep_heart_rate_hrv_and_workouts"),
        .init("disconnect_at_any_time", .x, "in_profile_devices_and_sync"),
    ]
    static let noDevice: [DirectionRow] = [
        .init("train", .dumbbell, "log_workouts_and_track_your_strength", tint: DirectionColor.strain),
        .init("fuel", .bowl, "log_meals_and_follow_your_targets"),
        .init("journal_tile", .note, "track_habits_and_how_you_feel", tint: DirectionColor.sleep),
        .init("morning_check_in", .sun, "a_readiness_estimate_from_three_questions", tint: DirectionColor.recovery),
    ]
    static let connected: [DirectionRow] = [
        .init("nights_of_sleep", .moon, count: 42, tint: DirectionColor.sleep),
        .init("profile_workouts", .dumbbell, count: 118, tint: DirectionColor.strain),
        .init("days_of_heart_rate", .heart, count: 90, tint: DirectionColor.recovery),
    ]
    static let nights: Int64 = 7
    static let bedtime = 22 * 60 + 50
    static var notifications: [(title: LocalizedStringKey, message: String)] {
        [("recovery_is_ready", DirectionDetailFormat.text("82_a_good_day_for_a_hard_session", Int64(recovery))),
         ("time_to_wind_down", DirectionDetailFormat.text("in_bed_by_22_50_for_a_full_night", DirectionProfileFixtures.clock(bedtime)))]
    }

    static var timeline: [(title: String, detail: LocalizedStringKey)] {
        [(DirectionDetailFormat.text("tonight"), "wear_your_device_to_bed"),
         (DirectionDetailFormat.text("tomorrow"), "your_first_recovery_and_sleep_scores"),
         (DirectionDetailFormat.text("after_7_nights", nights), "scores_calibrated_to_your_own_baseline")]
    }
}
#endif
