#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

/// Profile → Devices & sync → Garmin for an account that is already set up: what the rows say for each answer of the
/// platform, what each gate allows, and that nothing opens the provider's page but the user's tap.
@MainActor
@Suite("Direction Devices & sync: Garmin direct connection")
struct DirectionLiveDirectConnectionTests {
    private typealias Live = DirectionLiveDirectConnection
    private typealias Summary = DirectionDirectConnection.Summary

    @Test func pendingDeliveryDoesNotAlsoSayWaiting() {
        var facts = Self.facts(Self.row(Self.connection(data: false)))
        facts.syncSource = SyncSource(source: "garmin", lastSyncAt: nil, status: .pending, reason: nil)
        let result = Self.summary(facts)
        #expect(result.status == .connected)
        #expect(result.notes.last == "Processing Garmin data")
    }

    private static let locale = Locale(identifier: "en")
    private static let received = Date(timeIntervalSince1970: 1_795_537_800)
    private static let ticket = "0123456789abcdef0123456789abcdef"

    private static func connection(_ status: String = "connected", data: Bool = true) -> DirectConnection {
        DirectConnection(provider: "garmin", status: status, connectedAt: received, lastDataAt: data ? received : nil,
                         provides: ["sleep", "hrv"], history: "none")
    }

    private static func offer(accepting: Bool = true) -> DirectConnectionOffer {
        DirectConnectionOffer(provider: "garmin", provides: ["sleep", "hrv"], history: "none", accepting: accepting)
    }

    private static func row(_ connection: DirectConnection? = nil, offer: DirectConnectionOffer? = nil) -> DirectProviderRow {
        DirectProviderRow(id: "garmin", availability: offer?.accepting == true ? "available" : "unavailable", offer: offer, connection: connection)
    }

    private static func facts(_ row: DirectProviderRow?, enabled: Bool = true, answered: Bool = true) -> Live.Facts {
        Live.Facts(enabled: enabled, answered: answered, row: row)
    }

    private static func summary(_ facts: Live.Facts) -> Summary {
        Live.summary(facts, locale: locale)
    }

    private static func text(_ key: String) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    // MARK: the rules

    @Test("With the rollout off, or the route not served, the row is Coming soon and offers nothing")
    func rolloutOffIsComingSoon() {
        let available = Self.row(offer: Self.offer())
        #expect(Self.summary(Self.facts(available, enabled: false)) == Summary(status: .comingSoon))
        var notServed = Self.facts(available)
        notServed.served = false
        #expect(Self.summary(notServed) == Summary(status: .comingSoon))
        #expect(Self.summary(Self.facts(nil, enabled: false, answered: false)) == Summary(status: .comingSoon))
        // The management read itself has no row: with the rollout off nothing appears until it finds a connection or fails.
        var reading = Self.facts(nil, enabled: false, answered: false)
        reading.loading = true
        #expect(Self.summary(reading) == Summary(status: .comingSoon))
    }

    @Test("Before the first answer the row says it is checking; a failed read offers the read again and nothing else")
    func firstRead() {
        #expect(Self.summary(Self.facts(nil, answered: false)).status == .checking)
        var loading = Self.facts(nil, answered: false)
        loading.loading = true
        #expect(Self.summary(loading) == Summary(status: .checking, refreshing: true))

        var failed = Self.facts(nil, answered: false)
        failed.failure = .retry
        let retry = Self.summary(failed)
        #expect(retry.status == .unavailable && retry.primary == .retry && retry.primaryEnabled)
        #expect(retry.failure == DirectConnectionFailure.retry.message && !retry.canDisconnect && !retry.canRefresh)
        var management = failed
        management.enabled = false
        #expect(Self.summary(management) == retry)

        var offline = failed
        offline.online = false
        let quiet = Self.summary(offline)
        #expect(quiet.status == .unavailable && quiet.primary == nil && quiet.failure == Self.text("live_offline"))
    }

    @Test("No offer is Coming soon; a full catalog says so and offers only a re-read")
    func noOffer() {
        #expect(Self.summary(Self.facts(nil)) == Summary(status: .comingSoon))
        var full = Self.facts(nil)
        full.full = true
        let summary = Self.summary(full)
        #expect(summary.status == .full && summary.primary == nil && summary.canRefresh && !summary.canDisconnect && summary.notes.isEmpty)
    }

    @Test("Connecting needs the server's offer, a clear gate, the network and nothing else in flight")
    func connectGates() {
        let base = Self.facts(Self.row(offer: Self.offer()))
        let ready = Self.summary(base)
        #expect(ready.status == .notConnected && ready.primary == .connect && ready.primaryEnabled)
        #expect(ready.notes.isEmpty && ready.failure == nil && !ready.canDisconnect, "nothing is claimed before a connection exists")

        var consent = base
        consent.gate = .gate(.consentRequired)
        let gated = Self.summary(consent)
        #expect(gated.primary == .connect && !gated.primaryEnabled && gated.failure == DirectConnectionFailure.consent.message)

        var unknownPolicy = base
        unknownPolicy.gate = .policyUnknown
        #expect(!Self.summary(unknownPolicy).primaryEnabled)

        var offline = base
        offline.online = false
        let dark = Self.summary(offline)
        #expect(dark.primary == .connect && !dark.primaryEnabled && !dark.manageEnabled && dark.failure == Self.text("live_offline"))

        var reading = base
        reading.loading = true
        #expect(!Self.summary(reading).primaryEnabled && Self.summary(reading).refreshing)

        var working = base
        working.activeProvider = "garmin"
        #expect(Self.summary(working).working && !Self.summary(working).primaryEnabled)
        working.activeProvider = "suunto"
        #expect(!Self.summary(working).working && !Self.summary(working).primaryEnabled)
    }

