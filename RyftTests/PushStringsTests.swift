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
        "MORNING_SCORE_BODY_BRIEF": ("Your daily brief is ready whenever you are.", "Dein Tagesüberblick ist da. Schau rein, wenn du magst."),
        "COACH_GUARDRAIL_TITLE": ("Your plan for today has changed", "Dein Tagesplan hat sich geändert"),
        "COACH_GUARDRAIL_BODY": ("See what’s changed and why in RYFT.", "In RYFT siehst du, was neu ist und warum."),
    ]

    static let redacted: [String: (en: String, de: String)] = [
        "PUSH_OTHER_ACCOUNT_TITLE": ("RYFT", "RYFT"),
        "PUSH_OTHER_ACCOUNT_BODY": ("Open RYFT to see this notification.",
                                    "Öffne RYFT, um diese Mitteilung zu sehen."),
    ]

    /// Only these generic phrases are safe. Exact matches also exclude exercise names, people and account details.
    static let hiddenPreviews: [String: (en: String, de: String)] = [
        "HIDDEN_PREVIEW_ACTIVITY_SCORED": ("Your activity summary", "Deine Aktivität im Überblick"),
        "HIDDEN_PREVIEW_BEDTIME": ("Bedtime reminder", "Erinnerung ans Schlafengehen"),
        "HIDDEN_PREVIEW_COACH_GUARDRAIL": ("Your plan has changed", "Dein Plan hat sich geändert"),
        "HIDDEN_PREVIEW_JOURNAL_REMINDER": ("Journal reminder", "Erinnerung an dein Journal"),
        "HIDDEN_PREVIEW_MORNING_NO_NIGHT": ("Your daily overview", "Dein Tagesüberblick"),
        "HIDDEN_PREVIEW_MORNING_SCORE": ("Your morning scores are ready", "Deine Morgenwerte sind da"),
        "HIDDEN_PREVIEW_PR": ("New personal record", "Neue persönliche Bestleistung"),
        "HIDDEN_PREVIEW_SESSION_SCORED": ("Your strength workout summary", "Dein Krafttraining im Überblick"),
        "HIDDEN_PREVIEW_SYNC_STALE": ("Your data may be out of date", "Deine Daten sind eventuell veraltet"),
        "HIDDEN_PREVIEW_WAKE": ("Time to wake up", "Zeit zum Aufstehen"),
    ]

    @Test(arguments: ["en", "de"])
    func hiddenPreviewsAndOtherAccountTextStayPrivate(_ language: String) throws {
        let entries = try catalog()
        let previewKeys = Set(entries.keys.filter { $0.hasPrefix("HIDDEN_PREVIEW_") })
        #expect(previewKeys == Set(Self.hiddenPreviews.keys))
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        for key in previewKeys.union(Self.redacted.keys) {
            let expected = try #require(Self.hiddenPreviews[key] ?? Self.redacted[key])
            let text = try #require(entries[key]?.localizations?[language]?.stringUnit?.value, "\(key) \(language)")
            #expect(text == (language == "de" ? expected.de : expected.en), "\(key) \(language)")
            #expect(!text.contains("%") && !text.contains { $0.isNumber }, "\(key) \(language)")
            #expect(bundle.localizedString(forKey: key, value: "MISSING", table: nil) == text, "\(key) \(language)")
        }
    }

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
        "MORNING_NO_NIGHT_TITLE": ("No recovery score yet", "Noch kein Erholungswert", 0),
        "MORNING_NO_NIGHT_BODY": ("We need last night’s sleep data before we can show your recovery score.",
                                  "Für deinen Erholungswert fehlen noch die Schlafdaten der letzten Nacht.", 0),
        "ACTIVITY_SCORED_TITLE": ("Your activity summary", "Deine Aktivität im Überblick", 0),
        "ACTIVITY_SCORED_BODY": ("Your strain was %@. See the details in RYFT.", "Deine Belastung lag bei %@. In RYFT siehst du die Details.", 1),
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

    @Test("The no-night push gives no number or time of day")
    func noNightCarriesNoNumber() throws {
        let strings = try catalog()
        for key in ["MORNING_NO_NIGHT_TITLE", "MORNING_NO_NIGHT_BODY"] {
            for language in ["en", "de"] {
                let text = try #require(strings[key]?.localizations?[language]?.stringUnit?.value, "\(key) \(language)")
                #expect(!text.contains("%") && !text.contains { $0.isNumber }, "\(key): \(text)")
                let words = Set(text.lowercased().components(separatedBy: CharacterSet.letters.inverted))
                let times = language == "de" ? ["uhr", "morgen", "vormittag", "mittag", "nachmittag", "abend"]
                    : ["morning", "noon", "afternoon", "evening", "am", "pm"]
                #expect(words.isDisjoint(with: times), "\(key): \(text)")
            }
        }
    }

    private func pushRenderer(for language: String) throws -> (String, [String]) -> String {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let locale = Locale(identifier: language == "de" ? "de_DE" : "en_GB")
        return { key, args in
            let format = bundle.localizedString(forKey: key, value: "MISSING", table: nil)
            return String(format: format, locale: locale, arguments: args)
        }
    }

    @Test(arguments: ["de", "en"])
    func morningScoreShowsRecoveryInTitleAndReadinessInBody(_ language: String) throws {
        let render = try pushRenderer(for: language)
        let title = render("MORNING_SCORE_TITLE", ["71%"])
        let body = render("MORNING_SCORE_BODY_STRAINED", ["64"])
        if language == "de" {
            #expect(title == "Deine Erholung liegt bei 71%")
            #expect(body == "Tagesform 64. Ein moderates Training passt heute gut.")
        } else {
            #expect(title == "Your recovery is 71%")
            #expect(body == "Readiness 64. Keep a steady pace and save a little energy for later.")
        }
    }

    /// APNs sends preformatted strings. Strain stays first in loc-args even when the record count is read first.
    @Test(arguments: ["de", "en"])
    func formattedPushes(_ language: String) throws {
        let render = try pushRenderer(for: language)
        let german = language == "de"
        let strain = german ? "11,2" : "11.2"
        func check(_ key: String, _ args: [String], de: String, en: String, sourceLocation: SourceLocation = #_sourceLocation) {
            let text = render(key, args)
            #expect(text == (german ? de : en), "\(key) \(language)", sourceLocation: sourceLocation)
        }

        check("SESSION_SCORED_BODY_PRS", [strain, "3"],
              de: "Du hast 3 neue Bestleistungen aufgestellt! Deine Belastung lag bei 11,2.",
              en: "You set 3 new personal records! Your strain was 11.2.")
        check("SESSION_SCORED_BODY_PR", [strain],
              de: "Du hast eine neue Bestleistung aufgestellt! Deine Belastung lag bei 11,2.",
              en: "You set a new personal record! Your strain was 11.2.")
        check("SESSION_SCORED_BODY", [strain], de: "Gut gemacht! Deine Belastung lag bei 11,2.", en: "Nice work! Your strain was 11.2.")
        check("SESSION_SCORED_TITLE", ["Push A"], de: "Push A · Trainingsübersicht", en: "Push A · Workout summary")
        check("SESSION_SCORED_TITLE_UNTITLED", [], de: "Dein Training im Überblick", en: "Your workout summary")
        check("ACTIVITY_SCORED_BODY", [strain], de: "Deine Belastung lag bei 11,2. In RYFT siehst du die Details.",
              en: "Your strain was 11.2. See the details in RYFT.")
        for count in ["1", "12"] {
            check("PR_BODY_MAX_REPS", [count],
                  de: "Dein neuer Rekord für Wiederholungen in einem Satz liegt bei \(count)!",
                  en: "You’ve set a new single-set rep record of \(count)!")
        }
        check("PR_TITLE", ["Squat"], de: "Neue Bestleistung · Squat", en: "New personal record · Squat")
        check("PR_BODY_E1RM", ["105"], de: "Dein geschätztes Maximalgewicht für eine Wiederholung liegt jetzt bei 105 kg.",
              en: "Your estimated one-rep max is now 105 kg.")
        check("PR_BODY_MAX_VOLUME", ["800"], de: "800 kg Trainingsvolumen in einem Satz! Das ist deine neue Bestleistung.",
              en: "800 kg of volume in one set! That’s a new personal best.")
        check("PR_BODY_MAX_WEIGHT", ["100"], de: "100 kg! Das ist dein bisher schwerster Satz.", en: "100 kg! That’s your heaviest set yet.")
        check("MORNING_SCORE_TITLE", [german ? "82 %" : "82%"], de: "Deine Erholung liegt bei 82 %", en: "Your recovery is 82%")
        check("SYNC_STALE_TITLE", [], de: "Daten aktualisieren", en: "Time to sync")
        check("SYNC_STALE_BODY", ["20"], de: "Seit 20 Stunden sind keine neuen Daten angekommen. Öffne RYFT für den nächsten Sync.",
              en: "No new data has come through for 20 hours. Open RYFT to sync.")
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
