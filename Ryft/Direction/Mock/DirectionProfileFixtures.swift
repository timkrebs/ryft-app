#if DEBUG
import SwiftUI

enum DirectionProfileFixtures {
    static let you = [DirectionProfileItem(.body, .user), DirectionProfileItem(.goal, .target)]
    static let general = [DirectionProfileItem(.account, .lock), .init(.notifications, .bell), .init(.units, .sliders),
                          .init(.training, .dumbbell), .init(.journal, .note), .init(.bedtime, .moon)]
    static let dataItems = [DirectionProfileItem(.devices, .watch, tint: DirectionColor.recovery), .init(.appleHealth, .heart, tint: DirectionColor.strain),
                       .init(.privacy, .shield, tint: DirectionColor.sleep)]
    static let resources = [DirectionProfileItem(.whatsNew, .sparkle), .init(.scores, .info), .init(.help, .chat), .init(nil, .star, title: "rate_ryft")]
    static let legal = [DirectionProfileItem(.legal, .doc), .init(.legal, .doc, title: "terms"), .init(.legal, .book, title: "licences")]

    static let features: [DirectionFeature] = [
        .init(title: "coach_note", detail: "two_or_three_sentences_on_your_day_written_b", icon: .sparkle),
        .init(title: "weekly_review", detail: "what_changed_and_why", icon: .calendar),
        .init(title: "the_week_ahead", detail: "proposals_you_accept_or_decline", icon: .chart),
        .init(title: "ask", detail: "questions_about_your_own_numbers", icon: .chat),
        .init(title: "meal_capture", detail: "log_a_meal_from_a_photo", icon: .camera),
    ]

    static let birthYear = 1994
    static let weight = 78.0
    static let heartRate = 188
    static let sleepNeed = 7 * 60 + 45
    static let reminder = 21 * 60 + 30
    static let windDownMinutes = 60
    static let syncTime = 7 * 60 + 12
    static let sourceCount: Int64 = 2
    static let version = 1.0

    // 138:1667 and 138:1827. The release month and policy day use the same frozen December.
    static let build = 42
    static let policyDay = Date(timeIntervalSince1970: 1_797_465_600) // 17 December 2026 UTC

    static let healthReads: [DirectionHealthRead] = [
        .init(key: "sleep", enabled: true), .init(key: "heart_rate", enabled: true), .init(key: "heart_rate_variability", enabled: true),
        .init(key: "profile_workouts", enabled: true), .init(key: "steps", enabled: true), .init(key: "nutrition", enabled: false),
    ]

    /// The preferences drawn in 134:1505, 138:1175–1623 and 144:3458, and what "Reset the prototype" returns to.
    static var preferences: DirectionProfilePreferences {
        DirectionProfilePreferences(goal: .event, yearly: true, morning: true, windDown: true, workout: true, newData: false, largeNumbers: true,
                                    autoAdvance: true, demoData: false, anonymousUsage: false, saveWorkouts: true, caffeine: true, alcohol: false,
                                    lateMeal: true, stress: true, screen: false, bedtime: 22 * 60 + 50, wake: 7 * 60 + 10)
    }

    static var data: DirectionProfileData {
        DirectionProfileData(you: you, general: general, data: dataItems, resources: resources, legal: legal, features: features,
                             birthYear: birthYear, weight: weight, heartRate: heartRate, sleepNeed: sleepNeed, reminder: reminder,
                             windDownMinutes: windDownMinutes, syncTime: syncTime, sourceCount: sourceCount, version: version, build: build,
                             policyDay: policyDay, healthReads: healthReads, requestID: DirectionStateFixtures.requestID,
                             deviceID: "A81F-22C0", name: "Tim K.", initials: "TK", syncSources: "Apple Health, Garmin",
                             email: "name@example.com", timeZone: "Europe/Berlin", signInProviders: "Apple, Google")
    }
}
#endif
