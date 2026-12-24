#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct PantryDraftTests {
    private let de = Locale(identifier: "de_DE")
    private let en = Locale(identifier: "en_US")

    private var examples: [(String, PantryDraft)] {
        [
            ("Standard", PantryDraft()),
            ("Morgens", PantryDraft(morning: true)),
            ("Vegan kurz morgens", PantryDraft(diet: 2, quick: true, morning: true)),
            ("Vegetarisch ohne Snack", PantryDraft(diet: 1, snack: false))
        ]
    }

    /// The reference uses quoted columns without escaped quotes, separators or line breaks inside a field.
    private func fixture(_ name: String, count: Int) throws -> [[String]] {
        let path = "docs/work/2026-12-24-direction-menu-coach/\(name).csv"
        let text = try String(contentsOf: DirectionSources.repo.appendingPathComponent(path), encoding: .utf8)
        let rows = text.split(whereSeparator: \.isNewline).dropFirst()
        try #require(rows.count == count)
        return rows.map { $0.split(separator: ";").map { String($0.dropFirst().dropLast()) } }
    }

    private func contents(_ id: Int) -> String {
        PantryDraft.ingredients(id).map { PantryDraft.ingredient($0, locale: de) }.joined(separator: ", ")
    }

    @Test func fifteenRecipesPreserveOrderAndInstructions() throws {
        let rows = try fixture("Rezepte", count: 15)
        for (id, row) in rows.enumerated() {
            let actual = [PantryDraft.name(id, locale: de), String(PantryDraft.minutes(id)),
                          contents(id), PantryDraft.instructions(id, locale: de)]
            #expect(actual == row)
            #expect(!PantryDraft.name(id, locale: en).hasPrefix("pantry_data_"))
            #expect(!PantryDraft.instructions(id, locale: en).hasPrefix("pantry_data_"))
            let ingredients = PantryDraft.ingredients(id)
            #expect(Set(ingredients).count == ingredients.count)
        }
        #expect(PantryDraft.ingredient(9, locale: en) == "Rice")
        #expect(PantryDraft.ingredient(12, locale: en) == "Quick-cook rice")
    }

    @Test func all210MenuSlotsMatchTheSuppliedWeeks() throws {
        let rows = try fixture("Menues", count: 210)
        let slots = ["Frühstück", "Mittagessen", "Snack", "Abendessen"]
        let weekdays = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]
        var index = 0
        for (scenario, draft) in examples {
            for phase in 0 ... 1 {
                for day in 0 ... 6 {
                    let date = (phase == 0 ? "2027-01-" : "2027-02-") + String((phase == 0 ? 11 : 22) + day)
                    let label = weekdays[day] + ", " + String((phase == 0 ? 11 : 22) + day) + (phase == 0 ? ". Januar" : ". Februar")
                    #expect(draft.date(phase, day, locale: de) == label)
                    for slot in draft.slots {
                        let id = draft.recipe(phase, day, slot)
                        let actual = [
                            scenario, phase == 0 ? "Aufbau" : "Rennen", date, weekdays[day], draft.training(phase, day, locale: de),
                            draft.start(day), slots[slot], draft.time(day, slot), draft.link(phase, day, slot, locale: de),
                            PantryDraft.name(id, locale: de), String(PantryDraft.minutes(id)), contents(id)
                        ]
                        try #require(index < rows.count)
                        #expect(actual == rows[index])
                        index += 1
                    }
                }
            }
        }
        #expect(index == 210)
    }

    @Test func all166ShoppingFrequenciesMatchTheSuppliedLists() throws {
        let rows = try fixture("Einkauf", count: 166)
        var checked = 0
        for (scenario, draft) in examples {
            for phase in 0 ... 1 {
                let week = phase == 0 ? "Aufbau" : "Rennen"
                let reference = rows.filter { $0.count == 4 && $0[0] == scenario && $0[1] == week }
                let actual = draft.shopping(phase)
                #expect(actual.count == reference.count)
                for (id, count) in actual {
                    let entry = [scenario, week, PantryDraft.ingredient(id, locale: de), String(count)]
                    #expect(reference.contains(entry))
                    checked += 1
                }
            }
        }
        #expect(checked == 166)
    }

    @Test func filtersApplyBeforeRankingAndToEveryAlternative() {
        for diet in 0 ... 2 {
            for focus in 0 ... 2 {
                let draft = PantryDraft(focus: focus, diet: diet, quick: true, fish: false)
                for phase in 0 ... 1 {
                    for day in 0 ... 6 {
                        #expect(draft.recipe(phase, day, 1) != draft.recipe(phase, day, 3))
                        for slot in draft.slots {
                            let selected = draft.recipe(phase, day, slot)
                            let alternatives = draft.alternatives(phase, day, slot)
                            #expect(!alternatives.contains(selected))
                            let options = [selected] + alternatives
                            #expect(options.allSatisfy { (1 ... 15).contains(PantryDraft.minutes($0)) })
                            #expect(!options.contains(3))
                            if diet == 2 { #expect(Set(options).isDisjoint(with: [9, 13])) }
                        }
                    }
                }
            }
        }
        #expect(PantryDraft(focus: 2).recipe(0, 0, 0) == 6)
        #expect(PantryDraft.minutes(PantryDraft(focus: 0).recipe(0, 0, 1)) == 5)
        #expect(!PantryDraft(fish: false).alternatives(0, 1, 3).contains(3))
        #expect(PantryDraft(snack: false).alternatives(0, 1, 2).isEmpty)
    }

    @Test func swapsAffectOnlyOnePositionEvenWhenBaseMealsCollide() {
        for original in [PantryDraft(), PantryDraft(focus: 2), PantryDraft(focus: 0, diet: 2, quick: true)] {
            for slot in original.slots {
                for replacement in original.alternatives(0, 0, slot) {
                    var draft = original
                    draft.swaps[slot] = replacement
                    draft.reconcile()
                    #expect(draft.recipe(0, 0, slot) == replacement)
                    for other in draft.slots where other != slot {
                        #expect(draft.recipe(0, 0, other) == original.recipe(0, 0, other))
                    }
                    #expect(draft.shopping(1) == original.shopping(1))
                }
            }
        }
    }

    @Test func incompatibleSwapsAreRemovedAndCompatibleSwapsWinOverDefaults() {
        var draft = PantryDraft(swaps: [10: 9, 11: 4, 12: 11, 13: 3, 113: 5, 200: 0, -1: 6])
        draft.diet = 2
        draft.snack = false
        draft.quick = true
        draft.reconcile()
        #expect(draft.swaps == [11: 4, 113: 5])
        #expect(draft.recipe(0, 1, 1) == 4)
        #expect(draft.recipe(0, 1, 3) != 4)
        #expect(draft.explanation(0, 1).contains(PantryDraft.name(draft.recipe(0, 1, 3))))
        #expect(draft.explanation(1, 5).contains(PantryDraft.name(draft.recipe(1, 5, 3))))
        #expect(draft.shopping(2).isEmpty)
    }

    @Test func distancesChangeTrainingButNotTheRaceStart() {
        for race in 0 ... 2 {
            let draft = PantryDraft(race: race, morning: true)
            #expect(draft.training(0, 1, locale: en) == "Intervals · \(25 + race * 10) min")
            #expect(draft.training(0, 3, locale: en) == "Easy · \(15 + race * 10) min")
            #expect(draft.training(0, 6, locale: en) == "Long run · \(35 + race * 10) min")
            #expect(draft.start(6) == "09:00")
            #expect(draft.training(1, 1, locale: en) == "Easy · 15 min")
            #expect(draft.training(1, 6, locale: en) == "Race · " + ["5 km", "10 km", "21.1 km"][race])
        }
    }
}
#endif
