import Foundation
import Observation
import UIKit

/// The device settings that affect whether RYFT can refresh while closed.
@MainActor
@Observable
final class BackgroundAvailability {
    private(set) var refreshStatus: UIBackgroundRefreshStatus
    private(set) var isLowPowerMode: Bool

    @ObservationIgnored private var observation: BackgroundNotificationObservation?

    private init(refresh: UIBackgroundRefreshStatus, lowPower: Bool) {
        refreshStatus = refresh
        isLowPowerMode = lowPower
    }

    static func live(center: NotificationCenter = .default,
                     read: @escaping @MainActor @Sendable () -> (refresh: UIBackgroundRefreshStatus, lowPower: Bool) = {
                         (UIApplication.shared.backgroundRefreshStatus, ProcessInfo.processInfo.isLowPowerModeEnabled)
                     }) -> BackgroundAvailability {
        let initial = read()
        let availability = BackgroundAvailability(refresh: initial.refresh, lowPower: initial.lowPower)
        let names: [Notification.Name] = [UIApplication.backgroundRefreshStatusDidChangeNotification,
                                          .NSProcessInfoPowerStateDidChange, UIApplication.didBecomeActiveNotification]
        let observers = names.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak availability] _ in
                MainActor.assumeIsolated {
                    guard let availability else { return }
                    let current = read()
                    availability.refreshStatus = current.refresh
                    availability.isLowPowerMode = current.lowPower
                }
            }
        }
        availability.observation = BackgroundNotificationObservation(center: center, observers: observers)
        return availability
    }

    static func fixed(refresh: UIBackgroundRefreshStatus = .available, lowPower: Bool = false) -> BackgroundAvailability {
        BackgroundAvailability(refresh: refresh, lowPower: lowPower)
    }
}

private final class BackgroundNotificationObservation {
    private let center: NotificationCenter
    private let observers: [NSObjectProtocol]

    init(center: NotificationCenter, observers: [NSObjectProtocol]) {
        self.center = center
        self.observers = observers
    }

    deinit {
        for observer in observers { center.removeObserver(observer) }
    }
}

enum BackgroundHint: Equatable {
    case refreshOff, restricted, lowPower

    static func decide(refresh: UIBackgroundRefreshStatus, lowPower: Bool) -> BackgroundHint? {
        switch refresh {
        case .denied: .refreshOff
        case .restricted: .restricted
        case .available: lowPower ? .lowPower : nil
        @unknown default: nil
        }
    }
}
