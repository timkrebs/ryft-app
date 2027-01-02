#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// The rules of T5 (docs/work/2026-12-12-direction-ui/entry.md §3, owner prompt → Strings): the prototype's words live in its own
/// catalog, table `Direction`, and nowhere else. A literal that reaches SwiftUI's or Foundation's localizing initialisers without
/// `tableName: "Direction"` would be looked up in `Localizable` (and `sync-strings.py` would add it there), which the owner forbids.
///
/// Read from source, comments and string literals blanked for structure and the raw text for the keys (`blanked` keeps offsets):
/// - `Text("key", tableName: "Direction")`, `String(localized: "key", table: "Direction")` and
///   `LocalizedStringResource("key", table: "Direction")` name the table, and their key is recorded;
/// - `Text(verbatim:)` is for the Debug controls (`Ryft/Direction/Controls/`), the specimen, and inside `#Preview` blocks only;
/// - any other `Text(…)` without the table (that is not a `format:`/`style:` overload) is a failure, as is `LocalizedStringKey("…")`
///   outside a `Text` that names the table;
/// - a literal first argument of the other initialisers that localize it (`Button("…")`, `.accessibilityLabel("…")`,
///   `.navigationTitle("…")` …) is a failure: the literal would be looked up in `Localizable`. Pass `Text(…, tableName:)`.
/// Keys are the catalog's names (the Figma variable names), so a key with an interpolation is a failure too: format arguments are
/// fed to the catalog's format string, not spelled into the key.
enum DirectionStringRules {
    struct Result {
        var problems: [String] = []
        var keys: [(path: String, line: Int, key: String)] = []
    }

    static let table = "Direction"
    /// Where `Text(verbatim:)` may stand outside a `#Preview`: the Debug controls and the specimen (entry.md §3 T5).
    static let verbatimPlaces = ["Ryft/Direction/Controls/", "Ryft/Direction/Design/DirectionSpecimen.swift"]

    /// Initialisers and modifiers whose first, literal argument is a `LocalizedStringKey`.
    static let literalInitialisers = [
        "Button", "Toggle", "Label", "Section", "Picker", "TextField", "SecureField", "NavigationLink", "Menu", "LabeledContent",
        "DisclosureGroup", "ProgressView", "ContentUnavailableView", ".navigationTitle", ".navigationBarTitle", ".accessibilityLabel",
        ".accessibilityHint", ".accessibilityValue", ".alert", ".confirmationDialog", ".help", ".badge",
    ]

    private enum Kind { case text, stringLocalized, resource, key, literal }

