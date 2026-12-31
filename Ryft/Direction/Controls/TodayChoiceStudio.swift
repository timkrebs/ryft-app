#if DEBUG
import SwiftUI

/// Simulator-only inputs for the actual Today page and the same controls used by the app.
struct TodayChoiceStudio: View {
    var manualOnly = false
    @Environment(\.locale) private var locale
    @State private var effort: TodayChoices.Effort?
    @State private var ritual: TodayChoices.Ritual?
    @State private var automatic = false

    var body: some View {
        let calendar = DirectionPackageRFixtures.calendar
        let today = DirectionPackageRFixtures.today(basedOnGoals: true, locale: locale)
        let bed = today.night.bedBy.flatMap { calendar.date(bySettingHour: $0.hour ?? 0, minute: $0.minute ?? 0,
                                                          second: 0, of: today.day) }
        let now = bed?.addingTimeInterval(-780) ?? today.day
        let read = DirectionUnwiredContent(day: now, calendar: calendar, staleSince: nil, requestID: nil, offline: manualOnly)
        let status = DirectionReadStatus(state: manualOnly ? .offline : .device, data: read, seconds: 0, retry: {})
        let context = today.recovery.map { TodayChoices.Readings(recovery: $0, strain: today.strain, target: today.strainTarget, highLoad: false) }
        let choices = TodayChoices(night: now, readings: manualOnly ? nil : context, effort: effort,
                                   bedtime: manualOnly ? nil : bed,
                                   ritual: ritual, automatic: automatic, due: automatic && ritual == nil, save: save)
        DirectionToday(data: today, calendar: calendar, readStatus: status, showsEffort: false)
            .directionTabScroll()
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.directionSyncHeader, DirectionSyncHeader(line: manualOnly ? .offline(lastSynced: nil) : .upToDate, now: { now }))
            .environment(\.todayChoices, choices)
            .environment(\.todayFirstName, "Sam")
            .environment(\.directionProfileInitials, "S")
            .directionPresented()
    }

    private func save(_ action: TodayChoices.Action) -> Bool {
        switch action {
        case .effort(let choice): effort = choice
        case .ritual(let choice): ritual = choice
        case .automatic(let enabled): automatic = enabled
        case .clear:
            effort = nil
            ritual = nil
            automatic = false
        }
        return true
    }
}

#Preview("Today · choices") { TodayChoiceStudio() }
#Preview("Today · manual ritual") { TodayChoiceStudio(manualOnly: true).dynamicTypeSize(.accessibility1) }
#endif
