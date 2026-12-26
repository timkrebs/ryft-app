import Observation
import SwiftUI

/// The Train tab follows the live day. The repository and Train library own the data and its account binding.
@MainActor
struct DirectionLiveTrain {
    static let week = 7
    static let stepGoal = 10_000
    static let minuteGoal = 150

    let reads: DirectionLiveMeasurements
    let strain: StrainViewModel
    let library: TrainLibrary
    private let ownsAccount: () -> Bool

    init(reads: DirectionLiveMeasurements, strain: StrainViewModel, library: TrainLibrary) {
        self.reads = reads
        self.strain = strain
        self.library = library
        let owner = AccountBinding(reads.state.env)
        ownsAccount = { owner.isCurrent(in: reads.state.env) }
    }

    private var state: AppState { reads.state }
    var env: AppEnvironment { state.env }
    var locale: Locale { reads.locale }
    private var boundary: PickerDayBoundary { state.pickerDayBoundary }

    var isCurrent: Bool {
        reads.canRead && ownsAccount() && !env.auth.isLeaving && !env.auth.isDeletingAccount
            && DayFormat.string(from: boundary.today, calendar: boundary.phoneCalendar) == reads.key
            && DayFormat.string(from: env.clock.now(), calendar: boundary.phoneCalendar) == reads.key
    }

    var id: String { reads.key }

    private var days: [Date] {
        (0..<(Self.week * 2)).reversed().map { DayFormat.shift(reads.day, days: -$0, calendar: reads.calendar) }
    }

    /// Each row routes to its own activity, session or workout page (`activityEntries`); a workout's effort is rated on
    /// its page, so no row opens the effort editor.
    func pages(readState: DirectionLiveTrainReads, startDay: ((PlanDay) -> Bool)? = nil, plus: PlusStore? = nil,
               catalog: ((String, String?, Bool) -> DirectionActivityData?)? = nil, choose: @escaping (String, Bool) -> Void = { _, _ in },
               resume: (() -> Void)? = nil, retry: @escaping () -> Void = {}) -> DirectionTrainInput {
        let current = isCurrent
        let detail = current ? state.repository.day(reads.key) : nil
        let keys = days.map { DayFormat.string(from: $0, calendar: reads.calendar) }
        let scores = readState.scores(owner: AccountBinding(env), keys: keys) { current ? state.repository.newestScore($0) : nil }
        let cached = current ? library.cachedSessions(now: env.clock.now(), showLocalCompletion: true) : []
        let sessions = TrainLibrary.merged(local: cached, remote: detail?.strain?.sessions ?? []).filter { $0.status == .completed }
        let entries = current ? activityEntries(on: reads.day, sessions: sessions) : []
        let activities = entries.map(\.row)
        let today = scores.last.flatMap { $0 }
        // Steps only from the shown score: an older detail written after a corrected range keeps the corrected score but
        // its own stale `strain.steps` (ReadModelWrite.apply), so the strain's figure could bring back removed steps.
        let steps = today?.steps
        let result = readState.result(for: id)
        let activitiesUnavailable = result?.hasActivityReadFailure == true || (result == nil && strain.showsMyDayList)
        var data = trainData(steps: steps, scores: scores, activities: activities,
                             activitiesUnavailable: activitiesUnavailable)
        data.dailySteps = scores.suffix(Self.week).map { $0?.steps }
        data.weekDates = Array(days.suffix(Self.week))
        data.calendar = reads.calendar
        let hasActivityData = !activities.isEmpty || !sessions.isEmpty || scores.contains {
            $0?.activeMin != nil || $0?.volumeKg != nil || $0?.activeKcal != nil
        }
        let status = status(detail: detail, data: data, hasActivityData: hasActivityData, result: result)
        if current {
            if env.flags.isOn(.trainEnabled) {
                data.planInputs = {
                    guard var inputs = await DirectionLivePlanWeek(self).inputs() else { return nil }
                    if let plus { inputs.checkout = DirectionWeekCheckout.bind(plus, current: inputs.current) }
                    if let startDay {
                        let current = inputs.current
                        inputs.start = { id, dayID in
                            guard current(), let day = library.plan(id: id)?.days.first(where: { $0.id == dayID }) else { return false }
                            return startDay(day)
                        }
                    }
                    return inputs
                }
            }
            data.scoreActivities = browserRows(entries)
            data.activitySection = {
                let list = ActivityListState(showsToday: status == .loaded, unavailable: activitiesUnavailable,
                                             loading: result == nil && state.hasDataSource)
                return AnyView(activityBrowser(entries: entries, list: list, catalog: catalog, choose: choose, retry: retry))
            }
        }
        let muscles = Self.muscles(detail?.muscles ?? [], day: reads.day)
        let load = loadData(scores: scores, sessions: sessions, historyKnown: result?.sessionsAnswered == true, muscles: muscles)
        return DirectionTrainInput(day: reads.day, calendar: reads.calendar, data: data, status: status, load: load,
                                   muscles: muscles, catalog: catalog, choose: choose, resume: resume, retry: retry)
    }

