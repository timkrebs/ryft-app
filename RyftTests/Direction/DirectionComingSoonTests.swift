#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Direction Coming soon")
struct DirectionComingSoonTests {
    @Test("An absent availability input marks nothing")
    func defaultsAreEmpty() {
        let state = DirectionShellState(screen: .device, loading: .none, busySecondsRemaining: 0,
                                        showsAnnouncement: false, showsWhatsNew: false, generation: 0)
        #expect(state.comingSoon.isEmpty)
        #expect(EnvironmentValues().directionComingSoon.isEmpty)
        #expect(DirectionComingSoonArea(rawValue: "unknown") == nil)
    }

    @Test("Debug scenarios mark exactly the five beta exclusions")
    func debugAreas() {

        let store = DirectionScenarioStore(options: .init(), clock: .held)
        for scenario in DirectionScenario.allCases {
            store.scenario = scenario
            #expect(store.shellState.comingSoon == [.fuel, .nutrition, .plus, .ryftAge, .garmin])
        }
    }

    @Test("Only an available card opens its route", arguments: [false, true])
    func routeActivation(comingSoon: Bool) async throws {
        var opened: [DirectionRoute] = []
        let id = "direction.coming-soon.route"
        let entry = Text("daily_balance", tableName: "Direction")
            .frame(width: 80, height: 44)
            .directionRoute(.nutritionScore, id: id, comingSoon: comingSoon)
            .environment(\.directionOpen) { opened.append($0) }
        try await HostedWindow.run(width: 393, height: 852, entry) { window in
            try await window.wait("route card is visible") { window.nodes().contains { $0.identifier == id } }
            let card = try #require(window.nodes().first { $0.identifier == id })
            #expect(card.traits.contains(.button) == !comingSoon)
            if comingSoon { #expect(card.label.hasSuffix(DirectionComingSoonTag.title(locale: .current))) }
            #expect(card.activate() == !comingSoon)
            if !comingSoon { try await window.wait("the route action ran") { opened == [.nutritionScore] } }
            #expect(opened == (comingSoon ? [] : [.nutritionScore]))
        }
    }

    @Test("Fuel remains selectable and announced in both languages",
          arguments: ["en", "de"])
    func tabActivation(language: String) async throws {
        let locale = Locale(identifier: language)
        var active = DirectionTab.today
        let tabs = DirectionTabBar(active: Binding(get: { active }, set: { active = $0 }),
                                   backdrop: DirectionColor.cloud, comingSoon: [.fuel]) {}
            .environment(\.locale, locale)
        try await HostedWindow.run(width: 393, height: 852, tabs) { window in
            let id = "direction.tab.fuel"
            try await window.wait("Fuel tab is visible") { window.nodes().contains { $0.identifier == id } }
            let fuel = try #require(window.nodes().first { $0.identifier == id })
            let expected = language == "de" ? "Demnächst" : "Coming soon"
            let fuelName = Bundle.main.localizedString(forKey: "fuel", value: nil, table: "Direction", localizations: [locale.language])
            #expect(fuel.label == fuelName + ", " + expected)
            #expect(fuel.frame.width >= 44 && fuel.frame.height >= 44)
            #expect(fuel.traits.contains(.button))
            #expect(fuel.activate())
            try await window.wait("Fuel was selected") { active == .fuel }
        }
    }

    @Test("A marked tab still reflects a programmatic selection")
    func programmaticTabSelection() async throws {
        let tabs = DirectionTabBar(active: .constant(.fuel), backdrop: DirectionColor.cloud, comingSoon: [.fuel]) {}
        try await HostedWindow.run(width: 393, height: 852, tabs) { window in
            try await window.wait("Fuel tab is selected") {
                window.nodes().contains { $0.identifier == "direction.tab.fuel" && $0.isSelected }
            }
        }
    }

    @Test("Coming soon is in the Direction catalog in English and German")
    func comingSoonTranslations() throws {
        let catalog = try DirectionStringTableTests.catalogStrings()
        let entry = try #require(catalog["coming_soon"])
        let localizations = try #require(entry["localizations"] as? [String: [String: Any]])
        #expect(DirectionStringTableTests.allValues(try #require(localizations["en"])) == ["Coming soon"])
        #expect(DirectionStringTableTests.allValues(try #require(localizations["de"])) == ["Demnächst"])
    }

    @Test("Only the reviewed numeric names remain in the Direction catalog")
    func noSampleNumbersInKeys() throws {
        var allowed: Set<String> = ["1_what_ryft_processes", "2_why", "3_your_rights", "omega_3", "resting_heart_rate_2", "spo2", "vo2_max"]
        // These are the five named artwork milestones, never live XP or sample measurements.
        for companion in ["bloc", "loop", "moa", "pip", "pli", "zip"] {
            for stage in [1, 5, 10, 20, 30] {
                allowed.insert("companion_detail_\(companion)_\(stage)")
            }
        }
        // Closed sets of reviewed control indices. These identify choices, never measurements.
        for (prefixes, indices) in [
            (["race_header", "race_next", "summit_chip", "summit_next", "summit_plan_proposal"], Array(0 ... 5)),
            (["race_step", "race_talk_prompt"], Array(0 ... 3)),
            (["race_talk_chip"], Array(0 ... 8)),
            (["race_talk_day", "race_week_day", "race_week_full", "summit_plan_day"], Array(0 ... 6)),
            (["race_talk_exp", "race_week_exp", "race_week_distance", "summit_plan_aim", "summit_plan_body",
              "summit_plan_distance", "summit_plan_goal", "summit_plan_next", "summit_plan_race", "summit_plan_title"], Array(0 ... 2)),
            (["race_week_date"], [1, 2, 3]),
            (["summit_plan_logged"], [1, 3, 6]),
            (["summit_plan_phase"], Array(1 ... 8))
        ] {
            for prefix in prefixes {
                for index in indices { allowed.insert("\(prefix)_\(index)") }
            }
        }
        // The menu preview indexes a fixed recipe/ingredient catalog and discrete choices.
        for (prefixes, indices) in [
            (["pantry_chat_clock", "pantry_chat_fish", "pantry_chat_meals", "pantry_chat_quick", "pantry_data_date",
              "pantry_menu_phase", "pantry_menu_switch", "pantry_phase"], Array(0 ... 1)),
            (["pantry_chat_diet", "pantry_chat_focus", "pantry_chat_goal", "pantry_chat_race", "pantry_data_km",
              "pantry_diet", "pantry_focus", "pantry_menu_diet", "pantry_next", "pantry_race", "pantry_tab"], Array(0 ... 2)),
            (["pantry_menu_slot", "pantry_step"], Array(0 ... 3)),
            (["pantry_chat_prompt"], Array(1 ... 3)),
            (["pantry_chat_tab"], [1, 2]),
            (["pantry_data_day", "pantry_menu_day"], Array(0 ... 6)),
            (["pantry_data_method", "pantry_data_recipe"], Array(0 ... 14)),
            (["pantry_data_ingredient"], Array(0 ... 23))
        ] {
            for prefix in prefixes {
                for index in indices { allowed.insert("\(prefix)_\(index)") }
            }
        }
        // Pli uses named gestures. The five other characters have ten numbered gestures each.
        var numberedGestures = Set<String>()
        for kind in CompanionKind.allCases where kind != .pli {
            for pose in CompanionPose.allCases {
                for gesture in CrewScene(kind: kind, level: 12, pose: pose).gestures {
                    numberedGestures.insert("crew_gesture_" + gesture.key)
                }
            }
        }
        #expect(numberedGestures.count == 50)
        allowed.formUnion(numberedGestures)
        // The 25 logical artwork IDs exclude the five form milestones.
        for level in 2...29 where ![5, 10, 20].contains(level) {
            allowed.insert(String(format: "focus_card_%02d", level))
        }
        allowed.insert("week_pct_1rm")
        for index in 0 ..< 26 { allowed.insert("week_move_\(index)") }
        for index in 0 ..< 5 {
            allowed.insert("week_col\(index)")
            allowed.insert("week_default\(index)")
        }
        for index in 0 ..< 3 { allowed.insert("week_sep\(index)") }
        let keys = try DirectionStringTableTests.catalogStrings().keys
        let digitKeys = Set(keys.filter { $0.contains(where: \.isNumber) })
        #expect(digitKeys == allowed, "Unexpected numeric keys: \(digitKeys.subtracting(allowed).sorted())")
    }
}
#endif
