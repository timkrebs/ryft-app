import Foundation
import Testing
@testable import Ryft

struct ActivityLocationPurposeTests {
    private let key = "NSLocationWhenInUseUsageDescription"
    private let english = "RYFT uses your location while recording an activity to track your route, distance and pace."
    private let german = "RYFT nutzt deinen Standort während der Aufzeichnung, um deine Route, Distanz und dein Tempo zu ermitteln."

    @Test func recordingHasOnlyWhenInUseLocationAccess() throws {
        let info = try #require(Bundle.main.infoDictionary)
        #expect(info[key] as? String == english)
        #expect(info["NSLocationAlwaysUsageDescription"] == nil)
        #expect(info["NSLocationAlwaysAndWhenInUseUsageDescription"] == nil)
        #expect(info["NSLocationTemporaryUsageDescriptionDictionary"] == nil)
    }

    private final class TestSession: ActivityBackgroundSession {
        func invalidate() {}
    }

    @Test @MainActor func bundledBackgroundModesMatchRecordingAccess() throws {
        let key = "UIBackgroundModes"
        let declared = try #require(Bundle.main.infoDictionary?[key] as? [String])
        let required = ["fetch", "processing", "remote-notification"]
        let optedIn = declared.contains("location")
        // Compare arrays so a repeated mode fails even if the set is otherwise correct.
        let expected = optedIn ? required + ["location"] : required
        #expect(declared.sorted() == expected.sorted())

        let runtime = try #require(Bundle.main.object(forInfoDictionaryKey: key) as? [String])
        #expect(runtime.sorted() == declared.sorted())
        let background = ActivityLocationBackground(modes: runtime) { TestSession() }
        defer { background.stop() }
        #expect(!background.canContinueWhileBackgrounded(authorized: true))
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        #expect(background.canContinueWhileBackgrounded(authorized: true) == optedIn)
    }

    @Test(arguments: ["en", "de"])
    func recordingPurposeIsLocalized(_ language: String) {
        let locale = Locale(identifier: language)
        let purpose = Bundle.main.localizedString(forKey: key, value: nil, table: "InfoPlist", localizations: [locale.language])
        #expect(purpose == (language == "de" ? german : english))
    }
}
