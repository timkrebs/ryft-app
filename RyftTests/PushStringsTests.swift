import Foundation
import Testing

// The coach's push keys (RFT-171, steps 3–5 design-spec §9.3; API.md → Push notifications): the server sends `loc-key`s, so
// iOS finds them in the app's main table. They are `manual` (nothing in the code names them, so a sync must not drop them), in
// English and German exactly as specified, with no format specifier (none is sent), no stance word and no digit: a lock
// screen shows them, and they carry no health value.
struct PushStringsTests {
    private struct Unit: Decodable { let value: String }
    private struct Localization: Decodable { let stringUnit: Unit? }
    private struct Entry: Decodable {
        let extractionState: String?
        let localizations: [String: Localization]?
    }

    private struct Catalog: Decodable { let strings: [String: Entry] }

    private func catalog() throws -> [String: Entry] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Ryft/Resources/Localizable.xcstrings")
        return try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url)).strings
    }

    /// Key → (English, German) of every entry with both, for the push tests in other suites.
    static func catalogEntries() throws -> [String: (en: String, de: String)] {
        try PushStringsTests().catalog().compactMapValues { entry in
            guard let en = entry.localizations?["en"]?.stringUnit?.value,
                  let de = entry.localizations?["de"]?.stringUnit?.value else { return nil }
            return (en, de)
        }
    }

    /// Key → (English, German).
    static let keys: [String: (en: String, de: String)] = [
        "MORNING_SCORE_BODY_BRIEF": ("Your brief for today is ready.", "Dein Briefing für heute ist da."),
        "COACH_GUARDRAIL_TITLE": ("Today's plan has changed", "Dein Plan für heute hat sich geändert"),
        "COACH_GUARDRAIL_BODY": ("Open RYFT to see what changed and why.", "Öffne RYFT, um zu sehen, was sich geändert hat und warum."),
    ]

    static let redacted: [String: (en: String, de: String)] = [
        "PUSH_OTHER_ACCOUNT_TITLE": ("RYFT", "RYFT"),
        "PUSH_OTHER_ACCOUNT_BODY": ("Open RYFT to see this notification.",
                                    "Öffne RYFT, um diese Mitteilung zu sehen."),
    ]

    /// The coach's stance words, English and German (`coach.stance.*`): a push never says the stance.
    static let stanceWords = ["build", "hold", "ease", "recover", "paused",
                              "aufbauen", "halten", "leichter", "regenerieren", "pausiert"]

    @Test(arguments: keys.keys.sorted())
    func inTheMainTableManualEnglishAndGerman(_ key: String) throws {
        let entry = try #require(try catalog()[key], "\(key) is missing from Localizable.xcstrings")
        #expect(entry.extractionState == "manual", "\(key)")
        let expected = try #require(Self.keys[key])
        #expect(entry.localizations?["en"]?.stringUnit?.value == expected.en)
        #expect(entry.localizations?["de"]?.stringUnit?.value == expected.de)
    }

    @Test(arguments: keys.keys.sorted())
    func noSpecifierNoStanceNoDigit(_ key: String) throws {
        let entry = try #require(try catalog()[key])
        for language in ["en", "de"] {
            let text = try #require(entry.localizations?[language]?.stringUnit?.value, "\(key) \(language)")
            #expect(!text.contains("%"), "\(key) \(language): \(text)")
            let hasDigit = text.contains { $0.isNumber }
            #expect(!hasDigit, "\(key) \(language): \(text)")
            let words = Set(text.lowercased().components(separatedBy: CharacterSet.letters.inverted).filter { !$0.isEmpty })
            #expect(words.isDisjoint(with: Self.stanceWords), "\(key) \(language): \(text)")
        }
    }

    /// N5 (RFT-116, API.md 2026-12-15, D435): the morning push for a day without a night (`MORNING_SCORE`) and the
    /// activity push (`ACTIVITY_SCORED`). Key → (English, German, `loc-args` count the server sends).
    static let n5: [String: (en: String, de: String, args: Int)] = [
        "MORNING_NO_NIGHT_TITLE": ("Your day is in", "Dein Tag ist da", 0),
        "MORNING_NO_NIGHT_BODY": ("No night data yet, so no Recovery for now.",
                                  "Noch keine Nachtdaten, daher vorerst keine Erholung.", 0),
        "ACTIVITY_SCORED_TITLE": ("Activity scored", "Aktivität ausgewertet", 0),
        "ACTIVITY_SCORED_BODY": ("Strain %@.", "Belastung %@.", 1),
    ]

    /// Every `%…@` (or `%…lld`) specifier in a string: what `loc-args` fills.
    private static func specifiers(_ text: String) -> Int {
        text.ranges(of: #/%(\d+\$)?(@|lld|d)/#).count
    }

    @Test(arguments: n5.keys.sorted())
    func n5KeysAreManualEnglishAndGermanWithTheServersArgumentCount(_ key: String) throws {
        let entry = try #require(try catalog()[key], "\(key) is missing from Localizable.xcstrings")
        #expect(entry.extractionState == "manual", "\(key)")
        let expected = try #require(Self.n5[key])
        for (language, text) in [("en", expected.en), ("de", expected.de)] {
            let value = try #require(entry.localizations?[language]?.stringUnit?.value, "\(key) \(language)")
            #expect(value == text, "\(key) \(language)")
            #expect(Self.specifiers(value) == expected.args, "\(key) \(language): \(value)")
        }
    }

    @Test("The no-night morning push says no number: no specifier, no digit")
    func noNightCarriesNoNumber() throws {
        let strings = try catalog()
        for key in ["MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY"] {
            for language in ["en", "de"] {
                let text = try #require(strings[key]?.localizations?[language]?.stringUnit?.value, "\(key) \(language)")
                #expect(!text.contains("%") && !text.contains { $0.isNumber }, "\(key): \(text)")
            }
        }
    }

    /// iOS reads a push's `loc-key` from the main bundle's table: the built app carries the keys in both languages.
    @Test(arguments: n5.keys.sorted())
    func theBuiltAppResolvesTheN5Keys(_ key: String) throws {
        let expected = try #require(Self.n5[key])
        for (language, text) in [("en", expected.en), ("de", expected.de)] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"), "no \(language).lproj")
            let bundle = try #require(Bundle(path: path))
            #expect(bundle.localizedString(forKey: key, value: "MISSING", table: nil) == text, "\(key) \(language)")
        }
    }

    /// iOS reads a push's `loc-key` from the main bundle's table: the built app carries the keys in both languages.
    @Test(arguments: (Array(keys.keys) + Array(redacted.keys)).sorted())
    func theBuiltAppResolvesThem(_ key: String) throws {
        let expected = try #require(Self.keys[key] ?? Self.redacted[key])
        for (language, text) in [("en", expected.en), ("de", expected.de)] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"), "no \(language).lproj")
            let bundle = try #require(Bundle(path: path))
            #expect(bundle.localizedString(forKey: key, value: "MISSING", table: nil) == text, "\(key) \(language)")
        }
    }
}
