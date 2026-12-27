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
        case .appleHealth: Self.wear.initialPath + [.appleHealth]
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

/// The answers to "What do you wear?" (Figma S14). `appleHealth` names no device: the phone's own Apple Health data. A tracker
/// without a row of its own is "Other device"; one stored by an earlier build keeps its catalogue id and needs no case here.
enum DirectionWearable: String, CaseIterable {
    case appleWatch = "apple_watch", garmin, suunto, appleHealth = "apple_health", other, noDevice = "no-device"

    var title: LocalizedStringKey {
        switch self {
        case .appleWatch: "profile_apple_watch"
        case .garmin: "profile_garmin"
        case .suunto: "suunto"
        case .appleHealth: "apple_health"
        case .other: "wear_other_device"
        case .noDevice: "wear_no_watch"
        }
    }

    /// The makers with a connection of their own. Whether one is offered to an account is the live layer's answer.
    static let directProviders: [Self] = [.garmin, .suunto]
}

#if DEBUG
/// The onboarding's place and choices. `run` names one pass through it: a new run starts at its first page again.
struct DirectionOnboardingFlow: Equatable {
    var run: Int
    var path: [DirectionOnboardingRoute]
    var processHealth: Bool
    var anonymousUsage: Bool
    var goal: DirectionProfileGoal
    var wearable: DirectionWearable?

    init(run: Int = 0, path: [DirectionOnboardingRoute] = [], processHealth: Bool = true,
         anonymousUsage: Bool = false, goal: DirectionProfileGoal = .event, wearable: DirectionWearable? = nil) {
        self.run = run
        self.path = path
        self.processHealth = processHealth
        self.anonymousUsage = anonymousUsage
        self.goal = goal
        self.wearable = wearable
    }

    mutating func back() {
        _ = path.popLast()
    }

    mutating func chooseWearable(_ choice: DirectionWearable, directChoices: Set<DirectionWearable>) {
        guard path.last == .wear else { return }
        wearable = choice
        // The prototype has no page for the way through Apple Health: both lead to the Apple Health page.
        switch DirectionWearRouting.destination(for: choice, direct: directChoices) {
        case .noDevice: path.append(.noDevice)
        case .direct: path.append(.direct)
        case .alternative, .appleHealth: path.append(.appleHealth)
        }
    }

