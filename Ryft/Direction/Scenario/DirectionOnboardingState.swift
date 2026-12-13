#if DEBUG
import CoreGraphics
import Observation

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

@MainActor
@Observable
final class DirectionOnboardingState {
    var path: [DirectionOnboardingRoute]
    var welcomePage = DirectionWelcomePage.recovery

    var processHealth = true
    var anonymousUsage = false
    var goal = DirectionProfileGoal.event
    var wearables: Set<DirectionWearable> = [.appleWatch, .garmin]

    init(path: [DirectionOnboardingRoute] = []) {
        self.path = path
    }

    func swipeWelcome(_ delta: CGSize) {
        guard abs(delta.width) >= DirectionOnboardingMetrics.welcomeSwipeDistance, abs(delta.width) > abs(delta.height) else { return }
        turnWelcomePage(forward: delta.width < 0)
    }

    func turnWelcomePage(forward: Bool) {
        if let next = DirectionWelcomePage(rawValue: welcomePage.rawValue + (forward ? 1 : -1)) {
            welcomePage = next
        }
    }

    func back() {
        _ = path.popLast()
    }

    func advance(from route: DirectionOnboardingRoute, alternate: Bool = false) {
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
