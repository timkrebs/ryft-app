import Foundation
import Testing
@testable import Ryft

@Suite("Fitness API decoding")
struct FitnessDecodingTests {
    @Test func legacyFixturesKeepTheirValues() throws {
        let detail = try Fixture.decode(DayDetail.self, "day_detail")
        let score = try Fixture.decode(DailyScore.self, "daily_score")
        let days = try Fixture.decode([DailyScore].self, "days")
        let unscored = try Fixture.decode(DayDetail.self, "day_unscored")

        for score in [detail.score, score, unscored.score] + days {
            expectFitnessFieldsAbsent(score)
        }
        #expect(detail.muscles == nil && unscored.muscles == nil)
        #expect(detail.score.day == "2026-10-18" && detail.score.readiness == 84)
        #expect(detail.sleep?.totalMin == 468 && detail.strain?.trimp == 99)
        #expect(detail.workouts.first?.distanceM == 11800)
        #expect(score.steps == 9412 && score.strengthMin == 59 && score.baselineDays == 30)
        #expect(days.count == 2 && days.first?.strain == 12.4 && days.last?.calibrating == true)
        #expect(unscored.score.resolvedState == .calibrating && !unscored.score.calibrating)
        #expect(unscored.sleep == nil && unscored.strain == nil && unscored.workouts.isEmpty)
    }