    mutating func advance(from route: DirectionOnboardingRoute, alternate: Bool = false) {
        guard (path.last ?? .welcome) == route else { return }
        switch route {
        case .welcome: path.append(.account)
        case .account: path.append(.consent)
        case .consent: path.append(.goal)
        case .goal: path.append(.aboutYou)
        case .aboutYou: path.append(.wear)
        case .wear: break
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

/// A row of the onboarding's lists: a title, an icon, and a detail or a readout.
struct DirectionOnboardingRow {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let subtitle: String?
    let value: String?
    let count: Int?
    let tint: Color?
    let iconSize: CGFloat
    let countIsPartial: Bool

    init(_ title: LocalizedStringKey, _ icon: DirectionIcon, subtitle: String? = nil, value: String? = nil, count: Int? = nil,
         tint: Color? = nil, iconSize: CGFloat = DirectionSurfaceMetrics.settingsIcon, countIsPartial: Bool = false) {
        self.title = title
        self.icon = icon
        self.subtitle = subtitle
        self.value = value
        self.count = count
        self.tint = tint
        self.iconSize = iconSize
        self.countIsPartial = countIsPartial
    }

    /// The readout: a served count in the reader's locale, otherwise the formatted value.
    func readoutText(locale: Locale) -> String? {
        countText(locale: locale) ?? value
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

/// The live page lists only the readings in the maker's offer.
enum DirectionWearReading: String, CaseIterable {
    case sleep, hrv, heartRate = "onboarding_heart_rate", workouts = "profile_workouts"
    case steps, oxygen = "health_week_oxygen", respiration = "intro_respiratory", energy = "active_energy"
}

enum DirectionOnboardingCopy {
    static let calibrationNights: Int64 = 7

    static func notificationSamples(locale: Locale) -> [DirectionNotificationSample] {
        let bedtime = DirectionDetailFormat.clock(minutes: 22 * 60 + 50)
        return [
            .init(title: "recovery_is_ready", message: localized("readiness_and_recommendation", locale: locale, Int64(82))),
            .init(title: "time_to_wind_down", message: localized("full_night_bedtime", locale: locale, bedtime)),
        ]
    }

    static func wearableTimeline(locale: Locale) -> [DirectionTimelineStep] {
        [
            .init(title: localized("tonight", locale: locale), detail: "wear_your_device_to_bed"),
            .init(title: localized("tomorrow", locale: locale), detail: "onboarding_all_set_data"),
            .init(title: localized("after_nights", locale: locale, calibrationNights), detail: "onboarding_all_set_calibration"),
        ]
    }

    static func calibrationNote(locale: Locale, nights: Int64 = calibrationNights) -> String {
        localized("scores_sharpen_over_first_nights", locale: locale, nights)
    }

    static var accountPromises: [DirectionOnboardingRow] {
        [row("never_sold", .lock, "not_shared_for_advertising_ever"),
         row("you_decide_what_syncs", .sliders, "nothing_leaves_your_iphone_before_you_agree"),
         row("export_or_delete_at_any_time", .download, "both_are_two_taps_away_in_profile")]
    }

    static func directDataRows(locale: Locale, suunto: Bool, readings: Set<DirectionWearReading> = [.sleep, .hrv]) -> [DirectionOnboardingRow] {
        func localizedRow(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String,
                          iconSize: CGFloat = DirectionSurfaceMetrics.settingsIcon) -> DirectionOnboardingRow {
            let subtitle = Bundle.main.localizedString(forKey: detail, value: nil, table: "Direction", localizations: [locale.language])
            return DirectionOnboardingRow(title, icon, subtitle: subtitle, iconSize: iconSize)
        }
        let names = DirectionWearReading.allCases.filter { readings.contains($0) }.map {
            DirectionUnwiredNotice.localized($0.rawValue, locale: locale)
        }
        var rows = [
            localizedRow("read_only", .lock, suunto ? "never_writes_suunto" : "ryft_never_writes_to_your_garmin_account"),
        ]
        if !names.isEmpty {
            rows.append(DirectionOnboardingRow("only_what_your_scores_need", .target, subtitle: names.formatted(.list(type: .and).locale(locale))))
        }
        return rows + [
            localizedRow("disconnect_at_any_time", .x, suunto ? "connect_suunto_deletes" : "connect_garmin_deletes"),
            localizedRow("from_today_on", .calendar, "history_from_apple_health", iconSize: DirectionOnboardingMetrics.garminCalendarGlyph),
        ]
    }

    private static func row(_ title: LocalizedStringKey, _ icon: DirectionIcon, _ detail: String.LocalizationValue) -> DirectionOnboardingRow {
        DirectionOnboardingRow(title, icon, subtitle: String(localized: detail, table: "Direction"))
    }

    private static func localized(_ key: String, locale: Locale, _ arguments: CVarArg...) -> String {
        let format = Bundle.main.localizedString(forKey: key, value: nil, table: "Direction", localizations: [locale.language])
        return String(format: format, locale: locale, arguments: arguments)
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
    let noDevice: [DirectionOnboardingRow]
    let connected: [DirectionOnboardingRow]
    let nights: Int64
    let notifications: [DirectionNotificationSample]
    let timeline: [DirectionTimelineStep]

    init(birthYear: Int, weight: Int, heartRate: Int, sleepNeed: Int, promises: [DirectionOnboardingRow],
         noDevice: [DirectionOnboardingRow], connected: [DirectionOnboardingRow],
         nights: Int64, notifications: [DirectionNotificationSample], timeline: [DirectionTimelineStep]) {
        self.birthYear = birthYear
        self.weight = weight
        self.heartRate = heartRate
        self.sleepNeed = sleepNeed
        self.promises = promises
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
