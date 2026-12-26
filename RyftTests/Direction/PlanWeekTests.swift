import Foundation
import Testing
@testable import Ryft

@MainActor
struct PlanWeekTests {
    private let locale = Locale(identifier: "de_DE")

    private func parse(_ text: String) throws -> PlanCSV {
        try DirectionLivePlanWeek.parse(Data(text.utf8), delimiter: nil)
    }

    private func map(_ text: String) throws -> PlanWeek {
        let inputs = WeekInputs.fixture(plus: false, locale: locale)
        return try PlanWeek.mapped(parse(text), locale: locale, fallback: "A", match: inputs.match)
    }

    @Test func sample() throws {
        let week = try map(WeekExamples.csv)
        #expect(week.days == ["Montag", "Mittwoch", "Freitag"])
        #expect(week.rows.filter { $0.problem == nil }.count == 6)
        #expect(week.rows.filter { $0.problem != nil }.map(\.original) == ["Rudern", "Schulterdrüken", "Kabelzug Spezial"])
        #expect(WeekEdit.near("schulterdruken", "schulterdrucken"))
        #expect(!week.ready)
        #expect(week.rows[0].amount == nil)
    }

    @Test func templateAndBrokenRows() throws {
        let template = try map("""
        Tag;Übung;Sätze;Wdh.;Pause (s)
        Montag;Bankdrücken;3;8-12;90
        Montag;Kabelrudern;3;10;75
        Mittwoch;Beinpresse;3;10;90
        Mittwoch;Latzug;3;10;75
        Freitag;Liegestütze;3;8-12;60
        Freitag;Ausfallschritte;3;10;60
        """)
        #expect(template.rows.count == 6 && template.days.count == 3)
        #expect(template.rows.allSatisfy { $0.problem == nil })
        let issues = try map("""
        Day,Exercise,Sets,Reps,Rest
        Monday,Bench Press,0,10,90
        Wednesday,Leg Press,3,12-8,90
        Friday,Latzug,3,10,-10
        Friday,"Fly, Cable",3,12,60
        """)
        #expect(issues.rows.map(\.problem) == ["bad_sets", "bad_reps", "bad_rest", "match"])
        #expect(issues.rows.last?.original == "Fly, Cable")
    }

    @Test(arguments: [";", ",", "\t"]) func quoted(_ sep: String) throws {
        let table = try parse("\u{FEFF}Übung\(sep)Sets\r\n\"Ä\"\"x,\(sep)B\"\(sep)3\r\n")
        #expect(table.records.first?.cells == ["Ä\"x,\(sep)B", "3"])
        #expect(table.valid)
    }

    @Test func mappingAndLimits() throws {
        var table = try parse("Tag;Name\nMo;X")
        #expect(!table.valid)
        table.columns[1] = 0
        #expect(!table.valid)
        table.columns[1] = 1
        #expect(table.valid)
        let week = try map("Exercise\n=SUM(A1)\nBench Press")
        #expect(week.rows[0].original == "=SUM(A1)" && week.rows[0].move == nil)
        #expect(week.rows[1].sets == "3" && week.rows[1].reps == "10" && week.rows[1].rest == "60")
        let empty = try map("Exercise,Sets\nBench Press,")
        #expect(empty.rows[0].problem == "bad_sets")
        for text in ["", "Exercise\n\"unfinished", "Exercise\n\"x\"y", "Week,Exercise\n2,Squat", "Exercise,Day\nA", "Day,Exercise\n"] {
            #expect(throws: PlanCSV.Failure.self) { try parse(text) }
        }
        #expect(throws: PlanCSV.Failure.self) { try parse("Exercise\n" + String(repeating: "x", count: 4097)) }
    }

