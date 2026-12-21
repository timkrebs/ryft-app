import Foundation
import Testing
@testable import Ryft

struct PushVariantCatalogTests {
    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    private func base(_ id: PushVariantID, in bundle: Bundle, language: String) throws -> String {
        // Xcode omits English source literals without a separate translation from en.lproj.
        let literals: Set<PushVariantID> = [.bedtimeFullBody, .bedtimeGoalBody, .wakeNotificationTitle, .wakeNotificationBody]
        let fallback = language == "en" && literals.contains(id) ? id.baseKey : "MISSING"
        let text = bundle.localizedString(forKey: id.baseKey, value: fallback, table: nil)
        try #require(text != "MISSING", "Missing base for \(id.rawValue) \(language)")
        return text
    }

    private func template(_ id: PushVariantID, _ slot: PushVariantSlot, in bundle: Bundle) throws -> String {
        try #require(PushVariants.template(stem: id.stem, slot: slot, bundle: bundle), "\(id.rawValue) \(slot.letter)")
    }

    @Test
    func slotAMatchesAll35BaseKeysInBothLanguages() throws {
        #expect(PushVariantID.allCases.count == 35)
        #expect(Set(PushVariantID.allCases.map(\.stem)).count == 35)
        for language in ["en", "de"] {
            let bundle = try bundle(language)
            for id in PushVariantID.allCases {
                let expected = try base(id, in: bundle, language: language)
                let actual = try template(id, .a, in: bundle)
                #expect(actual == expected, "\(id.rawValue) \(language)")
            }
        }
    }

    @Test
    func all490SignaturesMatchTheBase() throws {
        #expect(PushVariantSlot.allCases.map(\.letter) == ["A", "B", "C", "D", "E", "F", "G"])
        var checked = 0
        for language in ["en", "de"] {
            let bundle = try bundle(language)
            for id in PushVariantID.allCases {
                let original = try base(id, in: bundle, language: language)
                let expected = try #require(PushVariants.formatSignature(original))
                for slot in PushVariantSlot.allCases {
                    let text = try template(id, slot, in: bundle)
                    #expect(PushVariants.formatSignature(text) == expected, "\(id.rawValue) \(slot.letter) \(language)")
                    checked += 1
                }
            }
        }
        #expect(checked == 490)
    }

    private struct Field {
        let id: String
        let de: [Any]
        let en: [Any]

        init(_ id: String, de: [Any] = [], en: [Any] = []) {
            self.id = id
            self.de = de
            self.en = en
        }
    }

    // Synthetic example arguments from RYFT-Push-Varianten.json, in scenario order.
    private let scenarios: [(title: Field, body: Field)] = [
        (Field("L2970", de: ["82\u{00A0}%"], en: ["82%"]), Field("L2965", de: ["78"], en: ["78"])),
        (Field("L2970", de: ["57\u{00A0}%"], en: ["57%"]), Field("L2969", de: ["55"], en: ["55"])),
        (Field("L2970", de: ["28\u{00A0}%"], en: ["28%"]), Field("L2968", de: ["32"], en: ["32"])),
        (Field("L2970", de: ["65\u{00A0}%"], en: ["65%"]), Field("L2967", de: ["63"], en: ["63"])),
        (Field("L2970", de: ["82\u{00A0}%"], en: ["82%"]), Field("L2966")),
        (Field("L2964"), Field("L2963")),
        (Field("L2774"), Field("L2773")),
        (Field("L2704"), Field("L2703", de: ["8,4"], en: ["8.4"])),
        (Field("L3148"), Field("L3144", de: ["11,2"], en: ["11.2"])),
        (Field("L3148"), Field("L3145", de: ["11,2"], en: ["11.2"])),
        (Field("L3148"), Field("L3146", de: ["11,2", "3"], en: ["11.2", "3"])),
        (Field("L3147", de: ["Oberkörper"], en: ["Upper body"]), Field("L3144", de: ["11,2"], en: ["11.2"])),
        (Field("L3147", de: ["Oberkörper"], en: ["Upper body"]), Field("L3145", de: ["11,2"], en: ["11.2"])),
        (Field("L3147", de: ["Oberkörper"], en: ["Upper body"]), Field("L3146", de: ["11,2", "3"], en: ["11.2", "3"])),
        (Field("L3071", de: ["Kniebeuge"], en: ["Squat"]), Field("L3067", de: ["105"], en: ["105"])),
        (Field("L3071", de: ["Kniebeuge"], en: ["Squat"]), Field("L3068", de: ["12"], en: ["12"])),
        (Field("L3071", de: ["Kniebeuge"], en: ["Squat"]), Field("L3069", de: ["750"], en: ["750"])),
        (Field("L3071", de: ["Kniebeuge"], en: ["Squat"]), Field("L3070", de: ["90"], en: ["90"])),
        (Field("L3200"), Field("L3199", de: ["20"], en: ["20"])),
        (Field("L1183"), Field("L1182")),
        (Field("L1723"), Field("L1722")),
        (Field("L1725"), Field("L1724")),
        (Field("L2484"), Field("L1159", de: ["22:50", "8 h"], en: ["10:50 pm", "8 h"])),
        (Field("L2484"), Field("L1158", de: ["23:30", 85, "6 h 48 min"], en: ["11:30 pm", 85, "6 h 48 min"])),
        (Field("L2320"), Field("L2610")),
    ]

