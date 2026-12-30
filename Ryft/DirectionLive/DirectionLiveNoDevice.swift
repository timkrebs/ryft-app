import SwiftUI

@MainActor
struct DirectionLiveNoDevice {
    struct StatusReadID: Equatable {
        let owner: RecoveryCheckinStore.Owner
        let day: String
        let online: Bool
    }

    let state: AppState
    let checkIn: RecoveryCheckinStore
    let planner: BedtimePlanner
    let locale: Locale

    var canRead: Bool {
        let env = state.env
        return env.reads.ownsRecord && (env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount))
    }

    static func storedRating(_ step: Int) -> Int? {
        (1...5).contains(step) ? step * 2 : nil
    }

    static func ratingStep(_ stored: Int?) -> Int {
        guard let stored, (1...10).contains(stored) else { return 0 }
        return (stored + 1) / 2
    }

    static func storedSoreness(_ soreness: DirectionSoreness) -> Bool { soreness != .none }
    static func soreness(_ stored: Bool) -> DirectionSoreness { stored ? .little : .none }

    func makeCheckIn() -> CheckinSheetModel? {
        guard canRead, checkIn.offersSheet else { return nil }
        let status = checkIn.sheetStatus ?? RecoveryStatus(
            date: checkIn.ringDay, source: .none, confidence: nil, recoveryScore: nil, needsCheckin: true,
            checkin: nil, suggestedBedtime: nil, suggestedWakeTime: nil, suggestionBasis: nil
        )
        let timeZone = checkIn.timeZone
        return CheckinSheetModel(store: checkIn, status: status, canSkip: true,
                                 wakeDayClock: (status.date, timeZone), enteredNight: enteredNight(on: status.date, timeZone: timeZone))
    }

    // Add sleep files by the phone's wake day. Shift the keys in GMT and judge the wake on the account's clock.
    private func enteredNight(on day: String, timeZone: TimeZone) -> (bedtime: Date, wakeTime: Date)? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard let date = DayFormat.date(from: day, calendar: calendar) else { return nil }
        for shift in [0, -1, 1] {
            let key = DayFormat.string(from: DayFormat.shift(date, days: shift, calendar: calendar), calendar: calendar)
            guard let night = visibleNight(key) else { continue }
            let offset = SleepDialMath.tzOffset(for: night.wake, timeZone: timeZone)
            if SleepDialMath.pathDate(night.wake, tzOffsetSec: offset) == day { return (night.bed, night.wake) }
        }
        return nil
    }

    func readings(day: Date, calendar: Calendar) -> DirectionNoDeviceReadings? {
        guard canRead else { return nil }
        let key = DayFormat.string(from: day, calendar: calendar)
        let status = checkInState
        let estimate = estimate(for: checkIn.ringDay)
        let confidence: String? = switch estimate?.confidence {
        case .low: DirectionUnwiredNotice.localized("estimate_low_confidence", locale: locale)
        case .medium: DirectionUnwiredNotice.localized("estimate_medium_confidence", locale: locale)
        case .high: DirectionUnwiredNotice.localized("estimate_high_confidence", locale: locale)
        case nil: nil
        }
        let recent = (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: day).map { DayFormat.string(from: $0, calendar: calendar) }
        }
        let answers = Dictionary(checkIn.recentHistory.filter { !$0.superseded }.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
        let week = recent.map { night($0, fallback: answers[$0]) }
        let readinessWeek = recent.map { key -> Double? in
            guard checkIn.enabled else { return nil }
            return (checkIn.storedAnswer(for: key) ?? (key == checkIn.ringDay ? nil : answers[key])).flatMap { $0.superseded ? nil : Double($0.recoveryScore) }
        }
        let score = state.repository.latestScore(key)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: day)
            .map { DayFormat.string(from: $0, calendar: calendar) }
        let workout = yesterday.flatMap { state.repository.day($0)?.workouts.max(by: { $0.start < $1.start }) }
        return DirectionNoDeviceReadings(day: day, calendar: calendar, checkIn: status, readiness: estimate?.recoveryScore,
                                         confidence: confidence, night: week.last.flatMap { $0 }, week: week, readinessWeek: readinessWeek,
                                         need: planner.plan?.needMin ?? state.user?.sleepBaseMin,
                                         debt: score?.sleepDebtMin, consistency: score?.sleepConsistency,
                                         loggedWorkout: workout.map(workoutSummary), canAddSleep: true)
    }

    private var checkInState: DirectionNoDeviceReadings.CheckIn {
        switch checkIn.card {
        case .due: .due
        case .skipped: .skipped
        case .waiting, .waitingForConsent: .waiting
        case .done: .saved
        case nil: .unavailable
        }
    }

    func estimate(for day: String) -> RecoveryStatus? {
        guard checkIn.enabled, checkIn.availability != .notLive, let status = checkIn.status,
              status.date == day, status.source == .checkin, status.checkin?.superseded != true else { return nil }
        return status
    }

    func noNightToday(_ today: TodayViewModel, day: String) -> DirectionNoNightDay? {
        guard isNoNight(today, day: day) else { return nil }
        let usesCheckIn = trackerCheckInEnabled && checkIn.ringDay == day
        let enteredSleep = visibleNight(day).map { Duration.seconds($0.wake.timeIntervalSince($0.bed)) }
        let score = usesCheckIn ? estimate(for: day)?.recoveryScore : nil
        var status = usesCheckIn ? checkInState : .unavailable
        if status == .due, !canOfferTrackerCheckIn { status = .unavailable }
        if status == .saved, score == nil { status = .unavailable }
        return DirectionNoNightDay(checkIn: status, estimate: score, enteredSleep: enteredSleep)
    }

    private var trackerCheckInEnabled: Bool {
        guard checkIn.enabled else { return false }
        let flags = state.env.flags
        // Tracker no-night needs an explicit rollout. The shared store still uses the legacy compiled default.
        switch flags.source(of: .recoveryCheckin) {
        case .override: return true
        case .remote: return flags.remoteValue(.recoveryCheckin) == true
        case .compiled: return false
        }
    }

    private var canOfferTrackerCheckIn: Bool {
        let env = state.env
        let reads = env.reads
        // A failed refresh can leave a cached prompt in the store.
        _ = reads.revision
        return (env.isDemo || env.connectivity.isOnline) && checkIn.availability == .live
            && (reads.states[.recovery]?.consecutiveFailures ?? 0) == 0
    }

    private func isNoNight(_ today: TodayViewModel, day: String) -> Bool {
        guard canRead, let score = today.facts.today, score.day == day else { return false }
        return score.recoveryMissing == .noNight
    }

    func statusReadID(owner: AccountBinding, hasTracker: Bool, today: TodayViewModel, day: String, online: Bool) -> StatusReadID? {
        guard owner.isCurrent(in: state.env), canRead else { return nil }
        guard hasTracker ? trackerCheckInEnabled && isNoNight(today, day: day) : checkIn.enabled else { return nil }
        return StatusReadID(owner: checkIn.owner, day: day, online: online)
    }

    func loadStatus(_ read: StatusReadID, hasTracker: Bool, today: TodayViewModel, online: Bool) async {
        guard !Task.isCancelled,
              statusReadID(owner: AccountBinding(state.env), hasTracker: hasTracker, today: today, day: read.day, online: online) == read else { return }
        // The offline pass restores the outbox even when connectivity was known before launch.
        if read.online {
            await checkIn.load()
        } else {
            checkIn.restoreOffline()
        }
    }

    private func visibleNight(_ key: String) -> ManualSleepSnapshot? {
        guard let night = state.env.activities.manualSleep(onDay: key), !night.isTombstone else { return nil }
        return night
    }

    func makeSleep(day: Date) -> AddSleepModel {
        let env = state.env
        let key = DayFormat.string(from: day)
        let existing: (String) -> AddSleepModel.Night = { key in
            if self.visibleNight(key) != nil { return .added }
            let score = self.state.repository.latestScore(key)
            if score?.sleepActualMin != nil || self.state.repository.day(key)?.sleep(matching: score) != nil { return .recorded }
            return .none
        }
        if let edited = visibleNight(key) { return AddSleepModel(env: env, editing: edited, night: existing, onDeviceOnly: true) }
        return AddSleepModel(env: env, day: day, night: existing, onDeviceOnly: true)
    }

    private func night(_ key: String, fallback: RecoveryCheckin?) -> DirectionNoDeviceReadings.Night? {
        if let local = visibleNight(key) {
            let quality = local.perceivedQuality.map { DirectionUnwiredNotice.localized($0, locale: locale) }
            return .init(minutes: Int(local.wake.timeIntervalSince(local.bed) / 60), bedtime: local.bed, wake: local.wake, quality: quality)
        }
        guard checkIn.enabled, let answer = checkIn.storedAnswer(for: key) ?? (key == checkIn.ringDay ? nil : fallback), !answer.superseded else { return nil }
        return .init(minutes: answer.sleepDurationMin, bedtime: answer.bedtime, wake: answer.wakeTime, quality: nil)
    }

    private func workoutSummary(_ workout: Workout) -> String {
        let minutes = Int(workout.end.timeIntervalSince(workout.start) / 60)
        let summary = ActivityStyle.title(for: workout.activity) + " · " + DirectionDetailFormat.duration(minutes: minutes, locale: locale)
        guard let effort = workout.sessionRpe else { return summary }
        return summary + " · " + DirectionUnwiredNotice.localized("workout_effort_short", locale: locale) + " "
            + effort.formatted(.number.servedPrecision(.fractionLength(0...1)).locale(locale))
    }

    func checkInPage(owner: AccountBinding, screens: ScreenModels) -> some View {
        // A save can outlive this render. Recheck the source even before SwiftUI updates the overlay.
        let isCurrent = { @MainActor @Sendable in
            owner.isCurrent(in: state.env) && canRead
                && (trackerCheckInEnabled || !DirectionLiveInputs.hasDataSource(state: state, screens: screens))
        }
        return DirectionLiveCheckIn(model: isCurrent() ? makeCheckIn() : nil, isCurrent: isCurrent)
    }

    func sleepPage(day: Date, owner: AccountBinding) -> some View {
        DirectionLiveAddSleep(model: makeSleep(day: day), calendar: state.pickerDayBoundary.phoneCalendar,
                              isCurrent: { owner.isCurrent(in: state.env) && canRead })
    }
}

