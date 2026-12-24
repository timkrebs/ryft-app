#if DEBUG
import SwiftUI

enum DirectionOnboardingFixtures {
    /// The prototype's older no-device page (B07), with every area on.
    static var noDevice: [DirectionOnboardingRow] {
        let text = { DirectionUnwiredNotice.localized($0, locale: .current) }
        return [
            .init("train", .dumbbell, subtitle: text("log_workouts_and_track_your_strength"), tint: DirectionColor.strain),
            .init("fuel", .bowl, subtitle: text("log_meals_and_follow_your_targets")),
            .init("journal_tile", .note, subtitle: text("track_habits_and_how_you_feel"), tint: DirectionColor.sleep),
            .init("morning_check_in", .sun, subtitle: text("a_readiness_estimate_from_three_questions"), tint: DirectionColor.recovery),
        ]
    }

    /// The chooser as drawn (S14): both makers' connections offered.
    static var wearRows: [DirectionWearRow] {
        DirectionWearRouting.rows(direct: Set(DirectionWearable.directProviders))
    }

    /// The no-watch page as drawn (S15): workouts, journal and sleep.
    static var noDeviceFeatures: DirectionNoDeviceFeatures {
        DirectionNoDeviceFeatures(strength: true, journal: true, sleep: true)
    }

    static var connected: [DirectionOnboardingRow] {
        [.init("nights_of_sleep", .moon, value: 42.formatted(), tint: DirectionColor.sleep),
         .init("profile_workouts", .dumbbell, value: 118.formatted(), tint: DirectionColor.strain),
         .init("days_of_heart_rate", .heart, value: 90.formatted(), tint: DirectionColor.recovery)]
    }

    static let nights = DirectionOnboardingCopy.calibrationNights
    static var notifications: [DirectionNotificationSample] {
        DirectionOnboardingCopy.notificationSamples(locale: .current)
    }

    static var timeline: [DirectionTimelineStep] {
        DirectionOnboardingCopy.wearableTimeline(locale: .current)
    }

    static var data: DirectionOnboardingData {
        // 132:850 shares the frozen values from Body and baselines.
        let profile = DirectionProfileFixtures.self
        return DirectionOnboardingData(birthYear: profile.birthYear, weight: Int(profile.weight.rounded()), heartRate: profile.heartRate,
                                       sleepNeed: profile.sleepNeed, promises: DirectionOnboardingCopy.accountPromises,
                                       noDevice: noDevice, connected: connected,
                                       nights: nights, notifications: notifications, timeline: timeline)
    }
}
#endif
