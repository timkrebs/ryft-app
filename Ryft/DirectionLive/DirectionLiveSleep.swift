import Foundation

@MainActor
struct DirectionLiveSleep {
    let day: Date
    let calendar: Calendar
    let detail: SleepDetail?
    let rangeNight: SleepNight?
    /// A night entered with Add sleep, used only when the tracker served none.
    let entered: DateInterval?

    func night(score: DailyScore, minutes: Int?, bedtime: Date?, wake: Date?) -> DirectionNightData {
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
        return DirectionNightData(score: score.sleepPerformance, duration: minutes.map(DirectionLiveMeasurements.duration),
                                  bedBy: bedtime.map { calendar.dateComponents([.hour, .minute], from: $0) },
                                  ticks: ticks, stages: segments(start: start, end: end), estimated: score.sleepEstimated,
                                  wakeGoal: wake.map { calendar.dateComponents([.hour, .minute], from: $0) })
    }

    struct Changes {
        let efficiency: Int?
        let debt: Int?
    }

    func page(score: DailyScore, night: DirectionNightData, hrv: Int?, hrvMetric: String?, hrvDelta: Int?,
              changes: Changes) -> DirectionSleepDetailData {
        let served = detail?.stages ?? rangeNight?.stages ?? []
        let longest = served.map(\.min).max() ?? 0
        let stages = served.map { stage in
            DirectionStageShare(stage: Self.stage(stage.stage), minutes: stage.min,
                                percent: DirectionLiveMeasurements.whole(stage.pct),
                                bar: longest > 0 ? CGFloat(stage.min) / CGFloat(longest) : 0)
        }
        return DirectionSleepDetailData(day: day, night: night, stages: stages, efficiency: detail?.efficiency ?? rangeNight?.efficiency,
                                        efficiencyChange: changes.efficiency, hrv: hrv, hrvDelta: hrvDelta, hrvMetric: hrvMetric,
                                        respiratoryRate: score.respRate, debtMinutes: score.sleepDebtMin, debtChange: changes.debt,
                                        comparisonDays: DirectionLiveMeasurements.historyDays)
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
