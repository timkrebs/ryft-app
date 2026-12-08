import Foundation
import Testing
@testable import Ryft

// What PR 4 promises about the string catalog and the wire models (docs/work/2026-11-16-nocturne/design.md §P4-11 tests 34 and
// 50): every key of §P4-9 is in `Localizable.xcstrings` with a comment for the translator and the removed ones are gone;
// The daily strain recommendation uses the served D331 shape.

struct NocturneStringsTests {
    private struct Entry: Decodable {
        let comment: String?
        let extractionState: String?
    }

    private struct Catalog: Decodable {
        let strings: [String: Entry]
    }

    private func catalog() throws -> [String: Entry] {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Ryft/Resources/Localizable.xcstrings")
        return try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url)).strings
    }

    /// §P4-9's table, by the keys the code uses. Where the table writes "…" for a sentence built from parts (the neutral
    /// tiles' VoiceOver), the parts are listed.
    static let keys: [String] = [
        // Today
        "Readiness · %@", "%lld, %@, on a scale from 0 to 100", "%lld, on a scale from 0 to 100", "Readiness scale",
        "of 21", "of 21 · light", "of 21 · moderate", "of 21 · high", "of 21 · all out", "Strain · %@", "Strain scale",
        "%1$@, %2$@, on a scale from 0 to 21. The moderate range is 10 to 14.",
        "HRV %lld\u{00A0}milliseconds, lowest %lld and highest %lld over the last 7\u{00A0}days",
        "Slept enough on %lld of the last 7\u{00A0}nights; the last is the night shown",
        "Slept enough on %lld of the last 7\u{00A0}nights; the last is the night shown; %lld\u{00A0}nights have no data",
        // Sleep
        "Last night · %@", "Yesterday · %@", "Asleep · %lld\u{00A0}%% of your need", "%lld\u{00A0}percent of your need", "Asleep",
        "Sleep duration scale", "0\u{00A0}h", "need %@", "10\u{00A0}h", "%@, on a scale from 0 to 10\u{00A0}hours. Your need is %@.", "h",
        "Deep + REM", "No newer night to show", "No older night to show", "Loading this night",
        "The timeline isn't available for this night.", "Hypnogram, %@ to %@",
        // The neutral tiles' sentences, from their parts.
        "%lld of the last 7\u{00A0}nights were regular", "%lld\u{00A0}percent of the target", "%@ of deep and REM sleep",
        "down %@ from the night before", "up %@ from the night before",
        // Profile → Hero numbers (PR 5's list has no "Display" heading, T5.4)
        "Hero numbers", "Dots", "Thin", "Large numbers on Today, Sleep and Strain.",
    ]

    /// The keys the spec removes, with no other caller after the change.
    static let removed: [String] = [
        "Total sleep", "Performance", "asleep in bed", "of your need", "last 7 nights", "deep + REM",
        "Good morning,", "Good afternoon,", "Good evening,", "in bed %@ to %@",
        // PR 5 (T5.4): Profile's list drops the Display heading.
        "Display",
        // Today's compact header and orbit replace the greeting, sub-line, Calendar button and ruler.
        "Good morning", "Good morning, %@", "Good afternoon", "Good afternoon, %@", "Good evening", "Good evening, %@",
        "today.ruler.low", "today.ruler.moderate", "today.ruler.high", "No readiness yet, on a scale from 0 to 100",
        "Calendar", "Opens My Day", "Let's get you set up.", "Your history is on its way.",
        "Your baselines are still forming.", "Your baselines are being recalculated.",
        "Readiness from %@, until last night is scored.", "Yesterday's readiness, until last night is scored.",
        "Readiness from %@, while your baselines are recalculated.", "Readiness from the signals that reached RYFT.",
        "Your health is in balance.", "Take it a little easier today.", "Your body is asking for rest.",
        "Learning your baseline — %lld\u{00A0}nights to go.",
    ]

    /// Kept on purpose (§P4-9, last paragraph).
    static let kept: [String] = [
        "Overall readiness", "Quality", "Efficiency", "Restorative", "Consistency", "Sleep debt", "None", "Previous night",
        "Next night", "vs 7\u{00A0}d", "Last night",
    ]

    @Test("§P4-9: every key is in the catalog", arguments: keys)
    func theKeyIsThere(_ key: String) throws {
        let entry = try catalog()[key]
        #expect(entry != nil, "\(key)")
    }

    @Test("§P4-9: every key carries a comment for the translator")
    func everyKeyHasAComment() throws {
        let strings = try catalog()
        let bare = Self.keys.filter { strings[$0]?.comment?.isEmpty != false }
        #expect(bare == [], "keys without a comment: \(bare)")
    }

    @Test("§P4-9: the removed keys are gone", arguments: removed)
    func theKeyIsRemoved(_ key: String) throws {
        let entry = try catalog()[key]
        #expect(entry == nil, "\(key)")
    }

    @Test("§P4-9: the kept keys are still there", arguments: kept)
    func theKeyIsKept(_ key: String) throws {
        let entry = try catalog()[key]
        #expect(entry != nil, "\(key)")
    }

    @Test("No key is left stale by the change")
    func noStaleKeys() throws {
        let stale = try catalog().filter { $0.value.extractionState == "stale" }.map(\.key)
        #expect(stale.isEmpty, "\(stale.sorted())")
    }
}

