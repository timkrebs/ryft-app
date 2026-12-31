import Foundation
import Testing
@testable import Ryft

/// Unmodified platform cases from PR #526. Only synthetic requests, never a service call.
struct ActivityContractTests {
    private typealias P1 = ActivityContract
    private typealias Object = [String: Any]
    private static let cases = [
        "a03_padel_manual_retry", "a04_late_healthkit_link", "a05_similar_windows_separate",
        "a06_conflict_delete_other_account", "a07_midnight_dst_move", "a08_old_rows_consent_flags",
        "a09_strength_time_only", "a10_invalid_input_not_retried", "b01_yoga_timer_pause",
        "b03_treadmill_entered_distance", "b04_timer_on_gps_off", "c01_no_fix_no_location",
        "c03_gps_partial_immutable", "neg_invalid_and_conflicts"
    ]

    private func fixture(_ name: String) throws -> Object {
        let data = try Fixture.data(name)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? Object)
        try #require(object["contract"] as? String == "2026-12-31")
        return object
    }

    private func decode<T: Decodable>(_ type: T.Type, _ object: Any) throws -> T {
        try APIClient.jsonDecoder.decode(type, from: JSONSerialization.data(withJSONObject: object))
    }

    @Test(arguments: cases)
    func platformSteps(_ name: String) throws {
        let file = try fixture(name)
        let now = try #require(file["now"] as? String)
        let owner = try #require(file["account"] as? String)
        let steps = try #require(file["steps"] as? [Object])
        try #require(!steps.isEmpty)
        var stored: [String: P1.Activity] = [:]
        for (index, step) in steps.enumerated() {
            let op = try #require(step["op"] as? String)
            let expected = try #require(step["expect"] as? Object)
            let status = try #require(expected["status"] as? Int)
            let id = step["id"] as? String ?? ""
            let key = (step["account"] as? String ?? owner) + "/" + id
            if op == "PUT" {
                let timestamp = try #require(DateParsing.rfc3339(step["now"] as? String ?? now))
                let field = try checkWrite(step["body"], now: timestamp, current: stored[key])
                #expect(field == expected["field"] as? String, "Step \(index)")
                #expect((field != nil) == (status == 422), "Step \(index)")
            } else if op == "DELETE" {
                let query = step["query"] as? [String: String]
                let revision = query?["revision"].flatMap(Int.init) ?? 0
                #expect((revision < 1) == (status == 422))
                if status == 204 { stored[key] = nil }
            }
            if status == 422 || status == 204 {
                #expect(expected["body"] is NSNull)
                continue
            }
            let answer = try #require(expected["body"] as? Object)
            if status >= 400 {
                try checkFailure(status, code: expected["code"] as? String, answer: answer)
            } else if op == "LIST" {
                let page = try decode(P1.ActivityList.self, answer)
                #expect(page.activities.count == 1 && page.nextCursor == nil)
                #expect(page.activities.first?.note == "Doppel")
            } else {
                let row = try decode(P1.Activity.self, answer)
                try #require(row.id == UUID(uuidString: id) && row.revision > 0)
                #expect(row.sport == answer["sport"] as? String && row.input == answer["input"] as? String)
                #expect(row.activeSec == answer["active_sec"] as? Int && row.elapsedSec == answer["elapsed_sec"] as? Int)
                #expect(row.avgPaceSecPerKm == answer["avg_pace_sec_per_km"] as? Double)
                #expect(row.rpe == answer["rpe"] as? Double && row.note == answer["note"] as? String)
                #expect(row.days?.isEmpty == false && row.scoring != nil && row.link != nil)
                if row.distanceSource == "gps_partial" { #expect(row.avgPaceSecPerKm == nil) }
                if let previous = stored[key], op == "PUT", previous.revision == row.revision {
                    #expect(previous == row)
                }
                stored[key] = row
            }
        }
        let final = try #require(file["then"] as? Object)
        _ = try decode([P1.Activity].self, try #require(final["activities"]))
        _ = try decode([P1.Activity].self, try #require(file["given"]))
    }

    /// The closed write body must preserve all keys, including nulls. Never normalize a rejected request into a valid write.
    private func checkWrite(_ value: Any?, now: Date, current: P1.Activity?) throws -> String? {
        guard let object = value as? Object else { return "body" }
        let request: P1.ActivityPut
        do {
            request = try decode(P1.ActivityPut.self, object)
        } catch DecodingError.keyNotFound(let key, _) {
            return try requiredField(key.stringValue)
        } catch DecodingError.valueNotFound(_, let context) {
            return try requiredField(context.codingPath.last?.stringValue)
        } catch DecodingError.dataCorrupted(let context) {
            let field = try #require(context.codingPath.last?.stringValue)
            let fields = ["input": "input", "format": "format", "distanceSource": "distance_source"]
            guard let key = fields[field] else { throw DecodingError.dataCorrupted(context) }
            return key
        }
        let encoded = try APIClient.jsonEncoder.encode(request)
        let sent = try #require(JSONSerialization.jsonObject(with: encoded) as? NSDictionary)
        guard Set(object.keys).isSubset(of: Set(sent.allKeys.compactMap { $0 as? String })) else { return "body" }
        if let field = request.invalidField(now: now, current: current) { return field }
        #expect(sent.isEqual(to: object))
        #expect(sent.count == 16)
        #expect(Mirror(reflecting: request).children.isEmpty)
        return nil
    }

    private func requiredField(_ field: String?) throws -> String {
        let keys = ["baseRevision": "base_revision", "clientCreatedAt": "client_created_at", "clientUpdatedAt": "client_updated_at"]
        return try #require(keys[field ?? ""])
    }

    private func checkFailure(_ status: Int, code: String?, answer: Object) throws {
        let body = try decode(APIErrorBody.self, answer)
        #expect(body.rawCode == code)
        let failure = P1.Failure(status: status, body: body)
        switch code {
        case "activity_conflict":
            #expect(failure == .conflict)
            let conflict = try decode(P1.ActivityConflict.self, answer)
            #expect((conflict.current == nil) == (answer["current"] is NSNull))
        case "activity_deleted":
            #expect(failure == .deleted)
            let gone = try decode(P1.ActivityGone.self, answer)
            #expect(gone.deletedAt == (answer["deleted_at"] as? String).flatMap(DateParsing.rfc3339))
        case "activity_predates_consent": #expect(failure == .predatesConsent)
        case "activities_not_enabled": #expect(failure == .notEnabled)
        case "consent_required": #expect(failure == nil && status == 403)
        case nil: #expect(failure == nil && status == 404)
        default: Issue.record("Unexpected contract error")
        }
    }

    @Test func lostResponsesPreserveIdentityAndEveryRequestField() throws {
        for (name, initial, retry) in [("a03_padel_manual_retry", 0, 1), ("a08_old_rows_consent_flags", 12, 14),
                                       ("neg_invalid_and_conflicts", 55, 58)] {
            let file = try fixture(name)
            let steps = try #require(file["steps"] as? [Object])
            try #require(steps.indices.contains(retry))
            let first = try #require(steps[initial]["body"] as? Object)
            let repeated = try #require(steps[retry]["body"] as? Object)
            let request = try decode(P1.ActivityPut.self, first)
            let encoded = try APIClient.jsonEncoder.encode(request)
            let sent = try #require(JSONSerialization.jsonObject(with: encoded) as? NSDictionary)
            #expect(steps[initial]["id"] as? String == steps[retry]["id"] as? String)
            #expect(sent.isEqual(to: repeated))
        }
    }

    @Test func daySharesAndUnknownValuesSurviveReading() throws {
        let file = try fixture("a07_midnight_dst_move")
        let steps = try #require(file["steps"] as? [Object])
        let expectedShares: [[Int?]] = [[2400, 2400], [1800, 1800], [nil, nil], [1800, 9000]]
        for (index, shares) in expectedShares.enumerated() {
            let expected = try #require(steps[index]["expect"] as? Object)
            var object = try #require(expected["body"] as? Object)
            object["sport"] = "future_sport"
            object["variant"] = "future_variant"
            object["format"] = "future_format"
            object["extra_key"] = true
            let row = try decode(P1.Activity.self, object)
            #expect(row.sport == "future_sport" && row.variant == "future_variant" && row.format == "future_format")
            #expect(row.days?.map(\.activeSec) == shares)
            #expect((row.pauses == nil) == (object["pauses"] is NSNull))
            #expect(Mirror(reflecting: row).children.isEmpty)
        }
    }

    @Test @MainActor func configMatrixUsesExistingSportGates() throws {
        let file = try fixture("cfg_config_examples")
        let configs = try #require(file["configs"] as? [Object])
        try #require(configs.count == 5)
        for config in configs {
            let flags = try #require(config["flags"] as? [String: Bool])
            let expected = try #require(config["expect"] as? [String: [String]])
            let provider = StaticFlags(Dictionary(uniqueKeysWithValues: FeatureFlag.allCases.compactMap { flag in
                flags[flag.rawValue].map { (flag, $0) }
            }))
            // Only evaluate server flags. Local manual entry has its own UI gate to reconcile in A2.
            var capabilities: [String] = []
            if provider.newest(.activitiesManual) { capabilities.append("manual_upload") }
            if provider.newest(.activitiesRecording) { capabilities.append("timer") }
            #expect(capabilities == expected["timer_client"]?.filter { $0 != "manual_local" })
            let gps = Sport.allCases.filter { provider.permitsRecordingGPS($0, account: "test", startingAt: .now) }
            capabilities += gps.map { "gps:" + $0.rawValue }
            #expect(Set(capabilities) == Set(expected["gps_client"] ?? []).subtracting(["manual_local"]))
        }
    }

    @Test func changeFeedKeepsTombstonesAndOpaqueCursors() throws {
        let live = try Fixture.decode(P1.ActivityChanges.self, "activity_changes_live")
        let deleted = try Fixture.decode(P1.ActivityChanges.self, "activity_changes_deleted")
        let reset = try Fixture.decode(APIErrorBody.self, "activity_sync_reset")
        #expect(live.activities.first?.sport == "padel" && !live.hasMore)
        #expect(live.nextCursor == "AQAAAAAAAAABAAAAAAAAAAE")
        #expect(deleted.nextCursor == "AQAAAAAAAAABAAAAAAAAAAQ")
        let row = try #require(deleted.activities.first)
        #expect(row.revision == 3 && row.deletedAt != nil && row.days == nil && row.sport == nil && row.link == nil)
        #expect(P1.Failure(status: 409, body: reset) == .syncReset)
        #expect(P1.Failure(status: 404, body: reset) == nil)
    }
}
