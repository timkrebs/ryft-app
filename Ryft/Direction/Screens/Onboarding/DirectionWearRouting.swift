// "What do you wear?" as plain values (docs/work/2026-12-23-direction-week/design.md §E, Figma S14 `377:4952`): the six rows, the
// line under each that says which way the data takes for this account, where a tap leads, and what it stores about the
// person's device. No view and no account state: the live layer says which makers' connections this account is offered
// (`direct`) and maps the answers to its own write paths.
import Foundation

/// The maker's page. A retry reads the offer again. Only an offer or a reconnect can open authorization.
enum DirectionWearConnection: Equatable {
    case unavailable, checking, offered, connected, reconnect, revoked, full, retry

    var checksConnection: Bool {
        self != .unavailable && self != .full
    }

    func actionKey(for choice: DirectionWearable, failed: Bool) -> String {
        switch self {
        case .connected: "continue"
        case .reconnect, .revoked: choice == .garmin ? "direct_reconnect_garmin" : "try_again"
        case .retry: "try_again"
        case .checking, .offered:
            failed ? "try_again" : (choice == .suunto ? "continue_to_suunto" : "continue_to_garmin_connect")
        case .full, .unavailable: "wear_alternative_continue"
        }
    }
}

/// Where a choice leads.
enum DirectionWearDestination: Equatable {
    /// The maker's own connection is offered to this account: its page checks the offer and connects.
    case direct
    /// A watch whose maker's connection this account is not offered: the page that explains the way through Apple Health.
    case alternative
    /// Apple Health carries the data and nothing needs explaining: the setup goes on.
    case appleHealth
    /// No watch: the page that says what works without one.
    case noDevice
}

/// What a choice stores about the person's device, on this phone. None of them is a connection or a permission.
enum DirectionWearClaim: Equatable {
    /// The tracker the person wears, by its catalogue id.
    case device(String)
    /// No watch: the phone alone.
    case phoneOnly
    /// Apple Health without naming a device: nothing is claimed.
    case nothing
}

/// The line under a row's title: the way the data takes.
enum DirectionWearPath: String, CaseIterable {
    case viaAppleHealth, checkConnection, fromPhone, fewerReadings

    /// The key in the `Direction` table.
    var key: String {
        switch self {
        case .viaAppleHealth: "via_apple_health"
        case .checkConnection: "wear_path_check"
        case .fromPhone: "wear_path_iphone"
        case .fewerReadings: "wear_path_no_watch"
        }
    }
}

/// One row of the chooser.
struct DirectionWearRow: Equatable, Identifiable {
    let choice: DirectionWearable
    let path: DirectionWearPath

    var id: String { choice.rawValue }
    /// Stable for the tests and the UI tests.
    var identifier: String { "wear.tile." + choice.rawValue }
}

enum DirectionWearRouting {
    /// The rows, in the order drawn.
    static let order: [DirectionWearable] = [.appleWatch, .garmin, .suunto, .appleHealth, .other, .noDevice]

    /// `direct`: the makers whose own connection this account is offered now. Any other member is ignored: only a maker with a
    /// connection of its own can be direct. Without it a watch goes through Apple Health, and its row says so.
    static func destination(for choice: DirectionWearable, direct: Set<DirectionWearable>) -> DirectionWearDestination {
        switch choice {
        case .noDevice: .noDevice
        case .appleWatch, .appleHealth, .other: .appleHealth
        case .garmin, .suunto: direct.contains(choice) ? .direct : .alternative
        }
    }

    static func path(for choice: DirectionWearable, direct: Set<DirectionWearable>) -> DirectionWearPath {
        switch destination(for: choice, direct: direct) {
        case .direct: .checkConnection
        case .alternative: .viaAppleHealth
        case .noDevice: .fewerReadings
        case .appleHealth: choice == .appleHealth ? .fromPhone : .viaAppleHealth
        }
    }

    static func rows(direct: Set<DirectionWearable>) -> [DirectionWearRow] {
        order.map { DirectionWearRow(choice: $0, path: path(for: $0, direct: direct)) }
    }

    static func claim(for choice: DirectionWearable) -> DirectionWearClaim {
        switch choice {
        case .noDevice: .phoneOnly
        case .appleHealth: .nothing
        case .appleWatch, .garmin, .suunto, .other: .device(choice.rawValue)
        }
    }
}
