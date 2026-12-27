import SwiftUI

/// One direct provider account on Devices & sync, as plain values: what the platform says about it now and what the user may
/// do next. The live adapter decides every gate (the rollout, consent, the account, being online); this only draws them.
struct DirectionDirectConnection {
    // One case a line: the isolation scan (T4) reads a declared name from each `case`.
    enum Status: Equatable, CaseIterable {
        /// Not offered to this account and nothing held: no row (D13).
        case comingSoon
        case checking
        case notConnected
        case connected
        case waitingForData
        case reconnect
        case revoked
        case unavailable
        case full
        case disconnected

        /// The status line's key in the Direction table. Coming soon has none: its row isn't drawn.
        var key: String? {
            switch self {
            case .comingSoon: nil
            case .checking: "direct_status_checking"
            case .notConnected: "direct_status_not_connected"
            case .connected: "connected"
            case .waitingForData: "direct_status_waiting"
            case .reconnect: "direct_status_reconnect"
            case .revoked: "direct_status_revoked"
            case .unavailable: "live_not_available"
            case .full: "direct_status_full"
            case .disconnected: "direct_status_disconnected"
            }
        }
    }

    /// The one action that moves the connection forward. Each runs only from the user's tap.
    enum Primary: Equatable {
        case connect
        case reconnect
        case retry
    }

    /// A provider's own words, as keys of the Direction table.
    struct Copy {
        /// The provider's catalog id: identifiers only, never shown.
        let id: String
        let title: LocalizedStringKey
        let connect: LocalizedStringKey
        let reconnect: LocalizedStringKey
        let disconnect: LocalizedStringKey
        let confirm: DirectionConfirmSheet.Copy

        static let garmin = Copy(id: "garmin", title: "profile_garmin",
                                 connect: "continue_to_garmin_connect", reconnect: "direct_reconnect_garmin",
                                 disconnect: "direct_disconnect_garmin",
                                 confirm: .init(title: "direct_disconnect_garmin_title", message: "connect_garmin_deletes",
                                                actionTitle: "direct_disconnect_garmin"))
    }

    /// What the rows show. Plain and equatable, so the adapter's rules are tested without a window.
    struct Summary: Equatable {
        var status: Status
        /// Lines under the status, already in the user's language: what arrives, when data last came, what is pending.
        var notes: [String] = []
        var primary: Primary?
        var primaryEnabled = false
        /// This provider's authorization or disconnect is running.
        var working = false
        var refreshing = false
        var canRefresh = false
        var canDisconnect = false
        /// Refresh and Disconnect can run now: online, and nothing else in flight.
        var manageEnabled = false
        var readings: Set<DirectionWearReading> = [.sleep, .hrv]
        /// Why the last step didn't go through, or why the next one can't start.
        var failure: String?
    }

    let copy: Copy
    let summary: Summary
    let connect: () async -> Void
    let refresh: () async -> Void
    let disconnect: () async -> Void
}

/// The provider's rows in the Sources card: its status first, then the one action that moves it forward, and Refresh and
/// Disconnect on demand. Disconnect always asks first.
struct DirectionDirectConnectionRows: View {
    private let connection: DirectionDirectConnection
    private var motion = DirectionInteractionMotion()
    @Environment(\.locale) private var locale
    @State private var managing = false
    @State private var confirming = false
    @State private var reviewing = false
    @State private var approved: DirectionDirectConnection.Primary?
    /// The user started a step here: VoiceOver hears how it ended.
    @State private var acted = false

    init(_ connection: DirectionDirectConnection) {
        self.connection = connection
    }

    private var copy: DirectionDirectConnection.Copy { connection.copy }
    private var summary: DirectionDirectConnection.Summary { connection.summary }
    private var identifier: String { "direction.devices.direct." + copy.id }
    private var showsManage: Bool { summary.canRefresh || summary.canDisconnect }
    private var busy: Bool { summary.working || summary.refreshing }