    @Test("A connection says what the platform says it provides and when data last came, and claims no data before any arrived")
    func connectedNotes() {
        let connected = Self.summary(Self.facts(Self.row(Self.connection(), offer: Self.offer())))
        let time = Self.received.formatted(.dateTime.month().day().hour().minute().locale(Self.locale))
        #expect(connected.status == .connected && connected.primary == nil && connected.canDisconnect && connected.canRefresh)
        #expect(connected.notes.count == 2)
        #expect(connected.notes.first?.hasPrefix("Direct · ") == true)
        #expect(connected.notes.last == String(format: Self.text("direct_last_data"), time))

        let waiting = Self.summary(Self.facts(Self.row(Self.connection(data: false), offer: Self.offer())))
        #expect(waiting.status == .waitingForData && waiting.primary == nil && waiting.canDisconnect)
        #expect(waiting.notes.count == 2 && waiting.notes.last == Self.text("arrives_on_garmin_schedule"))
        #expect(!waiting.notes.contains { $0.contains(time) })
    }

    @Test("Reconnect needs an offer; Disconnect never does, and a revoked connection has nothing left to disconnect")
    func reconnectAndRevoke() {
        let full = Self.summary(Self.facts(Self.row(Self.connection("needs_reauth"), offer: Self.offer(accepting: false))))
        #expect(full.status == .reconnect && full.primary == nil && full.canDisconnect)
        #expect(full.notes.contains(Self.text("direct_status_full")))
        let offered = Self.summary(Self.facts(Self.row(Self.connection("needs_reauth"), offer: Self.offer())))
        #expect(offered.status == .reconnect && offered.primary == .reconnect && offered.primaryEnabled && offered.canDisconnect)
        let alone = Self.summary(Self.facts(Self.row(Self.connection("needs_reauth"))))
        #expect(alone.status == .reconnect && alone.primary == nil && alone.canDisconnect)

        let revoked = Self.summary(Self.facts(Self.row(Self.connection("revoked"))))
        #expect(revoked.status == .revoked && revoked.primary == nil && !revoked.canDisconnect)
        let again = Self.summary(Self.facts(Self.row(Self.connection("revoked"), offer: Self.offer())))
        #expect(again.status == .revoked && again.primary == .reconnect && !again.canDisconnect)

        let unknown = Self.summary(Self.facts(Self.row(Self.connection("paused"))))
        #expect(unknown.status == .unavailable && unknown.primary == nil && unknown.canDisconnect)
    }

    @Test("A connection that exists stays visible and can be disconnected with the rollout off or consent missing")
    func existingConnectionOutlivesTheGates() {
        let off = Self.summary(Self.facts(Self.row(Self.connection(), offer: Self.offer()), enabled: false))
        #expect(off.status == .connected && off.primary == nil && off.canDisconnect && off.manageEnabled && !off.canRefresh)

        var gated = Self.facts(Self.row(Self.connection("needs_reauth"), offer: Self.offer()))
        gated.gate = .gate(.consentRequired)
        let summary = Self.summary(gated)
        #expect(summary.primary == .reconnect && !summary.primaryEnabled)
        #expect(summary.canDisconnect && summary.manageEnabled, "consent gates a new authorization, never the way out")
    }

    @Test("After a disconnect the result stays, with the provider's pending revocation in the connector's own words")
    func disconnectedResult() {
        var facts = Self.facts(DirectProviderRow(id: "garmin", availability: "unavailable", offer: nil, connection: nil, disconnected: true),
                               enabled: false)
        facts.revocationPending = true
        let summary = Self.summary(facts)
        #expect(summary.status == .disconnected && summary.primary == nil && !summary.canDisconnect)
        #expect(summary.notes == [String(localized: "Disconnected from RYFT. Revoking access at the provider is still pending.")])

        var offeredAgain = Self.facts(Self.row(offer: Self.offer()))
        offeredAgain.revocationPending = true
        let next = Self.summary(offeredAgain)
        #expect(next.status == .notConnected && next.primary == .connect)
        offeredAgain.enabled = false
        let dark = Self.summary(offeredAgain)
        #expect(dark.status == .disconnected && dark.primary == nil && dark.notes == summary.notes)
        #expect(next.notes == [String(localized: "Disconnected from RYFT. Revoking access at the provider is still pending.")])
    }

