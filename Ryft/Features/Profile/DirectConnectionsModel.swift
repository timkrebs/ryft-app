import Foundation
import Observation

struct DirectProviderRow: Identifiable {
    enum Status: Equatable {
        case comingSoon, unavailable, full, available, waitingForData, connected, reauthorize, revoked, disconnected

        var title: String {
            switch self {
            case .comingSoon: String(localized: "Coming soon")
            case .unavailable: String(localized: "Currently unavailable")
            case .full: String(localized: "Connection slots full")
            case .available: String(localized: "Available to connect")
            case .waitingForData: String(localized: "Connected · Waiting for data")
            case .connected: String(localized: "Connected")
            case .reauthorize: String(localized: "Reconnect required")
            case .disconnected: String(localized: "Disconnected")
            case .revoked: String(localized: "Authorization revoked")
            }
        }
    }

    let id: String
    let availability: String
    let offer: DirectConnectionOffer?
    let connection: DirectConnection?

    var disconnected = false

    var name: String {
        switch id {
        case "garmin": "Garmin"
        case "suunto": "Suunto"
        default: id.replacingOccurrences(of: "-", with: " ").capitalized
        }
    }

    var status: Status {
        if disconnected { return .disconnected }
        switch connection?.status {
        case "connected": return connection?.lastDataAt == nil ? .waitingForData : .connected
        case "needs_reauth": return .reauthorize
        case "revoked": return .revoked
        case .some: return .unavailable
        case .none: break
        }
        switch availability {
        case "partner_onboarding": return .comingSoon
        case "full": return .full
        case "available" where offer?.accepting == true: return .available
        default: return .unavailable
        }
    }

    var canConnect: Bool {
        status == .available || (status == .reauthorize && offer != nil) || (status == .revoked && offer?.accepting == true)
    }

    var canDisconnect: Bool { connection != nil && status != .revoked }
    var kinds: [SourceKind] { (connection?.provides ?? offer?.provides ?? []).compactMap(SourceKind.init(rawValue:)) }
}

@MainActor
@Observable
final class DirectConnectionsModel {
    private(set) var account: String?
    private(set) var current: DirectConnectionsResponse?
    private(set) var loading = false
    private(set) var loadFailure: DirectConnectionFailure?
    private(set) var actionFailure: DirectConnectionFailure?
    private(set) var activeProvider: String?
    private var providerRevocationPending = false
    private var disconnectedProvider: String?
    private let directionWear: Bool
    private var wearRouteNotServed = false
    private var wearUnavailableProviders: Set<String> = []
    @ObservationIgnored private var feedbackGeneration = UUID()
    @ObservationIgnored private var generation = UUID()
    @ObservationIgnored private var activeRead: UUID?
    @ObservationIgnored private var activeBrowser: DirectConnectionBrowser?

    init(directionWear: Bool = false) {
        self.directionWear = directionWear
    }

