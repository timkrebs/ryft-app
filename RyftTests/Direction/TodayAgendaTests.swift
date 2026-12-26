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
    @Test func switchingDaysLeavesTheAddActionOnTodayAndSkipsFutureReads() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 23)))
        let days = TodayAgenda.dates(today: today, calendar: calendar)
        var requests: [Date] = []
        let source = DirectionTrainBrowserSource(calendar: calendar, historyDays: days[0]...today, isCurrent: { true },
                                                 online: { true }, includesActivities: { true }, rows: { _ in [] },
                                                 refresh: { day, _ in requests.append(day); return true },
                                                 history: Text(""), activities: Text(""), date: Text(""), empty: Text(""), offline: Text(""))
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