    @Test("Every status the connector knows has its own word on the page")
    func statusWords() {
        let cases: [(DirectProviderRow, DirectionDirectConnection.Status)] = [
            (Self.row(offer: Self.offer()), .notConnected),
            (Self.row(Self.connection()), .connected),
            (Self.row(Self.connection(data: false)), .waitingForData),
            (Self.row(Self.connection("needs_reauth")), .reconnect),
            (Self.row(Self.connection("revoked")), .revoked),
            (Self.row(Self.connection("paused")), .unavailable),
            (DirectProviderRow(id: "garmin", availability: "full", offer: nil, connection: nil), .full),
            (DirectProviderRow(id: "garmin", availability: "partner_onboarding", offer: nil, connection: nil), .unavailable),
            (DirectProviderRow(id: "garmin", availability: "unavailable", offer: nil, connection: nil, disconnected: true), .disconnected),
        ]
        for (row, expected) in cases {
            #expect(Live.status(of: row) == expected, "\(row.status)")
        }
    }

    // MARK: the words

    @Test("Every key the rows look up is in the Direction catalog in English and German, and the reused sentences are the app's own")
    func wordsAreInTheCatalogs() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        let keys = DirectionDirectConnection.Status.allCases.compactMap(\.key) + [
            "profile_garmin", "direct_sleep_hrv_workouts", "continue_to_garmin_connect", "direct_reconnect_garmin", "direct_disconnect_garmin",
            "direct_disconnect_garmin_title", "connect_garmin_deletes", "direct_manage", "direct_refresh_status", "disclosure_expanded",
            "disclosure_collapsed", "live_loading", "try_again", "cancel", "direct_kinds", "direct_last_data", "arrives_on_garmin_schedule",
            "live_offline", "connect_garmin_directly", "connect_garmin_lead", "ryft_never_writes_to_your_garmin_account",
            "sleep_heart_rate_hrv_and_workouts", "history_from_apple_health",
        ]
        #expect(DirectionDirectConnection.Status.allCases.filter { $0.key == nil } == [.comingSoon])
        for key in keys {
            let entry = try #require(catalog[key], "\(key) is not in Direction.xcstrings")
            let localizations = try #require(entry["localizations"] as? [String: [String: Any]])
            #expect(Set(localizations.keys) == ["en", "de"], "\(key)")
        }
        for key in ["direct_kinds", "direct_last_data"] {
            let localizations = try #require(catalog[key]?["localizations"] as? [String: [String: Any]])
            for language in ["en", "de"] {
                let values = DirectionStringTableTests.allValues(try #require(localizations[language]))
                #expect(DirectionStringTableTests.specifiers(of: values) == ["@"], "\(key) in \(language)")
            }
        }
        let app = try #require(try DirectionStringTableTests.json(DirectionStringTableTests.appCatalogPath)["strings"] as? [String: [String: Any]])
        for sentence in ["Disconnected from RYFT. Revoking access at the provider is still pending.",
                         "Revoking access at the provider is still pending."] {
            let localizations = try #require(app[sentence]?["localizations"] as? [String: Any], "\(sentence)")
            #expect(localizations["de"] != nil, "\(sentence) has no German")
        }
    }

    // MARK: the rows

    @MainActor final class Calls {
        var made: [String] = []
    }

    private static func node(_ suffix: String = "", in window: HostedWindow) -> HostedWindow.Node? {
        window.nodes().first { $0.identifier == "direction.devices.direct.garmin" + suffix }
    }

    private static func rows(_ summary: Summary, calls: Calls, language: String = "en") -> some View {
        DirectionCard {
            DirectionDirectConnectionRows(.init(copy: .garmin, summary: summary, connect: { calls.made.append("connect") },
                                                refresh: { calls.made.append("refresh") }, disconnect: { calls.made.append("disconnect") }))
        }
        .directionPresented()
        .environment(\.locale, Locale(identifier: language))
    }

