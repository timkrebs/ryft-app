import Foundation
import Testing
@testable import Ryft

@MainActor
struct GarminDeliveryTests {
    // Connection from API.md, D468 step 3b. The enclosing examples omit the provider catalogue.
    private let fixture = """
    { "provider": "garmin", "status": "connected", "connected_at": "2026-12-20T07:10:00Z",
      "last_data_at": "2026-12-26T05:02:11Z", "provides": ["hrv", "sleep"], "history": "none",
      "provider_user_id": "a1b2c3d4e5f6", "permissions": ["read_sleep", "read_hrv"],
      "deliveries": { "state": "known",
        "kinds": [ { "kind": "hrv", "state": "applied", "at": "2026-12-26T05:02:09Z" },
                   { "kind": "sleep", "state": "applied", "at": "2026-12-26T05:02:11Z" } ],
        "last_applied_at": "2026-12-26T05:02:14Z" } }
    """

    private func read(_ raw: String) throws -> DirectConnection {
        try APIClient.jsonDecoder.decode(DirectConnection.self, from: Data(raw.utf8))
    }

    private func notes(_ link: DirectConnection) throws -> [String] {
        let info = try #require(link.deliveries)
        return DirectionLiveDirectConnection.deliveryNotes(info, connection: link, locale: Locale(identifier: "en"),
                                                           now: (link.lastDataAt ?? link.connectedAt).addingTimeInterval(3600))
    }

    @Test func onlyOfferedKindsAreShown() throws {
        let kinds = ["steps", "hr", "workout", "resp", "spo2", "energy", "unpublished"]
        #expect(DirectionLiveWearDirect.readings(kinds) == [.steps, .heartRate, .workouts, .respiration, .oxygen, .energy])
        var row = try read(fixture)
        row.deliveries = .init(state: "known", kinds: [.init(kind: "steps", state: .processing, at: row.connectedAt)], lastAppliedAt: nil)
        #expect(try notes(row).isEmpty)
        let offered = DirectConnection(provider: row.provider, status: row.status, connectedAt: row.connectedAt,
                                       lastDataAt: row.lastDataAt, provides: kinds, history: row.history, deliveries: row.deliveries)
        #expect(try notes(offered).first?.hasPrefix("Steps") == true)
    }

    @Test func receiptAndApplicationAreSeparate() throws {
        let row = try read(fixture)
        let report = try #require(row.deliveries)
        #expect(report.kinds.map(\.kind) == ["hrv", "sleep"])
        #expect(report.kinds.map(\.state) == [.applied, .applied])
        #expect(report.kinds.last?.at == row.lastDataAt)
        #expect(report.lastAppliedAt?.timeIntervalSince(report.kinds[0].at) == 5)
        let lines = try notes(row)
        #expect(lines.count == 3 && lines[2].hasPrefix("Last successfully processed"))
    }

    @Test func processedHRVDoesNotClaimScoreAttribution() throws {
        let row = try read("""
        { "provider": "garmin", "status": "connected", "connected_at": "2026-12-20T07:10:00Z",
          "last_data_at": "2026-12-26T05:02:09Z", "provides": ["hrv"], "history": "none",
          "deliveries": { "state": "known",
            "kinds": [ { "kind": "hrv", "state": "applied", "at": "2026-12-26T05:02:09Z" } ],
            "last_applied_at": "2026-12-26T05:02:14Z" } }
        """)
        let info = try #require(row.deliveries)
        for language in ["en", "de"] {
            let lines = DirectionLiveDirectConnection.deliveryNotes(info, connection: row, locale: Locale(identifier: language))
            try #require(lines.count == 2)
            #expect(lines[0].contains(language == "de" ? "Verarbeitet. Empfangen" : "Processed. Received"))
            #expect(lines[1].hasPrefix(language == "de" ? "Zuletzt erfolgreich verarbeitet" : "Last successfully processed"))
            let text = lines.joined().lowercased()
            #expect(!text.contains("scor") && !text.contains("auswertung"))
        }
    }

