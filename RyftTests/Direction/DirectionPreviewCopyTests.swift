#if DEBUG
import Foundation
import Testing
@testable import Ryft

/// The preview's words (`DirectionPreviewCopy`, `DirectionPreviewTopic`): every key a goal, a stage or a rhythm can ask for is in
/// the `Direction` table, in English and German, and the `week_*` strings keep the rules of the app's copy (no other wearable or
/// fitness brand, units never upper-cased, the fictional-data label). The key count is pinned by `DirectionStringTableTests`, not here.
@MainActor
@Suite("Direction preview copy")
struct DirectionPreviewCopyTests {
    private static let languages = ["en", "de"]

    // MARK: the catalog

    /// `key` in `language`, or nil when the entry or its value is missing.
    private static func value(_ key: String, _ language: String, in catalog: [String: [String: Any]]) -> String? {
        let localizations = catalog[key]?["localizations"] as? [String: [String: [String: String]]]
        return localizations?[language]?["stringUnit"]?["value"]
    }

    /// Every week key the preview's helpers can name: each stage with and without a topic, each goal's own keys, each rhythm,
    /// each weekday, and the fixed ones.
    static var helperKeys: [String] {
        var keys: [String] = [DirectionPreviewCopy.fictional, "week_choice_position", "week_result_caption", "week_step_label"]
        let topics: [DirectionPreviewTopic?] = [nil] + DirectionPreviewTopic.allCases.map { Optional($0) }
        for stage in DirectionPreviewStage.allCases {
            for topic in topics {
                keys += [DirectionPreviewCopy.eyebrow(stage, topic: topic), DirectionPreviewCopy.title(stage, topic: topic),
                         DirectionPreviewCopy.lead(stage, topic: topic)]
            }
            keys += [DirectionPreviewCopy.primary(stage), DirectionPreviewCopy.quiet(stage).title]
        }
        for topic in DirectionPreviewTopic.allCases {
            keys += [topic.title, topic.detail, topic.exampleTitle, topic.exampleLead, topic.exampleSpoken, topic.resultLead,
                     topic.resultDays, topic.stepTitle, topic.stepBody]
        }
        keys += DirectionPreviewRhythm.allCases.map(\.title)
        keys += DirectionPreviewRhythm.week.map(\.directionPreviewLabel)
        return keys
    }

