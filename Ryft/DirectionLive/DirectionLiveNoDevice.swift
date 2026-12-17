import SwiftUI

@MainActor
struct DirectionLiveNoDevice {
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
        return CheckinSheetModel(store: checkIn, status: status, canSkip: true,
                                 wakeDayClock: (status.date, checkIn.timeZone))
    }

    func readings(day: Date, calendar: Calendar, history: [RecoveryCheckin] = []) -> DirectionNoDeviceReadings? {
        guard canRead else { return nil }
        let key = DayFormat.string(from: day, calendar: calendar)
        let current = checkIn.enabled ? checkIn.status.flatMap { $0.date == checkIn.ringDay ? $0 : nil } : nil
        let status: DirectionNoDeviceReadings.CheckIn = switch checkIn.card {
        case .due: .due
        case .skipped: .skipped
        case .waiting, .waitingForConsent: .waiting
        case .done: .saved
        case nil: .unavailable
        }
        let estimate = current.flatMap { $0.source == .checkin && $0.checkin?.superseded != true ? $0 : nil }
        let confidence: String? = switch estimate?.confidence {
        case .low: DirectionUnwiredNotice.localized("estimate_low_confidence", locale: locale)
        case .medium: DirectionUnwiredNotice.localized("estimate_medium_confidence", locale: locale)
        case .high: DirectionUnwiredNotice.localized("estimate_high_confidence", locale: locale)
        case nil: nil
        }
        let recent = (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: day).map { DayFormat.string(from: $0, calendar: calendar) }
        }
        let answers = Dictionary(history.filter { !$0.superseded }.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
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

    func makeSleep(day: Date) -> AddSleepModel {
        let env = state.env
        let key = DayFormat.string(from: day)
        let existing: (String) -> AddSleepModel.Night = { key in
            if env.activities.manualSleep(onDay: key) != nil { return .added }
            if self.state.repository.day(key)?.sleep != nil || self.state.repository.latestScore(key)?.sleepActualMin != nil { return .recorded }
            return .none
        }
        if let edited = env.activities.manualSleep(onDay: key) { return AddSleepModel(env: env, editing: edited, night: existing, onDeviceOnly: true) }
        return AddSleepModel(env: env, day: day, night: existing, onDeviceOnly: true)
    }

    private func night(_ key: String, fallback: RecoveryCheckin?) -> DirectionNoDeviceReadings.Night? {
        if let local = state.env.activities.manualSleep(onDay: key) {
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

    func checkInPage(owner: AccountBinding) -> some View {
        DirectionLiveCheckIn(model: makeCheckIn(), isCurrent: { owner.isCurrent(in: state.env) && canRead })
    }

    func sleepPage(day: Date, owner: AccountBinding) -> some View {
        DirectionLiveAddSleep(model: makeSleep(day: day), calendar: state.pickerDayBoundary.phoneCalendar,
                              isCurrent: { owner.isCurrent(in: state.env) && canRead })
    }
}

struct DirectionLiveCheckIn: View {
    @State private var model: CheckinSheetModel?
    @State private var soreness: DirectionSoreness?
    @Environment(\.directionFinishEntry) private var finish
    let isCurrent: () -> Bool

    init(model: CheckinSheetModel?, isCurrent: @escaping () -> Bool) {
        _model = State(initialValue: model)
        self.isCurrent = isCurrent
    }

    var body: some View {
        if isCurrent(), let model {
            DirectionMorningCheckIn(ratings: 1...5, entry: entry(model),
                                    times: model.hasReportedTimes ? nil : DirectionCheckInTimes(zone: model.timeZoneName), canSave: model.canSave,
                                    issue: (model.error?.message ?? model.validation?.message).map { Text(verbatim: $0) },
                                    actions: (save: {
                                        Task {
                                            if await Self.save(model, isCurrent: isCurrent) { finish(true) }
                                        }
                                    }, skip: {
                                        guard isCurrent() else { return }
                                        model.skip()
                                        finish(false)
                                    }))
            .disabled(model.isWorking)
        } else if isCurrent() {
            DirectionDetailPage("morning_check_in") { DirectionUnwiredNotice(comingSoon: false) }
        }
    }

    static func save(_ model: CheckinSheetModel, isCurrent: () -> Bool) async -> Bool {
        guard isCurrent(), model.canSave else { return false }
        model.quality = DirectionLiveNoDevice.storedRating(DirectionLiveNoDevice.ratingStep(model.quality))
        model.freshness = DirectionLiveNoDevice.storedRating(DirectionLiveNoDevice.ratingStep(model.freshness))
        let closed = await model.save()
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
                              issue: issue ?? model.issues.first.map(AddSleepModel.message), onDevice: model.staysOnDevice, canSave: model.canSave) {
                guard isCurrent() else { return }
                if Self.save(model, quality: quality, isCurrent: isCurrent) {
                    finish(true)
                } else {
                    issue = DirectionUnwiredNotice.localized("live_sleep_save_failed", locale: locale)
                }
            }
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
