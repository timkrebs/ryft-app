import SwiftUI

extension DirectionLiveProfile {
    func scheduleInput(_ owner: AccountBinding) -> DirectionProfileSchedule? {
        guard planner.isEnabled else { return nil }
        let schedule = planner.schedule
        let upcoming = planner.draft.nextWake(after: env.clock.now(), calendar: planner.calendar)
        let wake = NotificationSettingsViewModel.minutes(upcoming, calendar: planner.calendar)
        // The planner's bedtime (the chosen goal's in tonight's plan), the one its reminder and Tonight use, read on the
        // planner's clock; without a plan for this wake there is none to show yet.
        let planned = planner.plan.flatMap { plan in
            planner.bedtime.map { PlannedBedtime(bedtime: $0, wake: plan.wake, calendar: planner.calendar) }
        }
        let bedtime = planned?.minute
        let perDay = hasPerDayWake
        let wakeEdit = DirectionProfileEdit(id: "wake", title: Text("wake", tableName: "Direction"),
                                            value: schedule.map { _ in DirectionDetailFormat.clock(minutes: wake) } ?? "—",
                                            field: .time, draft: String(wake), allowUnchanged: schedule == nil) { raw in
            if let minute = Int(raw) { setWake(minute, for: owner) }
            return nil
        }
        let bedtimeEdit = planned.map { planned in
            DirectionProfileEdit(id: "bedtime", title: Text("bedtime", tableName: "Direction"),
                                 value: DirectionDetailFormat.clock(minutes: planned.minute), field: .time, draft: String(planned.minute)) { raw in
                if let minute = Int(raw), let wake = planned.wake(forBedtime: minute) { setWake(wake, for: owner) }
                return nil
            }
        }
        let perDayEditor: (() -> AnyView)? = perDay ? { [page = SleepScheduleView(planner: planner)] in
            AnyView(page.presentedRoot())
        } : nil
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

    /// Tonight's planned bedtime and wake on the planner's clock. Times are read and built as dates in its calendar, never
    /// by minute arithmetic, so a night that changes the clock shows the planner's bedtime and keeps its time in bed.
    @MainActor
    struct PlannedBedtime {
        let bedtime: Date
        let wake: Date
        let calendar: Calendar

        init(bedtime: Date, wake: Date, calendar: Calendar) {
            self.bedtime = bedtime
            self.wake = wake
            self.calendar = calendar
        }

        /// The bedtime's local minutes of the day.
        var minute: Int { NotificationSettingsViewModel.minutes(bedtime, calendar: calendar) }

        /// The wake time (local minutes) for an edited bedtime: the bedtime at `minute` nearest the planned one, plus the
        /// plan's time in bed as elapsed time.
        func wake(forBedtime minute: Int) -> Int? {
            guard (0..<1440).contains(minute) else { return nil }
            let candidates = (-1...1).compactMap { offset in
                calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0,
                              of: DayFormat.shift(bedtime, days: offset, calendar: calendar))
            }
            let nearest = candidates.min { abs($0.timeIntervalSince(bedtime)) < abs($1.timeIntervalSince(bedtime)) }
            return nearest.map { NotificationSettingsViewModel.minutes($0.addingTimeInterval(wake.timeIntervalSince(bedtime)), calendar: calendar) }
        }
    }

    private func turnOffSchedule(_ owner: AccountBinding) -> DirectionProfileScheduleExit? {
        guard planner.schedule != nil else { return nil }
        return .init(rowTitle: Text("Turn off Bedtime & wake"), confirmation: Text("Turn off Bedtime & wake?"),
                     message: SleepScheduleView.turnOffFooter, action: .init(title: Text("Turn off")) {
                         if isCurrent(owner) { planner.commit(nil, for: planner.owner) }
                     })
    }

    /// Only ever turns the alarm off, so it stays with the flag off.
    private func alarmOptOut(_ owner: AccountBinding) -> DirectionProfileEdit? {
        guard planner.schedule?.alarmOn == true else { return nil }
        return DirectionProfileEdit(id: "wakeAlarm", title: Text("Wake me at my wake time"),
                                    value: String(localized: LocalizedStringResource("On", locale: locale)),
                                    detail: planner.alarmProblem, field: .choices { [.init(id: "off", title: Text("Off"))] }, draft: "on") { raw in
            guard raw == "off", isCurrent(owner), var schedule = planner.schedule, schedule.alarmOn else { return nil }
            schedule.alarmOn = false
            planner.commit(schedule, for: planner.owner)
            return nil
        }
    }

    /// Bedtime & wake with `sleep.planner` off or unknown: the page says Coming soon, and offers only turning off the
    /// reminder and the alarm the account set up (the planner keeps the choices and has taken them off iOS meanwhile).
    func pausedSchedule(_ owner: AccountBinding) -> DirectionProfilePausedSchedule? {
        guard !planner.isEnabled, let schedule = planner.schedule, schedule.reminderOn || schedule.alarmOn else { return nil }
        return DirectionProfilePausedSchedule(reminder: reminder(owner), alarm: alarmOptOut(owner))
    }

    /// The wind-down switch. With the flag off or unknown it shows only while the reminder is on, and only turns it off.
    func reminder(_ owner: AccountBinding) -> DirectionProfileReminder? {
        guard let schedule = planner.schedule, planner.isEnabled || schedule.reminderOn else { return nil }
        return DirectionProfileReminder(minutes: schedule.windDownMin, isOn: schedule.reminderOn, set: { on in
            guard isCurrent(owner), planner.isEnabled || !on, planner.schedule != nil else { return nil }
            let scheduleOwner = planner.owner
            if on, !(await planner.allowReminders()) {
                return String(localized: "Notifications are off in iOS Settings", locale: locale)
            }
            guard isCurrent(owner), planner.isEnabled || !on, planner.owner == scheduleOwner, var latest = planner.schedule else { return nil }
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