    private func status(detail: DayDetail?, data: DirectionTrainData, hasActivityData: Bool,
                        result: DirectionLiveTrainReads.Result?) -> DirectionTrainInput.Status {
        guard isCurrent else { return .loading }
        let hasValues = hasActivityData || data.steps != nil || data.performance != nil || detail?.score.strain != nil
        if state.hasDataSource, result == nil, (detail == nil && data.activities.isEmpty) || !hasValues { return .loading }
        if result?.hasActivityReadFailure == true, !hasValues { return .failed }
        if hasValues { return .loaded }
        if state.hasNoHealthData, result != nil { return .empty }
        return .loaded
    }

    func load(into readState: DirectionLiveTrainReads, userInitiated: Bool = false) async {
        guard isCurrent, state.hasDataSource else { return }
        let request = readState.begin(id)
        async let detailOK = loadDetail(userInitiated: userInitiated)
        async let activitiesOK = loadActivities(userInitiated: userInitiated)
        async let sessionsOK = loadSessions(userInitiated: userInitiated)
        async let history: Void = loadHistory(userInitiated: userInitiated)
        let (detail, activities, sessions, _) = await (detailOK, activitiesOK, sessionsOK, history)
        guard isCurrent, !Task.isCancelled else {
            readState.end(request)
            return
        }
        readState.finish(request, result: .init(hasActivityReadFailure: !detail || !activities, sessionsAnswered: sessions))
    }

    private func loadDetail(userInitiated: Bool) async -> Bool {
        guard isCurrent else { return false }
        do {
            if userInitiated {
                _ = try await state.repository.refreshDay(reads.day, mode: .latest, userInitiated: true)
            } else {
                _ = try await state.dayDetail(for: reads.day)
            }
            return isCurrent && state.repository.day(reads.key) != nil
        } catch {
            return false
        }
    }

    private func loadActivities(userInitiated: Bool) async -> Bool {
        guard isCurrent else { return false }
        guard strain.showsMyDayList else { return true }
        do {
            _ = try await state.repository.refreshActivities(reads.key, mode: userInitiated ? .latest : .ifStale, userInitiated: userInitiated)
            return isCurrent
        } catch {
            return false
        }
    }

    private func loadHistory(userInitiated: Bool) async {
        guard isCurrent, let first = days.first else { return }
        try? await state.repository.refreshHistory(from: first, to: reads.day, mode: userInitiated ? .latest : .ifStale,
                                                  userInitiated: userInitiated)
    }

    private func loadSessions(userInitiated: Bool) async -> Bool {
        guard isCurrent else { return false }
        guard env.flags.isOn(.trainEnabled) else { return false }
        let read = await library.sessionsRead(now: env.clock.now(), userInitiated: userInitiated, isCurrent: { isCurrent && !Task.isCancelled })
        return isCurrent && (read?.fresh == true || read?.fetchedAt != nil)
    }

