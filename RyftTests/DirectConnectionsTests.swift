import Foundation
import Testing
@testable import Ryft

@MainActor
struct DirectConnectionsTests {
    private let now = Date(timeIntervalSince1970: 1_795_537_800)
    private let fixtureTicket = String(repeating: "a1", count: 16)

    @Test func firstRunCanContinueBeforeTheProviderCatalogReturns() async {
        let model = DirectConnectionsModel()
        model.setAccount("athlete")
        #expect(!model.offersStep(for: ["garmin"], account: "athlete"))
        await model.refresh(DirectConnectionTestAPI(response: available()))
        #expect(model.offersStep(for: ["garmin"], account: "athlete"))
        #expect(!model.offersStep(for: ["garmin"], account: "another"))
    }

    @Test func decodesProductionCatalogAndKeepsOnboardingDisabled() async throws {
        let raw = """
        {"connections":[],"available":[],"providers":[
          {"provider":"garmin","availability":"partner_onboarding"},
          {"provider":"suunto","availability":"partner_onboarding"}
        ]}
        """
        let response = try APIClient.jsonDecoder.decode(DirectConnectionsResponse.self, from: Data(raw.utf8))
        let api = DirectConnectionTestAPI(response: response)
        let model = DirectConnectionsModel()
        model.setAccount("athlete")
        await model.refresh(api)
        #expect(model.providers.isEmpty)
        await model.link("garmin", api: api, browser: DirectConnectionTestBrowser(), now: { now })
        #expect(api.starts == 0)
    }

