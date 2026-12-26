// What Profile shows and edits: the rows, the account's values, the preferences and the app icon. Plain values and a
// binding; the producer owns where the preferences live (memory in the Debug prototype). The inputs keep explicit inits,
// since other files build them (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import SwiftUI

enum DirectionProfileRoute: String, Hashable, CaseIterable {
    case body = "body_and_baselines", goal, account, notifications, units = "units_and_display"
    case appIcon = "app_icon"
    case training, journal = "journal_tile", bedtime = "bedtime_and_wake"
    case devices = "devices_and_sync", appleHealth = "apple_health", privacy = "privacy_and_data", whatsNew = "what_s_new"
    case scores = "how_ryft_scores", help = "help_and_feedback", legal = "privacy_policy", advanced

    var titleKey: String { ProfileSearchID(route: self)?.profileTitleKey ?? rawValue }
    var title: LocalizedStringKey { .init(titleKey) }
}

enum DirectionProfileGoal: String, CaseIterable {
    case fitter = "get_fitter", strength = "build_strength", event = "prepare_for_an_event", sleep = "sleep_and_recover_better", healthy = "stay_healthy"
    case endurance = "profile_endurance", bodyComposition = "profile_body_composition", performance = "profile_performance"
    static let prototypeChoices: [Self] = [.fitter, .strength, .event, .sleep, .healthy]

    var title: LocalizedStringKey { .init(rawValue) }
    var summary: LocalizedStringKey { self == .event ? "event" : title }
}

/// The editable values drawn in 134:1505, 138:1175–1623 and 144:3458. Training and Apple Health share workout writing.
struct DirectionProfilePreferences: Equatable {
    var goal: DirectionProfileGoal?
    var yearly: Bool
    var morning: Bool
    var windDown: Bool
    var workout: Bool
    var newData: Bool
    var notificationsEnabled: Bool { morning || windDown || workout || newData }
    var largeNumbers: Bool
    var autoAdvance: Bool
    var demoData: Bool
    var anonymousUsage: Bool
    var saveWorkouts: Bool
    var caffeine: Bool
    var alcohol: Bool
    var lateMeal: Bool
    var stress: Bool
    var screen: Bool
    /// Minutes after midnight.
    var bedtime: Int
    var wake: Int
    var crashReports = false

    init(goal: DirectionProfileGoal?, yearly: Bool, morning: Bool, windDown: Bool, workout: Bool, newData: Bool, largeNumbers: Bool,
         autoAdvance: Bool, demoData: Bool, anonymousUsage: Bool, saveWorkouts: Bool, caffeine: Bool, alcohol: Bool, lateMeal: Bool,
         stress: Bool, screen: Bool, bedtime: Int, wake: Int) {
        self.goal = goal
        self.yearly = yearly
        self.morning = morning
        self.windDown = windDown
        self.workout = workout
        self.newData = newData
        self.largeNumbers = largeNumbers
        self.autoAdvance = autoAdvance
        self.demoData = demoData
        self.anonymousUsage = anonymousUsage
        self.saveWorkouts = saveWorkouts
        self.caffeine = caffeine
        self.alcohol = alcohol
        self.lateMeal = lateMeal
        self.stress = stress
        self.screen = screen
        self.bedtime = bedtime
        self.wake = wake
    }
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

struct DirectionFeature {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let icon: DirectionIcon

    init(title: LocalizedStringKey, detail: LocalizedStringKey, icon: DirectionIcon) {
        self.title = title
        self.detail = detail
        self.icon = icon
    }

    static let ryftPlus: [Self] = [
        .init(title: "coach_note", detail: "two_or_three_sentences_on_your_day_written_b", icon: .sparkle),
        .init(title: "weekly_review", detail: "what_changed_and_why", icon: .calendar),
        .init(title: "the_week_ahead", detail: "proposals_you_accept_or_decline", icon: .chart),
        .init(title: "ask", detail: "questions_about_your_own_numbers", icon: .chat),
        .init(title: "meal_capture", detail: "log_a_meal_from_a_photo", icon: .camera),
    ]
}

/// One kind of data Apple Health may give RYFT, and whether it arrives.
struct DirectionHealthRead {
    let key: String
    let enabled: Bool

    init(key: String, enabled: Bool) {
        self.key = key
        self.enabled = enabled
    }
}

struct DirectionProfilePrototypeDetails {
    let version: Double
    let build: Int
    let policyDay: Date
    let healthReads: [DirectionHealthRead]
    let requestID: String
    let deviceID: String