    private func trainData(steps: Int?, scores: [DailyScore?],
                           activities: [DirectionTrainActivity], activitiesUnavailable: Bool) -> DirectionTrainData {
        let minutes = scores.suffix(Self.week).map { $0?.activeMin }
        let total = Self.sum(minutes.compactMap { $0 })
        let daily = scores.map { $0?.strain.flatMap { (0...21).contains($0) ? $0 : nil } }
        let recent = Array(daily.suffix(Self.week))
        let mean = Self.mean(recent.compactMap { $0 })
        let prior = Self.mean(daily.prefix(Self.week).compactMap { $0 })
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = reads.calendar
        formatter.timeZone = reads.calendar.timeZone
        formatter.dateFormat = "EEE"
        let labels = days.suffix(Self.week).map {
            LocalizedStringKey(formatter.string(from: $0).trimmingCharacters(in: CharacterSet(charactersIn: ".")))
        }
        let size = DirectionTrainMetrics.trendSize
        let trend: [CGPoint] = recent.allSatisfy { $0 != nil } ? recent.compactMap { $0 }.enumerated().map { index, value in
            CGPoint(x: size.width * Double(index) / Double(Self.week - 1), y: DirectionTrainMetrics.trendBaseline * (1 - value / 21))
        } : []
        return DirectionTrainData(steps: steps, stepGoal: Self.stepGoal, stepPercent: Self.percent(steps.map(Double.init), of: Double(Self.stepGoal)),
                                  activeMinutes: total, minuteGoal: Self.minuteGoal,
                                  activePercent: Self.percent(total.map(Double.init), of: Double(Self.minuteGoal)), activities: activities,
                                  performance: mean, performanceDelta: Self.change(mean, prior: prior), comparisonDays: Self.week,
                                  week: labels, trend: trend, dailyStrain: recent, dailyMinutes: minutes, live: true,
                                  activitiesUnavailable: activitiesUnavailable)
    }

    private func loadData(scores: [DailyScore?], sessions: [SessionSummary], historyKnown: Bool, muscles: DirectionMuscleData) -> DirectionLoadData {
        let score = scores.last.flatMap { $0 }
        let load = score?.trainingLoad.flatMap { FitnessLoad($0, locale: locale) }
        let currentSessions = sessions.filter { $0.startedAt >= days[Self.week] && reads.calendar.startOfDay(for: $0.startedAt) <= reads.day }
        let active = weekly(scores.map { $0?.activeMin.map(Double.init) })
        let energy = weekly(scores.map { $0?.activeKcal.map(Double.init) })
        let volume = weekly(zip(days, scores).map { day, score in
            score?.volumeKg ?? Self.sessionVolume(on: day, in: sessions, calendar: reads.calendar)
        })
        let hrr = Self.mean(scores.dropLast().suffix(Self.week).compactMap { $0?.hrrBpm })
        let cardio = FitnessSections(detail: nil, score: score, locale: locale).cardio
        return DirectionLoadData(
            cardio: dial(load?.cardio, title: "cardio", tint: DirectionColor.strain),
            muscular: dial(load?.muscular, title: "muscular", tint: DirectionColor.recovery),
            activeTime: active.total.map { .seconds($0 * 60) }, activeEnergy: DirectionLiveMeasurements.whole(energy.total),
            vo2: score?.vo2max, hrRecovery: DirectionLiveMeasurements.whole(score?.hrrBpm),
            sets: historyKnown || !currentSessions.isEmpty ? currentSessions.reduce(0) { $0 + $1.setCount } : nil,
            volume: volume.total, timeDelta: active.change, energyDelta: energy.change,
            hrDelta: DirectionLiveMeasurements.delta(score?.hrrBpm, baseline: hrr), volumeDelta: volume.change, comparisonDays: Self.week,
            freshness: Self.freshnessPreview(muscles.rows),
            timeCoverage: active.coverage, energyCoverage: energy.coverage, volumeCoverage: volume.coverage,
            vo2Change: cardio?.vo2max?.delta)
    }

    private static func freshnessPreview(_ rows: [DirectionMuscleRow]) -> [DirectionFreshness] {
        let featured = [Muscle.chest, .lats, .quads, .glutes]
        let ordered = featured.compactMap { muscle in rows.first { $0.id == muscle.rawValue } }
        let visible = ordered.isEmpty ? Array(rows.prefix(4)) : ordered
        return visible.compactMap { row in row.freshness.map { .init(title: row.title, percent: $0, tint: row.tint) } }
    }

    private static func sessionVolume(on day: Date, in sessions: [SessionSummary], calendar: Calendar) -> Double? {
        let entries = sessions.filter { calendar.isDate($0.startedAt, inSameDayAs: day) }
        let volumes = entries.compactMap(\.volumeKg)
        return entries.count == volumes.count ? sum(volumes) : nil
    }

