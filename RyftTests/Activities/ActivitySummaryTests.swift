import Foundation
import SwiftData
import Testing
@testable import Ryft

/// Offline only. Exercise the P1 examples with the production store and shared encoder.
@MainActor
struct ActivitySummaryTests {
    private typealias Object = [String: Any]
    private typealias Request = ActivitySummaryRequest

    private func padel() throws -> (row: LocalActivity, request: Object, response: Object) {
        let json = try Fixture.data("a03_padel_manual_retry")
        let file = try #require(JSONSerialization.jsonObject(with: json) as? Object)
        let step = try #require((file["steps"] as? [Object])?.first)
        let body = try #require(step["body"] as? Object)
        let expected = try #require(step["expect"] as? Object)
        let response = try #require(expected["body"] as? Object)
        let activity = try APIClient.jsonDecoder.decode(ActivityContract.Activity.self, from: JSONSerialization.data(withJSONObject: response))
        let row = LocalActivity(id: activity.id, account: "test", sport: .padel, origin: .manual,
                                start: try #require(activity.start), end: activity.end, movingSec: 2700,
                                perceivedEffort: 6, notes: "Doppel", localRevision: 3, createdAt: try #require(activity.clientCreatedAt))
        row.timezone = activity.timezone
        row.inputRaw = "manual"
        row.pausesData = Data("[]".utf8)
        row.createdWithUploadSupport = true
        return (row, body, response)
    }

    private func prepare(_ store: ActivityStore, _ id: UUID) throws -> Request {
        try #require(store.prepareSummary(id, owner: "test", permits: { _ in true }))
    }

    @Test func lostCreateAndLaterEditSurviveRelaunchWithTheExactFirstBody() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Train.store")
        let clock = TestClock(now: try #require(DateParsing.rfc3339("2026-12-29T09:00:00Z")))
        let first: Request
        let response: Data
        do {
            let (row, expected, answer) = try padel()
            let disk = TrainStore(url: url)
            try #require(disk.isDurable)
            disk.context.insert(row)
            try disk.context.save()
            let store = ActivityStore(store: disk, clock: clock, account: { "test" })
            first = try prepare(store, row.id)
            let bytes = try #require(first.body)
            let json = try #require(JSONSerialization.jsonObject(with: bytes) as? NSDictionary)
            #expect(json.isEqual(to: expected) && json.count == 16)
            #expect(first.method == "PUT" && first.path == "/v1/activities/00000000-0000-4000-8000-000000000301")
            #expect(Mirror(reflecting: first).children.isEmpty)
            response = try JSONSerialization.data(withJSONObject: answer)
            let draft = ActivityDraft(sport: .padel, start: row.start, end: try #require(row.end), notes: "Later")
            try #require(store.update(row.id, draft) != nil)
        }
        let disk = TrainStore(url: url)
        try #require(disk.isDurable)
        let store = ActivityStore(store: disk, clock: clock, account: { "test" })
        #expect(store.prepareSummary(first.id, owner: "other", permits: { _ in true }) == nil)
        #expect(store.prepareSummary(first.id, owner: "test", permits: { _ in false }) == nil)
        let replay = try prepare(store, first.id)
        #expect(first.body == replay.body && replay.localRevision == 3 && replay.baseRevision == 0)
        guard case .ignored = store.applySummary(first, status: 201, data: response) else { Issue.record("Stale reply accepted"); return }
        guard case .confirmed(1) = store.applySummary(replay, status: 200, data: response) else { Issue.record("Retry failed"); return }
        let saved = try #require(store.snapshot(id: first.id))
        #expect(saved.localRevision == 4 && saved.confirmedRevision == 3 && saved.baseRevision == 1 && saved.notes == "Later")
        let next = try prepare(store, first.id)
        #expect(next.baseRevision == 1 && next.body != first.body && next.localRevision == 4)
    }

    @Test func invalidAnswersNeverAcknowledgeAWrite() throws {
        let (row, _, answer) = try padel()
        let disk = TrainStore(inMemory: true)
        disk.context.insert(row)
        let clock = TestClock(now: row.createdAt)
        let store = ActivityStore(store: disk, clock: clock, account: { "test" })
        let request = try prepare(store, row.id)
        for key in ["id", "note", "revision", "timezone", "client_created_at", "active_sec", "pauses", "scoring"] {
            var changed = answer
            changed[key] = NSNull()
            let data = try JSONSerialization.data(withJSONObject: changed)
            guard case .reconcile = store.applySummary(request, status: 200, data: data) else { Issue.record("Bad acknowledgement"); return }
        }
        var incomplete = answer
        incomplete.removeValue(forKey: "variant")
        let missing = try JSONSerialization.data(withJSONObject: incomplete)
        guard case .reconcile = store.applySummary(request, status: 201, data: missing) else { Issue.record("Incomplete reply"); return }
        guard case .reconcile = store.applySummary(request, status: 201, data: Data()) else { Issue.record("Empty success"); return }
        store.accountChanged()
        let success = try JSONSerialization.data(withJSONObject: answer)
        guard case .ignored = store.applySummary(request, status: 201, data: success) else { Issue.record("Old session"); return }
        #expect(row.confirmedRevision == 0 && row.serverRevision == nil && row.summaryBody == request.body)
    }

    @Test func conflictRequiresAnExplicitChoiceAndNeverOverwritesAnEdit() throws {
        let (row, _, answer) = try padel()
        let disk = TrainStore(inMemory: true)
        disk.context.insert(row)
        let store = ActivityStore(store: disk, clock: TestClock(now: row.createdAt), account: { "test" })
        let request = try prepare(store, row.id)
        let data = try JSONSerialization.data(withJSONObject: ["code": "activity_conflict", "error": "conflict", "current": answer] as Object)
        guard case .conflict(let copy?) = store.applySummary(request, status: 409, data: data) else { Issue.record("Missing conflict"); return }
        #expect(store.prepareSummary(row.id, owner: "test", permits: { _ in true }) == nil)
        #expect(!store.keepLocalSummary(copy, owner: "other", localRevision: 3))
        #expect(!store.keepLocalSummary(copy, owner: "test", localRevision: 2))
        try #require(store.keepLocalSummary(copy, owner: "test", localRevision: 3))
        let next = try prepare(store, row.id)
        #expect(next.baseRevision == 1 && row.confirmedRevision == 0)
        let missing = Data(#"{"error":"conflict","code":"activity_conflict","current":null}"#.utf8)
        guard case .conflict(nil) = store.applySummary(next, status: 409, data: missing) else { Issue.record("Expected read"); return }
        #expect(store.prepareSummary(row.id, owner: "test", permits: { _ in true }) == nil)
    }

    @Test func deleteWhileCreatingErasesTheBodyAndWaitsForAnActualRevision() throws {
        let (row, _, answer) = try padel()
        let disk = TrainStore(inMemory: true)
        disk.context.insert(row)
        let store = ActivityStore(store: disk, clock: TestClock(now: row.createdAt), account: { "test" })
        let id = row.id
        let request = try prepare(store, id)
        try #require(store.tombstone(id))
        #expect(row.summaryBody == nil && row.notes.isEmpty)
        #expect(store.prepareSummary(id, owner: "test", permits: { _ in true }) == nil)
        let data = try JSONSerialization.data(withJSONObject: answer)
        guard case .confirmed(1) = store.applySummary(request, status: 201, data: data) else { Issue.record("Lost revision"); return }
        let deletion = try #require(store.prepareSummary(id, owner: "test", permits: { _ in false }))
        #expect(deletion.method == "DELETE" && deletion.body == nil && deletion.path.hasSuffix("?revision=1"))
        guard case .unavailable = store.applySummary(deletion, status: 404, data: Data()) else { Issue.record("404 erased row"); return }
        #expect(store.snapshot(id: id)?.isTombstone == true)
        #expect(store.prepareSummary(id, owner: "test", permits: { _ in true }) == nil)
        let next = ActivityStore(store: disk, clock: TestClock(), account: { "test" })
        let retry = try prepare(next, id)
        guard case .removed = next.applySummary(retry, status: 204, data: Data()) else { Issue.record("Delete failed"); return }
        #expect(next.snapshot(id: id) == nil)
    }

    @Test(arguments: ["consent_required", "activity_predates_consent"])
    func consentRefusalsAreNeverAutomaticallyRetried(code: String) throws {
        let h = UploadHarness()
        let id = try #require(h.save())
        let owner = try #require(h.account)
        let request = try #require(h.store.prepareSummary(id, owner: owner, permits: { _ in true }))
        let error = try JSONSerialization.data(withJSONObject: ["error": "held", "code": code])
        let status = code == "consent_required" ? 403 : 409
        guard case .localOnly = h.store.applySummary(request, status: status, data: error) else { Issue.record("Not held"); return }
        try #require(h.store.update(id, h.draft(notes: "Later")) != nil)
        #expect(h.store.snapshot(id: id)?.localOnly == true)
        #expect(h.store.prepareSummary(id, owner: owner, freshConfig: true, permits: { _ in true }) == nil)
    }

    @Test func transientAndFlagFailuresReuseBytesButInvalidInputRequiresEditing() async throws {
        let h = UploadHarness()
        let id = try #require(h.save())
        let owner = try #require(h.account)
        func next(fresh: Bool = false) -> Request? {
            h.store.prepareSummary(id, owner: owner, freshConfig: fresh, permits: { _ in true })
        }
        let first = try #require(next())
        for status in [429, 500, 503] {
            let retry = try #require(next())
            #expect(retry.body == first.body)
            guard case .retry = h.store.applySummary(retry, status: status, data: Data()) else { Issue.record("Not queued"); return }
        }
        let retry = try #require(next())
        let disabled = Data(#"{"error":"paused","code":"activities_not_enabled"}"#.utf8)
        guard case .refreshConfig = h.store.applySummary(retry, status: 403, data: disabled) else { Issue.record("No refresh"); return }
        #expect(next() == nil)
        let fresh = try #require(next(fresh: true))
        #expect(fresh.body == first.body)
        guard case .invalid = h.store.applySummary(fresh, status: 422, data: Data()) else { Issue.record("Not invalid"); return }
        #expect(next(fresh: true) == nil)
        try #require(h.store.update(id, h.draft(notes: "Corrected")) != nil)
        let corrected = try #require(next())
        #expect(corrected.body != first.body)
        await h.uploader.flush()
        #expect(h.puts() == 0)
        let gone = Data(#"{"error":"gone","code":"activity_deleted","deleted_at":"2026-12-29T00:00:00Z"}"#.utf8)
        guard case .removed = h.store.applySummary(corrected, status: 410, data: gone) else { Issue.record("Revived"); return }
        #expect(h.store.snapshot(id: id) == nil)
    }

    @Test func fractionalPauseBoundariesAndPartialGPSHaveConsistentWholeSeconds() throws {
        let start = TestClock().now().addingTimeInterval(0.75)
        let end = start.addingTimeInterval(400)
        let row = LocalActivity(account: "owner", sport: .walking, origin: .recorded, start: start, end: end,
                                movingSec: 340, distanceM: 320, ascentM: 20, perceivedEffort: nil,
                                localRevision: 7, createdAt: end)
        row.inputRaw = "gps"
        row.partialGPS = true
        row.timezone = "Europe/Berlin"
        row.rpe = 6.5
        let pauses = (0..<100).map { DateInterval(start: start.addingTimeInterval(Double($0 * 3 + 1)), duration: 0.6) }
        row.pausesData = try JSONEncoder().encode(pauses)
        let put = try #require(row.snapshot.summary(base: 4, now: end))
        let encoded = try APIClient.jsonEncoder.encode(put)
        let body = try #require(JSONSerialization.jsonObject(with: encoded) as? Object)
        #expect(body.count == 16 && body["id"] == nil && body["ascent_m"] == nil && body["route"] == nil)
        #expect(put.input == .gps && put.distanceSource == .gpsPartial && put.rpe == 6.5)
        let rounded = try #require(put.pauses)
        #expect(rounded.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) } == 60)
        #expect(put.activeSec == 340 && put.baseRevision == 4 && put.invalidField(now: end) == nil)
        #expect(row.pauses?.count == 100 && row.movingSec == 340)
        row.distanceM = nil
        #expect(row.snapshot.summary(base: 4, now: end)?.distanceSource == nil)
        row.pausesData = nil
        let unknown = try #require(row.snapshot.summary(base: 4, now: end))
        #expect(unknown.pauses == nil && unknown.activeSec == 340)
        row.timezone = nil
        #expect(row.snapshot.summary(base: 4, now: end) == nil)
    }

    @Test func legacyOrCorruptRowsCannotCreateANewWrite() throws {
        let (row, _, _) = try padel()
        let disk = TrainStore(inMemory: true)
        disk.context.insert(row)
        let store = ActivityStore(store: disk, clock: TestClock(now: row.createdAt), account: { "test" })
        func next() -> Request? { store.prepareSummary(row.id, owner: "test", permits: { _ in true }) }
        row.createdWithUploadSupport = nil
        #expect(next() == nil)
        row.createdWithUploadSupport = true
        row.sentAt = row.createdAt
        #expect(next() == nil)
        row.sentAt = nil
        row.pausesData = Data([0xFF])
        #expect(next() == nil)
        row.pausesData = Data("[]".utf8)
        row.summaryRevision = 1
        row.summaryBody = Data("{}".utf8)
        #expect(next() == nil)
    }
}
