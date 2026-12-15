#if DEBUG
import SwiftUI

enum DirectionOnboardingFixtures {
    /// A row whose detail is a catalog key, looked up now.
    private static func row(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String.LocalizationValue? = nil, count: Int? = nil,
                            tint: Color? = nil) -> DirectionOnboardingRow {
        DirectionOnboardingRow(title, icon, subtitle: detail.map { String(localized: $0, table: "Direction") }, count: count, tint: tint)
    }

    static var noDevice: [DirectionOnboardingRow] {
        [row("train", .dumbbell, "log_workouts_and_track_your_strength", tint: DirectionColor.strain),
         row("fuel", .bowl, "log_meals_and_follow_your_targets"),
         row("journal_tile", .note, "track_habits_and_how_you_feel", tint: DirectionColor.sleep),
         row("morning_check_in", .sun, "a_readiness_estimate_from_three_questions", tint: DirectionColor.recovery)]
    }

    static var connected: [DirectionOnboardingRow] {
        [row("nights_of_sleep", .moon, count: 42, tint: DirectionColor.sleep),
         row("profile_workouts", .dumbbell, count: 118, tint: DirectionColor.strain),
         row("days_of_heart_rate", .heart, count: 90, tint: DirectionColor.recovery)]
    }

    static let nights: Int64 = 7
    static let bedtime = 22 * 60 + 50
    static var notifications: [DirectionNotificationSample] {
        [.init(title: "recovery_is_ready", message: DirectionDetailFormat.text("readiness_and_recommendation", Int64(82))),
         .init(title: "time_to_wind_down",
               message: DirectionDetailFormat.text("full_night_bedtime", DirectionDetailFormat.clock(minutes: bedtime)))]
    }

    static var timeline: [DirectionTimelineStep] {
        [.init(title: DirectionDetailFormat.text("tonight"), detail: "wear_your_device_to_bed"),
         .init(title: DirectionDetailFormat.text("tomorrow"), detail: "your_first_recovery_and_sleep_scores"),
         .init(title: DirectionDetailFormat.text("after_nights", nights), detail: "scores_calibrated_to_your_own_baseline")]
    }

    static var data: DirectionOnboardingData {
        // 132:850 shares the frozen values from Body and baselines.
        let profile = DirectionProfileFixtures.self
        return DirectionOnboardingData(birthYear: profile.birthYear, weight: Int(profile.weight.rounded()), heartRate: profile.heartRate,
                                       sleepNeed: profile.sleepNeed, promises: DirectionOnboardingCopy.accountPromises,
                                       garmin: DirectionOnboardingCopy.garminPromises, noDevice: noDevice, connected: connected,
                                       nights: nights, notifications: notifications, timeline: timeline)
    }
}
#endif