struct DirectionLiveCheckIn: View {
    @State private var model: CheckinSheetModel?
    @State private var soreness: DirectionSoreness?
    @State private var dismissed = false
    @Environment(\.directionFinishEntry) private var finish
    let isCurrent: @MainActor @Sendable () -> Bool

    init(model: CheckinSheetModel?, isCurrent: @escaping @MainActor @Sendable () -> Bool) {
        _model = State(initialValue: model)
        self.isCurrent = isCurrent
    }

    var body: some View {
        content.onChange(of: model != nil && isCurrent(), initial: true) { _, eligible in
            guard !eligible, !dismissed else { return }
            dismissed = true
            finish(false)
        }
    }

    @ViewBuilder private var content: some View {
        if let model {
            let source: DirectionCheckInTimes.Source? = switch model.timesSource {
            case .entered: .entered
            case .suggested: .suggested
            case .answer, .defaults: nil
            }
            DirectionMorningCheckIn(ratings: 1...5, entry: entry(model),
                                    times: DirectionCheckInTimes(zone: model.timeZoneName, source: source, elapsedMinutes: model.duration),
                                    canSave: model.canSave, saving: model.saving,
                                    issue: (model.error?.message ?? model.validation?.message).map { Text(verbatim: $0) },
                                    actions: (save: {
                                        Task {
                                            if await Self.save(model, isCurrent: { !dismissed && isCurrent() }) { finish(true) }
                                        }
                                    }, skip: {
                                        guard isCurrent() else { return }
                                        model.skip()
                                        finish(false)
                                    }))
            .disabled(model.isWorking)
        } else {
            Color.clear
        }
    }

