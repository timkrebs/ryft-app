import Foundation

/// Guarded repository measurements, using Today's presentation to choose the day shown on its tiles.
@MainActor
struct DirectionLiveMeasurements {
    static let historyDays = 7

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

    var checkInOfferConfigured: Bool {
        let flags = state.env.flags
        // The legacy flow's compiled default predates the beta. Today needs an explicit rollout or local override.
        return flags.source(of: .recoveryCheckin) == .override || flags.remoteValue(.recoveryCheckin) == true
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
               recoveryCheckin: RecoveryCheckinStore? = nil, health: DirectionHealthData? = nil,
               hasTracker: Bool = true) -> DirectionDayPages? {
        guard canRead else { return nil }
        // The clock's day, not the model's: right after midnight the model can still hold yesterday's row.
        let todayKey = key
        let current = Self.todayTiles(model.content(recovery: recoveryCheckin), todayKey: todayKey)
        let tiles = TodayTilesContent(current, brief: brief)
        // A check-in can supply the tile's Recovery before the day has a score row.
        let estimateDay = tiles.recoveryConfidence.map { _ in DailyScore.empty(day: todayKey) }
        guard let score = current.presentation.tiles.source ?? estimateDay else { return nil }
        let focus = Self.focus(user: state.user, health: health ?? self.health(hasTracker: hasTracker), locale: locale,
                               sleepPerformance: score.day == key ? score.sleepPerformance : nil)
        let todayDate = day
        let measurementDetail = state.todayScenario == nil ? dayDetail(score.day) : nil
        let detail = measurementDetail?.sleep(matching: score)
        let nights = sleepNights
        let rangeNight = detail == nil ? nights[score.day] : nil
        let entered = tiles.sleepMinutes == nil
            ? enteredStandIn(score: score, hasTracker: hasTracker, detail: detail, rangeNight: rangeNight) : nil
        let sleep = DirectionLiveSleep(day: todayDate, calendar: calendar, detail: detail, rangeNight: rangeNight, entered: entered)
        let sleepMinutes = tiles.sleepMinutes ?? score.sleepActualMin ?? detail?.totalMin ?? rangeNight?.totalMin
            ?? entered.map(Self.minutes)
        let bedtime = planner?.bedtime.flatMap { calendar.isDate($0, inSameDayAs: todayDate) ? $0 : nil }
        let wake = bedtime == nil ? nil : planner?.plan?.wake
        let night = sleep.night(score: score, minutes: sleepMinutes, bedtime: bedtime, wake: wake)
        let days = recentDays(Self.historyDays + 1, endingAt: todayDate)
        let hrv = hrvWeek(endingAt: score, days: days)
        let calibration = calibrationText(score: score, today: current, todayKey: todayKey)
        let target = TodayStrainBand.targetZone(score: score, brief: brief)
        let morning = morningBrief(brief, score: score, now: current.facts.now)
        let band = tiles.recovery.map(DirectionRecoveryBand.from)
        let recoveryStatus = recoveryCheckin?.todayOfferStatus
        let noNight = Self.noNight(hasTracker: hasTracker, missingNight: score.recoveryMissing == .noNight,
                                   hasRecovery: score.recovery != nil || tiles.recovery != nil, day: score.day,
                                   status: recoveryStatus.map { ($0.date, $0.needsCheckin) },
                                   enabled: checkInOfferConfigured && recoveryCheckin?.enabled == true,
                                   skipped: recoveryCheckin?.card == .skipped)
        let today = DirectionTodayData(
            day: todayDate, briefingSubtitle: Self.briefing(band: band, calibrating: score.calibrating, estimated: tiles.recoverySource != nil,
                                                          coachLine: morning?.line, locale: locale), recovery: tiles.recovery,
            strain: score.strain, strainTarget: target,
            hrv: Self.whole(score.validHRV), hrvDelta: hrv.delta,
            comparisonDays: Self.historyDays, hrvBars: Self.bars(Array(hrv.values.suffix(Self.historyDays)), height: DirectionTodayMetrics.barSize.height),
            night: night,
            recoveryBand: current.presentation.tiles.calibrating || tiles.recoverySource != nil ? nil : band.map { localized($0.rawValue) },
            hrvMetric: Self.hrvName(score), calibration: calibration,
            recoverySource: tiles.recoverySource, focus: focus, noNight: noNight)
        let prior = days.dropLast()
        let efficiencies = prior.map { nights[$0]?.efficiency.map(Double.init) }
        let debts = prior.map { state.repository.latestScore($0)?.sleepDebtMin.map(Double.init) }
        let changes = DirectionLiveSleep.Changes(
            efficiency: Self.relativeChange((detail?.efficiency ?? rangeNight?.efficiency).map(Double.init), prior: efficiencies[...]),
            debt: Self.delta(score.sleepDebtMin.map(Double.init), baseline: Self.mean(debts[...])))
        // Only a detail from the displayed scoring revision may explain the current values.
        let matchingDetail = measurementDetail?.score.computedAt == score.computedAt ? measurementDetail?.score : nil
        return DirectionDayPages(today: today, recovery: recovery(today, score: score, day: todayDate, briefing: morning, band: band,
                                                                  drivers: score.drivers ?? matchingDetail?.drivers),
                                 sleep: sleep.page(score: score, night: night, hrv: today.hrv, hrvMetric: today.hrvMetric,
                                                   hrvDelta: today.hrvDelta, changes: changes))
    }

