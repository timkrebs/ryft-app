import Foundation
import Testing
@testable import Ryft

@Suite("APIClient: hydration", .serialized)
@MainActor
struct APIClientHydrationTests {
    private let host = "hydration.api.test"
    private let tagID = "0b4a1f48-07a1-464f-a274-8ce9b4dcdc3a"
    private let logID = "c42f2a67-434b-44ed-9499-80b9df95036b"
    private let sampleID = "50367bf8-7e53-4183-80c4-dc8ba7c13f43"

    private func client(status: Int = 200, fixture: String? = nil, sink: APIStatus? = nil) throws -> APIClient {
        let body = try fixture.map(Fixture.data) ?? Data()
        ImportStubProtocol.script([.init(status: status, body: body)], host: host)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ImportStubProtocol.self]
        let defaults = try #require(UserDefaults(suiteName: "ryft.test.hydration.\(UUID().uuidString)"))
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://\(host)"), status: sink ?? APIStatus(), settings: Settings(defaults: defaults))
    }

    private func request(_ method: String, _ path: String, query: String? = nil,
                         body expectedBody: [String: Any]? = nil) throws -> URLComponents {
        let requests = ImportStubProtocol.seen(host: host)
        try #require(requests.count == 1)
        let seen = try #require(requests.first)
        let url = try #require(seen.request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: true))
        #expect(seen.request.httpMethod == method)
        #expect(components.host == host)
        #expect(components.path == "/v1/hydration" + path)
        #expect(components.percentEncodedQuery == query)
        if let expectedBody {
            let actual = try #require(JSONSerialization.jsonObject(with: seen.body) as? NSDictionary)
            #expect(actual == expectedBody as NSDictionary)
            #expect(seen.request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        } else {
            #expect(seen.body.isEmpty)
            #expect(seen.request.value(forHTTPHeaderField: "Content-Type") == nil)
        }
        return components
    }

    @Test(arguments: [nil, "a+b=/&?#%"] as [String?])
    func accountExportIsPrivateAndPassesTheOpaqueCursor(_ cursor: String?) async throws {
        let sink = APIStatus()
        sink.observe([.inviteRequired], enforced: true)
        let api = try client(fixture: "hydration_export_page", sink: sink)
        let page = try await api.hydrationExport(after: cursor) {}
        #expect(page.tags == [] && page.logs.isEmpty && page.nextAfter == nil)
        let request = try #require(ImportStubProtocol.seen(host: host).first?.request)
        let url = try #require(request.url)
        let path = url.path + (url.query.map { "?" + $0 } ?? "")
        #expect(request.httpMethod == "GET" && url.path == "/v1/me/hydration-export")
        #expect(url.query == (cursor == nil ? nil : "after=a%2Bb%3D%2F%26%3F%23%25"))
        #expect(request.value(forHTTPHeaderField: "Authorization") != nil)
        #expect(APIClient.isOpenBehindInviteGate("GET", path))
        #expect(!APIClient.isOpenBehindInviteGate("POST", path))
        #expect(FeatureRoute.required(method: "GET", path: path) == nil)
        #expect(signpostRoute(path) == "{private}")
        #expect(sink.requests.map(\.path) == ["{private}"])
    }

    @Test func accountExportRechecksOwnershipAfterCredentials() async throws {
        let api = try client(fixture: "hydration_export_page")
        await #expect(throws: CancellationError.self) {
            _ = try await api.hydrationExport(after: nil) { throw CancellationError() }
        }
        #expect(ImportStubProtocol.seen(host: host).isEmpty)
    }

    @Test func getTag() async throws {
        let id = try #require(UUID(uuidString: tagID))
        let tag = try await client(fixture: "hydration_tag").hydrationTag(id: id)
        #expect(tag.tagId == id)
        _ = try request("GET", "/tags/\(tagID)")
    }

    @Test func listTags() async throws {
        let list = try await client(fixture: "hydration_tag_list").hydrationTags()
        #expect(list.tags.isEmpty)
        _ = try request("GET", "/tags")
    }

    @Test func putTag() async throws {
        let id = try #require(UUID(uuidString: tagID))
        let input = try Fixture.decode(HydrationTagInput.self, "hydration_tag_input")
        let tag = try await client(status: 201, fixture: "hydration_tag").putHydrationTag(id: id, input: input)
        #expect(tag.revision == 1)
        _ = try request("PUT", "/tags/\(tagID)",
                        body: ["revision": 0, "name": "Bottle", "volume_ml": 500, "drink_type": "water",
                               "default_mode": "ask_half"])
    }

    @Test func restoreTag() async throws {
        let id = try #require(UUID(uuidString: tagID))
        let input = HydrationTagInput(revision: 2, name: "Bottle", volumeMl: 500, drinkType: "coffee",
                                      defaultMode: .instant, caffeineMg: 32.5)
        let tag = try await client(fixture: "hydration_tag_restored").restoreHydrationTag(id: id, input: input)
        #expect(tag.revision == 3)
        _ = try request("POST", "/tags/\(tagID)/restore",
                        body: ["revision": 2, "name": "Bottle", "volume_ml": 500, "drink_type": "coffee",
                               "default_mode": "instant", "caffeine_mg": 32.5])
    }

    @Test func deleteTagWithRevision() async throws {
        let id = try #require(UUID(uuidString: tagID))
        try await client(status: 204).deleteHydrationTag(id: id, revision: 3)
        _ = try request("DELETE", "/tags/\(tagID)", query: "revision=3")
    }

    @Test func createLogPreservesTheDeviceOffset() async throws {
        let input = try Fixture.decode(HydrationLogInput.self, "hydration_log_input")
        let log = try await client(status: 201, fixture: "hydration_log").createHydrationLog(input)
        #expect(log.clientLogId == input.clientLogId)
        _ = try request("POST", "/logs",
                        body: ["client_log_id": logID.uppercased(), "tag_id": tagID.uppercased(), "volume_ml": 500,
                               "drink_type": "water", "logged_at": "2026-12-07T10:15:00+01:00",
                               "timezone": "Europe/Berlin", "source": "nfc"])
    }

    @Test func patchLog() async throws {
        let id = try #require(UUID(uuidString: logID))
        let sample = try #require(UUID(uuidString: sampleID))
        let patch = HydrationLogPatch(revision: 1, volumeMl: 250, caffeineMg: .some(nil), healthkitSampleUuid: sample)
        let log = try await client(fixture: "hydration_log").patchHydrationLog(id: id, patch: patch)
        #expect(log.clientLogId == id)
        _ = try request("PATCH", "/logs/\(logID)",
                        body: ["revision": 1, "volume_ml": 250, "caffeine_mg": NSNull(),
                               "healthkit_sample_uuid": sampleID.uppercased()])
    }

    @Test func deleteLog() async throws {
        let id = try #require(UUID(uuidString: logID))
        try await client(status: 204).deleteHydrationLog(id: id)
        _ = try request("DELETE", "/logs/\(logID)")
    }

    @Test(arguments: [nil as String?, ""])
    func changesLeavesOutAnAbsentOrEmptyCursor(_ cursor: String?) async throws {
        let page = try await client(fixture: "hydration_changes").hydrationChanges(since: cursor, limit: 200)
        #expect(page.nextCursor == "AgAAAAAAAEAAgAAAAAAAAAEAAAAAAAAABw")
        _ = try request("GET", "/changes", query: "limit=200")
    }

    @Test func changesRoundTripsAnOpaqueCursor() async throws {
        let cursor = "a+/=%&?# ü"
        _ = try await client(fixture: "hydration_changes").hydrationChanges(since: cursor, limit: 15)
        let components = try request("GET", "/changes", query: "since=a%2B%2F%3D%25%26%3F%23%20%C3%BC&limit=15")
        #expect(components.queryItems == [URLQueryItem(name: "since", value: cursor),
                                         URLQueryItem(name: "limit", value: "15")])
    }

    @Test func daily() async throws {
        let day = try await client(fixture: "hydration_day").hydrationDaily(date: "2026-12-07")
        #expect(day.localDate == "2026-12-07")
        _ = try request("GET", "/daily", query: "date=2026-12-07")
    }

    @Test func changesSurfacesTheSyncResetCode() async throws {
        let api = try client(status: 409, fixture: "hydration_error_sync_reset")
        do {
            _ = try await api.hydrationChanges(since: "old", limit: 200)
            Issue.record("Expected a sync reset")
        } catch APIError.http(let status, let message, let requestID, let code, let retryAfter) {
            #expect(status == 409)
            #expect(message == "human-readable message")
            #expect(requestID == "00000000-0000-7000-8000-000000000422")
            #expect(code == .hydrationSyncReset)
            #expect(retryAfter == nil)
        }
        _ = try request("GET", "/changes", query: "since=old&limit=200")
    }
}
