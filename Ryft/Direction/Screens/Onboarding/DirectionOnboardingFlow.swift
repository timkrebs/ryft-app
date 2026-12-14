// Where the onboarding is and what was chosen on the way, as a value. The onboarding edits it through a binding; the
// producer keeps it and starts it again (the Debug scenario store today). The inputs keep explicit inits, since other files
// build them (ci-quality trap 12: memberwise inits differ across toolchains).
// swiftlint:disable unneeded_synthesized_initializer
import CoreGraphics
import SwiftUI

enum DirectionWelcomePage: Int, CaseIterable {
    case recovery, sleep, strain
}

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

    mutating func swipeWelcome(_ delta: CGSize) {
        guard abs(delta.width) >= DirectionOnboardingMetrics.welcomeSwipeDistance, abs(delta.width) > abs(delta.height) else { return }
        turnWelcomePage(forward: delta.width < 0)
    }

    mutating func turnWelcomePage(forward: Bool) {
        if let next = DirectionWelcomePage(rawValue: welcomePage.rawValue + (forward ? 1 : -1)) {
            welcomePage = next
        }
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

/// A row of the onboarding's lists: a title, an icon, and a detail or a count.
struct DirectionOnboardingRow {
    let title: LocalizedStringKey
    let icon: DirectionIcon
    let subtitle: String?
    let count: Int?
    let tint: Color?

    init(_ title: LocalizedStringKey, _ icon: DirectionIcon, subtitle: String? = nil, count: Int? = nil, tint: Color? = nil) {
        self.title = title
        self.icon = icon
        self.subtitle = subtitle
        self.count = count
        self.tint = tint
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

/// A bar of the welcome pictures: its x position and height in the sample card.
struct DirectionSampleBar {
    let x: CGFloat
    let height: CGFloat

    init(x: CGFloat, height: CGFloat) {
        self.x = x
        self.height = height
    }
}

/// What the onboarding shows: the welcome pictures' sample values, the promises and lists, what was found on the
/// iPhone, the estimate from "About you", the sample notifications and the timeline.
struct DirectionOnboardingData {
    let recovery: Int
    let sleep: Int
    let strain: Double
    /// The coloured strokes start at twelve o'clock.
    let sleepArc: CGFloat
    let strainArc: CGFloat
    let efficiency: Int
    /// Minutes after midnight.
    let bedtime: Int
    let wakeTime: Int
    let workoutMinutes: Int
    let recoveryBars: [DirectionSampleBar]
    let sleepBars: [DirectionSampleBar]
    let strainBars: [DirectionSampleBar]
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

    init(recovery: Int, sleep: Int, strain: Double, sleepArc: CGFloat, strainArc: CGFloat, efficiency: Int, bedtime: Int, wakeTime: Int,
         workoutMinutes: Int, recoveryBars: [DirectionSampleBar], sleepBars: [DirectionSampleBar], strainBars: [DirectionSampleBar],
         birthYear: Int, weight: Int, heartRate: Int, sleepNeed: Int, promises: [DirectionOnboardingRow], garmin: [DirectionOnboardingRow],
         noDevice: [DirectionOnboardingRow], connected: [DirectionOnboardingRow], nights: Int64, notifications: [DirectionNotificationSample],
         timeline: [DirectionTimelineStep]) {
        self.recovery = recovery
        self.sleep = sleep
        self.strain = strain
        self.sleepArc = sleepArc
        self.strainArc = strainArc
        self.efficiency = efficiency
        self.bedtime = bedtime
        self.wakeTime = wakeTime
        self.workoutMinutes = workoutMinutes
        self.recoveryBars = recoveryBars
        self.sleepBars = sleepBars
        self.strainBars = strainBars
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

    func bars(for page: DirectionWelcomePage) -> [DirectionSampleBar] {
        switch page {
        case .recovery: recoveryBars
        case .sleep: sleepBars
        case .strain: strainBars
        }
    }

    func estimate(locale: Locale) -> String {
        let duration = DirectionDetailFormat.text("onboarding_estimate_duration", DirectionDetailFormat.integer(sleepNeed / 60, locale: locale),
                                                  DirectionDetailFormat.integer(sleepNeed % 60, locale: locale))
        return DirectionDetailFormat.text("max_heart_rate_188_bpm_sleep_need_7h_45m", heartRate.formatted(), duration)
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

// swiftlint:enable unneeded_synthesized_initializer
