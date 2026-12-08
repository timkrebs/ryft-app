import Foundation
import Testing
@testable import Ryft

@Suite("Hydration wire contract")
struct HydrationDecodingTests {
    private let tagID = UUID(uuidString: "0b4a1f48-07a1-464f-a274-8ce9b4dcdc3a")!
    private let logID = UUID(uuidString: "c42f2a67-434b-44ed-9499-80b9df95036b")!
    private let sampleID = UUID(uuidString: "50367bf8-7e53-4183-80c4-dc8ba7c13f43")!

    @Test(arguments: [("hydration_tag", 1, "2026-12-07T08:30:00Z"),
                      ("hydration_tag_restored", 3, "2026-12-07T12:45:00Z")])
    func liveTag(_ fixture: String, _ revision: Int, _ timestamp: String) throws {
        let tag = try Fixture.decode(HydrationTag.self, fixture)
        let date = try #require(ISO8601DateFormatter().date(from: timestamp))
        #expect(tag == HydrationTag(tagId: tagID, revision: revision, deletedAt: nil, name: "Bottle",
                                   volumeMl: 500, drinkType: "water", defaultMode: .askHalf, caffeineMg: nil,
                                   createdAt: date, updatedAt: date))
    }

    @Test func tagList() throws {
        #expect(try Fixture.decode(HydrationTagList.self, "hydration_tag_list").tags.isEmpty)
    }

    @Test(arguments: [("hydration_tag_input", 0), ("hydration_tag_restore_input", 2)])
    func tagInput(_ fixture: String, _ revision: Int) throws {
        let input = try Fixture.decode(HydrationTagInput.self, fixture)
        #expect(input == HydrationTagInput(revision: revision, name: "Bottle", volumeMl: 500,
                                          drinkType: "water", defaultMode: .askHalf, caffeineMg: nil))
    }

    @Test func logInput() throws {
        let input = try Fixture.decode(HydrationLogInput.self, "hydration_log_input")
        #expect(input == HydrationLogInput(clientLogId: logID, tagId: tagID, volumeMl: 500, drinkType: "water",
                                          caffeineMg: nil, loggedAt: "2026-12-07T10:15:00+01:00",
                                          timezone: "Europe/Berlin", source: .nfc))
    }

    @Test func logPreservesTheDeviceOffset() throws {
        let log = try Fixture.decode(HydrationLog.self, "hydration_log")
        let date = try #require(ISO8601DateFormatter().date(from: "2026-12-07T09:15:01Z"))
        #expect(log == HydrationLog(clientLogId: logID, revision: 1, deletedAt: nil, tagId: tagID, volumeMl: 500,
                                   drinkType: "water", caffeineMg: nil, effectiveHydrationMl: 500,
                                   factorVersion: "1.0.0", loggedAt: "2026-12-07T10:15:00+01:00",
                                   timezone: "Europe/Berlin", localDate: "2026-12-07", source: .nfc,
                                   healthkitSampleUuid: nil, createdAt: date, updatedAt: date))
    }

    @Test func unknownDrinkTypeStaysOnTheWireAndUsesTheGenericName() throws {
        let fixture = try #require(String(data: Fixture.data("hydration_log"), encoding: .utf8))
        let future = Data(fixture.replacingOccurrences(of: #""water""#, with: #""future_drink""#).utf8)
        let log = try APIClient.jsonDecoder.decode(HydrationLog.self, from: future)
        let drinkType = try #require(log.drinkType)
        #expect(drinkType == "future_drink")
        #expect(HydrationDrinkType.displayName(for: drinkType) == String(localized: "Drink"))
    }

    @Test func patchMatchesTheContractExample() throws {
        let patch = HydrationLogPatch(revision: 1, volumeMl: 250, caffeineMg: .some(nil), healthkitSampleUuid: sampleID)
        var actual = try object(APIClient.jsonEncoder.encode(patch))
        let sample = try #require(actual["healthkit_sample_uuid"] as? String)
        actual["healthkit_sample_uuid"] = sample.lowercased()
        let expected = try object(Fixture.data("hydration_log_patch"))
        #expect(actual as NSDictionary == expected as NSDictionary)
    }

    @Test func patchOmitsUnchangedFields() throws {
        let actual = try object(APIClient.jsonEncoder.encode(HydrationLogPatch(revision: 2)))
        #expect(actual as NSDictionary == ["revision": 2] as NSDictionary)
    }

    @Test func patchEncodesNullToClearNullableFields() throws {
        let patch = HydrationLogPatch(revision: 3, caffeineMg: .some(nil), healthkitSampleUuid: .some(nil))
        let actual = try object(APIClient.jsonEncoder.encode(patch))
        let expected: [String: Any] = ["revision": 3, "caffeine_mg": NSNull(), "healthkit_sample_uuid": NSNull()]
        #expect(actual as NSDictionary == expected as NSDictionary)
    }

    @Test func patchEncodesValuesToSetFields() throws {
        let patch = HydrationLogPatch(revision: 4, volumeMl: 450, caffeineMg: 35.5, healthkitSampleUuid: sampleID)
        let actual = try object(APIClient.jsonEncoder.encode(patch))
        let expected: [String: Any] = ["revision": 4, "volume_ml": 450, "caffeine_mg": 35.5,
                                       "healthkit_sample_uuid": sampleID.uuidString]
        #expect(actual as NSDictionary == expected as NSDictionary)
    }

    @Test func changeFeedIncludesBothTombstones() throws {
        let page = try Fixture.decode(HydrationChanges.self, "hydration_changes")
        let formatter = ISO8601DateFormatter()
        let tagDate = try #require(formatter.date(from: "2026-12-07T12:30:00Z"))
        let logDate = try #require(formatter.date(from: "2026-12-07T12:31:00Z"))
        #expect(page.tags == [HydrationTag(tagId: tagID, revision: 2, deletedAt: tagDate, name: nil,
                                          volumeMl: nil, drinkType: nil, defaultMode: nil, caffeineMg: nil,
                                          createdAt: nil, updatedAt: nil)])
        #expect(page.logs == [HydrationLog(clientLogId: logID, revision: 2, deletedAt: logDate, tagId: nil,
                                          volumeMl: nil, drinkType: nil, caffeineMg: nil, effectiveHydrationMl: nil,
                                          factorVersion: nil, loggedAt: nil, timezone: nil, localDate: nil, source: nil,
                                          healthkitSampleUuid: nil, createdAt: nil, updatedAt: nil)])
        #expect(page.nextCursor == "AgAAAAAAAEAAgAAAAAAAAAEAAAAAAAAABw")
        #expect(!page.hasMore)
    }

    @Test func day() throws {
        let day = try Fixture.decode(HydrationDay.self, "hydration_day")
        let goal = HydrationGoal(goalMl: 2950, baseMl: 2310, sweatMl: 640, bodyMassKg: 70, fallback: false,
                                 sweatSource: "n2r", formulaVersion: "1.0.0")
        #expect(day == HydrationDay(localDate: "2026-12-07", totalMl: 500, volumeMl: 500, logCount: 1,
                                   caffeineMg: 0, goal: goal))
    }

    @Test func summary() throws {
        let days = try Fixture.decode([HydrationDay].self, "hydration_summary")
        let goal = HydrationGoal(goalMl: 2500, baseMl: 2500, sweatMl: 0, bodyMassKg: nil, fallback: true,
                                 sweatSource: "none", formulaVersion: "1.0.0")
        #expect(days == [HydrationDay(localDate: "2026-12-06", totalMl: 0, volumeMl: 0, logCount: 0,
                                     caffeineMg: 0, goal: goal)])
    }

    @Test func fallbackGoalIncludesSweat() throws {
        let goal = try Fixture.decode(HydrationGoal.self, "hydration_goal")
        #expect(goal == HydrationGoal(goalMl: 2900, baseMl: 2500, sweatMl: 400, bodyMassKg: nil, fallback: true,
                                     sweatSource: "n2r", formulaVersion: "1.0.0"))
    }

    @Test func exportPage() throws {
        let page = try Fixture.decode(HydrationExportPage.self, "hydration_export_page")
        #expect(page.tags == [])
        #expect(page.logs.isEmpty)
        #expect(page.nextAfter == nil)
    }

    @Test(arguments: [
        ("hydration_error_tag_deleted", APIErrorCode.hydrationTagDeleted as APIErrorCode?, "417"),
        ("hydration_error_revision_conflict", .revisionConflict, "418"),
        ("hydration_error_419", nil, "419"),
        ("hydration_error_420", nil, "420"),
        ("hydration_error_tag_limit", .hydrationTagLimit, "421"),
        ("hydration_error_sync_reset", .hydrationSyncReset, "422"),
    ])
    func errorExamples(_ fixture: String, _ code: APIErrorCode?, _ idSuffix: String) throws {
        let error = try Fixture.decode(APIErrorBody.self, fixture)
        #expect(error.error == "human-readable message")
        #expect(error.code == code)
        #expect(error.rawCode == code?.rawValue)
        #expect(error.requestId == "00000000-0000-7000-8000-000000000\(idSuffix)")
        #expect(error.code?.isGate != true)
    }

    @Test func logConflictCode() throws {
        let body = Data(#"{"error":"human-readable message","code":"hydration_conflict"}"#.utf8)
        let error = try APIClient.jsonDecoder.decode(APIErrorBody.self, from: body)
        #expect(error.code == .hydrationConflict)
        #expect(error.code?.isGate == false)
    }

    private func object(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}