    private var statusText: String? {
        summary.status.key.map { DirectionUnwiredNotice.localized($0, locale: locale) }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                statusRow
                if let primary = summary.primary { primaryButton(primary) }
                if let failure = summary.failure { failureNote(failure) }
            }
            .directionProfileDivider(after: showsManage)
            if showsManage {
                manageRow.directionProfileDivider(after: managing)
                if managing { manageActions }
            }
        }
        .preference(key: DirectionGarminWaitingKey.self, value: summary.status == .waitingForData)
        .sheet(isPresented: $reviewing, onDismiss: finishReview) {
            dataCard.directionPresented()
        }
        .onChange(of: summary.primary) { _, _ in
            approved = nil
            reviewing = false
        }
        .sheet(isPresented: $confirming) {
            DirectionConfirmSheet(copy: copy.confirm, action: {
                confirming = false
                acted = true
                Task { await connection.disconnect() }
            }, cancel: { confirming = false })
                .directionPresented()
        }
        .onChange(of: summary.canDisconnect) { _, allowed in
            // The connection went away under the question: there is nothing left to confirm.
            if !allowed { confirming = false }
        }
        .onChange(of: showsManage) { _, shown in
            if !shown { managing = false }
        }
        .onChange(of: busy) { _, running in
            guard !running, acted else { return }
            acted = false
            if let spoken = summary.failure ?? statusText { AccessibilityNotification.Announcement(spoken).post() }
        }
    }

    @ViewBuilder private var statusRow: some View {
        // Coming soon has no status line and no row: a row that would only say so is hidden (D13).
        if let statusText {
            DirectionSettingsRow(copy.title, icon: .watch, subtitle: ([statusText] + summary.notes).joined(separator: "\n"),
                                 tint: DirectionColor.recovery, tile: DirectionColor.recovery.opacity(DirectionSurfaceMetrics.factorTileOpacity),
                                 accessory: .readout)
                .accessibilityIdentifier(identifier)
        }
    }

    private func primaryButton(_ primary: DirectionDirectConnection.Primary) -> some View {
        let retry = primary == .retry
        let title: LocalizedStringKey = switch primary {
        case .connect: copy.connect
        case .reconnect: copy.reconnect
        case .retry: "try_again"
        }
        return DirectionGateButton(title: Text(title, tableName: "Direction"), style: retry ? .secondary : .primary,
                                   busy: retry ? summary.refreshing : summary.working) {
            if retry {
                acted = true
                Task { await connection.refresh() }
            } else {
                withTransaction(\.disablesAnimations, motion.reduceMotion) { reviewing = true }
            }
        }
        .disabled(!summary.primaryEnabled)
        .padding(.horizontal, DirectionSpacing.controlPadding)
        .padding(.bottom, DirectionSpacing.cardGap)
        .accessibilityIdentifier(identifier + ".primary")
    }

    private var dataCard: some View {
        let complete = summary.readings.isSuperset(of: [.sleep, .hrv])
        return DirectionGatePage(title: Text("connect_garmin_directly", tableName: "Direction"),
                                 lead: Text(complete ? "connect_garmin_lead" : "sign_in_at_garmin_note", tableName: "Direction"),
                                 header: .init(isSheet: true)) {
            DirectionOnboardingRows(items: DirectionOnboardingCopy.directDataRows(locale: locale, suunto: false, readings: summary.readings))
            DirectionGateButton(title: Text(copy.connect, tableName: "Direction")) {
                guard reviewing, summary.primaryEnabled else { return }
                approved = summary.primary
                withTransaction(\.disablesAnimations, motion.reduceMotion) { reviewing = false }
            }
            .disabled(!summary.primaryEnabled)
            .accessibilityIdentifier(identifier + ".authorize")
            DirectionGateButton(title: Text("cancel", tableName: "Direction"), style: .quiet) {
                withTransaction(\.disablesAnimations, motion.reduceMotion) { reviewing = false }
            }
            .accessibilityIdentifier(identifier + ".cancel")
        }
    }

    // Open authentication only after the sheet has left, never on a swipe or Cancel.
    private func finishReview() {
        let request = approved
        approved = nil
        guard let request, request != .retry, request == summary.primary, summary.primaryEnabled else { return }
        acted = true
        Task { await connection.connect() }
    }

    private func failureNote(_ failure: String) -> some View {
        Text(String(failure)).directionText(.label)
            .foregroundStyle(DirectionColor.carbon)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.bottom, DirectionSpacing.cardGap)
            .accessibilityIdentifier(identifier + ".note")
    }

    private var manageRow: some View {
        Button {
            let reduceMotion = motion.reduceMotion
            withAnimation(reduceMotion ? nil : DirectionMotion.Week.followUp(reduceMotion: false)) { managing.toggle() }
        } label: {
            HStack(spacing: DirectionSurfaceMetrics.valueChevronGap) {
                Text("direct_manage", tableName: "Direction").directionText(.bodyLMedium)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                DirectionIconView(managing ? .up : .down, size: DirectionSurfaceMetrics.smallIcon)
                    .foregroundStyle(DirectionColor.inactive).accessibilityHidden(true)
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(.leading, DirectionSpacing.controlPadding).padding(.trailing, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionHeight.listRow)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(managing ? "disclosure_expanded" : "disclosure_collapsed", tableName: "Direction"))
        .accessibilityIdentifier(identifier + ".manage")
    }

    @ViewBuilder private var manageActions: some View {
        if summary.canRefresh {
            let progress: LocalizedStringKey? = summary.refreshing ? "live_loading" : nil
            DirectionSettingsRow("direct_refresh_status", value: progress, accessory: .chevron {
                acted = true
                Task { await connection.refresh() }
            })
            .disabled(!summary.manageEnabled)
            .accessibilityIdentifier(identifier + ".refresh")
            .directionProfileDivider(after: summary.canDisconnect)
        }
        if summary.canDisconnect {
            DirectionSettingsRow(text: Text(copy.disconnect, tableName: "Direction"), accessory: .chevron { confirming = true })
                .disabled(!summary.manageEnabled)
                .accessibilityIdentifier(identifier + ".disconnect")
        }
    }
}

#if DEBUG
#Preview("Direct connection · states") {
    let states: [DirectionDirectConnection.Summary] = [
        .init(status: .comingSoon),
        .init(status: .checking, refreshing: true),
        .init(status: .notConnected, primary: .connect, primaryEnabled: true, canRefresh: true, manageEnabled: true),
        .init(status: .waitingForData, notes: ["Direct · Sleep and HRV", "Data arrives on Garmin’s schedule."],
              canRefresh: true, canDisconnect: true, manageEnabled: true),
        .init(status: .connected, notes: ["Direct · Sleep and HRV", "HRV · Received. Processing…",
                                          "Sleep · Processed for scoring. Received 2 hr ago", "Last processed for scoring 2 hr ago"],
              canRefresh: true, canDisconnect: true, manageEnabled: true),
        .init(status: .reconnect, notes: ["Direct · Sleep and HRV"], primary: .reconnect, primaryEnabled: false,
              canRefresh: true, canDisconnect: true, failure: "You’re offline"),
        .init(status: .disconnected, notes: ["Revoking access at the provider is still pending."], canRefresh: true, manageEnabled: true),
    ]
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(states.indices, id: \.self) { index in
                DirectionCard {
                    DirectionDirectConnectionRows(.init(copy: .garmin, summary: states[index], connect: {}, refresh: {}, disconnect: {}))
                }
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .directionPresented()
}
#endif