    private func morningBrief(_ brief: CoachBrief?, score: DailyScore, now: Date) -> CoachBriefPresentation? {
        guard state.env.coachBriefEnabled, let brief, brief.day == key, brief.day == score.day, !brief.stale else { return nil }
        return CoachBriefPresentation(brief, strainSoFar: score.strain, now: now, calendar: calendar, locale: locale)
    }

    private func localized(_ key: String) -> String {
        DirectionUnwiredNotice.localized(key, locale: locale)
    }

    static func briefing(band: DirectionRecoveryBand?, calibrating: Bool, estimated: Bool, coachLine: String?, locale: Locale) -> String {
        guard let band, !calibrating, !estimated else { return "" }
        return coachLine ?? DirectionUnwiredNotice.localized(band.briefingKey, locale: locale)
    }

    /// `skipped`: the check-in store's Skip today for the wake day. The status still says `needs_checkin`, since a skip
    /// stays on this iPhone, so the offer goes and Add sleep stays (brief 2026-12-18, C × T).
    static func noNight(hasTracker: Bool, missingNight: Bool, hasRecovery: Bool, day: String,
                        status: (wakeDay: String, needsCheckIn: Bool)?, enabled: Bool, skipped: Bool = false) -> DirectionTodayNoNight? {
        guard hasTracker, missingNight, !hasRecovery else { return nil }
        guard enabled, day == status?.wakeDay, status?.needsCheckIn == true else { return .wearDevice }
        return skipped ? .checkInSkipped : .checkInOffered
    }

    /// The night entered with Add sleep for `day` (kept on this iPhone), when it is a real interval.
    private func enteredNight(_ day: String) -> DateInterval? {
        guard canRead, let night = state.env.activities.manualSleep(onDay: day), !night.isTombstone, night.wake > night.bed else { return nil }
        return DateInterval(start: night.bed, end: night.wake)
    }

    /// The entered night as the morning's night (brief 2026-12-18, C × T; review of #257): on a tracker account, only
    /// when the platform says the morning has no night (`recovery_missing: no_night`) and the tracker served no sleep. A
    /// provisional row during a sync has no `no_night`, so a night still arriving is never stood in for. Today and Health
    /// both ask this, so they never show different nights for one morning.
    private func enteredStandIn(score: DailyScore?, hasTracker: Bool, detail: SleepDetail?, rangeNight: SleepNight?) -> DateInterval? {
        guard hasTracker, let score, score.recoveryMissing == .noNight, score.sleepActualMin == nil, detail == nil, rangeNight == nil
        else { return nil }
        return enteredNight(score.day)
    }

    /// Today's stand-in as Health reads it. The preserved layout compares it across reads: an edited or deleted entry,
    /// or a morning that stops being `no_night` during a sync, changes it, and then neither Today nor Health keeps the
    /// old night (second review of #257).
    func standInNight(hasTracker: Bool) -> DateInterval? {
        let score = dayScore(key)
        return enteredStandIn(score: score, hasTracker: hasTracker, detail: dayDetail(key)?.sleep(matching: score), rangeNight: sleepNights[key])
    }

    private static func minutes(_ night: DateInterval) -> Int { Int(night.duration / 60) }

    /// A tracker account's Health.
    var health: DirectionHealthData? { health(hasTracker: true) }