    @Test func scoredDay() throws {
        let score = try Fixture.decode(DailyScore.self, "daily_score_fitness")
        let load = try #require(score.trainingLoad)
        #expect(score.day == "2026-11-26" && score.activeKcal == 640 && score.readiness == 84)
        #expect(load.cardio == LoadPart(acute7D: 612, chronic28DWeekly: 540, ratio: 1.13, optimalLow: 432, optimalHigh: 702,
                                       state: .optimal, daysWithData: 27, windowDays: 28))
        #expect(load.muscular == LoadPart(acute7D: 118, chronic28DWeekly: 150, ratio: 0.79, optimalLow: 120, optimalHigh: 195,
                                         state: .below, daysWithData: 28, windowDays: 28))
        #expect(score.vo2max == 47.5)
        #expect(score.vo2maxDelta7D == 0.4)
        #expect(score.hrrBpm == 33.5)
        #expect(score.activeMin == 74)

        let encoded = try #require(WireCoding.encode(score))
        let cached = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect(cached["energy"] == nil)
    }

    @Test func newAccount() throws {
        let score = try Fixture.decode(DailyScore.self, "daily_score_fitness_new_account")
        let load = try #require(score.trainingLoad)
        #expect(score.day == "2026-11-12")
        #expect(load.cardio == LoadPart(acute7D: 180, chronic28DWeekly: 45, ratio: nil, optimalLow: nil, optimalHigh: nil,
                                       state: nil, daysWithData: 6, windowDays: 28))
        #expect(load.muscular == LoadPart(acute7D: 0, chronic28DWeekly: 0, ratio: nil, optimalLow: nil, optimalHigh: nil,
                                         state: nil, daysWithData: 0, windowDays: 28))
        #expect(score.vo2max == nil && score.vo2maxDelta7D == nil && score.hrrBpm == nil && score.activeMin == nil)
    }

    @Test func musclesInContractOrder() throws {
        let detail = try Fixture.decode(DayDetail.self, "day_detail_fitness")
        let muscles = try #require(detail.muscles)
        let order: [Muscle] = [.chest, .lats, .upperBack, .traps, .frontDelts, .sideDelts, .rearDelts, .biceps,
                               .triceps, .forearms, .abs, .obliques, .lowerBack, .glutes, .quads, .hamstrings, .adductors, .calves]
        #expect(muscles.map(\.muscle) == order.map(\.rawValue))
        #expect(muscles.map(\.freshness) == [38, 64, 71, 100, 56, 83, 72, 63, 45, 86, 92, 91, 84, 68, 77, 79, 95, 100])
        #expect(muscles.map(\.sets7D) == [14, 9, 9, 0, 10, 5, 7, 8, 12, 4, 4, 3, 5, 9, 8, 6, 3, 0])
        #expect(muscles.map(\.state) == [
            .fatigued, .recovering, .recovering, .fresh, .recovering, .fresh, .recovering, .recovering,
            .fatigued, .fresh, .fresh, .fresh, .fresh, .recovering, .recovering, .recovering, .fresh, .fresh,
        ])
        let recent = DateParsing.rfc3339("2026-11-26T17:48:00Z")
        let earlier = DateParsing.rfc3339("2026-11-25T18:10:00Z")
        let older = DateParsing.rfc3339("2026-11-18T09:30:00Z")
        #expect(muscles.map(\.lastTrainedAt) == [
            recent, earlier, earlier, nil, recent, earlier, earlier, earlier, recent, earlier,
            earlier, earlier, earlier, earlier, earlier, earlier, earlier, older,
        ])
    }

    @Test func unknownLoadStateKeepsBothParts() throws {
        let original = try Fixture.decode(DailyScore.self, "daily_score_fitness")
        let fixture = try Fixture.data("daily_score_fitness")
        let json = String(decoding: fixture, as: UTF8.self).replacingOccurrences(of: #""optimal""#, with: #""peaking""#)
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        let part = try #require(score.trainingLoad?.cardio)
        #expect(part.state == nil)
        #expect(part.acute7D == 612 && part.ratio == 1.13 && part.daysWithData == 27)
        #expect(score.trainingLoad?.muscular == original.trainingLoad?.muscular)
        #expect(score.vo2max == original.vo2max && score.readiness == original.readiness)
    }

    @Test func malformedTrainingLoadKeepsTheDay() throws {
        let json = #"{"day":"2026-11-26","readiness":84,"training_load":"garbage","vo2max":47.5}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.trainingLoad == nil)
        #expect(score.readiness == 84 && score.vo2max == 47.5)
    }

    /// A wrongly typed new number costs only that number: the day (and so `GET /v1/days`, flag off too) still decodes.
    @Test func wronglyTypedFitnessNumbersKeepTheDay() throws {
        let json = #"{"day":"2026-11-26","readiness":84,"vo2max":"47.5","vo2max_delta_7d":true,"hrr_bpm":{},"active_min":"74"}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.readiness == 84)
        #expect(score.vo2max == nil && score.vo2maxDelta7D == nil && score.hrrBpm == nil)
        let list = try APIClient.jsonDecoder.decode([DailyScore].self, from: Data("[\(json)]".utf8))
        #expect(list.count == 1)
    }

    @Test func decimalLoadAndExactCounts() throws {
        let json = #"{"acute_7d":612.25,"chronic_28d_weekly":540.75,"days_with_data":27.0,"window_days":28.0}"#
        let part = try APIClient.jsonDecoder.decode(LoadPart.self, from: Data(json.utf8))
        #expect(part.acute7D == 612.25 && part.chronic28DWeekly == 540.75)
        #expect(part.daysWithData == 27 && part.windowDays == 28)
        let withoutCounts = #"{"acute_7d":0,"chronic_28d_weekly":0}"#
        let defaults = try APIClient.jsonDecoder.decode(LoadPart.self, from: Data(withoutCounts.utf8))
        // A missing count is unknown, not zero days of baseline (Codex #157 finding 3).
        #expect(defaults.daysWithData == nil && defaults.windowDays == 28)
    }

    // MARK: Codex review of #157

    /// Finding 1: `1e20` decodes as a Double, and `Int(1e20.rounded())` trapped, past every `try?`. Today and Sleep
    /// decode these fields with the flag off. Each new count must cost only itself, in a single day and in a range.
    @Test(arguments: ["active_min", "days_with_data", "window_days"])
    func outOfRangeCountsNeverTrap(field: String) throws {
        let counts = field == "days_with_data" ? #""days_with_data":1e20,"window_days":28"# : #""days_with_data":27,"window_days":1e20"#
        let load = #"{"cardio":{"acute_7d":612,"chronic_28d_weekly":540,\#(counts)},"#
            + #""muscular":{"acute_7d":118,"chronic_28d_weekly":150,"days_with_data":28}}"#
        let json = field == "active_min"
            ? #"{"day":"2026-11-26","readiness":84,"active_min":1e20}"#
            : #"{"day":"2026-11-26","readiness":84,"training_load":\#(load)}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        #expect(score.readiness == 84 && score.activeMin == nil)
        let detail = try APIClient.jsonDecoder.decode(DayDetail.self, from: Data(#"{"score":\#(json)}"#.utf8))
        #expect(detail.score.readiness == 84)
        let range = try APIClient.jsonDecoder.decode([DailyScore].self, from: Data("[\(json),\(json)]".utf8))
        #expect(range.count == 2)
        if field != "active_min" {
            let cardio = try #require(score.trainingLoad?.cardio)
            #expect(field == "days_with_data" ? cardio.daysWithData == nil : cardio.windowDays == nil)
            #expect(score.trainingLoad?.muscular?.daysWithData == 28)
        }
    }

    /// Codex pass on 08d7af5: day counts are exact. `20.5` with `state: optimal` must not round to 21 and unlock the
    /// band, and `-0.4` must not round to 0 and show "0 of 21 days": both are unavailable.
    @Test(arguments: [
        #""days_with_data":20.5"#, #""days_with_data":-0.4"#,
        #""days_with_data":27,"window_days":27.5"#, #""days_with_data":27,"window_days":-0.4"#,
    ])
    func fractionalOrNegativeCountIsUnavailable(counts: String) throws {
        let cardio = #"{"acute_7d":612,"chronic_28d_weekly":540,"ratio":1.13,"optimal_low":432,"optimal_high":702,"#
            + #""state":"optimal",\#(counts)}"#
        let muscular = #"{"acute_7d":118,"chronic_28d_weekly":150,"state":"below","days_with_data":28}"#
        let json = #"{"day":"2026-11-26","readiness":84,"training_load":{"cardio":\#(cardio),"muscular":\#(muscular)}}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        let part = try #require(score.trainingLoad?.cardio)
        #expect(part.daysWithData == nil || part.windowDays == nil)
        let detail = DayDetail(score: score, sleep: nil, workouts: [])
        let load = try #require(FitnessSections(detail: detail, locale: Locale(identifier: "en_US")).load)
        #expect(load.cardio == .unavailable)
        guard case .band = load.muscular else { Issue.record("Expected the muscular band"); return }
    }

    /// The shared helper throws on an out-of-range number instead of trapping (an older field such as `steps`).
    @Test func lenientIntThrowsOutsideIntsRange() {
        #expect(throws: DecodingError.self) {
            try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(#"{"day":"2026-11-26","steps":-1e20}"#.utf8))
        }
        let score = try? APIClient.jsonDecoder.decode(DailyScore.self, from: Data(#"{"day":"2026-11-26","steps":9412.0}"#.utf8))
        #expect(score?.steps == 9412)
    }

    /// Finding 4: a wrong type in `cardio.optimal_low` costs cardio only; the valid muscular part stays.
    @Test func malformedCardioKeepsValidMuscular() throws {
        let original = try Fixture.decode(DailyScore.self, "daily_score_fitness")
        let json = #"{"day":"2026-11-26","readiness":84,"training_load":{"#
            + #""cardio":{"acute_7d":612,"chronic_28d_weekly":540,"optimal_low":"432","state":"optimal","days_with_data":27},"#
            + #""muscular":{"acute_7d":118,"chronic_28d_weekly":150,"ratio":0.79,"optimal_low":120,"optimal_high":195,"#
            + #""state":"below","days_with_data":28,"window_days":28}}}"#
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        let load = try #require(score.trainingLoad)
        #expect(load.cardio == nil)
        #expect(load.muscular == original.trainingLoad?.muscular)
    }

    @Test func unknownMuscleAndStateDropOnlyTheirEntries() throws {
        let original = try Fixture.decode(DayDetail.self, "day_detail_fitness")
        let fixture = try Fixture.data("day_detail_fitness")
        let json = String(decoding: fixture, as: UTF8.self)
            .replacingOccurrences(of: #""muscle": "chest""#, with: #""muscle": "neck""#)
            .replacingOccurrences(of: #""muscle": "lats", "freshness": 64, "state": "recovering""#,
                                  with: #""muscle": "lats", "freshness": 64, "state": "sore""#)
        let detail = try APIClient.jsonDecoder.decode(DayDetail.self, from: Data(json.utf8))
        #expect(detail.muscles?.count == 16)
        #expect(detail.muscles == original.muscles?.filter { $0.known != .chest && $0.known != .lats })
        #expect(detail.score == original.score && detail.sleep == original.sleep)
    }

    @Test(arguments: [
        #"{"score":{"day":"2026-11-26"}}"#,
        #"{"score":{"day":"2026-11-26"},"muscles":null}"#,
        #"{"score":{"day":"2026-11-26"},"muscles":{}}"#,
    ])
    func absentNullOrMalformedMuscles(json: String) throws {
        let detail = try APIClient.jsonDecoder.decode(DayDetail.self, from: Data(json.utf8))
        #expect(detail.score.day == "2026-11-26" && detail.muscles == nil)
    }

    @Test func explicitNullScoreFields() throws {
        let json = """
        {"day":"2026-11-26","training_load":null,"vo2max":null,"vo2max_delta_7d":null,"hrr_bpm":null,"active_min":null}
        """
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: Data(json.utf8))
        expectFitnessFieldsAbsent(score)
    }

    @Test func cachedDetailRoundTrip() throws {
        var detail = try Fixture.decode(DayDetail.self, "day_detail_fitness")
        detail.score = try Fixture.decode(DailyScore.self, "daily_score_fitness")

        let data = try #require(WireCoding.encode(detail))
        let cached = try #require(WireCoding.decode(DayDetail.self, data))
        #expect(cached.muscles == detail.muscles)
        #expect(cached.score.trainingLoad == detail.score.trainingLoad)
        #expect(cached.score.vo2max == detail.score.vo2max && cached.score.vo2maxDelta7D == detail.score.vo2maxDelta7D)
        #expect(cached.score.hrrBpm == detail.score.hrrBpm && cached.score.activeMin == detail.score.activeMin)
    }

    private func expectFitnessFieldsAbsent(_ score: DailyScore) {
        #expect(score.trainingLoad == nil && score.vo2max == nil && score.vo2maxDelta7D == nil)
        #expect(score.hrrBpm == nil && score.activeMin == nil)
    }
}