    static func save(_ model: CheckinSheetModel, isCurrent: @escaping @MainActor @Sendable () -> Bool) async -> Bool {
        guard isCurrent(), model.canSave else { return false }
        model.quality = DirectionLiveNoDevice.storedRating(DirectionLiveNoDevice.ratingStep(model.quality))
        model.freshness = DirectionLiveNoDevice.storedRating(DirectionLiveNoDevice.ratingStep(model.freshness))
        let closed = await model.save(whileAllowed: isCurrent)
        return isCurrent() && closed
    }

    private func entry(_ model: CheckinSheetModel) -> Binding<DirectionNoDeviceEntry> {
        Binding {
            DirectionNoDeviceEntry(sleep: DirectionLiveNoDevice.ratingStep(model.quality), rested: DirectionLiveNoDevice.ratingStep(model.freshness),
                                   soreness: soreness ?? DirectionLiveNoDevice.soreness(model.soreness), quality: .ok,
                                   bedtime: model.bed, wake: model.wake)
        } set: { draft in
            guard isCurrent(), !model.isWorking else { return }
            if draft.sleep != DirectionLiveNoDevice.ratingStep(model.quality) { model.quality = DirectionLiveNoDevice.storedRating(draft.sleep) }
            if draft.rested != DirectionLiveNoDevice.ratingStep(model.freshness) { model.freshness = DirectionLiveNoDevice.storedRating(draft.rested) }
            soreness = draft.soreness
            model.soreness = DirectionLiveNoDevice.storedSoreness(draft.soreness)
            if draft.bedtime != model.bed || draft.wake != model.wake {
                model.bed = draft.bedtime
                model.wake = draft.wake
                model.clearError()
            }
        }
    }
}

