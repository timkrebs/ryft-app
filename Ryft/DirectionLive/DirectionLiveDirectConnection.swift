import SwiftUI

/// A later agreement must never authorize a provider flow opened under a previous one.
struct DirectConnectionConsent: Equatable {
    private let withdrawal: Int
    private let policy: String?
    private let grant: Consent?

    @MainActor init(_ env: AppEnvironment) {
        withdrawal = env.consent.withdrawalRevision
        policy = env.consent.latestPolicyVersion
        grant = env.confirmedConsent()
    }
}

/// Devices & sync's Garmin entry for an account that is already set up. It uses the connector, the rollout flag and the
/// server's offer exactly as first run's Wear step does (`DirectionLiveDirectTracker`), and adds what a connection that
/// exists needs: its status, Reconnect, and Disconnect.
///
/// - Nothing here opens the provider's page on its own: only continuing from the data card does, and only with the rollout on,
///   an offer the server accepts, the upload gate clear and this account still current.
/// - Only Devices reads existing connections, even when the rollout is off, so Disconnect stays reachable.
/// - Disconnect needs neither the rollout nor consent: the platform keeps it open for any account that holds a connection.
struct DirectionLiveDirectConnection: View {
    static let provider = "garmin"

    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var scenePhase
    /// This page's own read of the account's connections: gone with the page, and with the account's Profile stack.
    @State private var model = DirectConnectionsModel(directionWear: true)
    /// The shell can block new authorizations without blocking management.
    let comingSoon: Bool
    let isCurrent: () -> Bool
    /// What the next upload waits for (consent, the invite): a connection may start only when nothing is in the way.
    let shareGate: () -> UploadGate?
    var syncSource: SyncSource?
    var api: (any DirectConnectionsAPI)?
    var browser: (() -> any DirectConnectionBrowser)?

    /// The rollout for this account, read as first run reads it: the newest answer, never demo data's or another account's.
    static func isEnabled(in env: AppEnvironment) -> Bool {
        guard let account = env.auth.accountID, !env.isDemo, !env.auth.isLeaving, !env.auth.isDeletingAccount else { return false }
        if let flags = env.flags as? FlagStore, flags.account != account || flags.demo { return false }
        return env.flags.newest(.connectGarmin)
    }

    private var account: String? { env.isDemo ? nil : env.auth.accountID }
    private var connector: (any DirectConnectionsAPI)? { api ?? (env.api as? any DirectConnectionsAPI) }
    private var enabled: Bool { !comingSoon && isCurrent() && connector != nil && Self.isEnabled(in: env) }

    private var canManage: Bool {
        isCurrent() && account != nil && env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount
            && connector != nil && env.connectivity.isOnline
    }

    private var canDiscover: Bool {
        canManage && model.canDiscoverForWear(Self.provider, account: account)
    }

    private var canLink: Bool {
        guard enabled, canDiscover, shareGate() == nil,
              let row = model.detailRow(for: Self.provider, account: account) else { return false }
        return Self.acceptsLink(row)
    }

    private static func acceptsLink(_ row: DirectProviderRow) -> Bool {
        row.canConnect && row.offer?.accepting == true
    }

    private var facts: Facts {
        let holder = account
        let owns = isCurrent() && holder != nil && model.account == holder
        let catalog = owns ? model.current?.providers.first(where: { $0.provider == Self.provider })?.availability : nil
        let atCapacity = owns && model.current?.available.first(where: { $0.provider == Self.provider })?.accepting == false
        return Facts(syncSource: owns ? syncSource : nil, enabled: enabled, online: env.connectivity.isOnline, gate: shareGate(),
                     served: model.canDiscoverForWear(Self.provider, account: holder),
                     answered: owns && model.current != nil, loading: owns && model.loading,
                     activeProvider: owns ? model.activeProvider : nil,
                     row: isCurrent() ? model.detailRow(for: Self.provider, account: holder) : nil, full: catalog == "full" || atCapacity,
                     revocationPending: owns && model.revocationPending(for: Self.provider),
                     failure: owns ? model.actionFailure ?? model.loadFailure : nil)
    }

