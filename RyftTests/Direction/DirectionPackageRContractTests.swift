import Foundation
import Testing
@testable import Ryft

struct DirectionPackageRContractTests {
    private let userFields = """
    "id":"6F1C2B8E-1D3A-4E55-9C61-2B0F7E4A9D10","name":"Alex","tz":"UTC","max_hr":190,"sleep_base_min":460
    """

    @Test func goalDetailExamplesAndCachePreserveCapability() throws {
        let response = """
        {\(userFields),"goal":"strength","goal_detail":"strength","focus_metrics":["hrv","sleep"],
        "sex":"female","weight_kg":64.5,"weight_source":"manual","weight_measured_at":"2026-11-27T08:15:03Z"}
        """
        let patched = try decode(User.self, response)
        #expect(patched.goal == .strength && patched.goalDetail == "strength" && patched.focusMetrics == ["hrv", "sleep"])
        #expect(patched.sex == .female && patched.weightKg == 64.5 && patched.weightSource == .manual)
        let fetched = try decode(User.self, """
        {\(userFields),"goal":"performance","goal_detail":"event","focus_metrics":["hrv","rhr","sleep"]}
        """)
        #expect(fetched.goal == .performance && fetched.goalDetail == "event")
        #expect(fetched.focusMetrics == ["hrv", "rhr", "sleep"])
        let unset = try decode(User.self, "{\(userFields),\"goal_detail\":null,\"focus_metrics\":[]}")
        let legacy = try decode(User.self, "{\(userFields),\"goal\":\"endurance\"}")
        #expect(unset.servesGoalDetail && unset.goalDetail == nil && unset.focusMetrics == [])
        #expect(!legacy.servesGoalDetail && legacy.goalDetail == nil && legacy.focusMetrics == nil)
        for user in [patched, fetched, unset, legacy] {
            #expect(WireCoding.decode(User.self, WireCoding.encode(user)) == user)
        }
    }

    @Test func goalDetailPatchDistinguishesValueNullAndOmission() throws {
        let set = try decode(UserPatch.self, #"{"goal_detail":"event"}"#)
        let clear = try decode(UserPatch.self, #"{"goal_detail":null}"#)
        let omit = try decode(UserPatch.self, #"{"goal":"endurance"}"#)
        #expect(set.goalDetail == .some("event") && set.goal == nil && !set.isEmpty)
        #expect(clear.goalDetail == .some(nil) && clear.goal == nil && !clear.isEmpty)
        #expect(omit.goalDetail == nil && omit.goal == .some(.endurance))
        #expect(try Self.body(set) == #"{"goal_detail":"event"}"#)
        #expect(try Self.body(clear) == #"{"goal_detail":null}"#)
        #expect(try Self.body(omit) == #"{"goal":"endurance"}"#)
    }

    @Test func dayDriversDistinguishAbsentAndEmptyAndSurviveTheCache() throws {
        let detail = try decode(DayDetail.self, """
        {
          "score": {
            "day": "2026-12-16",
            "drivers": [
              { "metric": "hrv", "value": 68, "unit": "ms", "usual": { "low": 52, "high": 71, "days": 27 }, "position": "within" },
              { "metric": "rhr", "value": 53, "unit": "bpm", "usual": { "low": 50, "high": 55, "days": 29 }, "position": "within" },
              { "metric": "sleep_performance", "value": 91, "unit": "percent", "usual": { "low": 78, "high": 92, "days": 28 }, "position": "within" },
              { "metric": "strain_previous_day", "value": 13.4, "unit": "strain", "usual": { "low": 8.1, "high": 14.0, "days": 30 }, "position": "within" },
              { "metric": "resp_rate", "value": 14.2, "unit": "per_min", "usual": null, "position": null }
            ]
          },
          "sleep": null, "strain": null, "workouts": []
        }
        """)
        let drivers = try #require(detail.score.drivers)
        #expect(drivers.map(\.metric) == ["hrv", "rhr", "sleep_performance", "strain_previous_day", "resp_rate"])
        #expect(drivers.map(\.unit) == ["ms", "bpm", "percent", "strain", "per_min"])
        #expect(drivers.map(\.value) == [68, 53, 91, 13.4, 14.2])
        #expect(drivers.first?.usual == DriverUsual(low: 52, high: 71, days: 27))
        #expect(drivers.map(\.position) == [.within, .within, .within, .within, nil])
        #expect(drivers.last?.usual == nil)
        let absent = try decode(DailyScore.self, #"{"day":"2026-12-16"}"#)
        let empty = try decode(DailyScore.self, #"{"day":"2026-12-16","drivers":[]}"#)
        #expect(absent.drivers == nil && empty.drivers == [])
        #expect(WireCoding.decode(DayDetail.self, WireCoding.encode(detail))?.score.drivers == drivers)
        #expect(WireCoding.decode(DailyScore.self, WireCoding.encode(absent))?.drivers == nil)
        #expect(WireCoding.decode(DailyScore.self, WireCoding.encode(empty))?.drivers == [])
    }

    @Test func syncCoverageExamplesAndOlderStatusDecode() throws {
        let fields = """
        "gate":null,"latest":{},
        "today":{"day":"2026-10-21","state":"stale","scored_at":null,"model_version":"2026.10.1"},
        "pending_days":[],"expected_within_sec":30,"resync_requested_at":null,"freshness":"current","scores_pending_since":null
        """
        let missing = try decode(SyncStatus.self, "{\(fields)}")
        let empty = try decode(SyncStatus.self, """
        {\(fields),"last_sync_at":null,"last_sync_device":null,
        "sources":[{"source":"healthkit","last_sync_at":null,"status":"ok","reason":null}],"import_coverage":null}
        """)
        let partial = try decode(SyncStatus.self, """
        {\(fields),"import_coverage":{"from":"2026-09-20","to":"2026-10-21","sleep_nights":22,"workouts":18,"heart_rate_days":28,"complete":false}}
        """)
        let complete = try decode(SyncStatus.self, """
        {\(fields),"last_sync_at":"2026-10-21T06:58:12Z","last_sync_device":"iPhone",
        "sources":[{"source":"healthkit","last_sync_at":"2026-10-21T06:58:12Z","status":"ok","reason":null}],
        "import_coverage":{"from":null,"to":null,"sleep_nights":0,"workouts":0,"heart_rate_days":0,"complete":true}}
        """)
        #expect(empty.importCoverage == nil && missing.importCoverage == nil)
        #expect(partial.importCoverage == ImportCoverage(from: "2026-09-20", to: "2026-10-21", sleepNights: 22,
                                                        workouts: 18, heartRateDays: 28, complete: false))
        #expect(complete.importCoverage == ImportCoverage(from: nil, to: nil, sleepNights: 0, workouts: 0, heartRateDays: 0, complete: true))
        #expect(WireCoding.decode(SyncStatus.self, WireCoding.encode(partial))?.importCoverage == partial.importCoverage)
    }

    static func body(_ patch: UserPatch) throws -> String {
        let data = try #require(WireCoding.encode(patch))
        return try #require(String(bytes: data, encoding: .utf8))
    }

    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try #require(WireCoding.decode(type, Data(json.utf8)))
    }
}