struct DirectionLiveAddSleep: View {
    @State private var model: AddSleepModel
    @State private var quality: DirectionSleepQuality
    @State private var issue: String?
    @Environment(\.directionFinishEntry) private var finish
    @Environment(\.locale) private var locale
    let calendar: Calendar
    let isCurrent: () -> Bool

    init(model: AddSleepModel, calendar: Calendar, isCurrent: @escaping () -> Bool) {
        _model = State(initialValue: model)
        _quality = State(initialValue: model.perceivedQuality.flatMap(DirectionSleepQuality.init(rawValue:)) ?? .ok)
        self.calendar = calendar
        self.isCurrent = isCurrent
    }

    var body: some View {
        if isCurrent() {
            DirectionAddSleep(entry: entry, days: (weekday(model.bed), weekday(model.wake)),
                              issue: message, onDevice: model.staysOnDevice, canSave: model.canSave) {
                guard isCurrent() else { return }
                if Self.save(model, quality: quality, isCurrent: isCurrent) {
                    finish(true)
                } else {
                    issue = DirectionUnwiredNotice.localized("live_sleep_save_failed", locale: locale)
                }
            }
        }
    }

    private var message: String? {
        switch model.conflict {
        case .deleting: DirectionUnwiredNotice.localized("live_sleep_deleting", locale: locale)
        case .changed: DirectionUnwiredNotice.localized("live_sleep_changed", locale: locale)
        case nil: issue ?? model.issues.first.map(AddSleepModel.message)
        }
    }

    static func save(_ model: AddSleepModel, quality: DirectionSleepQuality, isCurrent: () -> Bool) -> Bool {
        isCurrent() && model.save(perceivedQuality: quality.rawValue)
    }

    private var entry: Binding<DirectionNoDeviceEntry> {
        Binding {
            DirectionNoDeviceEntry(sleep: 0, rested: 0, soreness: .none, quality: quality,
                                   bedtime: SleepDialMath.minutes(of: model.bed, timeZone: calendar.timeZone),
                                   wake: SleepDialMath.minutes(of: model.wake, timeZone: calendar.timeZone))
        } set: { draft in
            guard isCurrent() else { return }
            issue = nil
            quality = draft.quality
            let bed = SleepDialMath.minutes(of: model.bed, timeZone: calendar.timeZone)
            let wake = SleepDialMath.minutes(of: model.wake, timeZone: calendar.timeZone)
            guard draft.bedtime != bed || draft.wake != wake,
                  let edited = SleepDialMath.compose(wakeDay: model.targetDay, bed: draft.bedtime, wake: draft.wake,
                                                     timeZone: calendar.timeZone) else { return }
            model.bed = edited.bedtime
            model.wake = edited.wakeTime
        }
    }

    private func weekday(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).weekday(.abbreviated))
    }
}