    func health(hasTracker: Bool) -> DirectionHealthData? {
        guard canRead else { return nil }
        let score = dayScore(key)
        let days = recentDays(Self.historyDays + 1, endingAt: day)
        let history = weekRows(days)
        let nights = sleepNights
        let hrv = hrvWeek(endingAt: score, days: days)
        let resting = days.map { Self.measuredPulse(history[$0]) }
        let visible = days.suffix(Self.historyDays)
        // Apply Today's priority to every wake day. A cached range must not move the bar after midnight.
        let sleepReadings = visible.map { id -> (minutes: Double?, estimated: Bool) in
            let detail = dayDetail(id)?.sleep(matching: history[id])
            let range = detail == nil ? nights[id] : nil
            let entered = enteredStandIn(score: history[id], hasTracker: hasTracker, detail: detail, rangeNight: range)
            let minutes = history[id]?.sleepActualMin ?? detail?.totalMin ?? range?.totalMin ?? entered.map(Self.minutes)
            guard let minutes, minutes >= 0, minutes <= Int.max / 60 else { return (nil, false) }
            return (Double(minutes), DirectionLiveSleep.estimated(score: history[id], detail: detail, range: range))
        }
        let sleepTrend = sleepReadings.map(\.minutes)
        let oxygen = visible.map { history[$0]?.nightOxygen }
        let respiration = visible.map { history[$0]?.nightRespiration }
        guard score != nil || nights[key] != nil || [hrv.values, resting, sleepTrend, oxygen, respiration].contains(where: { $0.contains { $0 != nil } })
        else { return nil }
        let rest = Self.positivePulse(score)
        let carried = rest != nil && score?.details?.rhrCarried == true
        let currentPulse = resting.last.flatMap { $0 }
        let dates = visible.compactMap { DayFormat.date(from: $0, calendar: calendar) }
        let duration = Self.whole(sleepTrend.last.flatMap { $0 })
        let focus = DirectionFocusHistory(sleepMinutes: sleepTrend, sleepEstimates: sleepReadings.map(\.estimated),
                                          oxygen: oxygen, coverage: score?.sleepPerformance,
                                          recovery: score?.recovery, hrvMean: Self.whole(Self.mean(hrv.values.dropLast())),
                                          pulseMean: Self.whole(Self.mean(resting.dropLast())))
        return DirectionHealthData(hrv: Self.whole(hrv.values.last.flatMap { $0 }), hrvDelta: hrv.delta,
                                   restingHeartRate: Self.whole(rest), heartRateDelta: Self.delta(currentPulse, baseline: Self.mean(resting.dropLast())),
                                   comparisonDays: Self.historyDays, sleepScore: score?.sleepQuality,
                                   sleepDuration: duration.map(Self.duration),
                                   oxygenPercent: Self.whole(oxygen.last.flatMap { $0 }), hrvMetric: hrv.metric,
                                   hrvTrend: Array(hrv.values.suffix(Self.historyDays)), heartRateTrend: Array(resting.suffix(Self.historyDays)),
                                   sleepBars: Self.bars(sleepTrend, height: DirectionInstrumentMetrics.barsSize.height),
                                   oxygenBars: Self.bars(oxygen, height: DirectionInstrumentMetrics.barsSize.height),
                                   trendDays: DirectionTrendDays(dates: dates, calendar: calendar), sleepEstimated: sleepReadings.last?.estimated == true,
                                   focus: focus, hrvComparisonCount: hrv.values.dropLast().compactMap { $0 }.count,
                                   pulseComparisonCount: resting.dropLast().compactMap { $0 }.count, pulseCarried: carried,
                                   respiratoryRates: respiration)
    }

    // A trend point has no rhr_carried flag. Only the day's score distinguishes a measurement
    // from yesterday's display-only value (D339), including when two measurements are equal.
    private static func measuredPulse(_ score: DailyScore?) -> Double? {
        score?.details?.rhrCarried == true ? nil : positivePulse(score)
    }

    private static func positivePulse(_ score: DailyScore?) -> Double? {
        guard let value = score?.rhr, value.isFinite, value > 0 else { return nil }
        return value
    }