    @Test func everyKeyTheHelpersNameIsInTheTableInBothLanguages() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        var problems: [String] = []
        for key in Set(Self.helperKeys).sorted() {
            for language in Self.languages {
                let text = Self.value(key, language, in: catalog)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if text.isEmpty { problems.append("\(key) [\(language)]") }
            }
        }
        #expect(problems.isEmpty, "missing or empty in Direction.xcstrings: \(problems)")
    }

    @Test func everyStageHasItsKeysForEveryGoalAndNoGoal() {
        // The helpers never answer with an empty key, and each stage names its own title (a stage without a goal falls back).
        let topics: [DirectionPreviewTopic?] = [nil] + DirectionPreviewTopic.allCases.map { Optional($0) }
        for stage in DirectionPreviewStage.allCases {
            for topic in topics {
                #expect(!DirectionPreviewCopy.eyebrow(stage, topic: topic).isEmpty)
                #expect(!DirectionPreviewCopy.title(stage, topic: topic).isEmpty)
                #expect(!DirectionPreviewCopy.lead(stage, topic: topic).isEmpty)
            }
            #expect(DirectionPreviewCopy.quiet(stage).identifier.hasPrefix("direction.preview."))
        }
        // The example and the result speak of the goal; the questions do not.
        for topic in DirectionPreviewTopic.allCases {
            #expect(DirectionPreviewCopy.title(.goalExample, topic: topic) == topic.exampleTitle)
            #expect(DirectionPreviewCopy.lead(.goalExample, topic: topic) == topic.exampleLead)
            #expect(DirectionPreviewCopy.lead(.week, topic: topic) == topic.resultLead)
            #expect(DirectionPreviewCopy.eyebrow(.goalExample, topic: topic) == topic.title)
            #expect(DirectionPreviewCopy.eyebrow(.rhythm, topic: topic) == topic.title)
            #expect(DirectionPreviewCopy.title(.goal, topic: topic) == DirectionPreviewCopy.title(.goal, topic: nil))
            #expect(DirectionPreviewCopy.title(.rhythm, topic: topic) == DirectionPreviewCopy.title(.rhythm, topic: nil))
        }
    }

    @Test func theTopicsAreTheFiveGoalsInCardOrderAndRoundTrip() {
        #expect(DirectionPreviewTopic.allCases.map(\.goal) == DirectionPreviewFlow.goals)
        for goal in DirectionPreviewFlow.goals {
            #expect(DirectionPreviewTopic(goal)?.goal == goal)
        }
        for other in [DirectionProfileGoal.endurance, .bodyComposition, .performance] {
            #expect(DirectionPreviewTopic(other) == nil)
        }
        #expect(DirectionPreviewTopic(nil) == nil)
    }

    // MARK: fifteen results

    struct Result: Sendable, CustomTestStringConvertible {
        let topic: DirectionPreviewTopic
        let rhythm: DirectionPreviewRhythm
        var testDescription: String { "\(topic.rawValue) / \(rhythm.rawValue)" }
    }

    nonisolated static let results: [Result] = DirectionPreviewTopic.allCases.flatMap { topic in
        DirectionPreviewRhythm.allCases.map { Result(topic: topic, rhythm: $0) }
    }

    @Test(arguments: results, ["en", "de"])
    func eachResultHasItsFirstStepRhythmAndWeekLine(_ result: Result, _ language: String) throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        let keys = [result.topic.stepTitle, result.topic.stepBody, result.topic.resultLead, result.topic.resultDays, result.rhythm.title]
        for key in keys {
            let text = try #require(Self.value(key, language, in: catalog), "\(key) [\(language)]")
            #expect(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(key) [\(language)]")
        }
        // The first step is a title and a sentence of its own, not the same words twice.
        let title = Self.value(result.topic.stepTitle, language, in: catalog)
        let body = Self.value(result.topic.stepBody, language, in: catalog)
        #expect(title != body)
    }

    @Test func theFifteenResultsAreDistinctPerGoalAndPerRhythm() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        for language in Self.languages {
            let steps = DirectionPreviewTopic.allCases.map { Self.value($0.stepTitle, language, in: catalog) }
            #expect(Set(steps).count == 5, "each goal has its own first step [\(language)]: \(steps)")
            let rhythms = DirectionPreviewRhythm.allCases.map { Self.value($0.title, language, in: catalog) }
            #expect(Set(rhythms).count == 3, "each rhythm has its own title [\(language)]: \(rhythms)")
        }
    }

    // MARK: the rules of the copy

    /// The only brands the copy may name.
    private static let allowed = ["Apple Watch", "Apple Health", "Garmin", "Suunto", "RYFT"]

    /// Brands of other wearables and fitness apps, as whole words. The edit guard of this repository refuses new text that
    /// names one particular band brand, so that one is missing from this list (reported at the hand-over).
    static let forbiddenBrands = [
        "Oura", "Fitbit", "Polar", "Strava", "Peloton", "Samsung", "Galaxy Watch", "Pixel Watch", "Google Fit",
        "Health Connect", "Coros", "Wahoo", "Amazfit", "Huawei", "Withings", "Zepp", "MyFitnessPal", "Nike", "Runtastic",
        "Komoot", "TrainingPeaks", "Hevy", "Fitbod", "Cronometer", "Lose It", "Noom", "Zwift", "Runkeeper", "Freeletics",
        "Ultrahuman", "Eight Sleep", "Sleep Cycle", "Apple Fitness", "Xiaomi", "Mi Band", "Jawbone", "Misfit", "Athlytic",
    ]

    static let unitPattern = #"\b(?:KG|BPM|MS|KCAL|MIN)\b"#

    /// The `week_*` keys and their value in `language`.
    private static func weekStrings(_ language: String) throws -> [(key: String, text: String)] {
        let catalog = try DirectionStringTableTests.catalogStrings()
        return catalog.keys.filter { $0.hasPrefix("week_") }.sorted().map { ($0, value($0, language, in: catalog) ?? "") }
    }

    @Test(arguments: ["en", "de"])
    func noWeekStringNamesAnotherWearableOrFitnessApp(_ language: String) throws {
        let strings = try Self.weekStrings(language)
        #expect(strings.count >= 60, "the preview's strings are there to read: \(strings.count)")
        let pattern = #"\b(?:"# + Self.forbiddenBrands.joined(separator: "|") + #")\b"#
        for (key, text) in strings {
            #expect(try !DirectionSources.contains(pattern, in: text), "\(key) [\(language)] names another brand: \(text)")
        }
        // Control: the scan finds each brand, and lets the allowed names through.
        for brand in Self.forbiddenBrands {
            #expect(try DirectionSources.contains(pattern, in: "Works like \(brand) does"), "\(brand)")
        }
        for name in Self.allowed {
            #expect(try !DirectionSources.contains(pattern, in: "Connect \(name) first"), "\(name)")
        }
    }

    @Test(arguments: ["en", "de"])
    func noWeekStringUpperCasesAUnit(_ language: String) throws {
        for (key, text) in try Self.weekStrings(language) {
            #expect(try !DirectionSources.contains(Self.unitPattern, in: text), "\(key) [\(language)] upper-cases a unit: \(text)")
        }
        // Control: the scan finds each unit as a whole word and leaves ordinary words and lower-case units alone.
        for unit in ["KG", "BPM", "MS", "KCAL", "MIN"] {
            #expect(try DirectionSources.contains(Self.unitPattern, in: "Resting 52 \(unit) today"), "\(unit)")
        }
        for fine in ["2 h 35 min", "62 bpm", "5 kg", "MINUTES", "MSG", "Admin", "Mind"] {
            #expect(try !DirectionSources.contains(Self.unitPattern, in: fine), "\(fine)")
        }
    }

    @Test func theFictionalDataLabelIsInBothLanguages() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        let english = try #require(Self.value(DirectionPreviewCopy.fictional, "en", in: catalog))
        let german = try #require(Self.value(DirectionPreviewCopy.fictional, "de", in: catalog))
        #expect(DirectionPreviewCopy.fictional == "week_fictional")
        #expect(english.localizedCaseInsensitiveContains("fictional"), "\(english)")
        #expect(german.localizedCaseInsensitiveContains("fiktiv"), "\(german)")
        #expect(english != german)
    }

    @Test func everyKeyThePreviewSourcesNameIsInTheCatalog() throws {
        // A typo in a literal would show the key itself on screen.
        let catalog = try DirectionStringTableTests.catalogStrings()
        let files = try DirectionSources.files(under: "Ryft/Direction/Screens/Onboarding").filter {
            URL(fileURLWithPath: $0.path).lastPathComponent.hasPrefix("DirectionPreview")
        }
        #expect(files.count >= 5)
        // Ignore only a concatenated prefix. A standalone literal ending in "_" still needs a translation.
        let literal = #""(week_[a-z0-9_]+)"(?!\s*\+)"#
        let sample = #""week_goal_" + rawValue + "_detail", "week_typo_""#
        #expect(try DirectionSources.captures(literal, in: sample) == ["week_typo_"])
        var named = Set(Self.helperKeys)
        for file in files {
            named.formUnion(try DirectionSources.captures(literal, in: file.code))
        }
        #expect(named.contains("week_fictional") && named.contains("week_example_bench_press"))
        let missing = named.filter { catalog[$0] == nil }.sorted()
        #expect(missing.isEmpty, "keys named in the preview's sources, not in the catalog: \(missing)")
    }
}
#endif
