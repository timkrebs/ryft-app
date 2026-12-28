#if os(iOS) && !targetEnvironment(simulator)
import AVFoundation
import CoreLocation
import HealthKit
import Testing
import UIKit
import UserNotifications
import WidgetKit
@testable import Ryft

/// Read-only checks on a signed iPhone. No permission prompts, health queries, recordings,
/// notification registration, widget changes or icon switches. Never log the user's choices.
@MainActor
@Suite(.serialized)
struct BetaDeviceTests {
    @Test func healthKitCanEvaluateTheReadRequest() async throws {
        try #require(HealthKitManager.isAvailable)
        let result = await HealthKitManager.shared.accessStatus()
        let answered = result == .asked || result == .notAsked
        #expect(answered, "HealthKit should answer whether a prompt is needed")
    }

    @Test func locationStatusIsReadableWithoutStartingUpdates() {
        let manager = CLLocationManager()
        let recognized: Bool
        switch manager.authorizationStatus {
        case .notDetermined, .restricted, .denied, .authorizedAlways, .authorizedWhenInUse: recognized = true
        @unknown default: recognized = false
        }
        #expect(recognized)
    }

    @Test func barcodeCameraIsPresent() {
        let available = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
        #expect(available)
    }

    @Test func notificationCenterAnswersWithoutRequestingPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        let recognized: Bool
        switch settings.authorizationStatus {
        case .notDetermined, .denied, .authorized, .provisional, .ephemeral: recognized = true
        @unknown default: recognized = false
        }
        #expect(recognized)
    }

    @Test func systemIconChoicesMatchTheInstalledBundle() throws {
        let client = DirectionSystemAppIcons()
        #expect(client.supportsAlternates)
        let icons = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let alternates = try #require(icons["CFBundleAlternateIcons"] as? [String: Any])
        let choices = DirectionAppIconChoice.allCases.map(\.alternateName)
        #expect(Set(alternates.keys) == Set(choices.compactMap { $0 }))
        let recognized = choices.contains(client.activeName)
        #expect(recognized)
    }

    @Test func widgetContainerAndConfigurationServiceAreAvailable() async throws {
        let accessible = ReadinessSnapshot.sharedFile != nil
        #expect(accessible)
        _ = try await WidgetCenter.shared.currentConfigurations()
    }
}
#endif
