#if DEBUG
import SwiftUI

enum DirectionProfileRoute: String, Hashable {
    case body = "body_and_baselines", goal, account, notifications, units = "units_and_display"
    case appIcon = "app_icon"
    case training, journal = "journal_tile", bedtime = "bedtime_and_wake"
    case devices = "devices_and_sync", appleHealth = "apple_health", privacy = "privacy_and_data", whatsNew = "what_s_new"
    case scores = "how_ryft_scores", help = "help_and_feedback", legal = "privacy_policy", advanced

    var title: LocalizedStringKey { .init(rawValue) }
}

enum DirectionProfileGoal: String, CaseIterable {
    case fitter = "get_fitter", strength = "build_strength", event = "prepare_for_an_event", sleep = "sleep_and_recover_better", healthy = "stay_healthy"
    var title: LocalizedStringKey { .init(rawValue) }
    var summary: LocalizedStringKey { self == .event ? "event" : title }
}

/// The editable values drawn in 134:1505, 138:1175–1623 and 144:3458. Training and Apple Health share workout writing.
struct DirectionProfilePreferences: Equatable {
    var goal = DirectionProfileGoal.event
    var yearly = true
    var morning = true
    var windDown = true
    var workout = true
    var newData = false
    var notificationsEnabled: Bool { morning || windDown || workout || newData }
    var largeNumbers = true
    var autoAdvance = true
    var demoData = false
    var anonymousUsage = false
    var saveWorkouts = true
    var caffeine = true
    var alcohol = false
    var lateMeal = true
    var stress = true
    var screen = false
    var bedtime = 22 * 60 + 50
    var wake = 7 * 60 + 10
}

struct DirectionProfileItem: Identifiable {
    let title: String
    let icon: DirectionIcon
    let route: DirectionProfileRoute?
    let tint: Color?
    var id: String { title }
    var label: LocalizedStringKey { .init(title) }

    init(_ route: DirectionProfileRoute?, _ icon: DirectionIcon, title: String? = nil, tint: Color? = nil) {
        self.route = route
        self.icon = icon
        self.title = title ?? route?.rawValue ?? ""
        self.tint = tint
    }
}

enum DirectionProfileFixtures {
    static let you = [DirectionProfileItem(.body, .user), DirectionProfileItem(.goal, .target)]
    static let general = [DirectionProfileItem(.account, .lock), .init(.notifications, .bell), .init(.units, .sliders),
                          .init(.training, .dumbbell), .init(.journal, .note), .init(.bedtime, .moon)]
    static let data = [DirectionProfileItem(.devices, .watch, tint: DirectionColor.recovery), .init(.appleHealth, .heart, tint: DirectionColor.strain),
                       .init(.privacy, .shield, tint: DirectionColor.sleep)]
    static let resources = [DirectionProfileItem(.whatsNew, .sparkle), .init(.scores, .info), .init(.help, .chat), .init(nil, .star, title: "rate_ryft")]
    static let legal = [DirectionProfileItem(.legal, .doc), .init(.legal, .doc, title: "terms"), .init(.legal, .book, title: "licences")]

    static let features: [(title: LocalizedStringKey, detail: LocalizedStringKey, icon: DirectionIcon)] = [
        ("coach_note", "two_or_three_sentences_on_your_day_written_b", .sparkle),
        ("weekly_review", "what_changed_and_why", .calendar), ("the_week_ahead", "proposals_you_accept_or_decline", .chart),
        ("ask", "questions_about_your_own_numbers", .chat), ("meal_capture", "log_a_meal_from_a_photo", .camera),
    ]

    static let birthYear = 1994
    static let weight = 78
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

    static func versionDate(locale: Locale, includesDay: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = DirectionDeviceFixtures.dateLocale(locale)
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .gmt
        formatter.dateFormat = includesDay ? (locale.language.languageCode == .german ? "d. MMM yyyy" : "d MMM yyyy") : "MMMM yyyy"
        return formatter.string(from: policyDay)
    }

    static let healthReads: [(key: String, enabled: Bool)] = [
        ("sleep", true), ("heart_rate", true), ("heart_rate_variability", true), ("profile_workouts", true), ("steps", true), ("nutrition", false),
    ]

    static func clock(_ minutes: Int) -> String {
        DirectionDeviceFixtures.device.clock(DateComponents(hour: minutes / 60, minute: minutes % 60))
    }

    static var syncStatus: String {
        DirectionDetailFormat.text("synced_07_12_apple_health_garmin", clock(syncTime), String(localized: "profile_sources", table: "Direction"))
    }

    static var lastSync: String { DirectionDetailFormat.text("last_sync_07_12_2_sources", clock(syncTime), sourceCount) }
}
#endif