    @Test func decodesDirectHealthProvenanceAndIgnoresUnknownCapabilities() throws {
        let raw = """
        {"name":"Suunto","bundle_id":null,"kinds":["sleep","future_value"],"last_seen":"2026-11-24T15:00:00Z"}
        """
        let direct = raw.replacingOccurrences(of: "{", with: #"{"origin":"direct","#)
        let decoder = APIClient.jsonDecoder
        #expect(try decoder.decode(UserSource.self, from: Data(raw.utf8)).origin == .healthkit)
        let source = try decoder.decode(UserSource.self, from: Data(direct.utf8))
        #expect(source.origin == .direct)
        #expect(source.kinds == [.sleep])
        let row = DirectProviderRow(id: "suunto", availability: "available",
                                    offer: .init(provider: "suunto", provides: ["sleep", "future_value"], history: "none", accepting: true),
                                    connection: nil)
        #expect(row.kinds == [.sleep])
    }

    @Test func validatesAccountLinkAndStructuredErrors() throws {
        let valid = try #require(URL(string: "ryft://connect/garmin?status=ok&ticket=\(fixtureTicket)"))
        #expect(try DirectConnectionLink.ticket(from: valid, provider: "garmin") == fixtureTicket)
        for path in [
            "https://connect/garmin?status=ok&ticket=\(fixtureTicket)",
            "ryft://other/garmin?status=ok&ticket=\(fixtureTicket)",
            "ryft://connect/suunto?status=ok&ticket=\(fixtureTicket)",
            "ryft://connect/%67armin?status=ok&ticket=\(fixtureTicket)",
            "ryft://connect/garmin?status=ok&status=ok&ticket=\(fixtureTicket)",
            "ryft://connect/garmin?status=ok&ticket=\(fixtureTicket)&ticket=\(fixtureTicket)",
            "ryft://user@connect/garmin?status=ok&ticket=\(fixtureTicket)",
            "ryft://connect/garmin?status=ok&ticket=\(fixtureTicket)#fragment",
            "ryft://connect/garmin?status=ok&ticket=other",
        ] {
            let url = try #require(URL(string: path))
            #expect(throws: DirectConnectionFailure.invalidResponse) { try DirectConnectionLink.ticket(from: url, provider: "garmin") }
        }
        let expired = try #require(URL(string: "ryft://connect/garmin?status=expired"))
        #expect(throws: DirectConnectionFailure.expired) { try DirectConnectionLink.ticket(from: expired, provider: "garmin") }
        let url = try #require(URL(string: "https://partner.example/auth"))
        let form = DirectConnectionStart(authorizeUrl: url, expiresAt: now)
        #expect(throws: DirectConnectionFailure.expired) { try DirectConnectionLink.authorizeURL(form, now: now) }
        #expect(DirectConnectionFailure.from(APIError.http(409, "", code: .connectTicketInvalid)) == .invalidResponse)
        #expect(DirectConnectionFailure.from(APIError.http(409, "", code: .connectionLimit)) == .capacity)
        #expect(DirectConnectionFailure.from(APIError.http(403, "", code: .consentRequired)) == .consent)
    }

    @Test func disconnectWithoutAnOfferKeepsThePendingResultOnTheProviderPage() async throws {
        let connection = DirectConnection(provider: "garmin", status: "connected", connectedAt: MockData.today,
                                          lastDataAt: nil, provides: ["sleep"], history: "none")
        let api = DirectConnectionTestAPI(response: .init(connections: [connection], available: [], providers: []), now: MockData.today)
        api.deregistered = false
        let model = DirectConnectionsModel()
        model.setAccount("athlete")
        await model.refresh(api)
        await model.unlink("garmin", api: api)
        #expect(model.providers.isEmpty)
        let row = try #require(model.detailRow(for: "garmin", account: "athlete"))
        #expect(row.status == .disconnected && model.revocationPending(for: "garmin"))
        #expect(!row.canDisconnect && !row.canConnect)
        #expect(model.detailRow(for: "garmin", account: "other") == nil)
        #expect(!model.revocationPending(for: "suunto"))
        api.response = .init(connections: [connection], available: [], providers: [])
        await model.refresh(api)
        let refreshed = try #require(model.detailRow(for: "garmin", account: "athlete"))
        #expect(refreshed.status == .waitingForData && refreshed.canDisconnect)
        #expect(model.revocationPending(for: "garmin"))
        model.clearActionFeedback()
        #expect(!model.revocationPending(for: "garmin"))
        #expect(model.detailRow(for: "garmin", account: "athlete")?.canDisconnect == true)
    }

    @Test func verifiesLinkAndDeletionWithServer() async {
        let api = DirectConnectionTestAPI(response: available(), now: now)
        let model = DirectConnectionsModel()
        model.setAccount("athlete")
        await model.refresh(api)
        let browser = DirectConnectionTestBrowser()
        browser.callback = URL(string: "ryft://connect/garmin?status=ok&ticket=\(fixtureTicket)")
        browser.onStart = { #expect(model.providers.first?.status == .available) }
        await model.link("garmin", api: api, browser: browser, now: { now })
        #expect(api.confirmations == [fixtureTicket])
        #expect(model.providers.first?.status == .waitingForData)
        #expect(model.providers.first?.canDisconnect == true)
        await model.unlink("garmin", api: api)
        #expect(api.deletions == 1)
        #expect(model.providers.first?.status == .available)
    }

    @Test func cancellationAndAccountChangeDiscardPendingAuthorization() async {
        let api = DirectConnectionTestAPI(response: available(), now: now)
        let model = DirectConnectionsModel()
        model.setAccount("one")
        await model.refresh(api)
        let browser = DirectConnectionTestBrowser()
        await model.link("garmin", api: api, browser: browser, now: { now })
        #expect(model.activeProvider == nil && model.actionFailure == nil)
        #expect(api.confirmations.isEmpty)
        browser.callback = URL(string: "ryft://connect/garmin?status=ok&ticket=\(fixtureTicket)")
        browser.onStart = { model.setAccount("two") }
        await model.link("garmin", api: api, browser: browser, now: { now })
        #expect(browser.cancelled)
        #expect(api.confirmations.isEmpty)
        #expect(model.current == nil && model.providers.isEmpty)
    }

    @Test func aCancelledStatusReadCannotSwallowItsReplacement() async throws {
        let model = DirectConnectionsModel(directionWear: true)
        model.setAccount("athlete")
        let slow = DirectConnectionTestAPI(response: .init(connections: [], available: [], providers: []))
        let hold = RequestHold()
        defer { hold.release() }
        slow.listHold = hold
        let outgoing = Task { await model.refresh(slow) }
        try #require(await eventually { hold.waiting == 1 })
        outgoing.cancel()
        await model.refresh(DirectConnectionTestAPI(response: available()), replacing: true)
        hold.release()
        await outgoing.value
        #expect(!model.loading && model.loadFailure == nil)
        #expect(model.providers.first?.id == "garmin")
    }

    @Test func lateMissingRouteCannotHideTheNewStatusOrEndItsSpinner() async throws {
        let model = DirectConnectionsModel(directionWear: true)
        model.setAccount("athlete")
        let old = DirectConnectionTestAPI(response: available())
        let fresh = DirectConnectionTestAPI(response: available())
        let first = RequestHold()
        let next = RequestHold()
        defer { first.release(); next.release() }
        old.listHold = first
        fresh.listHold = next
        old.listError = APIError.http(404, "")
        let earlier = Task { await model.refresh(old) }
        try #require(await eventually { first.waiting == 1 })
        let later = Task { await model.refresh(fresh, replacing: true) }
        try #require(await eventually { next.waiting == 1 })
        first.release()
        await earlier.value
        #expect(model.loading && model.loadFailure == nil)
        #expect(model.canDiscoverForWear("garmin", account: "athlete"))
        next.release()
        await later.value
        #expect(!model.loading && model.providers.first?.id == "garmin")
    }

    @Test func retainingStatusOnTemporaryFailureNeverCrossesAccounts() async {
        let api = DirectConnectionTestAPI(response: available())
        let model = DirectConnectionsModel()
        model.setAccount("one")
        await model.refresh(api)
        api.listError = APIError.transport(URLError(.notConnectedToInternet))
        await model.refresh(api)
        #expect(model.loadFailure == .offline)
        #expect(model.providers.first?.status == .available)
        model.setAccount("two")
        #expect(model.current == nil && model.loadFailure == nil)
    }

    @Test func reauthorizationUsesServerOfferAndExistingConnection() {
        let conn = DirectConnection(provider: "garmin", status: "needs_reauth", connectedAt: now, lastDataAt: now,
                                    provides: ["hr"], history: "none")
        let offer = DirectConnectionOffer(provider: "garmin", provides: ["hr"], history: "none", accepting: false)
        let row = DirectProviderRow(id: "garmin", availability: "full", offer: offer, connection: conn)
        #expect(row.status == .reauthorize && row.canConnect && row.canDisconnect)
        let unavailable = DirectProviderRow(id: "garmin", availability: "unavailable", offer: nil, connection: conn)
        #expect(!unavailable.canConnect && unavailable.canDisconnect)
    }

    private func available() -> DirectConnectionsResponse {
        DirectConnectionsResponse(connections: [],
                                  available: [.init(provider: "garmin", provides: ["sleep"], history: "none", accepting: true)],
                                  providers: [.init(provider: "garmin", availability: "available")])
    }
}

final class DirectConnectionTestAPI: DirectConnectionsAPI {
    var listHold: RequestHold?
    var response: DirectConnectionsResponse
    var listError: Error?
    let now: Date
    var starts = 0
    var confirmations: [String] = []
    var deletions = 0
    var deregistered: Bool?

    init(response: DirectConnectionsResponse, now: Date = Date(timeIntervalSince1970: 0)) {
        self.response = response
        self.now = now
    }

    func directConnections() async throws -> DirectConnectionsResponse {
        await listHold?.wait()
        if let listError { throw listError }
        return response
    }

    func startDirectConnection(_: String) async throws -> DirectConnectionStart {
        starts += 1
        guard let url = URL(string: "https://partner.example/auth") else { throw DirectConnectionFailure.invalidResponse }
        return DirectConnectionStart(authorizeUrl: url, expiresAt: now.addingTimeInterval(300))
    }

    func confirmDirectConnection(_ provider: String, ticket: String) async throws -> DirectConnection {
        confirmations.append(ticket)
        let result = DirectConnection(provider: provider, status: "connected", connectedAt: now, lastDataAt: nil,
                                      provides: ["sleep"], history: "none")
        response = .init(connections: [result], available: response.available, providers: response.providers)
        return result
    }

    func deleteDirectConnection(_: String) async throws -> DirectConnectionDeleted {
        deletions += 1
        response = .init(connections: [], available: response.available, providers: response.providers)
        return .init(status: "disconnected", deregistered: deregistered, dataDeleted: true)
    }
}

@MainActor
final class DirectConnectionTestBrowser: DirectConnectionBrowser {
    var callback: URL?
    var onStart: (() -> Void)?
    var cancelled = false

    func authorize(_: URL) async throws -> URL {
        onStart?()
        guard let callback else { throw CancellationError() }
        return callback
    }

    func cancel() { cancelled = true }
}
