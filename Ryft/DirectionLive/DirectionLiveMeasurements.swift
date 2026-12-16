import Foundation

/// Guarded repository measurements, using Today's presentation to choose the day shown on its tiles.
@MainActor
struct DirectionLiveMeasurements {
    static let historyDays = 7
    private static let recoveryDays = 14

    let state: AppState
    let day: Date
    let calendar: Calendar
    let locale: Locale
    let key: String

    init(state: AppState, day: Date, calendar: Calendar, locale: Locale) {
        let key = DayFormat.string(from: state.env.clock.now())
        self.state = state
        self.day = DayFormat.date(from: key, calendar: calendar) ?? day
        self.calendar = calendar
        self.locale = locale
        self.key = key
    }

    var canRead: Bool {
        let env = state.env
        return env.reads.ownsRecord && (env.isDemo || (env.auth.isSignedIn && !env.auth.isLeaving && !env.auth.isDeletingAccount))
    }

    private func dayDetail(_ key: String) -> DayDetail? {
        guard canRead, let detail = state.repository.day(key), detail.score.day == key else { return nil }
        return detail
    }

    private func dayScore(_ key: String) -> DailyScore? {
        guard canRead, let score = state.repository.latestScore(key), score.day == key else { return nil }
        return score
    }

    var workout: Workout? {
        dayDetail(key)?.workouts.max { a, b in
            a.start == b.start ? a.id.uuidString < b.id.uuidString : a.start < b.start
        }
    }

    func pages(today model: TodayViewModel, brief: CoachBrief? = nil, planner: BedtimePlanner? = nil,
               recoveryCheckin: RecoveryCheckinStore? = nil) -> DirectionDayPages? {
        guard canRead else { return nil }
        let current = Self.lastScoredTiles(model.content(recovery: recoveryCheckin))
        let todayKey = DayFormat.string(from: current.facts.now)
        let tiles = TodayTilesContent(current, brief: brief)
        let todayScore = current.facts.today.flatMap { $0.day == todayKey ? $0 : nil }
        // A check-in can supply the tile's Recovery before the day has a score row.
        let estimateDay = tiles.recoveryConfidence.map { _ in DailyScore.empty(day: todayKey) }
        guard let score = current.presentation.tiles.source ?? todayScore ?? estimateDay else { return nil }
        let earlier = tiles.isEarlierDay
        let todayDate = DayFormat.date(from: todayKey, calendar: calendar) ?? day
        let scoreDate = DayFormat.date(from: score.day, calendar: calendar) ?? todayDate
        let detail = state.todayScenario == nil ? dayDetail(score.day)?.sleep : nil
        let nights = sleepNights
        let rangeNight = nights[score.day]
        let sleep = DirectionLiveSleep(day: scoreDate, calendar: calendar, detail: detail, rangeNight: rangeNight)
        let sleepMinutes = tiles.sleepMinutes ?? score.sleepActualMin ?? detail?.totalMin ?? rangeNight?.totalMin
        let bedtime = earlier ? nil : planner?.bedtime.flatMap { calendar.isDate($0, inSameDayAs: todayDate) ? $0 : nil }
        let wake = bedtime == nil ? nil : planner?.plan?.wake
        let night = sleep.night(score: score, minutes: sleepMinutes, bedtime: bedtime, wake: wake)
        let days = recentDays(Self.historyDays + 1, endingAt: scoreDate)
        let hrv = hrvWeek(endingAt: score, days: days)
        let calibration = calibrationText(score: score, today: current, todayKey: todayKey)
        let target = TodayStrainBand.targetZone(score: score, brief: brief)
        let morning = brief.flatMap { brief -> CoachBriefPresentation? in
            guard brief.day == score.day, !brief.stale else { return nil }
            return CoachBriefPresentation(brief, strainSoFar: score.strain, now: current.facts.now, calendar: calendar, locale: locale)
        }
        let today = DirectionTodayData(
            day: todayDate, briefingSubtitle: morning?.line ?? "", recovery: tiles.recovery,
            strain: score.strain, strainTarget: target,
            hrv: Self.whole(score.hrvMs), hrvDelta: hrv.delta,
            comparisonDays: Self.historyDays, hrvBars: Self.bars(Array(hrv.values.suffix(Self.historyDays)), height: DirectionTodayMetrics.barSize.height),
            night: night,
            recoveryBand: current.recoveryBand, hrvMetric: Self.hrvName(score), calibration: calibration,
            recoverySource: tiles.recoverySource, partial: score.energyPartialDay == true,
            measurementDayCaption: earlier ? tiles.caption : nil)
        let prior = days.dropLast()
        let efficiencies = prior.map { nights[$0]?.efficiency.map(Double.init) }
        let debts = prior.map { state.repository.latestScore($0)?.sleepDebtMin.map(Double.init) }
        let changes = DirectionLiveSleep.Changes(
            efficiency: Self.relativeChange((detail?.efficiency ?? rangeNight?.efficiency).map(Double.init), prior: efficiencies[...]),
            debt: Self.delta(score.sleepDebtMin.map(Double.init), baseline: Self.mean(debts[...])))
        return DirectionDayPages(today: today, recovery: recovery(today, score: score, day: scoreDate, briefing: morning),
                                 sleep: sleep.page(score: score, night: night, hrv: today.hrv, hrvMetric: today.hrvMetric,
                                                   hrvDelta: today.hrvDelta, changes: changes))
    }

