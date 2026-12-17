import SwiftUI

extension DirectionLiveProfile {
    func scheduleInput(_ owner: AccountBinding) -> DirectionProfileSchedule? {
        guard planner.isEnabled else { return nil }
        let schedule = planner.schedule
        let upcoming = planner.draft.nextWake(after: env.clock.now(), calendar: planner.calendar)
        let wake = NotificationSettingsViewModel.minutes(upcoming, calendar: planner.calendar)
        let need = planner.plan?.needMin ?? state.user?.sleepBaseMin
        let bedtime = schedule.flatMap { _ in need.map { DirectionSleepClock.wrapped(wake - $0) } }
        let perDay = hasPerDayWake
        let wakeEdit = DirectionProfileEdit(id: "wake", title: Text("wake", tableName: "Direction"),
                                            value: schedule.map { _ in DirectionDetailFormat.clock(minutes: wake) } ?? "—",
                                            field: .time, draft: String(wake), allowUnchanged: schedule == nil) { raw in
            if let minute = Int(raw) { setWake(minute, for: owner) }
            return nil
        }
        let bedtimeEdit = bedtime.flatMap { minute in
            need.map { duration in
                DirectionProfileEdit(id: "bedtime", title: Text("bedtime", tableName: "Direction"),
                                     value: DirectionDetailFormat.clock(minutes: minute), field: .time, draft: String(minute)) { raw in
                    if let minute = Int(raw) { setWake(DirectionSleepClock.wrapped(minute + duration), for: owner) }
                    return nil
                }
            }
        }
        let perDayEditor: (() -> AnyView)? = perDay ? { AnyView(SleepScheduleView(planner: planner).presentedRoot()) } : nil
        return DirectionProfileSchedule(bedtime: bedtime, bedtimeEdit: bedtimeEdit, wake: wakeEdit, reminder: reminder(owner),
                                        alarm: alarmOptOut(owner), perDayEditor: perDayEditor,
                                        setWake: { minute in
                                            // A delayed dial commit must not replace a newer wake edit or restore a disabled schedule.
                                            guard planner.schedule?.wake == schedule?.wake else { return }
                                            setWake(minute, for: owner)
                                        }, sleepForDialAdjustment: { try await env.clock.sleep(for: $0) },
                                        note: planner.problem?.message, turnOff: turnOffSchedule(owner))
    }

    private var hasPerDayWake: Bool {
        guard let schedule = planner.schedule else { return false }
        return Set(schedule.wake).count > 1
    }

    private func turnOffSchedule(_ owner: AccountBinding) -> DirectionProfileScheduleExit? {
        guard planner.schedule != nil else { return nil }
        return .init(rowTitle: Text("Turn off Bedtime & wake"), confirmation: Text("Turn off Bedtime & wake?"),
                     message: SleepScheduleView.turnOffFooter, action: .init(title: Text("Turn off")) {
                         if isCurrent(owner) { planner.commit(nil, for: planner.owner) }
                     })
    }

    private func alarmOptOut(_ owner: AccountBinding) -> DirectionProfileEdit? {
        guard planner.draft.alarmOn else { return nil }
        return DirectionProfileEdit(id: "wakeAlarm", title: Text("Wake me at my wake time"),
                                    value: String(localized: LocalizedStringResource("On", locale: locale)),
                                    detail: planner.alarmProblem, field: .choices { [.init(id: "off", title: Text("Off"))] }, draft: "on") { raw in
            guard raw == "off", isCurrent(owner), var schedule = planner.schedule, schedule.alarmOn else { return nil }
            schedule.alarmOn = false
            planner.commit(schedule, for: planner.owner)
            return nil
        }
    }

    func reminder(_ owner: AccountBinding) -> DirectionProfileReminder? {
        guard planner.isEnabled, let schedule = planner.schedule else { return nil }
        return DirectionProfileReminder(minutes: schedule.windDownMin, isOn: schedule.reminderOn, set: { on in
            guard isCurrent(owner), planner.isEnabled, planner.schedule != nil else { return nil }
            let scheduleOwner = planner.owner
            if on, !(await planner.allowReminders()) {
                return String(localized: "Notifications are off in iOS Settings", locale: locale)
            }
            guard isCurrent(owner), planner.isEnabled, planner.owner == scheduleOwner, var latest = planner.schedule else { return nil }
            latest.reminderOn = on
            planner.commit(latest, for: scheduleOwner)
            return nil
        })
    }

    private func setWake(_ minute: Int, for owner: AccountBinding) {
        guard isCurrent(owner), planner.isEnabled, !hasPerDayWake, (0..<1440).contains(minute) else { return }
        let value = String(format: "%02d:%02d", minute / 60, minute % 60)
        var schedule = planner.draft
        schedule.wake = Array(repeating: value, count: schedule.wake.count)
        if planner.schedule != schedule { planner.commit(schedule, for: planner.owner) }
    }
}