    var body: some View {
        let reads = canDiscover && scenePhase == .active
        DirectionDirectConnectionRows(.init(copy: .garmin, summary: Self.summary(facts, locale: locale),
                                            connect: { await link() }, refresh: { await load() }, disconnect: { await unlink() }))
            // Opening the page, coming back to the app and coming back online each read the status once.
            .task(id: StatusRead(active: reads, account: account, source: syncSource)) {
                if reads { await load(replacing: true) }
            }
            // Another account under the same page: its predecessor's answer and any open authorization go at once.
            .onChange(of: account) { _, account in model.setAccount(account) }
    }

    private struct StatusRead: Equatable {
        let active: Bool
        let account: String?
        let source: SyncSource?
    }

    private func load(replacing: Bool = false) async {
        let owner = AccountBinding(env)
        guard canDiscover, let connector else { return }
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canDiscover else { return }
            model.setAccount(owner.account)
            await model.refresh(connector, replacing: replacing)
        }
    }

    private func link() async {
        let owner = AccountBinding(env)
        guard canLink, let connector else { return }
        let consent = DirectConnectionConsent(env)
        let session: any DirectConnectionBrowser = browser?() ?? DirectConnectionWebSession()
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canLink, consent == DirectConnectionConsent(env) else { return }
            // Checked again before the server confirms: the rollout, consent and the account can change behind the browser.
            await model.link(Self.provider, api: connector, browser: session, now: { env.clock.now() },
                             isCurrent: { owner.isCurrent(in: env) && enabled && canManage && shareGate() == nil
                                 && consent == DirectConnectionConsent(env) })
        }
    }

    private func unlink() async {
        let owner = AccountBinding(env)
        guard canManage, let connector, model.account == owner.account else { return }
        try? await env.auth.withBoundAccount(owner) {
            guard owner.isCurrent(in: env), canManage, model.account == owner.account else { return }
            await model.unlink(Self.provider, api: connector)
        }
    }
}

extension DirectionLiveDirectConnection {
    /// What the gates and the server's last answer say. Plain values, so `summary` is tested without a window.
    struct Facts {
        /// The rollout is on for this account, the shell doesn't hold the area back, and a connector exists.
        var syncSource: SyncSource?
        var enabled = false
        var online = true
        var gate: UploadGate?
        /// False once the server answered that this account's route, or this provider, isn't served.
        var served = true
        /// An answer for this account is held.
        var answered = false
        var loading = false
        /// The provider whose authorization or disconnect is running.
        var activeProvider: String?
        var row: DirectProviderRow?
        /// The catalog says every place is taken.
        var full = false
        var revocationPending = false
        var failure: DirectConnectionFailure?
    }

