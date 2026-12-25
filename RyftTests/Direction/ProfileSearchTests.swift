#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
@Suite("Direction Profile search", .serialized)
struct ProfileSearchTests {
    private func index(_ language: String, available: [ProfileSearchID] = ProfileSearchID.allCases, demo: Bool = true) -> ProfileSearchIndex {
        let locale = Locale(identifier: language)
        return ProfileSearchIndex(available: available, title: { DirectionDetailFormat.text($0.profileTitleKey, locale: locale) },
                                  locale: locale, demo: demo)
    }

    @Test func localizedPrefixAndStableOrder() {
        let de = index("de", available: Array(ProfileSearchID.allCases.reversed()) + [.devices, .scores])
        #expect(de.results(for: "Schlaf") == [.sleep, .alerts, .scores])
        #expect(de.results(for: "Ruhezeit") == [.buddy, .alerts])
        #expect(de.results(for: " Apple   HEALTH ") == [.health, .devices, .training])
        #expect(de.results(for: "health\napple") == [.devices, .training, .health])
        #expect(de.results(for: "Stress\tKoffein") == [.journal])
        #expect(de.results(for: "Koffein Hilfe") == [])
        #expect(de.results(for: " \t\n ") == nil)
        #expect(de.results(for: "xyzzy") == [])
        #expect(de.results(for: ".*") == [])
        #expect(de.results(for: "Größe") == [.body, .units])
        #expect(de.results(for: "GROSSE") == [.body, .units])
        #expect(de.results(for: "groesse") == [.body, .units])
        for kind in CompanionKind.allCases {
            #expect(de.results(for: kind.name)?.contains(.buddy) == true)
        }
        let en = index("en")
        #expect(en.results(for: "Sleep") == [.sleep, .alerts, .scores])
        #expect(en.results(for: "quiet hours") == [.buddy, .alerts])
        #expect(en.results(for: "caféine") == [])
        #expect(en.results(for: "cafféine Stress") == [.journal])
        #expect(en.results(for: "Schlaf") == [])
    }

    @Test func availabilityAndPrivacy() {
        let live = index("de", available: [.devices, .training, .alerts, .privacy, .body, .units, .plus], demo: false)
        for query in ["Apple Health", "Pli", "App Symbol", "Schlaf", "Export", "Konto löschen", "automatisch weiter",
                      "Wochenrückblick", "07:15", "84 kg", "anna@example.org", "zugestimmt"] {
            #expect(live.results(for: query) == [])
        }
        #expect(live.results(for: "imperial") == [.units])
        #expect(index("de", available: []).results(for: "imperial") == [])
        #expect(index("de", available: [.alerts]).results(for: "Ruhezeit") == [.alerts])
    }

    @Test func actionResultsAreNotExecutableRoutes() {
        let de = index("de")
        #expect(de.results(for: "Konto löschen") == [.delete])
        #expect(de.results(for: "Daten exportieren") == [.export])
        #expect(de.results(for: "Abmelden") == [.logout])
        let en = index("en")
        #expect(en.results(for: "delete account") == [.delete])
        #expect(en.results(for: "sign out") == [.logout])
        for id: ProfileSearchID in [.delete, .export, .logout] {
            #expect(id.route == nil)
        }
        for id in ProfileSearchID.allCases {
            if let route = id.route { #expect(ProfileSearchID(route: route) == id) }
        }
    }

    @Test func returnUsesSeparateOffsetsAndNearestAvailableTarget() {
        var overview = ProfileSearchState()
        var settings = ProfileSearchState()
        overview.focused = true
        overview.change(to: "  ", offset: 19)
        overview.change(to: "Sch", offset: 44)
        overview.change(to: "Schlaf", offset: 0)
        overview.leave(for: .alerts, matches: [.sleep, .alerts, .scores], offset: 99)
        settings.change(to: "Watch", offset: 10)
        #expect(!overview.focused && overview.returning)
        #expect(overview.query == "Schlaf" && overview.baseOffset == 44 && overview.resultsOffset == 99)
        #expect(overview.restoredSelection(in: [.alerts, .scores]) == .alerts)
        #expect(overview.restoredSelection(in: [.sleep, .scores]) == .scores)
        #expect(overview.restoredSelection(in: [.sleep]) == .sleep)
        #expect(overview.restoredSelection(in: []) == nil)
        overview.restored()
        #expect(!overview.returning)
        overview.focused = true
        overview.change(to: "", offset: 20)
        #expect(overview.focused && overview.baseOffset == 44 && overview.lastSelected == nil)
        #expect(settings.query == "Watch" && settings.baseOffset == 10)
    }
}
#endif