    init(version: Double, build: Int, policyDay: Date, healthReads: [DirectionHealthRead], requestID: String, deviceID: String) {
        self.version = version
        self.build = build
        self.policyDay = policyDay
        self.healthReads = healthReads
        self.requestID = requestID
        self.deviceID = deviceID
    }
}

struct DirectionProfileData {
    let you: [DirectionProfileItem]
    let general: [DirectionProfileItem]
    let data: [DirectionProfileItem]
    let resources: [DirectionProfileItem]
    let legal: [DirectionProfileItem]
    /// What RYFT Plus adds.
    let features: [DirectionFeature]
    let birthYear: Int?
    let weight: Double?
    let heartRate: Int?
    /// Minutes.
    let sleepNeed: Int?
    /// Minutes after midnight.
    let reminder: Int
    let windDownMinutes: Int
    /// Minutes after midnight.
    let syncTime: Int?
    let sourceCount: Int64
    let prototype: DirectionProfilePrototypeDetails?
    var version: Double { prototype?.version ?? .zero }
    let name: String
    let firstName: String?
    let goalTitle: String?
    let week: ProfileWeekData
    let initials: String
    let syncSources: String
    let email: String?
    let timeZone: String?
    let signInProviders: String?

    init(you: [DirectionProfileItem], general: [DirectionProfileItem], data: [DirectionProfileItem], resources: [DirectionProfileItem],
         legal: [DirectionProfileItem], features: [DirectionFeature], birthYear: Int?, weight: Double?, heartRate: Int?, sleepNeed: Int?, reminder: Int,
         windDownMinutes: Int, syncTime: Int?, sourceCount: Int64, prototype: DirectionProfilePrototypeDetails? = nil,
         name: String, initials: String, syncSources: String,
         email: String?, timeZone: String?, signInProviders: String?, firstName: String? = nil,
         goalTitle: String? = nil, week: ProfileWeekData = .init()) {
        self.firstName = firstName
        self.goalTitle = goalTitle
        self.week = week
        self.you = you
        self.general = general
        self.data = data
        self.resources = resources
        self.legal = legal
        self.features = features
        self.birthYear = birthYear
        self.weight = weight
        self.heartRate = heartRate
        self.sleepNeed = sleepNeed
        self.reminder = reminder
        self.windDownMinutes = windDownMinutes
        self.syncTime = syncTime
        self.sourceCount = sourceCount
        self.prototype = prototype
        self.name = name
        self.initials = initials
        self.syncSources = syncSources
        self.email = email
        self.timeZone = timeZone
        self.signInProviders = signInProviders
    }

    var syncStatus: String? {
        guard let syncTime else { return nil }
        let time = DirectionDetailFormat.clock(minutes: syncTime)
        return syncSources.isEmpty ? DirectionDetailFormat.text("profile_synced_time", time)
            : DirectionDetailFormat.text("synced_time_and_sources", time, syncSources)
    }

    func lastSync(locale: Locale) -> String? {
        syncTime.map { DirectionDetailFormat.text("last_sync_time_and_sources", locale: locale, DirectionDetailFormat.clock(minutes: $0), sourceCount) }
    }
}

/// What every Profile page gets: the values, the preferences it edits and the app icon picker.
struct DirectionProfileInput {
    let data: DirectionProfileData
    let preferences: Binding<DirectionProfilePreferences>
    let live: DirectionProfileLivePages?
    let devices: DirectionDevicesData?
    let resources: DirectionProfileResources?
    let appIcons: DirectionAppIconPicker

    init(data: DirectionProfileData, preferences: Binding<DirectionProfilePreferences>,
         appIcons: DirectionAppIconPicker, live: DirectionProfileLivePages? = nil, devices: DirectionDevicesData? = nil,
         resources: DirectionProfileResources? = nil) {
        self.data = data
        self.preferences = preferences
        self.appIcons = appIcons
        self.live = live
        self.devices = devices
        self.resources = resources
    }

    var settings: DirectionProfilePreferences { preferences.wrappedValue }
    var releaseVersion: String { DirectionDetailFormat.releaseVersion(resources?.version ?? String(data.version)) }
    var releaseVersionTitle: String { DirectionReleaseNotes.versionTitle(releaseVersion) }
    var releaseNotes: DirectionReleaseNotes? {
        if let resources { return resources.releaseNotes }
        return DirectionReleaseNotes.notes(for: releaseVersion)
    }
}

// swiftlint:enable unneeded_synthesized_initializer