    var health: DirectionHealthData? {
        guard canRead else { return nil }
        let score = dayScore(key)
        let days = recentDays(Self.historyDays + 1, endingAt: day)
        let history = weekRows(days)
        let nights = sleepNights
        let hrv = hrvWeek(endingAt: score, days: days)
        let resting = weekValues(.rhr, days: days, rows: history, value: \.rhr)
        let sleep = days.suffix(Self.historyDays).map { id in
            nights[id]?.totalMin.map(Double.init) ?? history[id]?.sleepActualMin.map(Double.init)
        }
        let oxygen = days.suffix(Self.historyDays).map { history[$0]?.spo2 }
        guard score != nil || nights[key] != nil || [hrv.values, resting, sleep, oxygen].contains(where: { $0.contains { $0 != nil } })
        else { return nil }
        let rest = score?.rhr
        return DirectionHealthData(hrv: Self.whole(hrv.values.last.flatMap { $0 }), hrvDelta: hrv.delta,
                                   restingHeartRate: Self.whole(rest), heartRateDelta: Self.delta(rest, baseline: Self.mean(resting.dropLast())),
                                   comparisonDays: Self.historyDays, sleepScore: score?.sleepPerformance,
                                   sleepDuration: (score?.sleepActualMin ?? dayDetail(key)?.sleep?.totalMin ?? nights[key]?.totalMin).map(Self.duration),
                                   oxygenPercent: Self.whole(score?.spo2), hrvMetric: hrv.metric,
                                   hrvTrend: Array(hrv.values.suffix(Self.historyDays)), heartRateTrend: Array(resting.suffix(Self.historyDays)),
                                   sleepBars: Self.bars(sleep, height: DirectionInstrumentMetrics.barsSize.height),
                                   oxygenBars: Self.bars(oxygen, height: DirectionInstrumentMetrics.barsSize.height))
    }

    private func recentDays(_ count: Int, endingAt day: Date) -> [String] {
        (0..<count).reversed().map {
            DayFormat.string(from: DayFormat.shift(day, days: -$0, calendar: calendar), calendar: calendar)
        }
    }

    private func weekRows(_ days: [String]) -> [String: DailyScore] {
        Dictionary(uniqueKeysWithValues: days.compactMap { id in
            state.repository.latestScore(id).map { (id, $0) }
        })
    }

    private var sleepNights: [String: SleepNight] {
        Dictionary(state.cachedSleepRange(.week)?.days.map { ($0.day, $0) } ?? [], uniquingKeysWith: { _, latest in latest })
    }

