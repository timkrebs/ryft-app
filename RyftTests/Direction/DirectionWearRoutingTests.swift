import Foundation
import Testing
@testable import Ryft

/// "What do you wear?" as values (docs/work/2026-12-23-direction-week/design.md §E, ticket T4): the six rows, the line that
/// says which way each takes for the account, where a tap leads and what it stores. `direct` is the set of makers whose own
/// connection the account is offered; the live layer builds it from `connect.garmin` and `connect.suunto` and the server's answer
/// (`DirectionLiveHostedTests`). Here it is given.
@MainActor
@Suite("Direction wear routing")
struct DirectionWearRoutingTests {
    typealias Routing = DirectionWearRouting

    private static let makers: [DirectionWearable] = [.garmin, .suunto]
    nonisolated static let everySet: [Set<DirectionWearable>] = [[], [.garmin], [.suunto], [.garmin, .suunto], Set(DirectionWearable.allCases)]

    // MARK: rows

    @Test("Six rows in the brief's order, with stable identifiers; Oura and Polar are not among them")
    func rowsAndIdentifiers() {
        for direct in Self.everySet {
            let rows = Routing.rows(direct: direct)
            #expect(rows.map(\.choice) == [.appleWatch, .garmin, .suunto, .appleHealth, .other, .noDevice])
            #expect(rows.map(\.identifier) == ["wear.tile.apple_watch", "wear.tile.garmin", "wear.tile.suunto", "wear.tile.apple_health",
                                               "wear.tile.other", "wear.tile.no-device"])
            #expect(Set(rows.map(\.id)).count == rows.count)
        }
        #expect(DirectionWearable(rawValue: "oura") == nil && DirectionWearable(rawValue: "polar") == nil)
        #expect(Set(DirectionWearable.allCases) == Set(Routing.order))
        #expect(DirectionWearable.directProviders == Self.makers)
    }

    // MARK: no maker offered (both rollouts off)

    @Test("With no maker offered, Garmin and Suunto have no direct destination: each goes through Apple Health and says so")
    func nothingOffered() {
        for maker in Self.makers {
            #expect(Routing.destination(for: maker, direct: []) == .alternative)
            #expect(Routing.path(for: maker, direct: []) == .viaAppleHealth)
        }
        let rows = Routing.rows(direct: [])
        #expect(DirectionWearable.allCases.allSatisfy { Routing.destination(for: $0, direct: []) != .direct })
        #expect(rows.map(\.path) == [.viaAppleHealth, .viaAppleHealth, .viaAppleHealth, .fromPhone, .viaAppleHealth, .fewerReadings])
        #expect(!rows.contains { $0.path == .checkConnection })
    }

    // MARK: a maker offered (its rollout on)

    @Test("An offered maker opens its own page and says the connection is checked; the other maker is unchanged",
          arguments: [DirectionWearable.garmin, .suunto])
    func oneOffered(maker: DirectionWearable) throws {
        let other = try #require(Self.makers.first { $0 != maker })
        #expect(Routing.destination(for: maker, direct: [maker]) == .direct)
        #expect(Routing.path(for: maker, direct: [maker]) == .checkConnection)
        #expect(Routing.destination(for: other, direct: [maker]) == .alternative)
        #expect(Routing.path(for: other, direct: [maker]) == .viaAppleHealth)
        let checked = Routing.rows(direct: [maker]).filter { $0.path == .checkConnection }.map(\.choice)
        #expect(checked == [maker])
    }

    @Test("With both offered the rows read as Figma S14 draws them")
    func bothOffered() {
        let rows = Routing.rows(direct: [.garmin, .suunto])
        #expect(rows.map(\.path) == [.viaAppleHealth, .checkConnection, .checkConnection, .fromPhone, .viaAppleHealth, .fewerReadings])
        #expect(Routing.destination(for: .garmin, direct: [.garmin, .suunto]) == .direct)
        #expect(Routing.destination(for: .suunto, direct: [.garmin, .suunto]) == .direct)
    }

    @Test("Only a maker with a connection of its own can be direct, whatever the set holds", arguments: everySet)
    func theOthersNeverChange(direct: Set<DirectionWearable>) {
        for choice in [DirectionWearable.appleWatch, .appleHealth, .other] {
            #expect(Routing.destination(for: choice, direct: direct) == .appleHealth)
        }
        #expect(Routing.destination(for: .noDevice, direct: direct) == .noDevice)
        #expect(Routing.path(for: .appleWatch, direct: direct) == .viaAppleHealth)
        #expect(Routing.path(for: .other, direct: direct) == .viaAppleHealth)
        #expect(Routing.path(for: .appleHealth, direct: direct) == .fromPhone)
        #expect(Routing.path(for: .noDevice, direct: direct) == .fewerReadings)
    }

    @Test("A row's line always matches where its tap leads", arguments: everySet)
    func lineAndDestinationAgree(direct: Set<DirectionWearable>) {
        for row in Routing.rows(direct: direct) {
            let destination = Routing.destination(for: row.choice, direct: direct)
            #expect((row.path == .checkConnection) == (destination == .direct), "\(row.choice)")
            #expect((row.path == .fewerReadings) == (destination == .noDevice), "\(row.choice)")
        }
    }

    // MARK: direct connection

    private static func answer(_ status: String? = nil, accepting: Bool = true) -> DirectConnectionsResponse {
        let readings = ["hrv", "sleep"]
        let connection = status.map {
            DirectConnection(provider: "garmin", status: $0, connectedAt: .distantPast, lastDataAt: nil, provides: readings, history: "none")
        }
        return .init(connections: [connection].compactMap { $0 },
                     available: [.init(provider: "garmin", provides: readings, history: "none", accepting: accepting)], providers: [])
    }

    @Test("The account's offer, connection and failures determine the next action")
    func directActions() {
        typealias Live = DirectionLiveWearDirect
        let held = Live.stage(for: .garmin, response: Self.answer("connected"), online: true)
        #expect(held == .connected && held.actionKey(for: .garmin, failed: false) == "continue")
        #expect(Live.stage(for: .garmin, response: Self.answer("connected"), online: false, loadFailure: .offline) == .connected)
        for status in ["needs_reauth", "revoked"] {
            let stage = Live.stage(for: .garmin, response: Self.answer(status), online: true)
            #expect(stage.actionKey(for: .garmin, failed: false) == "direct_reconnect_garmin")
        }
        let failed = Live.stage(for: .garmin, response: Self.answer(), online: true, actionFailure: .denied)
        #expect(failed == .offered && failed.actionKey(for: .garmin, failed: true) == "try_again")
        #expect(Live.stage(for: .garmin, response: nil, online: true, loadFailure: .retry) == .retry)
        #expect(Live.stage(for: .garmin, response: Self.answer(), online: true, actionFailure: .capacity) == .full)
        #expect(Live.stage(for: .suunto, response: Self.answer("connected"), online: true) == .unavailable)
    }

    @Test("A full provider explains capacity and takes the Apple Health path, even after revocation")
    func capacity() {
        for answer in [Self.answer(accepting: false), Self.answer("revoked", accepting: false)] {
            let stage = DirectionLiveWearDirect.stage(for: .garmin, response: answer, online: true)
            #expect(stage == .full && !stage.checksConnection)
            #expect(stage.actionKey(for: .garmin, failed: false) == "wear_alternative_continue")
        }
    }

    @Test("After Not now a selection needs confirmation or received data", arguments: ["garmin", "suunto"])
    func declinedFallback(_ id: String) {
        typealias Inputs = DirectionLiveInputs
        let trackers = [id]
        #expect(!Inputs.hasDataSource(trackers: trackers, healthDeclined: true, backfillDone: false, receivedHealthData: false))
        #expect(Inputs.hasDataSource(trackers: trackers, healthDeclined: true, backfillDone: false, receivedHealthData: true))
        #expect(Inputs.hasDataSource(trackers: trackers, healthDeclined: false, backfillDone: true, receivedHealthData: false))
        let source = SyncSource(source: id, lastSyncAt: nil, status: .pending, reason: nil)
        let error = SyncSource(source: id, lastSyncAt: nil, status: .error, reason: "needs_reauth")
        #expect(Inputs.confirmedDirect(trackers: trackers, connections: [], sources: [source]))
        #expect(!Inputs.confirmedDirect(trackers: trackers, connections: [], sources: [error]))
        #expect(!Inputs.confirmedDirect(trackers: ["apple_watch"], connections: [], sources: [source]))
        for status in ["connected", "needs_reauth", "revoked"] {
            let connection = DirectConnection(provider: id, status: status, connectedAt: .distantPast, lastDataAt: nil, provides: [], history: "none")
            let confirmed = Inputs.confirmedDirect(trackers: trackers, connections: [connection], sources: [])
            #expect(confirmed == (status == "connected"))
            #expect(Inputs.hasDataSource(trackers: trackers, healthDeclined: true, backfillDone: false,
                                         receivedHealthData: false, confirmedDirect: confirmed) == confirmed)
        }
    }

    @Test("The data card lists only the offered readings in the reader's language", arguments: ["en", "de"])
    func dataCard(_ language: String) throws {
        let locale = Locale(identifier: language)
        let provides = try #require(Self.answer().available.first?.provides)
        let readings = DirectionLiveWearDirect.readings(provides)
        #expect(readings == [.sleep, .hrv])
        for suunto in [true, false] {
            let rows = DirectionOnboardingCopy.directDataRows(locale: locale, suunto: suunto, readings: readings)
            try #require(rows.count == 4)
            #expect(rows[1].subtitle == (language == "de" ? "Schlaf und HRV" : "Sleep and HRV"))
            let single = DirectionOnboardingCopy.directDataRows(locale: locale, suunto: suunto, readings: [.hrv])
            #expect(single[1].subtitle == "HRV")
            #expect(DirectionOnboardingCopy.directDataRows(locale: locale, suunto: suunto, readings: []).count == 3)
        }
    }

    // MARK: what is stored

    @Test("Apple Health claims no device, no watch is the phone alone, and every other row stores its own catalogue id")
    func claims() {
        #expect(Routing.claim(for: .appleHealth) == .nothing)
        #expect(Routing.claim(for: .noDevice) == .phoneOnly)
        #expect(Routing.claim(for: .appleWatch) == .device("apple_watch"))
        #expect(Routing.claim(for: .garmin) == .device("garmin"))
        #expect(Routing.claim(for: .suunto) == .device("suunto"))
        #expect(Routing.claim(for: .other) == .device("other"))
    }

    @Test("Every stored id is in the bundled catalogue, and so are the ids an earlier build stored for Oura and Polar")
    func storedIDsAreCatalogued() {
        for choice in DirectionWearable.allCases {
            if case .device(let id) = Routing.claim(for: choice) { #expect(TrackerCatalog.bundled.tracker(id) != nil, "\(id)") }
        }
        #expect(TrackerCatalog.bundled.tracker("oura") != nil && TrackerCatalog.bundled.tracker("polar") != nil)
        #expect(TrackerCatalog.bundled.tracker(TrackerSelectionStore.iPhone) != nil)
    }

    // MARK: the no-watch page's cards

    typealias Features = DirectionNoDeviceFeatures

    @Test("Nothing on: no cards. A card appears only for a feature that is on")
    func onlyWhatIsOn() {
        #expect(Features().rows.isEmpty)
        #expect(Features(strength: true).rows.map(\.kind) == [.workouts])
        #expect(Features(activities: true).rows.map(\.kind) == [.workouts])
        #expect(Features(journal: true).rows.map(\.kind) == [.journal])
        #expect(Features(sleep: true).rows.map(\.kind) == [.sleep])
        #expect(Features(checkIn: true).rows.map(\.kind) == [.checkIn])
        #expect(Features(journal: true, sleep: true).rows.map(\.kind) == [.journal, .sleep])
        let all = Features(strength: true, activities: true, journal: true, sleep: true, checkIn: true).rows
        #expect(all.map(\.kind) == [.workouts, .journal, .sleep, .checkIn])
        #expect(all.map(\.identifier) == ["wear.noDevice.works.workouts", "wear.noDevice.works.journal", "wear.noDevice.works.sleep",
                                          "wear.noDevice.works.check-in"])
    }

    @Test("The first card says exactly what can be logged: sets and reps, activities, or both")
    func workoutsCard() {
        #expect(Features(strength: true).rows.first.map { [$0.title, $0.detail] } == ["wear_works_workouts", "wear_works_workouts_detail"])
        #expect(Features(activities: true).rows.first.map { [$0.title, $0.detail] } == ["wear_works_activities", "wear_works_activities_detail"])
        #expect(Features(strength: true, activities: true).rows.first.map { [$0.title, $0.detail] }
            == ["wear_works_workouts", "wear_works_workouts_and_activities"])
    }

    @Test("As drawn (S15): workouts, journal and sleep")
    func asDrawn() {
        let rows = Features(strength: true, journal: true, sleep: true).rows
        #expect(rows.map(\.title) == ["wear_works_workouts", "wear_works_journal", "wear_works_sleep"])
        #expect(rows.map(\.detail) == ["wear_works_workouts_detail", "wear_works_journal_detail", "wear_works_sleep_detail"])
    }

    // MARK: words

    /// Every key the chooser, the no-watch page and the Apple Health page can show.
    private static var keys: [String] {
        let paths = DirectionWearPath.allCases.map(\.key)
        var features: Set<String> = []
        for strength in [false, true] {
            for activities in [false, true] {
                for row in Features(strength: strength, activities: activities, journal: true, sleep: true, checkIn: true).rows {
                    features.formUnion([row.title, row.detail])
                }
            }
        }
        let pages = ["wear_eyebrow", "wear_title", "wear_lead", "wear_other_device", "wear_no_watch", "wear_direct_checking",
                     "wear_choose_other", "wear_no_watch_eyebrow", "wear_no_watch_title", "wear_no_watch_lead", "wear_no_watch_note",
                     "wear_alternative_eyebrow", "wear_alternative_title", "wear_alternative_lead", "wear_alternative_how",
                     "wear_alternative_todo", "wear_alternative_continue", "apple_health", "profile_apple_watch", "profile_garmin", "suunto",
                     "continue", "diagnostics"]
        return paths + features.sorted() + pages
    }

    @Test("No key of these pages is the Coming soon key, and none of their words say it in either language", arguments: ["en", "de"])
    func noComingSoon(language: String) {
        let locale = Locale(identifier: language)
        let banned = [DirectionUnwiredNotice.localized("coming_soon", locale: locale), "Coming soon", "Demnächst"]
        for key in Self.keys {
            #expect(key != "coming_soon")
            let text = DirectionUnwiredNotice.localized(key, locale: locale)
            #expect(!banned.contains { text.localizedCaseInsensitiveContains($0) }, "\(key): \(text)")
        }
    }

    @Test("The makers that left the chooser are named nowhere in these pages' words", arguments: ["en", "de"])
    func deviceNames(language: String) {
        let locale = Locale(identifier: language)
        for key in Self.keys {
            let text = DirectionUnwiredNotice.localized(key, locale: locale)
            #expect(!["Oura", "Polar"].contains { text.localizedCaseInsensitiveContains($0) }, "\(key): \(text)")
        }
    }

    @Test("Every key of these pages is in the Direction catalog in English and German (after `make direction-strings`)")
    func catalogHoldsEveryKey() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        for key in Self.keys {
            let translations = catalog[key]?["localizations"] as? [String: [String: [String: String]]]
            #expect(translations?["en"]?["stringUnit"]?["value"]?.isEmpty == false, "\(key) has no English")
            #expect(translations?["de"]?["stringUnit"]?["value"]?.isEmpty == false, "\(key) has no German")
        }
    }

    @Test("The German of the drawn pages is Figma's (S14, S15, S22)")
    func germanIsFigmas() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        let drawn = [
            "wear_eyebrow": "Datenquelle", "wear_title": "Was trägst du?", "wear_lead": "Wähle das Gerät, das du am häufigsten trägst.",
            "via_apple_health": "Über Apple Health", "wear_path_check": "Verbindung prüfen", "wear_path_iphone": "Direkt vom iPhone",
            "wear_other_device": "Anderes Gerät", "wear_no_watch": "Ich trage keine Uhr",
            "wear_path_no_watch": "Mit weniger Messwerten starten", "wear_no_watch_eyebrow": "Ohne Uhr",
            "wear_no_watch_title": "Auch ohne Uhr kannst du starten.", "wear_no_watch_lead": "Ein Gerät kannst du später im Profil ergänzen.",
            "wear_works_workouts": "Workouts", "wear_works_workouts_detail": "Sätze und Wiederholungen festhalten",
            "wear_works_journal": "Tagebuch", "wear_works_journal_detail": "Gewohnheiten eintragen",
            "wear_works_sleep": "Schlaf", "wear_works_sleep_detail": "Zeiten von Hand eintragen",
            "wear_no_watch_note": "Ohne Messwerte fehlen dir zum Beispiel die Herzfrequenz und die Schlafphasen.",
            "wear_choose_other": "Anderes Gerät wählen", "wear_alternative_eyebrow": "Verbindung",
            "wear_alternative_title": "Über Apple Health verbinden",
            "wear_alternative_lead": "Eine direkte Verbindung ist für dein Konto gerade nicht verfügbar.",
            "wear_alternative_todo": "Prüfe in deiner Geräte-App, ob sie Daten mit Apple Health teilen kann. Dort kannst du auswählen, was du überträgst.",
            "wear_alternative_continue": "Apple Health nutzen",
        ]
        for (key, german) in drawn {
            let translations = catalog[key]?["localizations"] as? [String: [String: [String: String]]]
            #expect(translations?["de"]?["stringUnit"]?["value"] == german, "\(key)")
        }
    }
}