    @Test func stableIDsAndPositions() throws {
        var draft = try map("Day,Exercise\nMonday,Liegestütze\nWednesday,Liegestütze\nFriday,Liegestütze")
        draft.name = "A"
        let move = try #require(draft.rows.first?.move)
        let exercise = Exercise(id: move.id, slug: "press", name: "Press", kind: .bodyweight, primaryMuscles: [.chest], loadType: .bodyweight)
        let plan = try #require(DirectionLivePlanWeek.plan(draft) { _ in exercise })
        #expect(plan.days.map(\.dayIndex) == [0, 1, 2])
        #expect(plan.days.allSatisfy { $0.week == nil })
        #expect(plan == DirectionLivePlanWeek.plan(draft) { _ in exercise })
        #expect(DirectionLivePlanWeek.plan(draft) { _ in nil } == nil)
        draft.addDay("A")
        #expect(!draft.ready)
    }

    @Test func incompatibleTargetAndOrder() throws {
        var draft = try map("Exercise\nBankdrücken\nLiegestütze")
        var row = draft.rows[0]
        row.value = "42,5"
        #expect(row.targetValid)
        row.select(try #require(draft.rows[1].move))
        #expect(row.value.isEmpty && row.target == "bodyweight")
        draft.shift(draft.rows[0], by: 1)
        #expect(draft.rows.last?.original == "Bankdrücken")
    }

    @Test func twentySevenTemplates() {
        let names = (0..<26).map { String($0) }
        for goal in 0..<3 {
            for gear in 0..<3 {
                for count in 2...4 {
                    let days = Array([0, 2, 4, 6].prefix(count))
                    let draft = WeekExamples.sample(goal: goal, gear: gear, days: days, locale: locale, names: names)
                    #expect(draft.rows.count == 4 * count && draft.days.count == count)
                    #expect(draft.rows.allSatisfy { $0.range != nil && $0.move == nil })
                    #expect(!draft.ready)
                }
            }
        }
    }

    @Test func verifiedResumeOnlyOnce() {
        let intent = WeekIntent(session: UUID(), draft: UUID(), revision: 1, action: .generate)
        var pending: WeekIntent? = intent
        #expect(WeekIntent.take(&pending, current: intent, authorized: false) == nil)
        #expect(WeekIntent.take(&pending, current: intent, authorized: true) == .generate)
        #expect(WeekIntent.take(&pending, current: intent, authorized: true) == nil)
        pending = intent
        let changed = WeekIntent(session: UUID(), draft: intent.draft, revision: 1, action: .generate)
        #expect(WeekIntent.take(&pending, current: changed, authorized: true) == nil && pending == nil)
    }
    @Test func keepAtMappingRestoresInterpretedRowsOnly() throws {
        let inputs = WeekInputs.fixture(plus: false, locale: locale)
        var table = try parse("Tag;Name;Count;Ignore\nMo;Bankdrücken;4;Private cell")
        let empty = WeekCheckpoint(week: PlanWeek(), goal: 0, gear: 0, chosen: [0, 2], selected: "",
                                   missed: "", page: "columns", editing: nil)
        func keep(_ state: WeekCheckpoint, previous: [Int]?) throws -> WeekCheckpoint {
            try state.reviewing(table, previous: previous, locale: locale, fallback: "A", title: "Test", match: inputs.match)
        }
        #expect(throws: PlanCSV.Failure.self) { try keep(empty, previous: nil) }
        table.columns = [0, 1, 2, -1, -1]
        let kept = try keep(empty, previous: nil)
        let store = TrainStore(inMemory: true)
        #expect(store.saveWeekDraft(kept, account: "owner", at: .now))
        let restored = try #require(store.weekDraft(WeekCheckpoint.self, account: "owner"))
        #expect(restored.page == "review" && restored.selected == "Montag")
        #expect(restored.week.rows.first?.sets == "4")
        #expect(restored.week.rows.first?.move?.name == "Bankdrücken")
        #expect(try !String(decoding: JSONEncoder().encode(restored), as: UTF8.self).contains("Private cell"))
        let existing = try keep(restored, previous: table.columns)
        #expect(existing.week.rows == restored.week.rows)
        #expect(throws: PlanCSV.Failure.self) { try keep(restored, previous: nil) }
    }
}
