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

    static func bars(for page: DirectionWelcomePage) -> [DirectionSampleBar] {
        let positions: [CGFloat] = [0, 9, 19, 28, 38, 47, 57, 66, 75, 85, 94, 104, 113]
        let heights: [CGFloat] = switch page {
        case .recovery: [10, 11, 10, 14, 13, 18, 16, 21, 19, 24, 22, 27, 32]
        case .sleep: [14, 18, 12, 20, 16, 22, 15, 24, 19, 26, 21, 28, 30]
        case .strain: [8, 12, 10, 16, 9, 20, 14, 24, 11, 18, 26, 22, 30]
        }
        return zip(positions, heights).map { DirectionSampleBar(x: $0, height: $1) }
    }

    /// A row whose detail is a catalog key, looked up now.
    private static func row(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String.LocalizationValue? = nil, count: Int? = nil,
                            tint: Color? = nil) -> DirectionOnboardingRow {
        DirectionOnboardingRow(title, icon, subtitle: detail.map { String(localized: $0, table: "Direction") }, count: count, tint: tint)
    }

    static var promises: [DirectionOnboardingRow] {
        [row("never_sold", .lock, "not_shared_for_advertising_ever"),
         row("you_decide_what_syncs", .sliders, "nothing_leaves_your_iphone_before_you_agree"),
         row("export_or_delete_at_any_time", .download, "both_are_two_taps_away_in_profile")]
    }

    static var garmin: [DirectionOnboardingRow] {
        [row("read_only", .lock, "ryft_never_writes_to_your_garmin_account"),
         row("only_what_your_scores_need", .target, "sleep_heart_rate_hrv_and_workouts"),
         row("disconnect_at_any_time", .x, "in_profile_devices_and_sync")]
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
        [.init(title: "recovery_is_ready", message: DirectionDetailFormat.text("82_a_good_day_for_a_hard_session", Int64(recovery))),
         .init(title: "time_to_wind_down",
               message: DirectionDetailFormat.text("in_bed_by_22_50_for_a_full_night", DirectionDetailFormat.clock(minutes: bedtime)))]
    }

    static var timeline: [DirectionTimelineStep] {
        [.init(title: DirectionDetailFormat.text("tonight"), detail: "wear_your_device_to_bed"),
         .init(title: DirectionDetailFormat.text("tomorrow"), detail: "your_first_recovery_and_sleep_scores"),
         .init(title: DirectionDetailFormat.text("after_7_nights", nights), detail: "scores_calibrated_to_your_own_baseline")]
    }

    static var data: DirectionOnboardingData {
        // 132:850 shares the frozen values from Body and baselines.
        let profile = DirectionProfileFixtures.self
        return DirectionOnboardingData(recovery: recovery, sleep: sleep, strain: strain, sleepArc: sleepArc, strainArc: strainArc,
                                       efficiency: efficiency, bedtime: bedtime, wakeTime: wakeTime,
                                       workoutMinutes: DirectionDeviceFixtures.device.workoutMinutes, recoveryBars: bars(for: .recovery),
                                       sleepBars: bars(for: .sleep), strainBars: bars(for: .strain), birthYear: profile.birthYear,
                                       weight: profile.weight, heartRate: profile.heartRate, sleepNeed: profile.sleepNeed, promises: promises,
                                       garmin: garmin, noDevice: noDevice, connected: connected, nights: nights, notifications: notifications,
                                       timeline: timeline)
    }
}
#endif