struct NocturneDailyTargetTests {
    /// API.md's D331 day score excerpts, with unrelated fields omitted.
    @Test func decodesTheServedTargetAndAnExplicitNull() throws {
        let scored = #"""
        { "day": "2026-12-01", "recovery": 72, "strain": 4.1, "calibrating": false,
          "strain_target": { "min": 9.7, "max": 13.7, "recovery": 72, "recovery_source": "wearable",
                             "form": -210, "form_state": "fatigued", "reasons": ["recovery_high", "load_above_usual"] },
          "sleep_regularity": 83, "social_jetlag_min": 90, "athlete_status": null }
        """#
        let sick = #"""
        { "day": "2026-12-02", "recovery": 41, "strain_target": null,
          "sleep_regularity": 64, "social_jetlag_min": null, "athlete_status": "sick" }
        """#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(scored.utf8))
        #expect(score.strainTarget == StrainTarget(min: 9.7, max: 13.7, recovery: 72, recoverySource: .wearable,
                                                  form: -210, formState: .fatigued, reasons: ["recovery_high", "load_above_usual"]))
        let encoded = try APIClient.jsonEncoder.encode(score)
        #expect(try APIClient.jsonDecoder.decode(DailyScore.self, from: encoded).strainTarget == score.strainTarget)
        let paused = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(sick.utf8))
        #expect(paused.strainTarget == nil && paused.athleteStatus == "sick" && paused.socialJetlagMin == nil)
    }

    @Test func aCheckinTargetCanHaveNullFormAndOpenReasons() throws {
        let json = #"""
        {"day":"2026-12-02","strain_target":{"min":4,"max":8,"recovery":0,"recovery_source":"checkin",
                                             "form":null,"form_state":null,"reasons":["recovery_low","future_reason"]}}
        """#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.strainTarget == StrainTarget(min: 4, max: 8, recovery: 0, recoverySource: .checkin,
                                                  form: nil, formState: nil, reasons: ["recovery_low", "future_reason"]))
    }

    @Test func legacyFlatKeysAndUnsupportedSleepFieldAreIgnored() throws {
        let json = #"""
        {"day":"2026-11-15","strain":12.4,"strain_target_min":10,"strain_target_max":14,"sleep_need_met":true}
        """#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.strain == 12.4 && score.strainTarget == nil)
        let keys = try #require(JSONSerialization.jsonObject(with: APIClient.jsonEncoder.encode(score)) as? [String: Any]).keys
        #expect(!keys.contains("strain_target_min") && !keys.contains("strain_target_max") && !keys.contains("sleep_need_met"))
    }

    @Test func dailyRulersUseTheirDaysTargetAndPreferTheBrief() throws {
        let brief = try CoachBriefTestSupport.brief("coach-brief-mara-build")
        let target = StrainTarget(min: 9.7, max: 13.7, recovery: 72, recoverySource: .wearable,
                                  form: -210, formState: .fatigued, reasons: ["recovery_high", "load_above_usual"])
        let score = DailyScore(day: brief.day, strain: 4.1, strainTarget: target)
        let board = StrainBoard(detail: nil, score: score, prior: [], split: nil, isLoading: false, failure: nil)
        #expect(board.hero.zone == 9.7...13.7)
        #expect(TodayStrainBand.targetZone(score: score, brief: nil) == 9.7...13.7)
        #expect(TodayStrainBand.targetZone(score: score, brief: brief) == 11.2...15.2)
        let older = DailyScore(day: "2026-12-01", strain: 4.1, strainTarget: target)
        #expect(TodayStrainBand.targetZone(score: older, brief: brief) == 9.7...13.7)
        #expect(StrainHero(strain: 4.1).zone == 10...14)
    }

    @Test(arguments: [nil, -60, 0, 60] as [TimeInterval?])
    func onlyAFreshPausedBriefHidesTheScoreTarget(briefOffset: TimeInterval?) throws {
        let computedAt = TestClock().now()
        let day = DayFormat.string(from: computedAt)
        let brief = try CoachBriefTestSupport.edited("coach-brief-paused") { json in
            json["day"] = day
            json["as_of"] = briefOffset.map { ISO8601DateFormatter().string(from: computedAt.addingTimeInterval($0)) }
        }
        let target = StrainTarget(min: 9.7, max: 13.7, recovery: 72, recoverySource: .wearable,
                                  form: -210, formState: .fatigued, reasons: [])
        let score = DailyScore(day: day, strain: 4.1, computedAt: computedAt, strainTarget: target)

        let expected: ClosedRange<Double>? = briefOffset.map { $0 >= 0 } == true ? nil : 9.7...13.7
        #expect(TodayStrainBand.targetZone(score: score, brief: brief) == expected)
    }
}
