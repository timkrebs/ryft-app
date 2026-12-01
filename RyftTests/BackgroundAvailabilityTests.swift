import Foundation
import Testing
import UIKit
@testable import Ryft

@MainActor
struct BackgroundAvailabilityTests {
    @Test func hintPrecedenceForEveryRefreshAndPowerCombination() {
        #expect(BackgroundHint.decide(refresh: .available, lowPower: false) == nil)
        #expect(BackgroundHint.decide(refresh: .available, lowPower: true) == .lowPower)
        #expect(BackgroundHint.decide(refresh: .denied, lowPower: false) == .refreshOff)
        #expect(BackgroundHint.decide(refresh: .denied, lowPower: true) == .refreshOff)
        #expect(BackgroundHint.decide(refresh: .restricted, lowPower: false) == .restricted)
        #expect(BackgroundHint.decide(refresh: .restricted, lowPower: true) == .restricted)
    }

    @Test func liveAvailabilityUpdatesFromItsNotificationCenter() async {
        let center = NotificationCenter()
        let device = DeviceSettings()
        let availability = BackgroundAvailability.live(center: center, read: { (device.refresh, device.lowPower) })
        #expect(availability.refreshStatus == .available && !availability.isLowPowerMode)

        device.refresh = .denied
        center.post(name: UIApplication.backgroundRefreshStatusDidChangeNotification, object: nil)
        #expect(availability.refreshStatus == .denied && !availability.isLowPowerMode)

        device.lowPower = true
        await Task.detached {
            center.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
        }.value
        #expect(availability.refreshStatus == .denied && availability.isLowPowerMode)

        device.refresh = .restricted
        device.lowPower = false
        center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        #expect(availability.refreshStatus == .restricted && !availability.isLowPowerMode)
    }
}

@MainActor
private final class DeviceSettings {
    var refresh = UIBackgroundRefreshStatus.available
    var lowPower = false
}