    @Test(arguments: ["en_US", "de_US"])
    func olderSuccessAndNewerReceiptsKeepTheirOwnTimes(language: String) throws {
        let locale = Locale(identifier: language)
        let connection = try read(fixture)
        let first = try #require(connection.lastDataAt)
        let later = first.addingTimeInterval(14 * 3600)
        let morning = DirectionDetailFormat.sourceStamp(first, locale: locale)
        let evening = DirectionDetailFormat.sourceStamp(later, locale: locale)
        try #require(morning != evening)
        for state in [DeliveryState.pending, .processing, .failed, .held] {
            let info = ConnectionDeliveries(state: "known", kinds: [.init(kind: "hrv", state: state, at: later),
                                                                   .init(kind: "sleep", state: .applied, at: first)], lastAppliedAt: first)
            let lines = DirectionLiveDirectConnection.deliveryNotes(info, connection: connection, locale: locale, now: later)
            try #require(lines.count == 3)
            #expect(lines[0].contains(evening) && !lines[0].contains(morning))
            #expect(lines[1].contains(morning) && !lines[1].contains(evening))
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = locale
            formatter.unitsStyle = .abbreviated
            #expect(lines[2].contains(formatter.localizedString(for: first, relativeTo: later)))
        }
    }

    @Test func unknownKindsAndStates() throws {
        let row = try read(fixture.replacingOccurrences(of: "applied\"", with: "queued\"")
            .replacingOccurrences(of: "\"kind\": \"sleep\"", with: "\"kind\": \"future\""))
        #expect(row.deliveries?.kinds.first?.state == .pending)
        let lines = try notes(row)
        #expect(lines.count == 2 && lines[0].contains("Processing"))
        let receipt = try #require(row.deliveries?.kinds.first?.at)
        #expect(lines[0].contains(DirectionDetailFormat.sourceStamp(receipt, locale: Locale(identifier: "en"))))
    }

    @Test func failedAfterEarlierSuccessAndHeld() throws {
        let failed = try read(fixture.replacingOccurrences(of: "\"applied\"", with: "\"failed\""))
        let lines = try notes(failed)
        #expect(lines[0].contains("couldn’t") && lines.last?.contains("Last successfully processed") == true)
        let held = try read(fixture.replacingOccurrences(of: "\"applied\"", with: "\"held\"")
            .replacingOccurrences(of: "\"2026-12-26T05:02:14Z\"", with: "null"))
        #expect(try notes(held).last == "Not used for your scores yet.")
    }

    @Test func emptyUnknownAndRevokedAreDistinct() throws {
        var link = try read(fixture.replacingOccurrences(of: "\"2026-12-26T05:02:11Z\", \"provides\"", with: "null, \"provides\""))
        link.deliveries = .init(state: "known", kinds: [], lastAppliedAt: nil)
        #expect(try notes(link) == ["Nothing received yet."])
        link.deliveries = .init(state: "future", kinds: [], lastAppliedAt: nil)
        #expect(try notes(link).isEmpty)
        let revoked = try read(fixture.replacingOccurrences(of: "\"connected\"", with: "\"revoked\""))
        #expect(try notes(revoked).isEmpty)
    }

    @Test func onlySameGrantCanKeepKnownReport() throws {
        func list(_ row: DirectConnection) -> DirectConnectionsResponse {
            DirectConnectionsResponse(connections: [row], available: [], providers: [])
        }
        let old = list(try read(fixture))
        var row = try read(fixture)
        row.deliveries = .init(state: "unknown", kinds: [], lastAppliedAt: nil)
        #expect(try notes(row).isEmpty)
        #expect(list(row).preservingDeliveries(from: old).connections.first?.deliveries?.kinds.count == 2)
        #expect(list(row).preservingDeliveries(from: nil).connections.first?.deliveries?.kinds.isEmpty == true)
        var newLink = try read(fixture.replacingOccurrences(of: "12-20", with: "12-21"))
        newLink.deliveries = row.deliveries
        #expect(list(newLink).preservingDeliveries(from: old).connections.first?.deliveries?.kinds.isEmpty == true)
        row.deliveries = .init(state: "known", kinds: [], lastAppliedAt: nil)
        #expect(list(row).preservingDeliveries(from: old).connections.first?.deliveries?.kinds.isEmpty == true)
        row.deliveries = nil
        #expect(list(row).preservingDeliveries(from: old).connections.first?.deliveries == nil)
    }
}