    private func weekValues(_ metric: TrendMetric, days: [String], rows: [String: DailyScore], value: KeyPath<DailyScore, Double?>) -> [Double?] {
        let points = state.cachedTrend(metric, range: .week)?.points ?? []
        let series = Dictionary(points.map { ($0.day, $0.value) }, uniquingKeysWith: { _, latest in latest })
        return days.map { id in
            if let row = rows[id] { return row[keyPath: value] }
            return series[id].flatMap { $0 }
        }
    }

    private func hrvWeek(endingAt score: DailyScore?, days: [String]) -> (values: [Double?], metric: String?, delta: Int?) {
        let rows = weekRows(days)
        let values = weekValues(.hrv, days: days, rows: rows, value: \.hrvMs)
        let scoreMetric = Self.hrvName(score)
        let metric = scoreMetric ?? days.dropLast().reversed().lazy.compactMap { Self.hrvName(rows[$0]) }.first
        let series = zip(days, values).map { id, value -> Double? in
            let isShownDay = id == days.last
            let row = isShownDay ? score : rows[id]
            if let metric, Self.hrvName(row) != metric { return nil }
            return isShownDay ? score?.hrvMs : value
        }
        let delta = scoreMetric.flatMap { _ in Self.relativeChange(score?.hrvMs, prior: series.dropLast()) }
        return (series, metric, delta)
    }

    private func calibrationText(score: DailyScore, today: TodayContent, todayKey: String) -> String? {
        guard score.calibrating else { return nil }
        if score.day == todayKey, today.facts.today?.day == todayKey {
            switch today.presentation.note {
            case .blocked?, .learning?, .needsVitals?, .recalculating?: return today.presentation.note?.text
            default: break
            }
        }
        let nights: Int = if score.day == todayKey, today.facts.today?.day == todayKey, case .baselines(let nights) = today.presentation.gauge {
            nights
        } else {
            score.baselineDays
        }
        let key = DirectionUnwiredNotice.localized("live_calibration_progress", locale: locale)
        return String(format: key, locale: locale, nights, DailyScore.baselineNightsRequired)
    }

    private func recovery(_ today: DirectionTodayData, score: DailyScore, day: Date, briefing: CoachBriefPresentation?) -> DirectionRecoveryData {
        var recent = recentDays(Self.recoveryDays, endingAt: day).map { state.repository.latestScore($0)?.recovery.map(Double.init) }
        recent[recent.count - 1] = today.recovery.map(Double.init)
        let previous = recent.dropLast().last.flatMap { $0 }
        let change = Self.delta(today.recovery.map(Double.init), baseline: previous)
        let estimate = today.recoverySource.map { _ in DirectionUnwiredNotice.localized("estimated", locale: locale) }
        return DirectionRecoveryData(day: day, recovery: today.recovery, briefingTitle: today.calibration ?? estimate ?? briefing?.stanceWord,
                                     briefingSubtitle: today.recoverySource ?? briefing?.line, scoreState: today.recoveryBand, change: change,
                                     days: Self.recoveryDays, bars: Self.bars(recent, height: DirectionDetailMetrics.recoveryPlot.height),
                                     hrv: today.hrv, hrvMetric: today.hrvMetric, hrvDelta: Self.delta(score.hrvMs, baseline: score.hrvBaselineMs),
                                     restingHeartRate: Self.whole(score.rhr), restingDelta: Self.delta(score.rhr, baseline: score.rhrBaseline),
                                     respiratoryRate: score.respRate)
    }

    /// Round 2's R3 in Direction only: while today's night is pending, the tiles show the last scored day, labelled as an
    /// earlier day, even when that day has no readiness (a tracker that shares no HRV). The flag-off Today keeps its own
    /// rule (the last day with a readiness).
    static func lastScoredTiles(_ current: TodayContent) -> TodayContent {
        let scores = current.facts.scores
        guard current.presentation.row == .pending, scores.today.map({ $0.standing == .unscored }) ?? true,
              let last = scores.prior.last(where: { $0.day < scores.day && $0.standing != .unscored }),
              last.day > current.presentation.tiles.source?.day ?? "" else { return current }
        var presentation = current.presentation
        presentation.tiles = TodayPresentation.Tiles(source: last, isEarlierDay: true)
        return TodayContent(facts: current.facts, presentation: presentation, hero: current.hero, hasDataSource: current.hasDataSource,
                            readinessWeek: current.readinessWeek, detailSleepMin: current.detailSleepMin)
    }

