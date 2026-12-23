import Foundation
import Testing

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
        let modes = info["UIBackgroundModes"] as? [String] ?? []
        #expect(!modes.contains("location"))
    }

    @Test(arguments: ["en", "de"])
    func recordingPurposeIsLocalized(_ language: String) {
        let locale = Locale(identifier: language)
        let purpose = Bundle.main.localizedString(forKey: key, value: nil, table: "InfoPlist", localizations: [locale.language])
        #expect(purpose == (language == "de" ? german : english))
    }
}