    static func focus(user: User?, health: DirectionHealthData?, locale: Locale, sleepPerformance: Int? = nil) -> DirectionTodayFocus? {
        guard let health else { return nil }
        let hasGoal = user?.goalDetail != nil || user?.goal != nil
        let recognised = hasGoal ? user?.focusMetrics?.lazy.compactMap(DirectionFocusMetric.init(rawValue:)).first : nil
        let metric = recognised ?? .hrv
        let reading = health.reading(for: metric, locale: locale)
        guard reading.value != nil else { return nil }
        let basedOnGoals = recognised != nil
        switch metric {
        case .hrv, .rhr:
            let carried = metric == .rhr && health.pulseCarried
            let count = metric == .hrv ? health.hrvComparisonCount : health.pulseComparisonCount
            let delta = metric == .hrv ? health.hrvDelta : (carried ? nil : health.heartRateDelta)
            let days = health.comparisonDays
            return DirectionTodayFocus(metric: metric, reading: reading, basedOnGoals: basedOnGoals,
                                       delta: days > 0 ? delta : nil, comparisonDays: delta != nil && days > 0 ? days : nil,
                                       observationCount: count, pulseCarried: carried, hrvMetric: health.hrvMetric)
        case .sleep:
            let coverage = sleepPerformance.flatMap { (0...100).contains($0) ? $0 : nil }
            return DirectionTodayFocus(metric: metric, reading: reading, basedOnGoals: basedOnGoals,
                                       sleepCoverage: coverage, sleepEstimated: health.sleepEstimated, sleepDuration: health.sleepDuration)
        case .spo2:
            return DirectionTodayFocus(metric: metric, reading: reading, basedOnGoals: basedOnGoals)
        }
    }

    private func recentDays(_ count: Int, endingAt day: Date) -> [String] {
        (0..<count).reversed().map {
            DayFormat.string(from: DayFormat.shift(day, days: -$0, calendar: calendar), calendar: calendar)
        }
    }

    private func weekRows(_ days: [String]) -> [String: DailyScore] {
        Dictionary(uniqueKeysWithValues: days.compactMap { id in
            dayScore(id).map { (id, $0) }
        })
    }

    private var sleepNights: [String: SleepNight] {
        let read = state.repository.sleepRead(.week)
        let nights = Dictionary((read.range?.days ?? []).map { ($0.day, $0) }, uniquingKeysWith: { _, latest in latest })
        return nights.filter { id, night in
            guard let score = dayScore(id) else { return true }
            // GET /v1/sleep has no scoring timestamp. Discard conflicting totals and stale nights,
            // but keep a new tracker night that arrived before the next score.
            if let computed = score.computedAt, let fetched = read.fetchedAt, fetched < computed { return false }
            if let minutes = score.sleepActualMin, night.totalMin != minutes { return false }
            if score.sleepActualMin != nil, !score.sleepEstimated, night.sleepEstimated == true { return false }
            if score.sleepEstimated && night.hasStages { return false }
            if score.recoveryMissing == .noNight, let fetched = read.fetchedAt,
               let received = state.repository.scoreFetchedAt(id), fetched < received { return false }
            return true
        }
    }

    private func hrvWeek(endingAt score: DailyScore?, days: [String]) -> (values: [Double?], metric: String?, delta: Int?) {
        // A cached TrendPoint alone has no method. Pair each value with its own day's coverage.
        let rows = days.map { $0 == days.last ? score : dayScore($0) }
        let history = DailyScore.hrvHistory(rows)
        let delta = score?.hrvMethod == nil ? nil : Self.relativeChange(score?.validHRV, prior: history.values.dropLast())
        return (history.values, history.method?.rawValue.uppercased(), delta)
    }

