// Where the onboarding is and what was chosen on the way, as a value. The onboarding edits it through a binding; the
// producer keeps it and starts it again (the Debug scenario store today). The inputs keep explicit inits, since other files
// build them (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import CoreGraphics
import SwiftUI

enum DirectionOnboardingRoute: String, Hashable, CaseIterable {
    case welcome, account, consent, goal, aboutYou = "about-you", wear, direct
    case noDevice = "no-device", appleHealth = "apple-health", connected, notifications, allSet = "all-set"

    /// The initial stack used by a preview or a capture, including the actual Back destinations.
    var initialPath: [Self] {
        switch self {
        case .welcome: []
        case .account: [.account]
        case .consent: Self.account.initialPath + [.consent]
        case .goal: Self.consent.initialPath + [.goal]
        case .aboutYou: Self.goal.initialPath + [.aboutYou]
        case .wear: Self.aboutYou.initialPath + [.wear]
        case .direct, .noDevice: Self.wear.initialPath + [self]
        case .appleHealth: Self.direct.initialPath + [.appleHealth]
        case .connected: Self.appleHealth.initialPath + [.connected]
        case .notifications: Self.connected.initialPath + [.notifications]
        case .allSet: Self.notifications.initialPath + [.allSet]
        }
    }

    var progress: Int? {
        switch self {
        case .welcome: nil
        case .account: 1
        case .consent: 2
        case .goal, .aboutYou: 3
        case .wear, .direct, .noDevice: 4
        case .appleHealth, .connected, .notifications: 5
        case .allSet: 6
        }
    }
}

#if DEBUG
enum DirectionWearable: String, CaseIterable {
    case appleWatch = "profile_apple_watch", garmin = "profile_garmin", suunto, oura, polar, other = "other_via_apple_health"
}

/// The onboarding's place and choices. `run` names one pass through it: a new run starts at its first page again.
struct DirectionOnboardingFlow: Equatable {
    var run: Int
    var path: [DirectionOnboardingRoute]
    var welcomePage: DirectionWelcomePage
    var processHealth: Bool
    var anonymousUsage: Bool
    var goal: DirectionProfileGoal
    var wearables: Set<DirectionWearable>

    init(run: Int = 0, path: [DirectionOnboardingRoute] = [], welcomePage: DirectionWelcomePage = .recovery, processHealth: Bool = true,
         anonymousUsage: Bool = false, goal: DirectionProfileGoal = .event, wearables: Set<DirectionWearable> = [.appleWatch, .garmin]) {
        self.run = run
        self.path = path
        self.welcomePage = welcomePage
        self.processHealth = processHealth
        self.anonymousUsage = anonymousUsage
        self.goal = goal
        self.wearables = wearables
    }

    mutating func back() {
        _ = path.popLast()
    }

    mutating func advance(from route: DirectionOnboardingRoute, alternate: Bool = false) {
        guard (path.last ?? .welcome) == route else { return }
        switch route {
        case .welcome: path.append(.account)
        case .account: path.append(.consent)
        case .consent: path.append(.goal)
        case .goal: path.append(.aboutYou)
        case .aboutYou: path.append(.wear)
        case .wear: path.append(alternate ? .noDevice : .direct)
        case .direct: path.append(.appleHealth)
        case .noDevice: path.append(.notifications)
        case .appleHealth: path.append(.connected)
        case .connected:
            if alternate, let wear = path.lastIndex(of: .wear) {
                path.removeSubrange(path.index(after: wear)...)
            } else {
                path.append(.notifications)
            }
        case .notifications: path.append(.allSet)
        case .allSet: break
        }
    }
}

#endif

/// A row of the onboarding's lists: a title, an icon, and a detail or a count.
struct DirectionOnboardingRow {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let subtitle: String?
    let count: Int?
    let tint: Color?
    let countIsPartial: Bool