    @Test
    func all700FieldsRenderWithArgumentsUnchanged() throws {
        #expect(scenarios.count == 25)
        #expect(Set(scenarios.flatMap { [$0.title.id, $0.body.id] }) == Set(PushVariantID.allCases.map(\.rawValue)))
        var checked = 0
        for language in ["en", "de"] {
            let bundle = try bundle(language)
            let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
            for scenario in scenarios {
                for slot in PushVariantSlot.allCases {
                    for field in [scenario.title, scenario.body] {
                        let id = try #require(PushVariantID(rawValue: field.id))
                        let format = try template(id, slot, in: bundle)
                        let args = language == "de" ? field.de : field.en
                        let text = try #require(PushVariants.render(template: format, arguments: args, locale: locale),
                                                "\(field.id) \(slot.letter) \(language)")
                        #expect(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        for leftover in ["%@", "%lld", "$@", "%%"] {
                            #expect(!text.contains(leftover))
                        }
                        for arg in args {
                            #expect(text.contains(String(describing: arg)))
                        }
                        if id == .bedtimeGoalBody {
                            #expect(text.contains("85\u{00A0}%"))
                        }
                        checked += 1
                    }
                }
            }
        }
        #expect(checked == 700)
    }

    @Test
    func oneAndSeveralRecordsKeepStrainAndRecordCountInOrder() throws {
        for language in ["de", "en"] {
            let bundle = try bundle(language)
            let german = language == "de"
            let locale = Locale(identifier: german ? "de_DE" : "en_US")
            let strain = german ? "11,2" : "11.2"
            let one = try template(.sessionScoredBodyPR, .a, in: bundle)
            let several = try template(.sessionScoredBodyPRs, .a, in: bundle)
            let single = PushVariants.render(template: one, arguments: [strain], locale: locale)
            let multiple = PushVariants.render(template: several, arguments: [strain, "3"], locale: locale)
            #expect(single == (german ? "Du hast eine neue Bestleistung aufgestellt! Deine Belastung lag bei 11,2."
                                     : "You set a new personal record! Your strain was 11.2."))
            #expect(multiple == (german ? "Du hast 3 neue Bestleistungen aufgestellt! Deine Belastung lag bei 11,2."
                                       : "You set 3 new personal records! Your strain was 11.2."))
        }
    }

    @Test
    func workoutNamesAndRepCountsStayLiteral() throws {
        for language in ["de", "en"] {
            let bundle = try bundle(language)
            let locale = Locale(identifier: language == "de" ? "de_DE" : "en_US")
            for slot in PushVariantSlot.allCases {
                let title = try template(.sessionScoredTitle, slot, in: bundle)
                let reps = try template(.prBodyMaxReps, slot, in: bundle)
                for name in ["100% Push", String(repeating: "W", count: 200)] {
                    let result = try #require(PushVariants.render(template: title, arguments: [name], locale: locale))
                    #expect(result.contains(name))
                }
                for count in ["1", "12"] {
                    let result = try #require(PushVariants.render(template: reps, arguments: [count], locale: locale))
                    #expect(result.contains(count))
                }
            }
        }
    }

    @Test
    func germanBundleWithEnglishLocale() throws {
        let format = try template(.morningScoreTitle, .a, in: bundle("de"))
        let text = PushVariants.render(template: format, arguments: ["82 %"], locale: Locale(identifier: "en_US"))
        #expect(text == "Deine Erholung liegt bei 82 %")
    }

    @Test
    func missingEntryOrCatalogReturnsNil() throws {
        let german = try bundle("de")
        #expect(PushVariants.template(stem: "RYFT_COPY_UNKNOWN_", slot: .a, bundle: german) == nil)
        let other = Bundle(for: NSString.self)
        #expect(PushVariants.template(stem: PushVariantID.morningScoreTitle.stem, slot: .a, bundle: other) == nil)
    }

    @Test
    func independentRendersInEitherOrder() throws {
        let english = try bundle("en")
        let german = try bundle("de")
        let locale = Locale(identifier: "en_US")
        let first = (english, "Push", "Push · Workout summary")
        let second = (german, "Pull", "Pull · Trainingsübersicht")
        for order in [[first, second], [second, first]] {
            for (bundle, name, expected) in order {
                let format = try template(.sessionScoredTitle, .a, in: bundle)
                #expect(PushVariants.render(template: format, arguments: [name], locale: locale) == expected)
                #expect(PushVariants.render(template: format, arguments: [], locale: locale) == nil)
            }
        }
    }

    @Test
    func signaturesRespectPositionsAndEscapedPercents() {
        #expect(PushVariants.formatSignature("plain %%") == [])
        #expect(PushVariants.formatSignature("%@ %lld %% %d") == ["@", "lld", "d"])
        #expect(PushVariants.formatSignature("%2$@ %1$lld %% %2$@") == ["lld", "@"])
        #expect(PushVariants.formatSignature("%2$@ %1$@") == ["@", "@"])
        let locale = Locale(identifier: "en_US")
        #expect(PushVariants.render(template: "%2$@ %1$d%%", arguments: [85, "Goal"], locale: locale) == "Goal 85%")
    }

    @Test
    func malformedFormatsAreRejected() {
        for bad in ["%", "%%%", "%s", "%f", "%ll", "%0$@", "%2$@", "%1@", "%1$@ %@", "%@ %2$d", "%1$@ %1$d",
                    "%99999999999999999999$@", "%\u{0301}", "before\0%@"] {
            #expect(PushVariants.formatSignature(bad) == nil)
            #expect(PushVariants.render(template: bad, arguments: [], locale: Locale(identifier: "en_US")) == nil)
        }
    }

    @Test
    func wrongCountTypeOrIntegerWidthReturnsNil() {
        let locale = Locale(identifier: "en_US")
        #expect(PushVariants.render(template: "%@ %@", arguments: ["only one"], locale: locale) == nil)
        #expect(PushVariants.render(template: "plain", arguments: ["extra"], locale: locale) == nil)
        #expect(PushVariants.render(template: "%@", arguments: [85], locale: locale) == nil)
        #expect(PushVariants.render(template: "%lld", arguments: ["85"], locale: locale) == nil)
        #expect(PushVariants.render(template: "%lld", arguments: [85.0], locale: locale) == nil)
        #expect(PushVariants.render(template: "%lld", arguments: [UInt64.max], locale: locale) == nil)
        #expect(PushVariants.render(template: "%d", arguments: [Int64.max], locale: locale) == nil)
    }
}
