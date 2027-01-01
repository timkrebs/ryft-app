import Foundation
import Testing
@testable import Ryft

struct TodayAgendaTests {
    @Test(arguments: [(2026, 12, 31), (2026, 3, 29), (2026, 10, 25), (2026, 12, 21)])
    func localWeekIncludesTodayAndKeepsMidnight(parts: (Int, Int, Int)) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let day = try #require(calendar.date(from: DateComponents(year: parts.0, month: parts.1, day: parts.2, hour: 15)))
        let days = TodayAgenda.dates(today: day, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.contains(calendar.startOfDay(for: day)))
        #expect(days.map { calendar.component(.weekday, from: $0) } == [2, 3, 4, 5, 6, 7, 1])
        #expect(days.allSatisfy { calendar.startOfDay(for: $0) == $0 })
    }
}

#if DEBUG
import SwiftUI

@MainActor
struct TodayAgendaInteractionTests {
    @Test func eachWeekReadPreparesOnceAndDoesNotReadTomorrow() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let today = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 1)))
        let days = TodayAgenda.dates(today: today, calendar: calendar)
        var reads: [Date] = []
        var prepared = 0
        let source = DirectionTrainBrowserSource(calendar: calendar, historyDays: days[0]...today, isCurrent: { true },
                                                 access: { .offline }, includesActivities: { true },
                                                 rows: { _ in Issue.record("Unexpected single-day lookup"); return [] },
                                                 refresh: { _, _ in false }, history: Text(""), activities: Text(""), date: Text(""), empty: Text(""))
        let agenda = TodayAgenda(source: source, canAdd: true, prepareWeek: {
            prepared += 1
            return { date in reads.append(date); return [] }
        })
        for count in 1...2 {
            reads = []
            let week = agenda.weekRows(on: days)
            #expect(week.count == 7 && prepared == count)
            #expect(reads == Array(days.prefix(5)))
        }
    }

    @Test func dayAndCatalogKeepLocaleAcrossTabChanges() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let instant = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 21)))
        for language in ["de", "en", "de"] {
            let locale = Locale(identifier: language)
            let date = DirectionDetailFormat.dayLabel(instant, locale: locale, calendar: calendar)
            #expect(date == (language == "de" ? "Sa., 12. Dez." : "Sat, Dec 12"))
            for key in ["agenda_week", "agenda_total", "live_busy_wait", "unknown_key"] {
                let original = Bundle.main.localizedString(forKey: key, value: nil, table: "Direction", localizations: [locale.language])
                #expect(DirectionUnwiredNotice.localized(key, locale: locale) == original)
            }
        }
    }

    @Test func switchingDaysLeavesTheAddActionOnTodayAndSkipsFutureReads() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 23)))
        let days = TodayAgenda.dates(today: today, calendar: calendar)
        var requests: [Date] = []
        let source = DirectionTrainBrowserSource(calendar: calendar, historyDays: days[0]...today, isCurrent: { true },
                                                 access: { .available }, includesActivities: { true }, rows: { _ in [] },
                                                 refresh: { day, _ in requests.append(day); return true },
                                                 history: Text(""), activities: Text(""), date: Text(""), empty: Text(""))
        let root = DirectionTodayWeek()
            .environment(\.todayAgenda, TodayAgenda(source: source, canAdd: true))
            .environment(\.todayActions, TodayActions(log: {}, resume: nil, meal: nil, water: nil))
        try await HostedWindow.run(width: 375, height: 812, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == "direction.today." + id } }
            try await window.wait("Today") { node("addActivity") != nil && requests.last == today }
            try #require(node("week.0")?.activate() == true)
            try await window.wait("Monday") { requests.last == days[0] && node("return") != nil }
            #expect(node("addActivity") == nil)
            try #require(node("week.6")?.activate() == true)
            try await window.settle()
            #expect(!requests.contains(days[6]))
            try #require(node("return")?.activate() == true)
            try await window.wait("Back to today") { node("addActivity") != nil && requests.last == today }
        }
    }
}
#endif