    init(_ title: LocalizedStringKey, _ icon: DirectionIcon, subtitle: String? = nil, count: Int? = nil, tint: Color? = nil,
         countIsPartial: Bool = false) {
        self.title = title
        self.icon = icon
        self.subtitle = subtitle
        self.count = count
        self.tint = tint
        self.countIsPartial = countIsPartial
    }

    func countText(locale: Locale) -> String? {
        count.map { DirectionDetailFormat.integer($0, locale: locale) }
    }

    func spokenCount(locale: Locale) -> String? {
        guard let count = countText(locale: locale) else { return nil }
        guard countIsPartial else { return count }
        let format = DirectionUnwiredNotice.localized("import_count_so_far", locale: locale)
        return String(format: format, locale: locale, count)
    }
}

enum DirectionOnboardingCopy {
    static var accountPromises: [DirectionOnboardingRow] {
        [row("never_sold", .lock, "not_shared_for_advertising_ever"),
         row("you_decide_what_syncs", .sliders, "nothing_leaves_your_iphone_before_you_agree"),
         row("export_or_delete_at_any_time", .download, "both_are_two_taps_away_in_profile")]
    }

    static var garminPromises: [DirectionOnboardingRow] {
        [row("read_only", .lock, "ryft_never_writes_to_your_garmin_account"),
         row("only_what_your_scores_need", .target, "sleep_heart_rate_hrv_and_workouts"),
         row("disconnect_at_any_time", .x, "in_profile_devices_and_sync")]
    }

    private static func row(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String.LocalizationValue) -> DirectionOnboardingRow {
        DirectionOnboardingRow(title, icon, subtitle: String(localized: detail, table: "Direction"))
    }
}

/// A sample notification: its title key and its message.
struct DirectionNotificationSample {
    let title: LocalizedStringKey
    let message: String

    init(title: LocalizedStringKey, message: String) {
        self.title = title
        self.message = message
    }
}

/// A step of "what happens next".
struct DirectionTimelineStep {
    let title: String
    let detail: LocalizedStringKey

    init(title: String, detail: LocalizedStringKey) {
        self.title = title
        self.detail = detail
    }
}

#if DEBUG
/// The prototype’s example profile, lists, and end-of-setup illustrations.
struct DirectionOnboardingData {
    let birthYear: Int
    let weight: Int
    let heartRate: Int
    /// Minutes.
    let sleepNeed: Int
    let promises: [DirectionOnboardingRow]
    let garmin: [DirectionOnboardingRow]
    let noDevice: [DirectionOnboardingRow]
    let connected: [DirectionOnboardingRow]
    let nights: Int64
    let notifications: [DirectionNotificationSample]
    let timeline: [DirectionTimelineStep]

    init(birthYear: Int, weight: Int, heartRate: Int, sleepNeed: Int, promises: [DirectionOnboardingRow],
         garmin: [DirectionOnboardingRow], noDevice: [DirectionOnboardingRow], connected: [DirectionOnboardingRow],
         nights: Int64, notifications: [DirectionNotificationSample], timeline: [DirectionTimelineStep]) {
        self.birthYear = birthYear
        self.weight = weight
        self.heartRate = heartRate
        self.sleepNeed = sleepNeed
        self.promises = promises
        self.garmin = garmin
        self.noDevice = noDevice
        self.connected = connected
        self.nights = nights
        self.notifications = notifications
        self.timeline = timeline
    }
}

/// What the onboarding's actions do. The defaults do nothing.
struct DirectionOnboardingActions {
    /// "Open Today" on the last page.
    var finish: () -> Void
    /// The person moved on from a failed sign-in.
    var clearSignInError: () -> Void

    init(finish: @escaping () -> Void = {}, clearSignInError: @escaping () -> Void = {}) {
        self.finish = finish
        self.clearSignInError = clearSignInError
    }
}

#endif

// swiftlint:enable unneeded_synthesized_initializer