    @Test("The primary action comes first and runs only from its tap; Refresh and Disconnect open on demand, and Disconnect asks first",
          arguments: ["en", "de"])
    func primaryFirstSecondaryOnDemand(language: String) async throws {
        let german = language == "de"
        let calls = Calls()
        let summary = Summary(status: .reconnect, primary: .reconnect, primaryEnabled: true, canRefresh: true, canDisconnect: true,
                              manageEnabled: true)
        try await HostedWindow.run(width: 393, height: 852, Self.rows(summary, calls: calls, language: language)) { window in
            try await window.wait("the status row") { Self.node(in: window) != nil && Self.node(".primary", in: window) != nil }
            let status = try #require(Self.node(in: window))
            #expect(status.label.contains("Garmin") && status.label.contains(german ? "Erneute Verbindung erforderlich" : "Reconnect required"))
            #expect(!status.traits.contains(.button))
            let primary = try #require(Self.node(".primary", in: window))
            #expect(primary.label == (german ? "Garmin erneut verbinden" : "Reconnect Garmin"))
            #expect(primary.traits.contains(.button) && primary.isEnabled && primary.frame.height >= 44)
            let manage = try #require(Self.node(".manage", in: window))
            #expect(manage.label == (german ? "Verbindung verwalten" : "Manage connection"))
            #expect(manage.value == (german ? "Eingeklappt" : "Collapsed") && manage.frame.height >= 44)
            #expect(Self.node(".refresh", in: window) == nil && Self.node(".disconnect", in: window) == nil)
            #expect(calls.made.isEmpty, "showing the rows starts nothing")

            try #require(primary.activate())
            try await Self.checkDataCard(in: window, language: language)
            #expect(calls.made.isEmpty)
            try await Self.continueFromCard(in: window)
            try await window.wait("the tap reached the connector") { calls.made == ["connect"] }

            try #require(Self.node(".manage", in: window)?.activate() == true)
            try await window.wait("the rest, on demand") {
                Self.node(".manage", in: window)?.value == (german ? "Ausgeklappt" : "Expanded")
                    && Self.node(".refresh", in: window) != nil && Self.node(".disconnect", in: window) != nil
            }
            let disconnect = try #require(Self.node(".disconnect", in: window))
            #expect(disconnect.label == (german ? "Garmin trennen" : "Disconnect Garmin") && disconnect.isEnabled)
            try #require(disconnect.activate())
            try await window.wait("the question") { Self.confirmation(in: window) != nil }
            try await window.waitForTransitions()
            #expect(calls.made == ["connect"], "asking is not disconnecting")
            let question = try #require(window.presentedNodes())
            #expect(question.contains { $0.label.contains(german ? "Garmin trennen?" : "Disconnect Garmin?") })
            #expect(question.contains {
                $0.label.contains(german ? "RYFT löscht dabei die von Garmin übertragenen Daten." : "RYFT will delete the data it received from Garmin.")
            })
            #expect(Self.confirmation(in: window)?.label == (german ? "Garmin trennen" : "Disconnect Garmin"))
            let cancel = try #require(question.first { $0.identifier == "direction.confirm.cancel" })
            try #require(cancel.activate())
            try await window.wait("the connection is kept") { window.presentedView == nil }
            #expect(calls.made == ["connect"])

            try #require(Self.node(".disconnect", in: window)?.activate() == true)
            try await window.wait("the question again") { Self.confirmation(in: window) != nil }
            try await window.waitForTransitions()
            try #require(Self.confirmation(in: window)?.activate() == true)
            try await window.wait("disconnected once") { calls.made == ["connect", "disconnect"] && window.presentedView == nil }

