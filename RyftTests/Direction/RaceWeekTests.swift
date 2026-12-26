#if DEBUG
import Foundation
import Testing
@testable import Ryft

@MainActor
struct RaceWeekTests {
    @Test func allExampleCalendarDays() throws {
        let path = "docs/work/2026-12-24-direction-plus-coach/Beispielplaene.csv"
        let csv = try String(contentsOf: DirectionSources.repo.appendingPathComponent(path), encoding: .utf8)
        let rows = csv.split(whereSeparator: \.isNewline).dropFirst()
        try #require(rows.count == 266)
        let de = Locale(identifier: "de_DE")
        let examples: [(String, String, RaceDraft)] = [
            ("Standard", "10 km Unter 50 Min.", RaceDraft()),
            ("Kurz", "5 km Unter 30 Min.", RaceDraft(distance: 0, target: 2, weeks: 10, experience: 0, limit: 30, light: true)),
            ("Halbmarathon", "21,1 km Unter 2:15 h", RaceDraft(distance: 2, target: 2, weeks: 12)),
            ("Donnerstag frei", "10 km Unter 50 Min.", RaceDraft(days: [1, 4, 6]))
        ]
        var lines = rows.makeIterator()
        for (scenario, title, draft) in examples {
            for week in 1 ... draft.weeks {
                var sum = 0
                let total = draft.total(week)
                for day in 0 ... 6 {
                    let line = lines.next()
                    let row = try #require(line)
                    let item = draft.run(week, day)
                    let minutes = item?.minutes ?? 0
                    sum += minutes
                    let generated = [
                        scenario, title, String(week), draft.stage(week, locale: de),
                        draft.weekdayName(day, locale: de), draft.raceDate(week, day, locale: de),
                        item?.name(de) ?? "Frei", item?.amount(draft, locale: de) ?? "", String(minutes), String(total)
                    ].joined(separator: ";")
                    #expect(generated == String(row))
                    #expect((item == nil) == (draft.session(week, day) == nil))
                }
                #expect(sum == total)
            }
        }
        let remaining = lines.next()
        #expect(remaining == nil)
    }

    @Test func intervalTimingAndPreferences() throws {
        let draft = RaceDraft()
        let interval = try #require(draft.run(2, 1))
        #expect(interval.kind == .tempo)
        #expect(interval.minutes == 35 && interval.repeats == 5)
        #expect(interval.name(Locale(identifier: "en_US")) == "Intervals")
        #expect(draft.total(4) == 80)
        #expect(draft.total(8) == 30)
        #expect(RaceDraft(limit: 30).run(2, 1)?.repeats == 4)
        #expect(RaceDraft(target: 0).run(2, 1)?.kind == .easy)
        #expect(RaceDraft(light: true).run(2, 1)?.kind == .easy)
        #expect(RaceDraft(experience: 0).run(2, 1)?.kind == .walk)
        #expect(RaceDraft(days: [0, 3, 6]).run(2, 3)?.kind == .tempo)
        #expect(RaceDraft(days: [0, 5, 6]).run(2, 0)?.kind == .easy)
        #expect(draft.run(0, 1) == nil && draft.run(9, 1) == nil)
    }

    @Test func everyAllowedWeekKeepsExactlyOneLongRunAndOneFinalRace() {
        for mask in 0 ..< 128 where (2 ... 5).contains(mask.nonzeroBitCount) {
            let days: [Int] = (0 ... 6).filter { (mask & (1 << $0)) != 0 }
            for long in days {
                let draft = RaceDraft(days: days, long: long)
                let spread = draft.spread()
                #expect(spread.valid && spread.long == long && spread.days.count == days.count)
                #expect(spread.spread() == spread)
                let training = days.compactMap { draft.run(2, $0) }
                #expect(training.filter { $0.kind == .long }.count == 1)
                #expect(training.filter { $0.kind == .tempo }.count <= 1)
                let raceWeek = (0 ... 6).compactMap { draft.run(8, $0) }
                #expect(raceWeek.filter { $0.kind == .race }.count == 1)
                #expect(draft.run(8, 6)?.kind == .race)
                #expect(draft.run(8, 5) == nil)
                #expect(draft.total(8) == 15 * days.filter { $0 != long && $0 < 5 }.count)
            }
        }
    }

    @Test func replacementLimitsAndLongDay() throws {
        let draft = RaceDraft()
        #expect(draft.replacing(3) == RaceDraft(days: [1, 4, 6]))
        #expect(draft.replacing(4) == nil)
        #expect(draft.isAdjacent(0, 6) && draft.isAdjacent(6, 0))
        let moved = try #require(draft.replacing(6))
        #expect(moved.days.contains(moved.long) && moved.long != 6)
        let pair = try #require(draft.togglingRun(6))
        #expect(pair.days == [1, 3] && pair.long == 3)
        #expect(pair.togglingRun(1) == nil)
        #expect(RaceDraft(days: [0, 1, 3, 4, 6]).togglingRun(2) == nil)
        let empty = RaceDraft(days: [5, 6], long: 5)
        #expect(empty.total(8) == 0)
        #expect(empty.run(8, 6) == RaceWeekRun(kind: .race, minutes: 0))
        #expect(empty.raceDate(12, 6, locale: Locale(identifier: "en_US")) == "Mar 28")
    }
}
#endif