    private func dial(_ part: FitnessLoad.Part?, title: LocalizedStringKey, tint: Color) -> DirectionLoadDialData {
        switch part {
        case .band(let band):
            let bounds = if let low = band.low, let high = band.high, low >= 0, high >= low { low...high } else { nil as ClosedRange<Double>? }
            let scale = max(1, band.acute, bounds?.upperBound ?? 0) * 1.15
            let arc = bounds.map { ($0.lowerBound / scale)...($0.upperBound / scale) } ?? 0...0
            return .init(title: title, state: "live_not_available", value: band.acute, optimal: bounds,
                         position: band.acute / scale, band: arc, tint: tint, status: band.status)
        case .building(let days, let needed):
            let status = Self.localized("train_load_baseline", locale: locale, days, needed)
            return .init(title: title, state: "live_not_available", value: nil, optimal: nil, position: 0, band: 0...0, tint: tint, status: status)
        case .unavailable, nil:
            return .init(title: title, state: "live_not_available", value: nil, optimal: nil, position: 0, band: 0...0, tint: tint)
        }
    }

    private func weekly(_ values: [Double?]) -> (total: Double?, change: Int?, coverage: String) {
        let current = values.suffix(Self.week).compactMap { $0 }
        let previous = values.prefix(Self.week).compactMap { $0 }
        let coverage = current.isEmpty ? "" : Self.localized("train_measured_days", locale: locale, current.count, Self.week)
        let total = Self.sum(current)
        // Missing days could have any amount of activity. Only compare fully observed totals.
        let change = current.count == Self.week && previous.count == Self.week ? Self.change(total, prior: Self.sum(previous)) : nil
        return (total, change, coverage)
    }

    private static func sum<T: AdditiveArithmetic>(_ values: [T]) -> T? {
        values.isEmpty ? nil : values.reduce(.zero, +)
    }

    private static func mean(_ values: [Double]) -> Double? { sum(values).map { $0 / Double(values.count) } }

    private static func change(_ current: Double?, prior: Double?) -> Int? {
        guard let current, let prior else { return nil }
        return percent(current - prior, of: prior)
    }

    private static func percent(_ value: Double?, of divisor: Double) -> Int? {
        guard divisor > 0 else { return nil }
        return DirectionLiveMeasurements.whole(value.map { $0 / divisor * 100 })
    }

    static func localized(_ key: String, locale: Locale, _ arguments: CVarArg...) -> String {
        String(format: DirectionUnwiredNotice.localized(key, locale: locale), locale: locale, arguments: arguments)
    }
}

/// Tracks read completion for one account's shell. Day values are always derived from the current account's stores.
@MainActor
@Observable
final class DirectionLiveTrainReads {
    struct Request: Equatable {
        let key: String
        let revision: Int
    }

    struct Result: Equatable {
        let hasActivityReadFailure: Bool
        let sessionsAnswered: Bool

        // swiftlint:disable:next unneeded_synthesized_initializer
        init(hasActivityReadFailure: Bool, sessionsAnswered: Bool) {
            self.hasActivityReadFailure = hasActivityReadFailure
            self.sessionsAnswered = sessionsAnswered
        }
    }

    private var request: Request?
    private var settled: Result?

    // Bridge only an in-flight refresh of this window. Once it ends, even an older correction is authoritative.
    private var loading = false
    @ObservationIgnored private var displayedOwner: AccountBinding?
    @ObservationIgnored private var displayed: [String: DailyScore] = [:]

    func scores(owner: AccountBinding, keys: [String], read: (String) -> DailyScore?) -> [DailyScore?] {
        if displayedOwner != owner {
            displayed = [:]
            displayedOwner = owner
        }
        let refreshing = loading && request?.key == keys.last
        let scores = keys.map { key -> DailyScore? in
            guard let candidate = read(key) else { return nil }
            guard refreshing, candidate.standing != .unscored, let previous = displayed[key],
                  let prior = previous.computedAt, let date = candidate.computedAt, date < prior else { return candidate }
            return previous
        }
        var next: [String: DailyScore] = [:]
        for (key, score) in zip(keys, scores) { next[key] = score }
        displayed = next
        return scores
    }

    func begin(_ key: String) -> Request {
        let next = Request(key: key, revision: (request?.revision ?? 0) + 1)
        if request?.key != key { settled = nil }
        loading = true
        request = next
        return next
    }

    func finish(_ request: Request, result: Result) {
        guard request == self.request else { return }
        settled = result
        end(request)
    }

    func end(_ request: Request) {
        guard request == self.request else { return }
        loading = false
        displayed.removeAll()
    }

    func result(for key: String) -> Result? {
        request?.key == key ? settled : nil
    }
}
