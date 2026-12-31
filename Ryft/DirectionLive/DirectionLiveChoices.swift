import SwiftUI

/// The existing account, scoring and sleep reads are the only producers. This modifier starts no requests.
struct DirectionLiveChoices: ViewModifier {
    let inputs: DirectionLiveInputs
    let displayed: DirectionTodayData?
    let sync: DirectionSyncLine?
    let activity: DirectionActivityPresentation
    let activeTab: Bool
    @Environment(AppState.self) private var state
    @Environment(ScreenModels.self) private var screens
    @Environment(TrainCoordinator.self) private var train
    @Environment(ConnectivityMonitor.self) private var connectivity
    @Environment(\.scenePhase) private var scene

    private var training: Bool {
        train.live != nil || train.active != nil || activity.isPresented || activity.minimized != nil || train.showsStart
    }

    private func period(at now: Date) -> TodayChoiceStore.Period {
        let phone = state.pickerDayBoundary.phoneCalendar
        let zone = state.user.flatMap { TimeZone(identifier: $0.tz) } ?? phone.timeZone
        return TodayChoiceStore.Period(now: now, accountZone: zone, phone: phone)
    }

    static func context(score: DailyScore, day: String, displayed: DirectionTodayData) -> TodayChoices.Readings? {
        guard score.day == day, score.standing == .scored, score.scoringState == .scored,
              score.coverage?.status != .provisional, score.athleteStatus == nil, score.recoveryMissing == nil,
              displayed.measurementDayCaption == nil, displayed.noNight == nil, displayed.calibration == nil,
              displayed.recoverySource == nil, let recovery = score.recovery, (0...100).contains(recovery),
              recovery == displayed.recovery, score.strain == displayed.strain else { return nil }
        let strain = DirectionScoreStatus.validStrain(score.strain)
        let zone = TodayStrainBand.targetZone(score: score, brief: nil)
        let target = score.strainTarget
        let personal = target?.recoverySource == .wearable && target?.recovery == recovery && zone == displayed.strainTarget
        return TodayChoices.Readings(recovery: recovery, strain: strain, target: personal ? zone : nil,
                                     highLoad: personal && target?.formState == .fatigued)
    }

    private func readings(day: String, now: Date) -> TodayChoices.Readings? {
        guard inputs.scenario == .tabs(.device), inputs.todayPending == nil, inputs.content.staleSince == nil,
              inputs.content.catchUp == nil, sync?.banner == nil, connectivity.isOnline,
              day == DayFormat.string(from: now), let displayed, let score = state.repository.latestScore(day),
              ScoringWord.state(day: day, word: screens.sync.scoringLedger[day], status: state.syncStatus?.today,
                                row: score) == .scored else { return nil }
        return Self.context(score: score, day: day, displayed: displayed)
    }

    static func confirmedBedtime(plan: SleepPlan, schedule: SleepSchedule, fetched: Date, now: Date, calendar: Calendar) -> Date? {
        let wake = schedule.nextWake(after: now, calendar: calendar)
        let bed = schedule.goal.bedtime(in: plan)
        guard fetched <= now, bed > now, bed < wake,
              BedtimePlanner.matches(plan, wake: wake, calendar: calendar),
              BedtimePlanner.matches(plan, wake: schedule.nextWake(after: fetched, calendar: calendar), calendar: calendar)
        else { return nil }
        return bed
    }

    private func bedtime(now: Date) -> Date? {
        let planner = screens.bedtime
        guard planner.isEnabled, planner.isOnline, connectivity.isOnline, planner.asOf == nil, planner.problem == nil,
              let schedule = planner.schedule, let plan = planner.plan, let fetched = planner.planFetchedAt else { return nil }
        return Self.confirmedBedtime(plan: plan, schedule: schedule, fetched: fetched, now: now, calendar: planner.calendar)
    }

    private func presentation(now: Date, period: TodayChoiceStore.Period) -> TodayChoices? {
        let env = state.env
        let store = screens.todayChoices
        guard !training, !inputs.hasImportWork, inputs.content.catchUp == nil,
              let scope = TodayChoiceStore.Scope(env), let record = store.current(scope, env: env) else { return nil }
        var result = record.values(period) { action in
            let current = env.clock.now()
            guard !training, !screens.sync.isSyncing || screens.sync.engineState.backfillDone,
                  scope == TodayChoiceStore.Scope(env), let currentRecord = store.current(scope, env: env),
                  currentRecord == record else { return false }
            let updated = self.period(at: current)
            switch action {
            case .effort: guard updated.day == period.day else { return false }
            case .ritual: guard updated.night == period.night else { return false }
            case .automatic(true): guard bedtime(now: current) != nil else { return false }
            case .automatic(false), .clear: break
            }
            return store.commit(action, period: updated, scope: scope, env: env)
        }
        result.readings = readings(day: period.day, now: now)
        result.bedtime = bedtime(now: now)
        result.canPlan = screens.bedtime.isEnabled
        result.due = result.ritual == nil && TodayChoices.canOffer(at: now, bedtime: result.bedtime,
                                                                  optedIn: result.automatic, training: training)
        return result
    }

    private struct Deadline: Equatable {
        let time: Date
        let revision: Int
    }

    func body(content: Content) -> some View {
        let clock = state.env.clock
        let now = clock.now()
        let current = period(at: now)
        let input = presentation(now: now, period: current)
        let events = [current.next, input?.bedtime, input?.bedtime?.addingTimeInterval(-TodayChoices.lead)]
        let next = events.compactMap { $0 }.filter { $0 > now }.min()
        let visible = activeTab && scene == .active && input != nil
        let deadline = visible ? next.map { Deadline(time: $0, revision: state.pickerDayBoundary.scheduleRevision) } : nil
        content.environment(\.todayChoices, input)
            .task(id: deadline) {
                guard let deadline else { return }
                while !Task.isCancelled {
                    let delay = deadline.time.timeIntervalSince(clock.now())
                    if delay <= 0 { break }
                    do { try await clock.sleep(for: .seconds(delay)) } catch { return }
                }
                if !Task.isCancelled { screens.todayChoices.tick() }
            }
    }
}
