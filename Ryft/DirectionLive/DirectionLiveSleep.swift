import Foundation

extension DailyScore {
    // These are already nightly aggregates. SpO₂ is a percentage on the wire, never a fraction to scale.
    var nightOxygen: Double? {
        guard let spo2, spo2.isFinite, spo2.rounded(Rounding.rule) >= 1, spo2 <= 100 else { return nil }
        return spo2
    }

    var nightRespiration: Double? {
        guard let respRate, respRate.isFinite, respRate > 0, respRate <= 100 else { return nil }
        return respRate
    }
}

@MainActor
struct DirectionLiveSleep {
    let day: Date
    let calendar: Calendar
    let detail: SleepDetail?
    let rangeNight: SleepNight?
    /// A night entered with Add sleep, used only when the tracker served none.
    let entered: DateInterval?

    /// Follow the source of the duration. A range can arrive before its daily score.
    static func estimated(score: DailyScore?, detail: SleepDetail?, range: SleepNight?) -> Bool {
        if let score, score.sleepActualMin != nil { return score.sleepEstimated }
        if let detail { return detail.totalMin != nil && detail.sleepEstimated == true }
        return range?.totalMin != nil && range?.sleepEstimated == true
    }

    func night(score: DailyScore, minutes: Int?, bedtime: Date?, wake: Date?) -> DirectionNightData {
        let estimated = Self.estimated(score: score, detail: detail, range: rangeNight)
        let start = detail?.start ?? rangeNight?.start ?? detail?.segments.map(\.start).min() ?? entered?.start
        let end = detail?.end ?? rangeNight?.end ?? detail?.segments.map(\.end).max() ?? entered?.end
        let ticks: [DateComponents]
        if let start, let end, end > start {
            ticks = [start, start.addingTimeInterval(end.timeIntervalSince(start) / 2), end].map {
                calendar.dateComponents([.hour, .minute], from: $0)
            }
        } else {
            ticks = []
        }
        return DirectionNightData(score: score.sleepQuality, duration: minutes.map(DirectionLiveMeasurements.duration),
                                  bedBy: bedtime.map { calendar.dateComponents([.hour, .minute], from: $0) },
                                  ticks: ticks, stages: estimated ? [] : segments(start: start, end: end), estimated: estimated,
                                  wakeGoal: wake.map { calendar.dateComponents([.hour, .minute], from: $0) },
                                  coverage: score.sleepPerformance, need: Self.need(score), awakeMinutes: estimated ? nil : awakeMinutes)
    }

    // A detail response wins as a whole, including an explicit absence of recorded stages.
    private var recordedStages: [StageShare] {
        guard detail?.hasStages ?? rangeNight?.hasStages ?? false else { return [] }
        return detail?.stages ?? rangeNight?.stages ?? []
    }

    private var awakeMinutes: Int? {
        let awake = recordedStages.filter { $0.stage == .awake }
        guard awake.count == 1, let minutes = awake.first?.min, minutes >= 0 else { return nil }
        return minutes
    }

    /// Keep a single scoring revision. Older scores may have a total but no reliable breakdown.
    private static func need(_ score: DailyScore) -> DirectionSleepNeed? {
        guard let total = score.sleepNeedMin, total > 0 else { return nil }
        guard score.napMin != nil, let base = score.sleepNeedBaseMin, let strain = score.sleepNeedStrainMin,
              let debt = score.sleepNeedDebtMin, let nap = score.sleepNeedNapMin,
              (1...1440).contains(base),
              (0...60).contains(strain), (0...60).contains(debt), (0...90).contains(nap),
              base + strain + debt - nap == total else {
            return DirectionSleepNeed(minutes: total, parts: nil)
        }
        return DirectionSleepNeed(minutes: total, parts: .init(base: base, strain: strain, debt: debt, napCredit: nap))
    }

    struct Changes {
        let efficiency: Int?
        let debt: Int?
    }

    func page(score: DailyScore, night: DirectionNightData, hrv: Int?, hrvMetric: String?, hrvDelta: Int?,
              changes: Changes) -> DirectionSleepDetailData {
        let stages = night.estimated ? [] : Self.stageShares(recordedStages)
        return DirectionSleepDetailData(day: day, night: night, stages: stages,
                                        inBedMinutes: detail?.inBedMin ?? rangeNight?.inBedMin, efficiency: detail?.efficiency ?? rangeNight?.efficiency,
                                        efficiencyChange: changes.efficiency, hrv: hrv, hrvDelta: hrvDelta, hrvMetric: hrvMetric,
                                        respiratoryRate: score.nightRespiration, debtMinutes: score.sleepDebtMin, debtChange: changes.debt,
                                        comparisonDays: DirectionLiveMeasurements.historyDays,
                                        oxygenPercent: DirectionLiveMeasurements.whole(score.nightOxygen),
                                        sleepSource: score.coverage?.sleepSource?.trimmingCharacters(in: .whitespacesAndNewlines),
                                        directSleep: score.coverage?.sleepOrigin.map { $0 == .direct },
                                        provisional: score.coverage?.status == .provisional)
    }

    /// One denominator including awake. Break equal remainders in served order for a stable total of 100.
    static func stageShares(_ served: [StageShare]) -> [DirectionStageShare] {
        let minutes = served.map(\.min)
        guard minutes.allSatisfy({ $0 >= 0 }), let longest = minutes.max(), longest > 0 else { return [] }
        let total = minutes.reduce(0, +)
        var shares = minutes.map { $0 * 100 / total }
        let remainders = minutes.map { $0 * 100 % total }
        let order = minutes.indices.sorted { lhs, rhs in
            remainders[lhs] == remainders[rhs] ? lhs < rhs : remainders[lhs] > remainders[rhs]
        }
        for index in order.prefix(100 - shares.reduce(0, +)) { shares[index] += 1 }
        return served.enumerated().map { index, value in
            DirectionStageShare(stage: stage(value.stage), minutes: value.min, percent: shares[index],
                                bar: CGFloat(value.min) / CGFloat(longest))
        }
    }

    private func segments(start: Date?, end: Date?) -> [DirectionStageStart] {
        guard detail?.hasStages == true, let start, let end, end > start else { return [] }
        func point(_ date: Date) -> CGFloat {
            CGFloat(date.timeIntervalSince(start) / end.timeIntervalSince(start)) * DirectionTodayMetrics.plotWidth
        }
        return (detail?.segments ?? []).compactMap { segment in
            let low = max(segment.start, start)
            let high = min(segment.end, end)
            guard high > low, let stage = SleepStageKind(rawValue: segment.stage.rawValue) else { return nil }
            return DirectionStageStart(start: point(low), stage: Self.stage(stage), end: point(high))
        }
    }

    private static func stage(_ stage: SleepStageKind) -> DirectionSleepStage {
        switch stage {
        case .awake: .awake
        case .rem: .rem
        case .light: .light
        case .deep: .deep
        }
    }
}