    var providers: [DirectProviderRow] {
        guard let current else { return [] }
        let ids = (current.providers.map(\.provider) + current.available.map(\.provider) + current.connections.map(\.provider))
            .filter(DirectConnectionLink.validProvider)
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }.map { id in
            let offer = current.available.first { $0.provider == id }
            let catalogAvailability = current.providers.first { $0.provider == id }?.availability ?? "unavailable"
            let availability = directionWear && offer?.accepting == true ? "available" : catalogAvailability
            return DirectProviderRow(id: id, availability: availability, offer: offer,
                                     connection: current.connections.first(where: { $0.provider == id }))
        }.filter { $0.connection != nil || $0.offer?.accepting == true }
    }

    func detailRow(for provider: String, account: String?) -> DirectProviderRow? {
        guard account != nil, self.account == account else { return nil }
        let row = providers.first { $0.id == provider }
        guard disconnectedProvider == provider else { return row }
        if let row { return row }
        return DirectProviderRow(id: provider, availability: "unavailable", offer: nil, connection: nil, disconnected: true)
    }

    func revocationPending(for provider: String) -> Bool {
        disconnectedProvider == provider && providerRevocationPending
    }

    func offersStep(for selected: [String], account: String?) -> Bool {
        account != nil && account == self.account && providers.contains { selected.contains($0.id) }
    }

    func canDiscoverForWear(_ provider: String, account: String?) -> Bool {
        self.account != account || (!wearRouteNotServed && !wearUnavailableProviders.contains(provider))
    }

    func setAccount(_ value: String?) {
        guard account != value else { return }
        generation = UUID()
        activeRead = nil
        account = value
        current = nil
        loading = false
        loadFailure = nil
        wearRouteNotServed = false
        wearUnavailableProviders.removeAll()
        clearActionFeedback()
        activeProvider = nil
        activeBrowser?.cancel()
        activeBrowser = nil
    }

    func clearActionFeedback() {
        actionFailure = nil
        disconnectedProvider = nil
        providerRevocationPending = false
        feedbackGeneration = UUID()
    }

    /// SwiftUI can start a replacement task before the cancelled read has returned.
    /// Only the latest read may publish a result or end its loading state.
    func refresh(_ api: any DirectConnectionsAPI, replacing: Bool = false) async {
        guard !Task.isCancelled, account != nil, replacing || !loading, activeProvider == nil, !wearRouteNotServed else { return }
        let read = UUID()
        activeRead = read
        loading = true
        loadFailure = nil
        defer {
            if activeRead == read {
                activeRead = nil
                loading = false
            }
        }
        do {
            let response = try await api.directConnections()
            try Task.checkCancellation()
            if activeRead == read { current = response.preservingDeliveries(from: current) }
        } catch {
            guard activeRead == read, !error.isCancellation, !Task.isCancelled else { return }
            if directionWear, (error as? APIError)?.status == 404 {
                current = nil
                wearRouteNotServed = true
            } else {
                loadFailure = .from(error)
            }
        }
    }

    func link(_ provider: String, api: any DirectConnectionsAPI, browser: DirectConnectionBrowser, now: @escaping () -> Date,
              isCurrent: @escaping @MainActor @Sendable () -> Bool = { true }) async {
        guard !Task.isCancelled, isCurrent(), account != nil, !loading, activeProvider == nil,
              providers.first(where: { $0.id == provider })?.canConnect == true else { return }
        let scope = generation
        activeProvider = provider
        activeBrowser = browser
        clearActionFeedback()
        let beforeAttempt: @Sendable () async throws -> Void = { @MainActor in
            try self.check(scope)
            guard self.activeProvider == provider, isCurrent() else { throw CancellationError() }
        }
        do {
            let start = try await APIClient.$connectionCheck.withValue(beforeAttempt) {
                try await api.startDirectConnection(provider)
            }
            try check(scope)
            guard isCurrent() else { throw CancellationError() }
            let callback = try await browser.authorize(DirectConnectionLink.authorizeURL(start, now: now()))
            try check(scope)
            guard isCurrent() else { throw CancellationError() }
            let ticket = try DirectConnectionLink.ticket(from: callback, provider: provider)
            let result = try await APIClient.$connectionCheck.withValue(beforeAttempt) {
                try await api.confirmDirectConnection(provider, ticket: ticket)
            }
            try check(scope)
            guard isCurrent() else { throw CancellationError() }
            guard result.provider == provider, result.status == "connected" else { throw DirectConnectionFailure.invalidResponse }
            apply(result, to: provider)
        } catch {
            if generation == scope, isCurrent(), !Task.isCancelled, !error.isCancellation {
                if directionWear, let apiError = error as? APIError, apiError.status == 404 {
                    if apiError.code == .unknownProvider {
                        wearUnavailableProviders.insert(provider)
                    } else {
                        current = nil
                        wearRouteNotServed = true
                    }
                } else {
                    actionFailure = .from(error)
                }
            }
        }
        guard generation == scope else { return }
        activeBrowser = nil
        activeProvider = nil
        if isCurrent() { await refresh(api) }
    }

    func unlink(_ provider: String, api: any DirectConnectionsAPI) async {
        guard account != nil, !loading, activeProvider == nil, providers.first(where: { $0.id == provider })?.canDisconnect == true else { return }
        let scope = generation
        activeProvider = provider
        clearActionFeedback()
        let feedback = feedbackGeneration
        do {
            let result = try await api.deleteDirectConnection(provider)
            try check(scope)
            guard result.status == "disconnected", result.dataDeleted else { throw DirectConnectionFailure.invalidResponse }
            apply(nil, to: provider)
            if feedback == feedbackGeneration {
                disconnectedProvider = provider
                providerRevocationPending = result.deregistered == false
            }
        } catch {
            if generation == scope, feedback == feedbackGeneration, !error.isCancellation { actionFailure = .from(error) }
        }
        guard generation == scope else { return }
        activeProvider = nil
        await refresh(api)
    }

    private func apply(_ connection: DirectConnection?, to provider: String) {
        guard let current else { return }
        var updated = current.connections.filter { $0.provider != provider }
        if let connection { updated.append(connection) }
        self.current = DirectConnectionsResponse(connections: updated, available: current.available, providers: current.providers)
    }

    private func check(_ scope: UUID) throws {
        try Task.checkCancellation()
        guard scope == generation else { throw CancellationError() }
    }
}

extension DirectConnectionsResponse {
    /// Only a transiently unknown read of the same active grant may reuse the screen's previous answer.
    func preservingDeliveries(from previous: DirectConnectionsResponse?) -> DirectConnectionsResponse {
        guard let previous else { return self }
        let rows = connections.map { row -> DirectConnection in
            guard row.status == "connected", let report = row.deliveries, report.state != "known",
                  let prior = previous.connections.first(where: { $0.provider == row.provider }),
                  prior.status == row.status, prior.connectedAt == row.connectedAt,
                  Set(prior.provides) == Set(row.provides), prior.deliveries?.state == "known" else { return row }
            var result = row
            result.deliveries = prior.deliveries
            return result
        }
        return DirectConnectionsResponse(connections: rows, available: available, providers: providers)
    }
}
