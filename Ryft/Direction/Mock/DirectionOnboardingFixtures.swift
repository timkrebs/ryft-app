#if DEBUG
import SwiftUI

enum DirectionOnboardingFixtures {
    static var noDevice: [DirectionOnboardingRow] {
        DirectionOnboardingCopy.noDeviceRows(locale: .current, foodAndJournalAvailable: true, checkInAvailable: true)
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