    static func scan(path: String, text: String) throws -> Result {
        let bare = DirectionSources.bare(text)
        let units = Array(bare.utf16)
        let raw = text as NSString
        let bareNS = bare as NSString
        var result = Result()

        func line(_ offset: Int) -> Int { units[..<offset].filter { $0 == 0x0A }.count + 1 }
        func closing(_ open: Int) -> Int? {
            var depth = 0
            var index = open
            while index < units.count {
                if units[index] == 0x28 { depth += 1 } else if units[index] == 0x29 {
                    depth -= 1
                    if depth == 0 { return index }
                }
                index += 1
            }
            return nil
        }

        // `#Preview` bodies: Debug sandboxes, where `Text(verbatim:)` labels a specimen.
        var previewLines: Set<Int> = []
        for preview in try DirectionSources.slices(in: text, startingAt: #"#Preview\b"#) {
            let count = preview.raw.components(separatedBy: "\n").count
            previewLines.formUnion((preview.firstLine + 1)...(preview.firstLine + count))
        }
        let verbatimAllowedHere = verbatimPlaces.contains { path.hasPrefix($0) }

        var heads: [(Kind, String, String)] = [
            (.text, "Text", #"(?<![\w.])Text\s*\("#),
            (.stringLocalized, "String(localized:", #"(?<![\w.])String\s*\((?=\s*localized\s*:)"#),
            (.resource, "LocalizedStringResource", #"\bLocalizedStringResource\s*\("#),
            (.key, "LocalizedStringKey", #"\bLocalizedStringKey\s*\("#),
        ]
        for name in literalInitialisers {
            let escaped = NSRegularExpression.escapedPattern(for: name)
            heads.append((.literal, name, name.hasPrefix(".") ? escaped + #"\s*\("# : #"(?<![\w.])"# + escaped + #"\s*\("#))
        }

        // The `Text` calls that name the table, so a `LocalizedStringKey(...)` inside one is the same use.
        var tableTexts: [NSRange] = []
        var calls: [(kind: Kind, name: String, open: Int, close: Int, args: String, bareArgs: String)] = []
        for (kind, name, pattern) in heads {
            for match in try DirectionSources.matches(pattern, in: bare) {
                let open = match.range.location + match.range.length - 1
                guard let close = closing(open) else { continue }
                let range = NSRange(location: open + 1, length: close - open - 1)
                let args = raw.substring(with: range)
                calls.append((kind, name, open, close, args, bareNS.substring(with: range)))
                if kind == .text, try namesTable(args) { tableTexts.append(NSRange(location: open, length: close - open + 1)) }
            }
        }
        calls.sort { $0.open < $1.open }

        for call in calls {
            let place = "\(path):\(line(call.open))"
            let trimmed = call.args.trimmingCharacters(in: .whitespacesAndNewlines)
            let named = try namesTable(call.args)
            if try DirectionSources.contains(#"\b(?:tableName|table)\s*:\s*"(?!Direction")"#, in: call.args) {
                result.problems.append("\(place): \(call.name)(…) names a table other than \"Direction\"")
            }
            func record(_ literal: Literal?) {
                guard let literal else { return }
                if literal.interpolates {
                    result.problems.append("\(place): the key “\(literal.value)” has an interpolation; keys are catalog names")
                } else if !literal.value.isEmpty {
                    result.keys.append((path, line(call.open), literal.value))
                }
            }
            switch call.kind {
            case .text:
                if call.bareArgs.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("verbatim") {
                    if !verbatimAllowedHere, !previewLines.contains(line(call.open)) {
                        result.problems.append("\(place): Text(verbatim:) outside the Debug controls, the specimen and a #Preview")
                    }
                } else if named {
                    record(readLiteral(from: trimmed))
                } else if try isNonLocalizingOverload(call.bareArgs) {
                    continue
                } else {
                    result.problems.append("\(place): Text(\(trimmed.prefix(40))…) has no tableName: \"Direction\"")
                }
            case .stringLocalized:
                if named { record(readLiteral(afterLabel: "localized", in: call.args)) } else {
                    result.problems.append("\(place): String(localized:) has no table: \"Direction\"")
                }
            case .resource:
                if named { record(readLiteral(from: trimmed)) } else {
                    result.problems.append("\(place): LocalizedStringResource(…) has no table: \"Direction\"")
                }
            case .key:
                let inside = tableTexts.contains { $0.location <= call.open && call.close <= $0.location + $0.length }
                if inside { record(readLiteral(from: trimmed)) } else {
                    result.problems.append("\(place): LocalizedStringKey(…) is looked up in Localizable; use Text(…, tableName: \"Direction\")")
                }
            case .literal:
                if let first = readLiteral(from: trimmed), !first.value.isEmpty {
                    result.problems.append("\(place): \(call.name)(\"\(first.value)\"…) passes a literal that would be looked up in Localizable")
                }
            }
        }
        return result
    }

    private static func namesTable(_ args: String) throws -> Bool {
        try DirectionSources.contains(#"\b(?:tableName|table)\s*:\s*"Direction""#, in: args)
    }

    /// `Text(date, style:)`, `Text(value, format:)`, `Text(timerInterval:)`, `Text(String(…))`: not a localized lookup of a literal.
    private static func isNonLocalizingOverload(_ bareArgs: String) throws -> Bool {
        let trimmed = bareArgs.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("String(") || trimmed.hasPrefix("LocalizedStringResource") { return true }
        return try DirectionSources.contains(#"\b(?:format|style|formatter|timerInterval)\s*:"#, in: bareArgs)
    }

    struct Literal {
        let value: String
        let interpolates: Bool
    }

    /// The simple string literal at the start of `text` (not a multi-line or raw one), unescaped.
    static func readLiteral(from text: String) -> Literal? {
        guard text.hasPrefix("\""), !text.hasPrefix("\"\"\"") else { return nil }
        var value = ""
        var interpolates = false
        var iterator = text.dropFirst().makeIterator()
        while let character = iterator.next() {
            switch character {
            case "\"":
                return Literal(value: value, interpolates: interpolates)
            case "\\":
                guard let next = iterator.next() else { return nil }
                switch next {
                case "(":
                    interpolates = true
                    value += "\\("
                    var depth = 1
                    while depth > 0, let inner = iterator.next() {
                        if inner == "(" { depth += 1 } else if inner == ")" { depth -= 1 }
                        value.append(inner)
                    }
                case "n": value += "\n"
                case "t": value += "\t"
                case "\"", "\\", "'": value.append(next)
                default: value += "\\" + String(next)
                }
            default:
                value.append(character)
            }
        }
        return nil
    }

    /// The literal that follows `label:` in an argument list (`String(localized: "key", …)`).
    static func readLiteral(afterLabel label: String, in args: String) -> Literal? {
        guard let range = args.range(of: label + ":") ?? args.range(of: label + " :") else { return nil }
        return readLiteral(from: args[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

/// T5 (entry.md §3): every localized use in `Ryft/Direction/` names table `Direction`, every key named is in
/// `Ryft/Direction/Resources/Direction.xcstrings`, and the catalog contains the retained export and prototype entries under their emitted keys, each in English and German,
/// every plural with `one` and `other` in both.
@MainActor
@Suite("T5: the Direction string table")
struct DirectionStringTableTests {
    @Test func directionIntroPendingWording() throws {
        let items = DirectionIntroPendingWording.items
        let catalog = try Self.catalogStrings()
        let drafts = Set(items.map(\.key))
        #expect(items.allSatisfy { $0.kind == .germanDraft && $0.reason == "German draft, for the owner's review on the device" })
        #expect(items.count == 31 && drafts.count == 31)
        let pending = catalog.filter { ($0.value["comment"] as? String)?.hasPrefix("pending owner wording: ") == true }
        #expect(drafts == Set(pending.keys))
        for item in items {
            let entry = try #require(catalog[item.key])
            let translations = try #require(entry["localizations"] as? [String: [String: Any]])
            let english = try #require(translations["en"])
            #expect(Self.allValues(english) == [item.english])
        }
    }

    @Test func approvedIntroWordingIsBilingual() throws {
        let catalog = try Self.catalogStrings()
        let approved = [
            "intro_example": ("Example", "Beispiel"),
            "intro_welcome_lead": ("Your scores, every morning. Here is what each one means.",
                                   "Jeden Morgen deine Werte. Hier erfährst du, was sie bedeuten."),
            "intro_readiness_range": ("0–100", "0–100"),
            "intro_readiness_lead": (
                "How ready you are for today’s strain. Without a device, it comes from your morning check-in: how you feel and how you slept.",
                "Wie bereit du für die heutige Belastung bist. Ohne Gerät kommt der Wert aus deinem Check-in am Morgen: "
                    + "wie du dich fühlst und wie du geschlafen hast."
            ),
            "intro_readiness_feel": ("How you feel", "Wie du dich fühlst"),
            "intro_readiness_night": ("Your night", "Deine Nacht"),
            "intro_recovery_weight": ("50 %", "50 %"),
            "intro_sleep_weight": ("50 %", "50 %"),
            "intro_recovery_range": ("0–100", "0–100"),
            "intro_need_detail": ("Learned from your nights, unless you set it yourself.", "Aus deinen Nächten gelernt, außer du legst ihn selbst fest."),
            "intro_strain_lead": ("How much load your body carried today.", "Wie stark dein Körper heute belastet wurde."),
            // #266's copy revision (D570) reworded this key.
            "recovery_is_ready": ("Your recovery score is ready", "Dein Erholungswert ist da"),
        ]
        for (key, (english, german)) in approved {
            let entry = try #require(catalog[key])
            #expect(entry["comment"] == nil)
            let translations = try #require(entry["localizations"] as? [String: [String: [String: String]]])
            #expect(translations["en"]?["stringUnit"]?["value"] == english)
            #expect(translations["de"]?["stringUnit"]?["value"] == german)
        }
    }

    static let catalogPath = "Ryft/Direction/Resources/Direction.xcstrings"
    static let stringsPath = "docs/work/2026-12-12-direction-ui/strings.json"
    static let appCatalogPath = "Ryft/Resources/Localizable.xcstrings"

    // MARK: the catalog

    static func json(_ path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: DirectionSources.repo.appendingPathComponent(path))
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any], "\(path) is not a JSON object")
    }

    static func catalogStrings() throws -> [String: [String: Any]] {
        let catalog = try json(catalogPath)
        let strings = try #require(catalog["strings"] as? [String: [String: Any]], "no strings in \(catalogPath)")
        return strings
    }

    static func expectedKeys() throws -> Set<String> {
        let source = try json(stringsPath)
        let extra = try json("scripts/direction-strings-extra.json")
        let exported = Set(try #require(source["strings"] as? [String: Any]).keys)
        let prototype = Set(try #require(extra["strings"] as? [String: Any]).keys)
        #expect(exported.count == 556)
        #expect(exported.isDisjoint(with: prototype))
        let formats = try json("scripts/direction-strings-formats.json")
        let dropped: Set<String> = [
            "activity_search_sample", "ai_log", "avatar_initials", "profile_device_id", "profile_name", "profile_sources",
            "sample_email", "sample_time_zone", "sat_dec_12", "sign_in_providers",
        ]
        let sources = exported.union(prototype)
        #expect(dropped.isSubset(of: sources))
        return Set(sources.subtracting(dropped).map { (formats[$0] as? [String: Any])?["key"] as? String ?? $0 })
    }

    @Test("The catalog contains exactly the retained keys under their generated names")
    func catalogHasExactlyTheKeys() throws {
        let catalog = try Self.json(Self.catalogPath)
        #expect(catalog["sourceLanguage"] as? String == "en")
        let allKeys = Set(try Self.catalogStrings().keys)
        let allExpected = try Self.expectedKeys()
        // Check the editorial set independently so it cannot hide a missing product string.
        let knowledge = allExpected.filter { $0.hasPrefix("learn_") }
        #expect(knowledge.count == 226)
        #expect(allKeys.filter { $0.hasPrefix("learn_") } == knowledge)
        let healthChoice: Set<String> = ["live_health_paused", "live_health_reconnect", "live_health_deferred_detail", "live_health_retry"]
        #expect(healthChoice.isSubset(of: allExpected))
        #expect(healthChoice.isSubset(of: allKeys))
        let keys = allKeys.subtracting(knowledge).subtracting(healthChoice)
        let expected = allExpected.subtracting(knowledge).subtracting(healthChoice)
        let guide: Set<String> = [
            "guide_open", "guide_close", "guide_side", "guide_image", "guide_scrub", "guide_start", "guide_lift", "guide_top",
            "guide_lower", "guide_play", "guide_pause", "guide_replay", "guide_speed", "guide_reset", "guide_reduced", "guide_note",
        ]
        #expect(guide.isSubset(of: keys))
        #expect(!keys.contains("live_partial_day"))
        #expect(keys.isSuperset(of: ["live_sleep_changed", "live_sleep_deleting"]))
        #expect(keys.contains("workout_finish_failed"))
        let friends = keys.filter { $0.hasPrefix("friends_") }
        #expect(friends.count == 25)
        let scoreStatus: Set<String> = [
            "pulse_check", "pulse_checking", "pulse_check_hint", "pulse_check_busy", "pulse_check_pending", "pulse_check_failed",
        ]
        #expect(keys.filter { $0.hasPrefix("pulse_check") } == scoreStatus)
        let workoutStatus: Set<String> = [
            "train_strain_unavailable", "train_workout_missing", "train_workout_detail_missing", "train_workout_refresh_failed",
        ]
        #expect(workoutStatus.isSubset(of: keys))
        #expect(keys.contains("pulse_unconfirmed"))
        #expect(keys.isSuperset(of: ["sleep_need_covered", "sleep_debt_before", "sleep_debt_change"]))
        #expect(keys.subtracting(guide).subtracting(friends).subtracting(workoutStatus).count == 3796)
        #expect(keys.count == 3841, "the catalog holds \(keys.count) keys")
        #expect(keys.subtracting(expected).sorted().isEmpty, "unexpected catalog keys: \(keys.subtracting(expected).sorted())")
        #expect(expected.subtracting(keys).sorted().isEmpty, "keys missing from the catalog: \(expected.subtracting(keys).sorted())")
    }

    @Test(arguments: ["en", "de"])
    func activityConsentAndLocationWording(language: String) throws {
        let catalog = try Self.catalogStrings()
        let info = try Self.json("Ryft/Resources/InfoPlist.xcstrings")
        let strings = try #require(info["strings"] as? [String: [String: Any]])
        let purpose = try #require(strings["NSLocationWhenInUseUsageDescription"]?["localizations"] as? [String: [String: Any]])
        let localized = try #require(purpose[language])
        let german = language == "de"
        let approved = [
            "onboarding_activity_location_body": try #require(Self.allValues(localized).first),
            "onboarding_activity_location_title": german ? "Aktivitäten mit GPS" : "Activities with GPS",
            "recording_consent_gps": german
                ? "Ich willige ausdrücklich ein, dass RYFT für diese Aktivität meinen genauen Standort verarbeitet, "
                    + "auch bei gesperrtem iPhone und in anderen Apps. Pausieren oder Beenden stoppt die Ortung."
                : "I expressly consent to RYFT processing my precise location for this activity, including while my "
                    + "iPhone is locked or I’m using another app. Pausing or ending the activity stops tracking.",
            "recording_consent_live": german
                ? "Ich erlaube ausdrücklich, dass meine Trainingswerte auch auf dem Sperrbildschirm und verbundenen "
                    + "Geräten sichtbar sind. Andere können sie sehen."
                : "I expressly agree to show my workout metrics on the Lock Screen and connected devices. Others may "
                    + "see them.",
        ]
        for (key, expected) in approved {
            let translations = try #require(catalog[key]?["localizations"] as? [String: [String: Any]])
            let translation = try #require(translations[language])
            #expect(Self.allValues(translation) == [expected], "Unexpected copy for \(key) in \(language)")
        }
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func recordingPaceFormatsKeepOneDuration(language: String) {
        let locale = Locale(identifier: language)
        let german = language == "de_DE"
        for (key, expected) in [
            ("recording_per_km", german ? "5:07 pro Kilometer" : "5:07 per kilometre"),
            ("recording_per_mile", german ? "5:07 pro Meile" : "5:07 per mile"),
        ] {
            let format = DirectionUnwiredNotice.localized(key, locale: locale)
            #expect(Self.specifiers(of: [format]) == ["@"])
            #expect(DirectionDetailFormat.text(key, locale: locale, "5:07") == expected)
        }
    }

    @Test(arguments: ["en", "de"])
    func onboardingExamplesShowRecoveryAndBedtime(_ language: String) {
        let german = language == "de"
        let locale = Locale(identifier: german ? "de_DE" : "en_GB")
        let samples = DirectionOnboardingCopy.notificationSamples(locale: locale)
        let recovery = german ? "82\u{00A0}% · Heute kannst du etwas intensiver trainieren." : "82 % · A good day to push a little harder."
        let bedtime = german ? "Wenn du um 22:50 ins Bett gehst, bleibt genug Zeit zum Schlafen."
            : "A 22:50 bedtime gives you time for a full night’s sleep."
        #expect(samples.map(\.message) == [recovery, bedtime])
    }

    @Test(arguments: ["en_GB", "de_DE"], [Int64(1), Int64(7)])
    func calibrationAndRetryPlurals(language: String, count: Int64) {
        let locale = Locale(identifier: language)
        let german = language == "de_DE"
        let nights = german ? (count == 1 ? "1 Nacht" : "7 Nächten") : (count == 1 ? "1 night" : "7 nights")
        let seconds = german ? (count == 1 ? "1 Sekunde" : "7 Sekunden") : (count == 1 ? "1 second" : "7 seconds")
        let score = DirectionDetailFormat.text("recovery_appears_after_nights", locale: locale, count)
        let baseline = DirectionOnboardingCopy.calibrationNote(locale: locale, nights: count)
        let retry = DirectionDetailFormat.text("retry_in_seconds", locale: locale, count)
        #expect(score == (german ? "Nach \(nights) siehst du deinen Erholungswert." : "You’ll see your recovery score after \(nights)."))
        #expect(baseline == (german ? "Nach \(nights) kennt RYFT deine üblichen Werte besser."
            : "After \(nights), RYFT knows more about your usual range."))
        #expect(retry == (german ? "RYFT versucht es in \(seconds) erneut. Du bleibst angemeldet."
            : "RYFT will try again in \(seconds). You’ll stay signed in."))
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func checkInDescribesEstimatedRecoveryAndPendingAnswers(language: String) {
        let german = language == "de_DE"
        let locale = Locale(identifier: language)
        func text(_ key: String) -> String { DirectionUnwiredNotice.localized(key, locale: locale) }
        #expect(text("readiness") == (german ? "Erholung" : "Recovery"))
        #expect(text("estimate") == (german ? "Schätzung" : "Estimate"))
        #expect(text("readiness_estimate") == (german ? "Geschätzte Erholung" : "Estimated recovery"))
        #expect(text("check_in_queued") == (german ? "Check-in noch ausstehend" : "Check-in pending"))
        #expect(text("check_in_queue_note") == (german ? "Deine Antworten sind auf diesem iPhone gespeichert." : "Your answers are saved on this iPhone."))
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func welcomeCopy(language: String) {
        let locale = Locale(identifier: language)
        let route = DirectionOnboardingRoute.welcome
        let heading = DirectionUnwiredNotice.localized(route.heading, locale: locale)
        #expect(heading == (language == "de_DE" ? "Wofür bist du\nheute bereit?" : "What are you\nready for today?"))
        let subtitle = DirectionUnwiredNotice.localized(route.subtitle, locale: locale)
        #expect(!subtitle.contains("\n") && subtitle != route.subtitle)
        for key in ["recovery", "sleep", "strain"] {
            #expect(DirectionUnwiredNotice.localized(key, locale: locale) != key)
        }
    }

    @Test(arguments: ["en_GB", "de_DE"])
    func sleepEnergyAndJournalArguments(language: String) {
        let locale = Locale(identifier: language)
        let german = language == "de_DE"
        let wake = DirectionDetailFormat.text("recommended_for_wake_time", locale: locale, "07:10")
        #expect(wake == (german ? "Passend zu deiner Aufstehzeit um 07:10." : "Based on your wake-up time of 07:10."))
        let energy = DirectionDetailFormat.text("eaten_and_used_energy", locale: locale, german ? "1.845" : "1,845", german ? "2.382" : "2,382")
        #expect(energy == (german ? "Aufgenommen 1.845 · Verbraucht 2.382" : "Intake 1,845 · Burned 2,382"))
        let method = DirectionWorkoutFormat.text("journal_effects_method", locale: locale, Int64(30))
        #expect(method == (german
            ? "RYFT vergleicht deine Morgenwerte nach Tagen mit und ohne diese Gewohnheit. Der Vergleich umfasst die letzten 30 Tage."
            : "Compare your morning scores after days with and without this habit over the last 30 days."))
        let limit = DirectionDetailFormat.text("journal_limit", locale: locale, Int64(50))
        #expect(limit == (german
            ? "Du hast schon 50 eigene Gewohnheiten. Lösche eine, um Platz für eine neue zu schaffen."
            : "You’ve reached the limit of 50 custom habits. Delete one to make room for a new one."))
    }

    @Test func directionAboutYouConsentCopyIsBilingual() throws {
        let catalog = try Self.catalogStrings()
        let copy = [
            "about_you_consent_title": ("Sex and weight", "Geschlecht und Gewicht"),
            "about_you_consent_zones": ("Your sex and weight are stored with your RYFT account.",
                                      "Dein Geschlecht und dein Gewicht werden in deinem RYFT-Konto gespeichert."),
            "about_you_consent_estimates": ("RYFT uses these details to estimate your RYFT Age and how much energy you burn at rest.",
                                          "Damit schätzt RYFT dein RYFT Age und deinen Energieverbrauch in Ruhe."),
            "about_you_consent_allow": ("Allow", "Erlauben"),
            "not_now": ("Not now", "Nicht jetzt"),
        ]
        for (key, (english, german)) in copy {
            let translations = try #require(catalog[key]?["localizations"] as? [String: [String: [String: String]]])
            #expect(translations["en"]?["stringUnit"]?["value"] == english)
            #expect(translations["de"]?["stringUnit"]?["value"] == german)
        }
    }

    @Test("Every key has English and German, translated, never stale; every plural has one and other in both")
    func everyKeyIsComplete() throws {
        var problems: [String] = []
        for (key, entry) in try Self.catalogStrings().sorted(by: { $0.key < $1.key }) {
            if let state = entry["extractionState"] as? String, state != "manual" { problems.append("\(key): extractionState \(state)") }
            if entry["extractionState"] == nil { problems.append("\(key): no extractionState (Xcode would mark it stale)") }
            guard let localizations = entry["localizations"] as? [String: [String: Any]] else {
                problems.append("\(key): no localizations")
                continue
            }
            if Set(localizations.keys) != ["en", "de"] { problems.append("\(key): languages \(localizations.keys.sorted()), expected en and de") }
            for language in ["en", "de"] {
                guard let localization = localizations[language] else { continue }
                problems += Self.problems(in: localization).map { "\(key) \(language): \($0)" }
            }
            if let en = localizations["en"], let de = localizations["de"] {
                problems += Self.mismatches(en, de).map { "\(key): \($0)" }
            }
        }
        #expect(problems.isEmpty, "\(problems.count) problems:\n\(problems.prefix(40).joined(separator: "\n"))")
    }

    /// What is wrong with one language's entry: values, states, plural categories.
    static func problems(in localization: [String: Any]) -> [String] {
        var problems: [String] = []
        func checkUnit(_ unit: Any?, _ where_: String) {
            guard let unit = unit as? [String: Any], let value = unit["value"] as? String, !value.isEmpty else {
                problems.append("\(where_) has no value")
                return
            }
            let state = unit["state"] as? String ?? "missing"
            if state != "translated" { problems.append("\(where_) state is \(state), not translated") }
        }
        func checkPlural(_ variations: Any?, _ where_: String) {
            guard let plural = (variations as? [String: Any])?["plural"] as? [String: Any] else {
                problems.append("\(where_) has no plural variations")
                return
            }
            for category in ["one", "other"] {
                checkUnit((plural[category] as? [String: Any])?["stringUnit"], "\(where_) plural \(category)")
            }
        }
        let value = (localization["stringUnit"] as? [String: Any])?["value"] as? String
        if localization["stringUnit"] != nil { checkUnit(localization["stringUnit"], "the string") }
        if localization["variations"] != nil {
            checkPlural(localization["variations"], "the string")
        } else if localization["stringUnit"] == nil {
            problems.append("neither a string nor variations")
        }
        let substitutions = localization["substitutions"] as? [String: Any] ?? [:]
        for (name, substitution) in substitutions.sorted(by: { $0.key < $1.key }) {
            checkPlural((substitution as? [String: Any])?["variations"], "substitution \(name)")
        }
        for name in (value ?? "").matches(of: #/%#@(\w+)@/#).map({ String($0.output.1) }) where substitutions[name] == nil {
            problems.append("the value names %#@\(name)@ but has no such substitution")
        }
        return problems
    }

    /// Placeholders in English and German must be the same set, and a plural in one language is a plural in the other.
    static func mismatches(_ en: [String: Any], _ de: [String: Any]) -> [String] {
        var found: [String] = []
        let englishSubstitutions = Set((en["substitutions"] as? [String: Any] ?? [:]).keys)
        let germanSubstitutions = Set((de["substitutions"] as? [String: Any] ?? [:]).keys)
        if englishSubstitutions != germanSubstitutions {
            found.append("plural substitutions differ: en \(englishSubstitutions.sorted()), de \(germanSubstitutions.sorted())")
        }
        if (en["variations"] == nil) != (de["variations"] == nil) { found.append("only one language has plural variations") }
        let english = specifiers(of: allValues(en)), german = specifiers(of: allValues(de))
        if english != german { found.append("placeholders differ: en \(english), de \(german)") }
        let positional = english.filter { !$0.contains("$") }
        if english.count > 1, !positional.isEmpty { found.append("several placeholders but not all positional (%1$…): \(english)") }
        return found
    }

    /// Every string value of an entry: its own, and its plural variations'.
    static func allValues(_ localization: [String: Any]) -> [String] {
        var values: [String] = []
        func units(_ variations: Any?) {
            guard let plural = (variations as? [String: Any])?["plural"] as? [String: Any] else { return }
            for (_, category) in plural {
                if let value = ((category as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String { values.append(value) }
            }
        }
        if let value = (localization["stringUnit"] as? [String: Any])?["value"] as? String { values.append(value) }
        units(localization["variations"])
        for (_, substitution) in localization["substitutions"] as? [String: Any] ?? [:] {
            units((substitution as? [String: Any])?["variations"])
        }
        return values
    }

    /// The format specifiers of `values`, position and type (`1$lld`, `@`), sorted; `%%` and the plural `%arg` don't count.
    static func specifiers(of values: [String]) -> [String] {
        var found: [String] = []
        for value in values {
            let cleaned = value.replacingOccurrences(of: "%%", with: "").replacingOccurrences(of: "%arg", with: "")
                .replacingOccurrences(of: #"%#@\w+@"#, with: "", options: .regularExpression)
            let pattern = #/%(?:(\d+)\$)?[-+0]*\d*(?:\.\d+)?(ll|l|hh|h|q|z|t|j)?([dDiuUxXoOfFeEgGaAcCsSpP@])/#
            for match in cleaned.matches(of: pattern) {
                let position = match.output.1.map { "\($0)$" } ?? ""
                let length = match.output.2.map { String($0) } ?? ""
                found.append(position + length + String(match.output.3))
            }
        }
        return found.sorted()
    }

    /// The eight single English words that are a Figma variable name in the Direction catalog and a key in the app's own: the app
    /// has them for itself, and they were there before the prototype. A closed list, so a ninth key in both catalogs fails here
    /// and is looked at: it is either another coincidence to add with its reason, or a Direction literal that lost its table and
    /// was added to `Localizable`. The sources are held by the scan below and by `sync-strings.py`; this is the catalog-side check.
    nonisolated static let knownOverlap: Set<String> = ["asleep", "high", "low", "now", "reminder", "sleep", "steps", "years"]

    @Test("The keys both catalogs hold are exactly the eight words the app had before the prototype")
    func localizableIsUntouched() throws {
        let app = try #require(try Self.json(Self.appCatalogPath)["strings"] as? [String: Any]).keys
        let overlap = Set(app).intersection(try Self.catalogStrings().keys)
        let added = overlap.subtracting(Self.knownOverlap).sorted()
        let gone = Self.knownOverlap.subtracting(overlap).sorted()
        #expect(overlap == Self.knownOverlap, "new: \(added), gone: \(gone)")
    }

    // MARK: the sources

    @Test("Every localized use in Ryft/Direction/ names table Direction (or is verbatim in the controls, the specimen or a preview), and its key exists")
    func everyUseNamesTheTable() throws {
        let files = try DirectionSources.direction()
        #expect(files.count >= 10, "only \(files.count) Direction sources found")
        let catalogKeys = Set(try Self.catalogStrings().keys)
        var problems: [String] = []
        for file in files {
            // Slice 1 draws no screen (the specimen and the controls are verbatim), so there may be no key to look up yet.
            let result = try DirectionStringRules.scan(path: file.path, text: file.text)
            problems += result.problems
            for use in result.keys where !catalogKeys.contains(use.key) {
                problems.append("\(use.path):\(use.line): the key “\(use.key)” is not in Direction.xcstrings")
            }
        }
        #expect(problems.isEmpty, "\(problems.count) problems:\n\(problems.joined(separator: "\n"))")
    }

    // MARK: control cases

    private static func scan(_ body: String, path: String = "Ryft/Direction/Root/Planted.swift") throws -> DirectionStringRules.Result {
        try DirectionStringRules.scan(path: path, text: "#if DEBUG\nimport SwiftUI\n\(body)\n#endif\n")
    }

    struct Planted: Sendable, CustomTestStringConvertible {
        let label: String
        let snippet: String
        let expected: String

        var testDescription: String { label }
    }

    nonisolated static let forbidden: [Planted] = [
        Planted(label: "a Text literal without a table", snippet: "Text(\"morning_check_in\")", expected: "has no tableName"),
        Planted(label: "a Text in the app's table", snippet: "Text(\"morning_check_in\", tableName: \"Localizable\")",
                expected: "names a table other than"),
        Planted(label: "a Text with a variable", snippet: "Text(model.title)", expected: "has no tableName"),
        Planted(label: "String(localized:) without a table", snippet: "let s = String(localized: \"morning_check_in\")", expected: "has no table"),
        Planted(label: "String(localized:) in another table", snippet: "let s = String(localized: \"k\", table: \"Localizable\")",
                expected: "names a table other than"),
        Planted(label: "a LocalizedStringResource without a table", snippet: "let r = LocalizedStringResource(\"k\")", expected: "has no table"),
        Planted(label: "a LocalizedStringKey outside a table Text", snippet: "let k = LocalizedStringKey(\"k\")", expected: "LocalizedStringKey"),
        Planted(label: "a Button with a literal title", snippet: "Button(\"Add\") {}", expected: "passes a literal"),
        Planted(label: "a Toggle with a literal title", snippet: "Toggle(\"Reminders\", isOn: $on)", expected: "passes a literal"),
        Planted(label: "a navigation title literal", snippet: "Color.clear.navigationTitle(\"Today\")", expected: "passes a literal"),
        Planted(label: "an accessibility label literal", snippet: "Color.clear.accessibilityLabel(\"Close\")", expected: "passes a literal"),
        Planted(label: "an accessibility hint literal", snippet: "Color.clear.accessibilityHint(\"Closes the sheet\")", expected: "passes a literal"),
        Planted(label: "a Label literal", snippet: "Label(\"Close\", systemImage: \"xmark\")", expected: "passes a literal"),
        Planted(label: "a key with an interpolation", snippet: "Text(\"hello \\(name)\", tableName: \"Direction\")", expected: "interpolation"),
        Planted(label: "Text(verbatim:) outside the controls", snippet: "Text(verbatim: \"Hello\")", expected: "Text(verbatim:) outside"),
    ]

    @Test("Control: each form that would land in Localizable is caught", arguments: forbidden)
    func forbiddenFormsAreCaught(_ planted: Planted) throws {
        let found = try Self.scan(planted.snippet).problems.joined(separator: "\n")
        #expect(found.contains(planted.expected), "“\(planted.snippet)”: expected “\(planted.expected)”, got “\(found.isEmpty ? "nothing" : found)”")
    }

    @Test("Control: Text(verbatim:) is allowed in the controls, the specimen and a #Preview, and nowhere else")
    func verbatimPlaces() throws {
        let verbatim = "Text(verbatim: \"Reset the prototype\")"
        for path in ["Ryft/Direction/Controls/DirectionControlsSheet.swift", "Ryft/Direction/Design/DirectionSpecimen.swift"] {
            #expect(try Self.scan(verbatim, path: path).problems.isEmpty, "\(path)")
        }
        let preview = "#Preview(\"x\") {\n    \(verbatim)\n}\nlet after = 1"
        #expect(try Self.scan(preview, path: "Ryft/Direction/Design/DirectionEffect.swift").problems.isEmpty)
        let afterPreview = "#Preview(\"x\") {\n    Color.clear\n}\n\(verbatim)"
        #expect(!(try Self.scan(afterPreview, path: "Ryft/Direction/Design/DirectionEffect.swift").problems.isEmpty))
        #expect(!(try Self.scan(verbatim, path: "Ryft/Direction/Root/DirectionRoot.swift").problems.isEmpty))
        #expect(!(try Self.scan(verbatim, path: "Ryft/Direction/Design/DirectionTextStyle.swift").problems.isEmpty))
    }

    @Test("Control: the allowed forms pass, and their keys are recorded")
    func allowedFormsPass() throws {
        let body = """
            Text("morning_check_in", tableName: "Direction")
            Text("greeting", tableName: "Direction", bundle: .main)
            let s = String(localized: "sync_error_title", table: "Direction")
            let r = LocalizedStringResource("whats_new", table: "Direction")
            Text(LocalizedStringKey("lookup"), tableName: "Direction")
            Color.clear.accessibilityLabel(Text("close", tableName: "Direction"))
            Button { } label: { Text("add", tableName: "Direction") }
            Text(date, style: .time)
            Text(value, format: .number)
            Text(String(localized: "wrapped", table: "Direction"))
            let kind: LocalizedStringKey = .init("x")
            // Text("in a comment")
            let note = "Text(\\"in a string\\")"
            """
        let result = try Self.scan(body)
        #expect(result.problems.isEmpty, "\(result.problems)")
        #expect(result.keys.map(\.key) == ["morning_check_in", "greeting", "sync_error_title", "whats_new", "lookup", "close", "add", "wrapped"],
                "\(result.keys.map(\.key))")
    }

    @Test("Control: string literals are read with their escapes and interpolations")
    func literalsAreRead() {
        #expect(DirectionStringRules.readLiteral(from: "\"a_b\", tableName: \"Direction\"")?.value == "a_b")
        #expect(DirectionStringRules.readLiteral(from: "\"say \\\"hi\\\"\"")?.value == "say \"hi\"")
        #expect(DirectionStringRules.readLiteral(from: "\"x \\(count)\"")?.interpolates == true)
        #expect(DirectionStringRules.readLiteral(from: "\"\"\"\nmulti\n\"\"\"") == nil)
        #expect(DirectionStringRules.readLiteral(from: "value") == nil)
        #expect(DirectionStringRules.readLiteral(afterLabel: "localized", in: "localized: \"k\", table: \"Direction\"")?.value == "k")
    }

    @Test("Control: the catalog checks catch what is wrong with an entry")
    func catalogChecksCatchProblems() {
        let good: [String: Any] = ["stringUnit": ["state": "translated", "value": "Hello"]]
        #expect(Self.problems(in: good).isEmpty)
        let untranslated: [String: Any] = ["stringUnit": ["state": "new", "value": "Hello"]]
        #expect(!Self.problems(in: untranslated).isEmpty)
        let empty: [String: Any] = ["stringUnit": ["state": "translated", "value": ""]]
        #expect(!Self.problems(in: empty).isEmpty)
        let nothing: [String: Any] = [:]
        #expect(!Self.problems(in: nothing).isEmpty)
        let unit: (String) -> [String: Any] = { ["stringUnit": ["state": "translated", "value": $0]] }
        let noOther: [String: Any] = ["stringUnit": ["state": "translated", "value": "%#@n@"],
                                      "substitutions": ["n": ["variations": ["plural": ["one": unit("%arg item")]]]]]
        #expect(Self.problems(in: noOther).contains { $0.contains("plural other") }, "\(Self.problems(in: noOther))")
        let missing: [String: Any] = ["stringUnit": ["state": "translated", "value": "%#@n@"]]
        #expect(Self.problems(in: missing).contains { $0.contains("no such substitution") })
        #expect(Self.specifiers(of: ["+%1$lld%% vs. %2$@ and 100%% %arg"]) == ["1$lld", "2$@"])
        let english: [String: Any] = unit("%1$@ of %2$@ kcal")
        #expect(Self.mismatches(english, unit("%1$@ von %2$@ kcal")).isEmpty)
        #expect(!Self.mismatches(english, unit("%1$@ von kcal")).isEmpty)
        #expect(!Self.mismatches(unit("%@ of %@"), unit("%@ von %@")).isEmpty, "two unnumbered placeholders must be flagged")
    }
}
#endif
