import Foundation
import SwiftUI
import Testing
@testable import Ryft

@Suite("Legacy appearance")
struct DarkOnlyTests {
    private func defaults() -> UserDefaults { UserDefaults(suiteName: "ryft.test.\(UUID().uuidString)") ?? .standard }

    @Test func infoPlistForcesLightAndLegacyRootForcesDark() {
        #expect(Bundle.main.infoDictionary?["UIUserInterfaceStyle"] as? String == "Light")
        #expect(RyftDesign.colorScheme(false) == ColorScheme.dark)
    }

    /// An earlier version stored `appearance` (dark, light or system). Nothing reads it any more: Settings loads as usual
    /// and holds no appearance of its own.
    @Test("A stored appearance is ignored", arguments: ["light", "system", "dark"])
    func aStoredAppearanceIsIgnored(_ stored: String) {
        let d = defaults()
        d.set(stored, forKey: "appearance")
        d.set(false, forKey: "demoMode")
        let settings = Settings(defaults: d)
        #expect(settings.demoMode == false)
        let labels = Mirror(reflecting: settings).children.compactMap(\.label)
        #expect(!labels.isEmpty, "Mirror sees Settings' stored properties")
        #expect(!labels.contains { $0.localizedCaseInsensitiveContains("appearance") },
                "Settings has an appearance again: \(labels)")
    }

    /// The comment on `clearPerUserState`: demo mode, the training preferences and the device ID stay on log-out.
    @Test func logOutKeepsTheDevicePreferences() {
        let d = defaults()
        let settings = Settings(defaults: d)
        settings.demoMode = true
        settings.jumpToNextExercise = false
        settings.sessionLayout = .list
        settings.lastSync = .now
        settings.healthIntroDone = true
        settings.healthIntroDeclined = true
        #expect(Settings(defaults: d).healthIntroDeclined)
        let device = settings.deviceId
        settings.clearPerUserState()
        #expect(settings.demoMode)
        #expect(settings.jumpToNextExercise == false)
        #expect(settings.sessionLayout == .list)
        #expect(settings.deviceId == device)
        #expect(settings.lastSync == nil)
        #expect(settings.healthIntroDone == false)
        #expect(settings.healthIntroDeclined == false)
        let reloaded = Settings(defaults: d)
        #expect(reloaded.demoMode && reloaded.jumpToNextExercise == false && reloaded.sessionLayout == .list)
        #expect(!reloaded.healthIntroDeclined)
        #expect(reloaded.deviceId == device)
    }
}