            try #require(Self.node(".refresh", in: window)?.activate() == true)
            try await window.wait("the status is read again") { calls.made == ["connect", "disconnect", "refresh"] }
        }
    }

    private static func cardAction(_ action: String, in window: HostedWindow) -> HostedWindow.Node? {
        window.presentedNodes()?.first { $0.identifier == "direction.devices.direct.garmin." + action }
    }

    private static func checkDataCard(in window: HostedWindow, language: String = "en") async throws {
        try await window.wait("the Garmin data card") { cardAction("authorize", in: window) != nil }
        try await window.waitForTransitions()
        let nodes = try #require(window.presentedNodes())
        let locale = Locale(identifier: language)
        for key in ["connect_garmin_directly", "connect_garmin_lead", "ryft_never_writes_to_your_garmin_account",
                    "connect_garmin_deletes", "history_from_apple_health"] {
            let text = DirectionUnwiredNotice.localized(key, locale: locale)
            let shown = nodes.contains { $0.label.contains(text) || $0.value?.contains(text) == true }
            #expect(shown, "Missing Garmin disclosure: \(key)")
        }
        let offered = language == "de" ? "Schlaf und HRV" : "Sleep and HRV"
        let extra = DirectionUnwiredNotice.localized("sleep_heart_rate_hrv_and_workouts", locale: locale)
        #expect(nodes.contains { $0.label.contains(offered) || $0.value?.contains(offered) == true })
        #expect(!nodes.contains { $0.label.contains(extra) || $0.value?.contains(extra) == true })
        let button = try #require(cardAction("authorize", in: window))
        #expect(button.isEnabled && button.frame.height >= 44)
    }

    private static func continueFromCard(in window: HostedWindow) async throws {
        try #require(cardAction("authorize", in: window)?.activate() == true)
        try await window.wait("the data card closed") { window.presentedView == nil }
        try await window.waitForTransitions()
    }

    private static func confirmation(in window: HostedWindow) -> HostedWindow.Node? {
        window.presentedNodes()?.first { $0.identifier == "direction.confirm.action" }
    }

    @Test("Coming soon draws no row (D13), and a closed gate leaves a disabled action with its reason")
    func disabledStatesAreHonest() async throws {
        let calls = Calls()
        try await HostedWindow.run(width: 393, height: 852, Self.rows(Summary(status: .comingSoon), calls: calls)) { window in
            try await window.settle()
            let tag = DirectionComingSoonTag.title(locale: Self.locale)
            #expect(!window.nodes().contains { $0.label.contains("Garmin") || $0.label.contains(tag) })
            for suffix in ["", ".primary", ".manage", ".refresh", ".disconnect", ".note"] {
                #expect(Self.node(suffix, in: window) == nil, "\(suffix)")
            }
        }
        let reason = DirectConnectionFailure.consent.message
        let gated = Summary(status: .notConnected, primary: .connect, primaryEnabled: false, canRefresh: true, manageEnabled: true, failure: reason)
        try await HostedWindow.run(width: 393, height: 852, Self.rows(gated, calls: calls)) { window in
            try await window.wait("the disabled action") { Self.node(".primary", in: window) != nil }
            let primary = try #require(Self.node(".primary", in: window))
            #expect(primary.label == "Continue to Garmin Connect" && primary.traits.contains([.button, .notEnabled]))
            _ = primary.activate()
            try await window.settle()
            #expect(calls.made.isEmpty)
            #expect(Self.node(".note", in: window)?.label == reason)
            #expect(Self.node(".disconnect", in: window) == nil)
        }
    }

    @Test("At the largest text size the rows keep their targets and their words")
    func largeText() async throws {
        let summary = Summary(status: .waitingForData, notes: ["Direct · Sleep and HRV", Self.text("arrives_on_garmin_schedule")],
                              canRefresh: true, canDisconnect: true, manageEnabled: true)
        let view = ScrollView { Self.rows(summary, calls: Calls(), language: "de") }
        try await HostedWindow.run(width: 320, height: 852, typeSize: .accessibility3, view) { window in
            try await window.wait("the rows") { Self.node(in: window) != nil && Self.node(".manage", in: window) != nil }
            let status = try #require(Self.node(in: window))
            #expect(status.label.contains("Verbunden · Daten werden erwartet") && status.frame.width <= 321)
            let manage = try #require(Self.node(".manage", in: window))
            #expect(manage.frame.height >= 44 && manage.frame.width <= 321)
        }
    }

    @Test(arguments: ["de_US", "en_US"])
    func morningDeliveryAndEveningWatchSync(language: String) async throws {
        let locale = Locale(identifier: language)
        let now = Date.now
        let earlier = now.addingTimeInterval(-14 * 3600)
        var link = DirectConnection(provider: "garmin", status: "connected", connectedAt: earlier.addingTimeInterval(-86400),
                                    lastDataAt: earlier, provides: ["sleep", "hrv"], history: "none")
        for state in [DeliveryState.applied, .processing, .failed] {
            let receipt = state == .applied ? earlier : now
            link.deliveries = .init(state: "known", kinds: [.init(kind: "hrv", state: state, at: receipt),
                                                           .init(kind: "sleep", state: .applied, at: earlier)], lastAppliedAt: earlier)
            let result = Live.summary(Self.facts(Self.row(link)), locale: locale)
            let view = ScrollView {
                Self.rows(result, calls: Calls(), language: language).padding(14)
            }.background(DirectionColor.cloud.ignoresSafeArea())
            try await HostedWindow.run(width: 393, height: 852, view) { window in
                try await window.wait("Garmin delivery and storage times") { Self.node(in: window) != nil }
                let status = try #require(Self.node(in: window))
                #expect(status.label.contains(language == "de_US" ? "deine Uhr" : "your watch"))
                #expect(status.label.contains(DirectionDetailFormat.sourceStamp(receipt, locale: locale)))
                #expect(status.label.contains(DirectionDetailFormat.sourceStamp(earlier, locale: locale)))
                let manage = try #require(Self.node(".manage", in: window))
                #expect(manage.frame.minY >= status.frame.maxY - 1 && manage.frame.height >= 44)
                let folder = DirectionSources.repo.appendingPathComponent("build/GarminPreview")
                if FileManager.default.fileExists(atPath: folder.path) {
                    try await window.settle()
                    let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                        window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                    }
                    try #require(image.pngData()).write(to: folder.appendingPathComponent("\(state.rawValue)-\(language).png"))
                }
            }
        }
    }

    @Test func germanDeliveryRows() async throws {
        let date = Date.now.addingTimeInterval(-3600)
        var connection = DirectConnection(provider: "garmin", status: "connected", connectedAt: date.addingTimeInterval(-86400),
                                          lastDataAt: date, provides: ["sleep", "hrv"], history: "none")
        connection.deliveries = .init(state: "known", kinds: [.init(kind: "hrv", state: .held, at: date),
                                                               .init(kind: "sleep", state: .applied, at: date)], lastAppliedAt: date)
        let summary = Live.summary(Self.facts(Self.row(connection)), locale: Locale(identifier: "de_US"))
        let view = Self.rows(summary, calls: Calls(), language: "de").padding(14).background(DirectionColor.cloud)
        try await HostedWindow.run(width: 390, height: 600, view) { window in
            try await window.wait("delivery status") { Self.node(in: window) != nil }
            let status = try #require(Self.node(in: window))
            #expect(status.label.contains("HRV") && status.label.contains("Schlaf"))
            #expect(status.label.contains("Zuletzt erfolgreich verarbeitet"))
            #expect(!status.label.contains("AM") && !status.label.contains("PM"))
            let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent().appendingPathComponent("build/GarminPreview")
            if FileManager.default.fileExists(atPath: folder.path) {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                try image.pngData()?.write(to: folder.appendingPathComponent("delivery.png"))
            }
        }
    }

    @Test func germanDataCardAtAccessibilitySize() async throws {
        let calls = Calls()
        let summary = Summary(status: .notConnected, primary: .connect, primaryEnabled: true)
        let view = Self.rows(summary, calls: calls, language: "de")
        try await HostedWindow.run(width: 320, height: 852, typeSize: .accessibility3, view) { window in
            try await window.wait("Connect") { Self.node(".primary", in: window) != nil }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window, language: "de")
            let cancel = try #require(Self.cardAction("cancel", in: window))
            #expect(cancel.frame.height >= 44 && cancel.frame.width <= 321)
            try #require(cancel.activate())
            try await window.wait("the card closed") { window.presentedView == nil }
            #expect(calls.made.isEmpty)
        }
    }

    // MARK: the live entry

    @MainActor final class Connections: DirectConnectionsAPI {
        var connections: [DirectConnection] = []
        var accepting = true
        var deregistered: Bool? = true
        private(set) var lists = 0
        private(set) var starts = 0
        private(set) var deletions = 0
        private(set) var confirmations: [String] = []
        let now: Date

        init(now: Date) {
            self.now = now
        }

        func directConnections() async throws -> DirectConnectionsResponse {
            lists += 1
            return DirectConnectionsResponse(connections: connections, available: accepting ? [DirectionLiveDirectConnectionTests.offer()] : [],
                                             providers: [.init(provider: "garmin", availability: accepting ? "available" : "partner_onboarding")])
        }

        func startDirectConnection(_: String) async throws -> DirectConnectionStart {
            starts += 1
            guard let url = URL(string: "https://provider.example/authorize") else { throw DirectConnectionFailure.invalidResponse }
            return DirectConnectionStart(authorizeUrl: url, expiresAt: now.addingTimeInterval(600))
        }

        func confirmDirectConnection(_ provider: String, ticket: String) async throws -> DirectConnection {
            confirmations.append(ticket)
            let connection = DirectConnection(provider: provider, status: "connected", connectedAt: now, lastDataAt: nil,
                                              provides: ["sleep", "hrv"], history: "none")
            connections = [connection]
            return connection
        }

        func deleteDirectConnection(_: String) async throws -> DirectConnectionDeleted {
            deletions += 1
            connections = []
            return DirectConnectionDeleted(status: "disconnected", deregistered: deregistered, dataDeleted: true)
        }
    }

    @MainActor final class Browser: DirectConnectionBrowser {
        private var response: CheckedContinuation<URL, Error>?
        private(set) var cancelled = false
        var isOpen: Bool { response != nil }

        func authorize(_: URL) async throws -> URL {
            try await withCheckedThrowingContinuation { response = $0 }
        }

        func answer(_ url: URL) {
            let waiting = response
            response = nil
            waiting?.resume(returning: url)
        }

        func cancel() {
            cancelled = true
            let waiting = response
            response = nil
            waiting?.resume(throwing: CancellationError())
        }
    }

    @MainActor private struct Entry {
        let rig: DirectionProfileTestRig
        let api: Connections
        let browser: Browser
        let gate: UploadGate?

        func view(comingSoon: Bool = false) -> some View {
            let env = rig.env
            let owner = AccountBinding(env)
            return rig.hosting(DirectionCard {
                DirectionLiveDirectConnection(comingSoon: comingSoon, isCurrent: { owner.isCurrent(in: env) }, shareGate: { [gate] in gate },
                                              api: api, browser: { [browser] in browser })
            }
            .directionPresented()
            .environment(\.scenePhase, .active))
        }
    }

    private static func entry(rollout: Bool = true, gate: UploadGate? = nil) async throws -> Entry {
        let rig = DirectionProfileTestRig(flags: rollout ? [.connectGarmin: true] : [:])
        await rig.ready()
        try #require(rig.auth.accountID != nil && !rig.env.isDemo && rig.env.connectivity.isOnline)
        #expect(Live.isEnabled(in: rig.env) == rollout)
        return Entry(rig: rig, api: Connections(now: rig.clock.now()), browser: Browser(), gate: gate)
    }

    private static func callback() throws -> URL {
        try #require(URL(string: "ryft://connect/garmin?status=ok&ticket=\(ticket)"))
    }

    private static func run(_ entry: Entry, comingSoon: Bool = false, body: (HostedWindow) async throws -> Void) async throws {
        try await HostedWindow.run(width: 393, height: 852, usesPreviewEnvironment: false, entry.view(comingSoon: comingSoon), body: body)
    }

    @Test("With the rollout off or held back, Devices checks for management only and hides the offer",
          arguments: [false, true])
    func rolloutOffReadsOnlyForManagement(heldBack: Bool) async throws {
        let entry = try await Self.entry(rollout: heldBack)
        try await Self.run(entry, comingSoon: heldBack) { window in
            // The hidden row still reads once, so a connection this account holds would appear with its Disconnect.
            // Nothing held and nothing offered: no Garmin row (D13) before, during or after the read.
            var appeared = false
            try await window.wait("the management read") {
                appeared = appeared || Self.node(in: window) != nil
                return entry.api.lists == 1
            }
            try await window.settle()
            #expect(!appeared && Self.node(in: window) == nil)
            #expect(entry.api.lists == 1 && entry.api.starts == 0 && !entry.browser.isOpen)
            let tag = DirectionComingSoonTag.title(locale: entry.rig.locale)
            #expect(!window.nodes().contains { $0.label.contains("Garmin") || $0.label.contains(tag) })
            #expect(Self.node(".primary", in: window) == nil && Self.node(".manage", in: window) == nil)
        }
    }

    @Test(arguments: ["connected", "needs_reauth"])
    func rolloutOffStillAllowsDisconnect(status: String) async throws {
        let entry = try await Self.entry(rollout: false, gate: .gate(.consentRequired))
        entry.api.connections = [Self.connection(status)]
        entry.api.accepting = false
        try await Self.run(entry, comingSoon: true) { window in
            try await window.wait("existing connection") { Self.node(".manage", in: window) != nil }
            #expect(entry.api.lists == 1 && Self.node(".primary", in: window) == nil)
            try #require(Self.node(".manage", in: window)?.activate() == true)
            try await window.wait("Disconnect") { Self.node(".disconnect", in: window)?.isEnabled == true }
            try #require(Self.node(".disconnect", in: window)?.activate() == true)
            try await window.wait("confirm disconnect") { Self.confirmation(in: window) != nil }
            try await window.waitForTransitions()
            #expect(entry.api.deletions == 0)
            try #require(Self.confirmation(in: window)?.activate() == true)
            try await window.wait("the connection was removed") {
                entry.api.deletions == 1 && Self.node(".manage", in: window) == nil
            }
            #expect(entry.api.starts == 0 && !entry.browser.isOpen && entry.api.confirmations.isEmpty)
        }
    }

    @Test func cancellingReconnectCardLeavesTheGrantAlone() async throws {
        let entry = try await Self.entry()
        entry.api.connections = [Self.connection("needs_reauth")]
        try await Self.run(entry) { window in
            try await window.wait("Reconnect") { Self.node(".primary", in: window)?.isEnabled == true }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            try #require(Self.cardAction("cancel", in: window)?.activate() == true)
            try await window.wait("the card closed") { window.presentedView == nil }
            try await window.waitForTransitions()
            #expect(entry.api.starts == 0 && entry.api.deletions == 0 && !entry.browser.isOpen)
            #expect(entry.api.connections.first?.status == "needs_reauth")
        }
    }

    @Test func switchingAccountsDismissesTheCardWithoutAuthorization() async throws {
        let entry = try await Self.entry()
        try await Self.run(entry) { window in
            try await window.wait("Connect") { Self.node(".primary", in: window)?.isEnabled == true }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            try await entry.rig.switchToB()
            try await window.wait("the previous account’s card closes") { window.presentedView == nil }
            try await window.waitForTransitions()
            #expect(entry.api.lists == 1 && entry.api.starts == 0 && !entry.browser.isOpen)
            #expect(Self.node(".primary", in: window) == nil)
        }
    }

    @Test("The devices input offers the entry only to a signed-in account whose adapter passes the upload gate")
    func entryIsWiredThroughTheProfileAdapter() async throws {
        let rig = DirectionProfileTestRig()
        await rig.ready()
        let devices = DirectionLiveDevices(state: rig.state, model: rig.screens.profile, locale: rig.locale)
        #expect(devices.input(openHealth: {}).directConnection == nil)
        #expect(devices.input(openHealth: {}, directGate: { nil }).directConnection != nil)
        #expect(rig.input().devices?.directConnection != nil)
    }

    @Test("Opening the page reads the status once and starts nothing; the tap connects, and the server's confirmation decides the status")
    func connectFromTheTapOnly() async throws {
        let entry = try await Self.entry()
        try await Self.run(entry) { window in
            try await window.wait("the offer") { Self.node(".primary", in: window)?.isEnabled == true }
            #expect(entry.api.lists == 1 && entry.api.starts == 0 && !entry.browser.isOpen, "no authorization starts on its own")
            #expect(Self.node(in: window)?.label.contains("Not connected") == true)
            #expect(Self.node(".primary", in: window)?.label == "Continue to Garmin Connect")

            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            #expect(entry.api.starts == 0 && !entry.browser.isOpen)
            try await Self.continueFromCard(in: window)
            try await window.wait("the provider's page is asked for") { entry.browser.isOpen }
            #expect(entry.api.starts == 1 && entry.api.confirmations.isEmpty)
            #expect(Self.node(in: window)?.label.contains("Not connected") == true, "nothing is connected until the server confirms")

            entry.browser.answer(try Self.callback())
            try await window.wait("the server confirmed") {
                Self.node(in: window)?.label.contains("Connected · Waiting for data") == true && Self.node(".primary", in: window) == nil
            }
            #expect(entry.api.confirmations == [Self.ticket] && entry.api.starts == 1)
            #expect(Self.node(in: window)?.label.contains("Last saved in RYFT") == false, "no data is claimed before any arrived")
        }
    }

    @Test func aPreviousAuthorizationCannotResumeAfterWithdrawalAndReopening() async throws {
        let entry = try await Self.entry()
        try await Self.run(entry) { window in
            try await window.wait("the offer") { Self.node(".primary", in: window)?.isEnabled == true }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            try await Self.continueFromCard(in: window)
            try await window.wait("the browser") { entry.browser.isOpen }
            let env = entry.rig.env
            let revision = env.consent.withdrawalRevision
            env.consent.withdrawalUnresolved(since: entry.rig.clock.now())
            env.consent.setWithdrawalHolds(upload: nil, analytics: nil)
            try #require(env.consent.withdrawalRevision != revision)
            entry.browser.answer(try Self.callback())
            try await window.wait("the request has ended") {
                !entry.api.confirmations.isEmpty || Self.node(".primary", in: window)?.isEnabled == true
            }
            #expect(entry.api.confirmations.isEmpty && entry.api.connections.isEmpty)
        }
    }

    @Test("Cancelling the provider's page leaves the account as it was, with no error and no confirmation")
    func cancelledAuthorization() async throws {
        let entry = try await Self.entry()
        try await Self.run(entry) { window in
            try await window.wait("the offer") { Self.node(".primary", in: window)?.isEnabled == true }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            #expect(entry.api.starts == 0 && !entry.browser.isOpen)
            try await Self.continueFromCard(in: window)
            try await window.wait("the provider's page is open") { entry.browser.isOpen }
            entry.browser.cancel()
            try await window.wait("the action is offered again") { Self.node(".primary", in: window)?.isEnabled == true }
            #expect(entry.api.confirmations.isEmpty && entry.api.connections.isEmpty)
            #expect(Self.node(".note", in: window) == nil)
            #expect(Self.node(in: window)?.label.contains("Not connected") == true)
        }
    }

    @Test("Another account behind the provider's page ends the authorization: its answer is never confirmed")
    func accountSwitchDiscardsTheAnswer() async throws {
        let entry = try await Self.entry()
        try await Self.run(entry) { window in
            try await window.wait("the offer") { Self.node(".primary", in: window)?.isEnabled == true }
            try #require(Self.node(".primary", in: window)?.activate() == true)
            try await Self.checkDataCard(in: window)
            #expect(entry.api.starts == 0 && !entry.browser.isOpen)
            try await Self.continueFromCard(in: window)
            try await window.wait("the provider's page is open") { entry.browser.isOpen }

            try await entry.rig.switchToB()
            try await window.wait("the page is closed for the account that left") { entry.browser.cancelled && !entry.browser.isOpen }
            entry.browser.answer(try Self.callback())
            try await window.settle()
            #expect(entry.api.confirmations.isEmpty && entry.api.connections.isEmpty)
            #expect(Self.node(".primary", in: window) == nil, "the next account sees none of its predecessor's offer")
        }
    }

    @Test("A closed gate blocks a new authorization and leaves Disconnect open; Disconnect deletes once, after the question")
    func gateBlocksConnectNotDisconnect() async throws {
        let blocked = try await Self.entry(gate: .gate(.consentRequired))
        try await Self.run(blocked) { window in
            try await window.wait("the offer, held") { Self.node(".primary", in: window) != nil && blocked.api.lists == 1 }
            let primary = try #require(Self.node(".primary", in: window))
            #expect(!primary.isEnabled)
            _ = primary.activate()
            try await window.settle()
            #expect(blocked.api.starts == 0 && !blocked.browser.isOpen)
            #expect(Self.node(".note", in: window)?.label == DirectConnectionFailure.consent.message)
        }

        let connected = try await Self.entry(gate: .gate(.consentRequired))
        connected.api.connections = [Self.connection()]
        connected.api.deregistered = false
        try await Self.run(connected) { window in
            try await window.wait("the connection") { Self.node(in: window)?.label.contains("Last saved in RYFT") == true }
            #expect(Self.node(".primary", in: window) == nil)
            try #require(Self.node(".manage", in: window)?.activate() == true)
            try await window.wait("Disconnect") { Self.node(".disconnect", in: window)?.isEnabled == true }
            try #require(Self.node(".disconnect", in: window)?.activate() == true)
            try await window.wait("the question") { Self.confirmation(in: window) != nil }
            try await window.waitForTransitions()
            #expect(connected.api.deletions == 0)
            try #require(Self.confirmation(in: window)?.activate() == true)
            // The connector's own sentence, in whatever language the test host runs.
            let pending = String(localized: "Disconnected from RYFT. Revoking access at the provider is still pending.")
            try await window.wait("disconnected") {
                connected.api.deletions == 1 && Self.node(in: window)?.label.contains(pending) == true
            }
            #expect(connected.api.starts == 0, "disconnecting never starts a new authorization")
            #expect(Self.node(".disconnect", in: window) == nil)
        }
    }
}
#endif
