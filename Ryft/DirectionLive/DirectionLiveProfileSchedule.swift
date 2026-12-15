import SwiftUI

extension DirectionLiveProfile {
    var scheduleNote: String? {
        if let problem = planner.problem { return problem.message }
        if planner.schedule != nil, planner.bedtime == nil { return String(localized: "Planning tonight…", locale: locale) }
        return nil
    }

    func turnOffSchedule(_ owner: AccountBinding) -> DirectionProfileScheduleExit? {
        guard planner.isEnabled, planner.schedule != nil else { return nil }
        return .init(rowTitle: Text("Turn off Bedtime & wake"), confirmation: Text("Turn off Bedtime & wake?"),
                     message: SleepScheduleView.turnOffFooter, action: .init(title: Text("Turn off")) {
                         if isCurrent(owner) { planner.commit(nil, for: planner.owner) }
                     })
    }

    func scheduleEdits(_ owner: AccountBinding) -> [DirectionProfileEdit] {
        let schedule = planner.draft
        let sameWeekdays = DirectionProfileEdit(id: "sameWeekdays", title: Text("Same time on weekdays"),
                                               value: onOff(schedule.sameOnWeekdays),
                                               field: .choices { onOffOptions }, draft: schedule.sameOnWeekdays ? "on" : "off") { raw in
            changeSchedule(owner) { $0.setSameOnWeekdays(raw == "on") }
            return nil
        }
        let days = if schedule.sameOnWeekdays {
            [wakeEdit(Text("Weekdays"), id: "wakeWeekdays", days: 0...4, owner: owner),
             wakeEdit(Text("Weekend"), id: "wakeWeekend", days: 5...6, owner: owner)]
        } else {
            weekdayNames.enumerated().map { index, name in
                wakeEdit(Text(verbatim: name), id: "wake.\(index)", days: index...index, owner: owner)
            }
        }
        return [sameWeekdays] + days + [bedtimeGoal(owner), reminderEdit(owner), alarmEdit(owner)]
    }

    private var weekdayNames: [String] {
        var calendar = planner.calendar
        calendar.locale = locale
        let names = calendar.weekdaySymbols
        return Array(names.dropFirst()) + Array(names.prefix(1))
    }

    private func bedtimeGoal(_ owner: AccountBinding) -> DirectionProfileEdit {
        DirectionProfileEdit(id: "bedtimeGoal", title: Text("Aim for"), value: planner.schedule?.goal.title,
                             field: .choices {
                                 SleepSchedule.Goal.allCases.map { .init(id: String($0.rawValue), title: Text(verbatim: $0.title)) }
                             }, draft: String(planner.draft.goal.rawValue), allowUnchanged: planner.schedule == nil) { raw in
            if let number = Int(raw), let goal = SleepSchedule.Goal(rawValue: number) {
                changeSchedule(owner) { $0.goal = goal }
            }
            return nil
        }
    }

    private func alarmEdit(_ owner: AccountBinding) -> DirectionProfileEdit {
        let on = planner.draft.alarmOn
        return DirectionProfileEdit(id: "wakeAlarm", title: Text("Wake me at my wake time"), value: onOff(on),
                                    detail: planner.alarmProblem, field: .choices { onOffOptions }, draft: on ? "on" : "off") { raw in
            guard isCurrent(owner) else { return nil }
            let enabled = raw == "on"
            if enabled, !(await planner.allowAlarm()) { return String(localized: "Not allowed in iOS Settings.", locale: locale) }
            changeSchedule(owner) { $0.alarmOn = enabled }
            return nil
        }
    }

    private var onOffOptions: [DirectionProfileEdit.Option] {
        [.init(id: "off", title: Text("Off")), .init(id: "on", title: Text("On"))]
    }

    private func onOff(_ on: Bool) -> String {
        on ? String(localized: "On", locale: locale) : String(localized: "Off", locale: locale)
    }

    private func reminderEdit(_ owner: AccountBinding) -> DirectionProfileEdit {
        let schedule = planner.draft
        let value = schedule.reminderOn ? schedule.windDownMin : 0
        return DirectionProfileEdit(id: "windDown", title: Text("Remind me to wind down"), value: reminderValue(value),
                                    field: .choices {
                                        ([0] + SleepSchedule.windDownChoices).map {
                                            .init(id: String($0), title: Text(verbatim: reminderValue($0)))
                                        }
                                    }, draft: String(value)) { raw in
            guard let minute = Int(raw) else { return nil }
            return await setReminder(minute, for: owner)
        }
    }

    private func reminderValue(_ minute: Int) -> String {
        minute == 0 ? String(localized: "Off", locale: locale) : String(localized: "\(minute)\u{00A0}min", locale: locale)
    }

    private func setReminder(_ minute: Int, for owner: AccountBinding) async -> String? {
        guard isCurrent(owner) else { return nil }
        if minute > 0, !(await planner.allowReminders()) {
            return String(localized: "Notifications are off in iOS Settings", locale: locale)
        }
        changeSchedule(owner) { schedule in
            schedule.reminderOn = minute > 0
            if minute > 0 { schedule.windDownMin = minute }
        }
        return nil
    }

    private func wakeEdit(_ title: Text, id: String, days: ClosedRange<Int>, owner: AccountBinding) -> DirectionProfileEdit {
        let times = planner.draft.wake[days]
        let first = times.first.flatMap(QuietWindow.minutes) ?? 0
        let value = if planner.schedule == nil {
            String(localized: "Not set", locale: locale)
        } else {
            Array(Set(times)).sorted().map { SleepSchedule.clock($0, locale: locale, calendar: planner.calendar) }.joined(separator: " · ")
        }
        return DirectionProfileEdit(id: id, title: title, value: value, field: .time, draft: String(first),
                                    allowUnchanged: planner.schedule == nil || Set(times).count > 1) { raw in
            if let minute = Int(raw) { setWake(minute, days: days, for: owner) }
            return nil
        }
    }

    private func setWake(_ minute: Int, days: ClosedRange<Int>, for owner: AccountBinding) {
        guard (0..<1440).contains(minute) else { return }
        let value = String(format: "%02d:%02d", minute / 60, minute % 60)
        changeSchedule(owner) { schedule in
            for day in days { schedule.wake[day] = value }
        }
    }

    private func changeSchedule(_ account: AccountBinding, _ change: (inout SleepSchedule) -> Void) {
        guard isCurrent(account) else { return }
        let owner = planner.owner
        var schedule = planner.draft
        change(&schedule)
        if planner.schedule != schedule { planner.commit(schedule, for: owner) }
    }
}
