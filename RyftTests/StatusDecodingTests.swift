import Foundation
import Testing
@testable import Ryft

/// The status switch's wire models against the JSON examples of `API.md` (D332, RFT-171). `status-state.json` and
/// `status-put.json` are copied verbatim from the contract and never edited to make a test pass. The contract's Trend and
/// DailyScore examples abbreviate their rows with "…", so those tests add the contract's literal field to the app's
/// existing full fixtures (`trends.json`, `daily_score.json`) instead.
@Suite("Status switch decoding")
struct StatusDecodingTests {
    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try APIClient.jsonDecoder.decode(T.self, from: Data(json.utf8))
    }

    /// A fixture's object with `fields` added (an existing key is replaced), as JSON.
    private func fixture(_ name: String, adding fields: [String: Any]) throws -> Data {
        var object = try #require(try JSONSerialization.jsonObject(with: Fixture.data(name)) as? [String: Any])
        for (key, value) in fields { object[key] = value }
        return try JSONSerialization.data(withJSONObject: object)
    }

    // MARK: StatusState

    @Test func theContractsExample() throws {
        let state = try Fixture.decode(StatusState.self, "status-state")
        #expect(state.status == .sick)
        let sick = StatusPeriod(status: .sick, from: "2026-11-29", until: "2026-12-03",
                                updatedAt: try #require(DateParsing.rfc3339("2026-11-29T07:42:10Z")))
        #expect(state.current == sick)
        #expect(state.periods.count == 2)
        #expect(state.periods[0] == sick)
        #expect(state.periods[1].status == .travelling)
        #expect(state.periods[1].from == "2026-11-10" && state.periods[1].until == "2026-11-14")
        #expect(state.periods[1].updatedAt == DateParsing.rfc3339("2026-11-09T18:03:55Z"))
        // Newest `from` first, as served.
        #expect(state.periods.map(\.from) == state.periods.map(\.from).sorted(by: >))
    }

    /// Open in responses: an unknown status is kept as it came and shows like `on_break`.
    @Test func anUnknownStatusIsKeptAndShowsLikeOnBreak() throws {
        let state = try decode(StatusState.self, """
        { "status": "quarantined",
          "current": { "status": "quarantined", "from": "2026-12-01", "until": null, "updated_at": "2026-12-01T08:00:00Z" },
          "periods": [ { "status": "quarantined", "from": "2026-12-01", "until": null, "updated_at": "2026-12-01T08:00:00Z" } ] }
        """)
        #expect(state.status.rawValue == "quarantined")
        #expect(!state.status.isKnown && state.status.resolved == .onBreak)
        #expect(state.current?.status.resolved == .onBreak)
        #expect(state.periods.count == 1)
    }

    @Test func theKnownStatusesAreKnown() {
        for status in [AthleteStatus.normal, .sick, .injured, .travelling, .onBreak] {
            #expect(status.isKnown && status.resolved == status)
        }
        #expect(AthleteStatus.onBreak.rawValue == "on_break")
        #expect(AthleteStatus.normal.isNormal && !AthleteStatus.sick.isNormal)
    }

    /// `until: null` is "until I change it".
    @Test func anOpenPeriodHasNoEnd() throws {
        let state = try decode(StatusState.self, """
        { "status": "injured",
          "current": { "status": "injured", "from": "2026-12-02", "until": null, "updated_at": "2026-12-02T06:15:00.123456Z" },
          "periods": [ { "status": "injured", "from": "2026-12-02", "until": null, "updated_at": "2026-12-02T06:15:00.123456Z" } ] }
        """)
        let period = try #require(state.current)
        #expect(period.until == nil && state.periods == [period])
        #expect(period.covers("2026-12-02") && period.covers("2027-03-01") && !period.covers("2026-12-01"))
    }

    @Test func normalWithNoPeriodsIsEmpty() throws {
        let state = try decode(StatusState.self, #"{ "status": "normal", "current": null, "periods": [] }"#)
        #expect(state == .empty)
        #expect(state.status.isNormal)
    }

    /// A period that can't be read costs that period, never the list; a missing list is `[]`.
    @Test func aMalformedPeriodIsSkipped() throws {
        let state = try decode(StatusState.self, """
        { "status": "sick", "current": null,
          "periods": [ { "status": "sick", "from": "2026-12-01", "until": null, "updated_at": "2026-12-01T08:00:00Z" },
                       { "status": "sick", "until": null },
                       { "status": "injured", "from": "2026-11-20", "until": "2026-11-22", "updated_at": "2026-11-20T08:00:00Z" } ] }
        """)
        #expect(state.periods.map(\.from) == ["2026-12-01", "2026-11-20"])
        #expect(try decode(StatusState.self, #"{ "status": "normal" }"#) == .empty)
    }

    @Test func periodsCoverBothEndsInclusive() throws {
        let sick = try #require(try Fixture.decode(StatusState.self, "status-state").current)
        #expect(!sick.covers("2026-11-28"))
        #expect(sick.covers("2026-11-29") && sick.covers("2026-12-01") && sick.covers("2026-12-03"))
        #expect(!sick.covers("2026-12-04"))
    }

    // MARK: StatusPut

    @Test func theContractsPutBody() throws {
        let body = try Fixture.decode(StatusPut.self, "status-put")
        #expect(body == StatusPut(status: .sick, from: "2026-11-29", until: "2026-12-03"))
        // The wire body is the contract's, key for key.
        let wire = try #require(try JSONSerialization.jsonObject(with: APIClient.jsonEncoder.encode(body)) as? [String: String])
        let example = try #require(try JSONSerialization.jsonObject(with: Fixture.data("status-put")) as? [String: String])
        #expect(wire == example)
    }

    /// `from` and `until` absent mean today and open: a `nil` is left out of the body, never sent as `null`.
    @Test func absentDatesAreLeftOut() throws {
        let data = try APIClient.jsonEncoder.encode(StatusPut(status: .onBreak))
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object as NSDictionary == ["status": "on_break"] as NSDictionary)
    }

    @Test func theInputIsClosedAndSpelledLikeTheContract() throws {
        #expect(StatusInput.allCases.map(\.rawValue) == ["normal", "sick", "injured", "travelling", "on_break"])
        #expect(StatusInput.onBreak.status == .onBreak && StatusInput.normal.status.isNormal)
        #expect(throws: DecodingError.self) { try decode(StatusPut.self, #"{ "status": "quarantined" }"#) }
    }

    // MARK: DailyScore and TrendSeries

    @Test func aDayWithAStatusHasTheStatus() throws {
        let data = try fixture("daily_score", adding: ["athlete_status": "sick", "sleep_regularity": 64,
                                                       "social_jetlag_min": NSNull(), "strain_target": NSNull()])
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: data)
        #expect(score.athleteStatus == "sick" && score.athleteStatusValue == .sick)
        #expect(score.sleepRegularity == 64 && score.socialJetlagMin == nil)
    }

    @Test func aDayWithoutAStatusStillDecodes() throws {
        let plain = try Fixture.decode(DailyScore.self, "daily_score")
        #expect(plain.athleteStatus == nil && plain.athleteStatusValue == nil)
        #expect(plain.sleepRegularity == nil && plain.socialJetlagMin == nil)
        let normal = try APIClient.jsonDecoder.decode(DailyScore.self, from: fixture(
            "daily_score", adding: ["athlete_status": NSNull(), "sleep_regularity": 83, "social_jetlag_min": 90]))
        #expect(normal.athleteStatus == nil && normal.sleepRegularity == 83 && normal.socialJetlagMin == 90)
        // The rest of the day is the fixture's.
        #expect(normal.readiness == plain.readiness && normal.recovery == plain.recovery && normal.strain == plain.strain)
    }

    /// Open: an unknown value decodes and shows like `on_break`; a wrong type costs only the field.
    @Test func anUnknownOrWrongStatusNeverCostsTheDay() throws {
        let unknown = try APIClient.jsonDecoder.decode(DailyScore.self, from: fixture(
            "daily_score", adding: ["athlete_status": "quarantined"]))
        #expect(unknown.athleteStatus == "quarantined" && unknown.athleteStatusValue?.resolved == .onBreak)
        let wrong = try APIClient.jsonDecoder.decode(DailyScore.self, from: fixture(
            "daily_score", adding: ["athlete_status": 7, "sleep_regularity": "high"]))
        #expect(wrong.athleteStatus == nil && wrong.sleepRegularity == nil && wrong.readiness == 84)
    }

    /// Health data: the day cache (the synthesized encoder) never writes the status, and a cached copy reads back without.
    @Test func theDayCacheNeverKeepsAStatus() throws {
        let score = try APIClient.jsonDecoder.decode(DailyScore.self, from: fixture(
            "daily_score", adding: ["athlete_status": "injured", "sleep_regularity": 70]))
        let object = try #require(try JSONSerialization.jsonObject(with: APIClient.jsonEncoder.encode(score)) as? [String: Any])
        #expect(object["athlete_status"] == nil)
        #expect(object["sleep_regularity"] as? Int == 70)
    }

    @Test func aTrendWithStatusPeriods() throws {
        let periods = try #require(try JSONSerialization.jsonObject(with: Fixture.data("status-state")) as? [String: Any])["periods"]
        let trend = try APIClient.jsonDecoder.decode(TrendSeries.self, from: fixture("trends", adding: ["status_periods": periods as Any]))
        #expect(trend.statusPeriods == (try Fixture.decode(StatusState.self, "status-state")).periods)
        #expect(trend.metric == "hrv" && trend.points.count == 3 && trend.baseline == 52.3)
    }

    /// The contract's own Trend example: `"status_periods": []`, which is not the same as absent.
    @Test func aTrendWithAnEmptyList() throws {
        let trend = try APIClient.jsonDecoder.decode(TrendSeries.self, from: fixture("trends", adding: ["status_periods": []]))
        #expect(trend.statusPeriods == [])
    }

    /// An older server doesn't send it.
    @Test func aTrendWithoutStatusPeriods() throws {
        let trend = try Fixture.decode(TrendSeries.self, "trends")
        #expect(trend.statusPeriods == nil)
        #expect(trend.points.count == 3 && trend.avg == 51.7)
    }

    @Test func aMalformedTrendListCostsOnlyTheMarks() throws {
        let broken = try APIClient.jsonDecoder.decode(TrendSeries.self, from: fixture("trends", adding: ["status_periods": "sick"]))
        #expect(broken.statusPeriods == nil && broken.points.count == 3)
        let partial = try APIClient.jsonDecoder.decode(TrendSeries.self, from: fixture(
            "trends", adding: ["status_periods": [["status": "sick"],
                                                  ["status": "sick", "from": "2026-10-13", "until": NSNull(),
                                                   "updated_at": "2026-10-13T07:00:00Z"]]]))
        #expect(partial.statusPeriods?.map(\.from) == ["2026-10-13"])
    }

    /// Design note K2: the trend cache keeps the marks (Insights paints from it); `nil` writes no key and reads back `nil`.
    @Test func aTrendWritesStatusPeriodsBack() throws {
        var trend = try Fixture.decode(TrendSeries.self, "trends")
        let periods = try Fixture.decode(StatusState.self, "status-state").periods
        try #require(!periods.isEmpty)
        trend.statusPeriods = periods
        let encoded = try APIClient.jsonEncoder.encode(trend)
        let object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        #expect((object["status_periods"] as? [Any])?.count == periods.count)
        #expect(try APIClient.jsonDecoder.decode(TrendSeries.self, from: encoded) == trend)

        trend.statusPeriods = nil
        let bare = try APIClient.jsonEncoder.encode(trend)
        let without = try #require(try JSONSerialization.jsonObject(with: bare) as? [String: Any])
        #expect(without["status_periods"] == nil)
        #expect(try APIClient.jsonDecoder.decode(TrendSeries.self, from: bare).statusPeriods == nil)
    }
}
