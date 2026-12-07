import Foundation
import Testing
@testable import Ryft

struct MealPhotoStringsTests {
    private struct Catalog: Decodable {
        struct Entry: Decodable {
            struct Localization: Decodable {
                struct Unit: Decodable { let value: String }
                let stringUnit: Unit?
            }
            let localizations: [String: Localization]?
        }
        let strings: [String: Entry]
    }

    @Test func f5_consentNamesRYFTRetentionAndAnthropicExceptionsInBothLanguages() throws {
        let catalogURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Ryft/Resources/Localizable.xcstrings")
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: catalogURL))
        let copy = try #require(catalog.strings["mealPhoto.consent.kept"]?.localizations)
        let en = "RYFT doesn't keep the photo. Anthropic may keep it if the law requires it or its safety checks flag it."
        let de = "RYFT speichert das Foto nicht. Anthropic darf es aufbewahren, wenn das Gesetz es verlangt "
            + "oder seine Sicherheitsprüfung es markiert."
        #expect(copy["en"]?.stringUnit?.value == en + " The text of the suggestion is kept for 24 hours.")
        #expect(copy["de"]?.stringUnit?.value == de + " Der Text des Vorschlags wird 24 Stunden aufbewahrt.")
    }
}