    /// The rows for these facts. A connection that exists stays visible and can be disconnected whatever the rollout says;
    /// connecting and reconnecting need the rollout, an offer the server accepts, the gate clear and the phone online.
    static func summary(_ facts: Facts, provider: String = DirectionLiveDirectConnection.provider,
                        locale: Locale) -> DirectionDirectConnection.Summary {
        let pendingDisconnect = facts.revocationPending && facts.row?.connection == nil && !facts.enabled
        let known = facts.row?.connection != nil || facts.row?.disconnected == true || pendingDisconnect
        // With the rollout off the management read has no row of its own: Coming soon draws nothing (D13), and a row that
        // came and went with every read would say nothing. Only a read that couldn't answer shows one.
        let checkingManagement = !facts.answered && (facts.failure != nil || !facts.online)
        guard known || (facts.served && (facts.enabled || checkingManagement)) else { return .init(status: .comingSoon) }
        let text = { (key: String) in DirectionUnwiredNotice.localized(key, locale: locale) }
        let idle = facts.activeProvider == nil && !facts.loading
        let failure = facts.online ? facts.failure?.message : text("live_offline")

        guard let row = facts.row else {
            if facts.answered {
                // No connection and no offer the server accepts: the catalog's own word, and nothing to tap but a re-read.
                guard facts.full else { return .init(status: .comingSoon) }
                return .init(status: .full, refreshing: facts.loading, canRefresh: true, manageEnabled: facts.online && idle, failure: failure)
            }
            if facts.loading || (facts.online && facts.failure == nil) { return .init(status: .checking, refreshing: facts.loading) }
            // The status couldn't be read: say so and offer the read again. Nothing else is known.
            return .init(status: .unavailable, primary: facts.online ? .retry : nil, primaryEnabled: facts.online && idle,
                         refreshing: facts.loading, failure: failure)
        }

        var summary = DirectionDirectConnection.Summary(status: pendingDisconnect ? .disconnected : status(of: row))
        summary.working = facts.activeProvider == provider
        summary.refreshing = facts.loading
        summary.canRefresh = facts.enabled && facts.served
        summary.canDisconnect = row.canDisconnect
        summary.manageEnabled = facts.online && idle
        summary.failure = failure
        if facts.enabled, facts.served, acceptsLink(row) {
            summary.readings = DirectionLiveWearDirect.readings(row.offer?.provides ?? [])
            summary.primary = row.connection == nil ? .connect : .reconnect
            summary.primaryEnabled = facts.online && facts.gate == nil && idle
            if facts.online, summary.failure == nil { summary.failure = gateMessage(facts.gate) }
        }
        if facts.enabled, facts.served, row.offer?.accepting == false, row.status == .reauthorize || row.status == .revoked {
            summary.notes.append(text("direct_status_full"))
        }
        if row.connection != nil {
            if !row.kinds.isEmpty {
                let names = row.kinds.compactMap { DirectionLiveWearDirect.reading($0.rawValue) }.map { text($0.rawValue) }
                summary.notes.append(String(format: text("direct_kinds"), locale: locale, names.formatted(.list(type: .and).locale(locale))))
            }
            if let connection = row.connection, connection.status == "connected", let report = connection.deliveries {
                let notes = deliveryNotes(report, connection: connection, locale: locale)
                if !notes.isEmpty || report.state != "known" { summary.status = .connected }
                if let received = connection.lastDataAt {
                    let time = DirectionDetailFormat.sourceStamp(received, locale: locale)
                    summary.notes.append(String(format: text("direct_last_data"), locale: locale, time))
                }
                summary.notes.append(contentsOf: notes)
            } else if facts.syncSource?.status == .pending, row.connection?.status == "connected" {
                summary.status = .connected
                summary.notes.append(text("garmin_sync_processing"))
            } else if let received = row.connection?.lastDataAt {
                let time = DirectionDetailFormat.sourceStamp(received, locale: locale)
                summary.notes.append(String(format: text("direct_last_data"), locale: locale, time))
            } else if summary.status == .waitingForData {
                summary.notes.append(text("arrives_on_garmin_schedule"))
            }
        }
        if facts.revocationPending {
            summary.notes.append(row.connection == nil
                ? String(localized: "Disconnected from RYFT. Revoking access at the provider is still pending.", locale: locale)
                : String(localized: "Revoking access at the provider is still pending.", locale: locale))
        }
        return summary
    }

    /// The platform's status for a provider this account holds or may connect, in the page's words.
    static func status(of row: DirectProviderRow) -> DirectionDirectConnection.Status {
        switch row.status {
        case .available: .notConnected
        case .waitingForData: .waitingForData
        case .connected: .connected
        case .reauthorize: .reconnect
        case .revoked: .revoked
        case .disconnected: .disconnected
        case .full: .full
        // A row exists, so "Coming soon" would be the wrong word for a status RYFT can't name.
        case .comingSoon, .unavailable: .unavailable
        }
    }

    /// Why a connection can't start while the gate is closed, in the connector's own reviewed words.
    static func gateMessage(_ gate: UploadGate?) -> String? {
        switch gate {
        case .gate(.consentRequired): DirectConnectionFailure.consent.message
        case .gate(.inviteRequired): DirectConnectionFailure.invite.message
        default: nil
        }
    }
}