    private func calibrationText(score: DailyScore, today: TodayContent, todayKey: String) -> String? {
        guard score.calibrating else { return nil }
        if score.day == todayKey, score.calibratingReason == .noHrv, score.validHRV == nil,
           let garmin = state.syncStatus?.sources?.first(where: { $0.source == "garmin" }) {
            switch garmin.status {
            case .pending: return localized("garmin_sync_processing")
            case .error: return localized(garmin.reason == "needs_reauth" ? "garmin_sync_reconnect" : "garmin_sync_problem")
            case .ok: return localized(garmin.lastSyncAt == nil ? "garmin_sync_waiting" : "garmin_hrv_missing")
            }
        }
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

    private func comparableHRV(_ row: DailyScore?, metric: String?) -> Double? {
        guard let metric, Self.hrvName(row) == metric else { return nil }
        return row?.validHRV
    }

    private func recovery(_ today: DirectionTodayData, score: DailyScore, day: Date, briefing: CoachBriefPresentation?,
                          band: DirectionRecoveryBand?, drivers: [DayDriver]?) -> DirectionRecoveryData {
        let keys = recentDays(Self.historyDays, endingAt: day)
        let rows = keys.map { $0 == score.day ? score : dayScore($0) }
        let sameDay = score.day == key
        let yesterday = rows.dropLast().last.flatMap { $0 }
        let comparable = sameDay && today.recoverySource == nil && today.calibration == nil
            && yesterday?.calibrating == false && yesterday?.modelVersion == score.modelVersion
        let change = comparable ? Self.delta(today.recovery.map(Double.init), baseline: yesterday?.recovery.map(Double.init)) : nil
        let week = zip(keys, rows).map { id, row in
            DirectionScoreDay(recovery: id == score.day ? today.recovery : row?.recovery, strain: row?.strain,
                              target: id == score.day ? today.strainTarget : TodayStrainBand.targetZone(score: row, brief: nil),
                              hrv: id == score.day ? row?.validHRV : comparableHRV(row, metric: today.hrvMetric),
                              pulse: Self.measuredPulse(row))
        }
        let recent = week.map { $0.recovery.map(Double.init) }
        let scores = DirectionScoreContext(week: week, night: today.night, activeMinutes: score.activeMin, energy: score.activeKcal,
                                           current: sameDay)
        let estimate = today.recoverySource.map { _ in DirectionUnwiredNotice.localized("estimated", locale: locale) }
        let fallbackBand = today.calibration == nil && estimate == nil ? band : nil
        let pulse = Self.positivePulse(score)
        let carried = pulse != nil && score.details?.rhrCarried == true
        let liveDrivers = drivers?.filter {
            if $0.metric == "hrv" {
                return today.hrvMetric != nil && today.hrv != nil && $0.unit == "ms" && Self.whole($0.value) == today.hrv
            }
            if $0.metric == "rhr" {
                guard !carried, let pulse else { return false }
                return $0.unit == "bpm" && $0.value == pulse.servedRounded()
            }
            return true
        }
        let rate = score.nightRespiration
        let stable = drivers?.contains {
            $0.metric == "resp_rate" && $0.unit == "per_min" && $0.value == rate?.servedRounded(toPlaces: 1) && $0.position == .within
        } == true
        return DirectionRecoveryData(day: day, recovery: today.recovery,
                                     briefingTitle: today.calibration ?? estimate ?? briefing?.stanceWord ?? fallbackBand.map { localized($0.detailTitleKey) },
                                     briefingSubtitle: today.recoverySource ?? briefing?.line ?? fallbackBand.map { localized($0.detailSubtitleKey) },
                                     scoreState: today.recoveryBand, change: change,
                                     days: Self.historyDays, bars: Self.bars(recent, height: DirectionDetailMetrics.recoveryPlot.height),
                                     hrv: today.hrv, hrvMetric: today.hrvMetric,
                                     hrvDelta: Self.hrvDelta(score),
                                     hrvContext: hrvContext(score, showsRecovery: today.recovery != nil && today.recoverySource == nil),
                                     restingHeartRate: Self.whole(pulse), restingDelta: carried ? nil : Self.delta(pulse, baseline: score.rhrBaseline),
                                     respiratoryRate: rate, respiratoryStable: stable,
                                     drivers: liveDrivers?.compactMap { Self.recoveryDriver($0, hrvMetric: today.hrvMetric) },
                                     scores: scores, pulseCarried: carried)
    }

    private static func recoveryDriver(_ driver: DayDriver, hrvMetric: String?) -> DirectionRecoveryDriver? {
        guard let metric = DirectionRecoveryDriver.Metric(rawValue: driver.metric) else { return nil }
        let range = driver.usual.flatMap { usual -> DirectionUsualRange? in
            guard let position = driver.position, usual.low <= usual.high,
                  let placement = DirectionUsualRange.Position(rawValue: position.rawValue) else { return nil }
            return DirectionUsualRange(bounds: usual.low...usual.high, position: placement)
        }
        return DirectionRecoveryDriver(metric: metric, value: driver.value, range: range,
                                       hrvMetric: metric == .hrv ? hrvMetric : nil)
    }

    /// Round 4 (the owner, 2026-12-15; reverses round 2's R3): Direction's Today shows today only. The tiles read today's
    /// row (`GET /v1/days/{today}`) and nothing from an earlier day; a value today doesn't have is that tile's missing
    /// state. A check-in estimate stays, as it is today's. The flag-off Today keeps its own rule (the last day with a
    /// readiness, dimmed and dated).
    static func todayTiles(_ current: TodayContent, todayKey: String) -> TodayContent {
        let shown = current.presentation.tiles
        if shown.source?.day == todayKey, !shown.isEarlierDay { return current }
        var tiles = TodayPresentation.Tiles(source: current.facts.today.flatMap { $0.day == todayKey ? $0 : nil })
        if shown.estimateConfidence != nil, current.facts.scores.day == todayKey {
            tiles.recoveryRing = shown.recoveryRing
        } else {
            // The flag-off Today didn't show today's row: it is still being scored, so its Recovery isn't settled.
            tiles.withholdsRecovery = true
        }
        var presentation = current.presentation
        presentation.tiles = tiles
        return TodayContent(facts: current.facts, presentation: presentation, hero: current.hero, hasDataSource: current.hasDataSource,
                            readinessWeek: current.readinessWeek, detailSleepMin: current.detailSleepMin)
    }

    private func hrvContext(_ score: DailyScore, showsRecovery: Bool) -> String? {
        guard let metric = Self.hrvName(score) else {
            guard showsRecovery, score.validHRV == nil else { return nil }
            return localized("recovery_without_hrv")
        }
        guard score.calibrating, let count = score.baselineHrvDays,
              (0..<DailyScore.baselineNightsRequired).contains(count) else { return metric }
        return String(format: localized("recovery_hrv_history"), locale: locale, metric, count, DailyScore.baselineNightsRequired)
    }

    static func hrvName(_ score: DailyScore?) -> String? {
        score?.hrvMethod?.rawValue.uppercased()
    }

    private static func hrvDelta(_ score: DailyScore) -> Int? {
        guard !score.calibrating, score.hrvMethod != nil, let baseline = score.hrvBaselineMs, baseline > 0 else { return nil }
        return delta(score.validHRV, baseline: baseline)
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
/// The night entered with Add sleep is the user's own: a changed or deleted entry shows at once, even during a sync
/// (`entered`, review of #257).
struct DirectionLiveDayPresentation {
    private var key: String?
    private var visible: DirectionDayPages?
    private var health: DirectionHealthData?
    private var entered: DateInterval?

    mutating func remember(_ pages: DirectionDayPages?, health: DirectionHealthData?, key: String, entered: DateInterval? = nil) {
        self.key = key
        visible = pages
        self.health = health
        self.entered = entered
    }

    mutating func rememberHealth(_ health: DirectionHealthData?, key: String) {
        guard key == self.key else { return }
        self.health = health
    }

    func resolve(_ pages: DirectionDayPages?, key: String, preserve: Bool, entered: DateInterval? = nil) -> DirectionDayPages? {
        guard preserve, key == self.key, entered == self.entered, let visible, visible.today.hasMeasurements else { return pages }
        // The current offer comes from the current status even while measurements are updating.
        guard pages?.today.noNight == visible.today.noNight else { return pages }
        guard let pages, pages.recovery.day >= visible.recovery.day else { return visible }
        // The briefing follows the shown Recovery, so a kept page keeps its own sentence (review 2026-12-17: a changed
        // sentence must not replace the visible night with a partial read).
        guard pages.today.recoverySource == visible.today.recoverySource, pages.today.calibration == visible.today.calibration else { return pages }
        let new = DirectionDayRevision(pages)
        let old = DirectionDayRevision(visible)
        let losesValue = (old.recovery != nil && new.recovery == nil)
            || (old.strain != nil && new.strain == nil)
            || (old.hrv != nil && new.hrv == nil)
            || (old.respiratoryRate != nil && new.respiratoryRate == nil)
            || (old.oxygenPercent != nil && new.oxygenPercent == nil)
            || (old.restingHeartRate != nil && new.restingHeartRate == nil)
            || (old.sleepScore != nil && new.sleepScore == nil)
            || (old.sleepCoverage != nil && new.sleepCoverage == nil)
            || (old.sleepNeed != nil && new.sleepNeed == nil)
            || (old.sleepDuration != nil && new.sleepDuration == nil)
            || (!old.sleepStages.isEmpty && new.sleepStages.isEmpty)
        return losesValue ? visible : pages
    }

    func resolveHealth(_ incoming: DirectionHealthData?, key: String, preserve: Bool, entered: DateInterval? = nil) -> DirectionHealthData? {
        guard preserve, key == self.key, entered == self.entered, let health else { return incoming }
        guard let incoming else { return health }
        let losesValue = (health.hrv != nil && incoming.hrv == nil)
            || (health.restingHeartRate != nil && incoming.restingHeartRate == nil)
            || (health.sleepScore != nil && incoming.sleepScore == nil)
            || (health.sleepDuration != nil && incoming.sleepDuration == nil)
            || (health.respiratoryRate != nil && incoming.respiratoryRate == nil)
            || (health.oxygenPercent != nil && incoming.oxygenPercent == nil)
        return losesValue ? health : incoming
    }
}