    static func hrvName(_ score: DailyScore?) -> String? {
        guard let score, score.hrvMs != nil else { return nil }
        if let metric = score.coverage?.hrvMetric { return metric.rawValue.uppercased() }
        // Rows predating coverage served SDNN. A present coverage object without a known metric is ambiguous.
        return score.coverage == nil ? "SDNN" : nil
    }

    static func duration(_ minutes: Int) -> Duration { .seconds(Double(minutes) * 60) }

    static func whole(_ value: Double?) -> Int? {
        value.flatMap { Int(exactly: $0.rounded(Rounding.rule)) }
    }

    static func delta(_ value: Double?, baseline: Double?) -> Int? {
        guard let value, let baseline else { return nil }
        return whole(value - baseline)
    }

    private static func relativeChange(_ value: Double?, prior: ArraySlice<Double?>) -> Int? {
        guard let value, let baseline = mean(prior), baseline > 0 else { return nil }
        return whole((value - baseline) / baseline * 100)
    }

    private static func mean(_ values: ArraySlice<Double?>) -> Double? {
        let readings = values.compactMap { $0 }.filter(\.isFinite)
        guard !readings.isEmpty else { return nil }
        return readings.reduce(0, +) / Double(readings.count)
    }

    private static func bars(_ values: [Double?], height: CGFloat) -> [CGFloat] {
        guard let maximum = values.compactMap({ $0 }).filter(\.isFinite).max(), maximum > 0 else { return [] }
        // Zero-height slots reserve the day without making a missing reading visible as a value.
        return values.map { CGFloat(($0 ?? 0) / maximum) * height }
    }
}

/// Keep the visible day's layout if a provisional read during scoring drops measurements.
struct DirectionLiveDayPresentation {
    private var key: String?
    private var visible: DirectionDayPages?
    private var health: DirectionHealthData?

    mutating func remember(_ pages: DirectionDayPages?, health: DirectionHealthData?, key: String) {
        self.key = key
        visible = pages
        self.health = health
    }

    mutating func rememberHealth(_ health: DirectionHealthData?, key: String) {
        guard key == self.key else { return }
        self.health = health
    }

    func resolve(_ pages: DirectionDayPages?, key: String, preserve: Bool) -> DirectionDayPages? {
        guard preserve, key == self.key, let visible, visible.today.hasMeasurements else { return pages }
        guard let pages, pages.recovery.day >= visible.recovery.day else { return visible }
        let new = DirectionDayRevision(pages)
        let old = DirectionDayRevision(visible)
        let losesValue = (old.recovery != nil && new.recovery == nil)
            || (old.strain != nil && new.strain == nil)
            || (old.hrv != nil && new.hrv == nil)
            || (old.restingHeartRate != nil && new.restingHeartRate == nil)
            || (old.sleepScore != nil && new.sleepScore == nil)
            || (old.sleepDuration != nil && new.sleepDuration == nil)
            || (!old.sleepStages.isEmpty && new.sleepStages.isEmpty)
        return losesValue ? visible : pages
    }

    func resolveHealth(_ incoming: DirectionHealthData?, key: String, preserve: Bool) -> DirectionHealthData? {
        guard preserve, key == self.key, let health else { return incoming }
        guard let incoming else { return health }
        let losesValue = (health.hrv != nil && incoming.hrv == nil)
            || (health.restingHeartRate != nil && incoming.restingHeartRate == nil)
            || (health.sleepScore != nil && incoming.sleepScore == nil)
            || (health.sleepDuration != nil && incoming.sleepDuration == nil)
            || (health.oxygenPercent != nil && incoming.oxygenPercent == nil)
        return losesValue ? health : incoming
    }
}
