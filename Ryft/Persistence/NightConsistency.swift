import Foundation

extension DayDetail {
    /// A range refresh can change the score without reloading the opened detail.
    func sleep(matching current: DailyScore?) -> SleepDetail? {
        guard let current, score.day == current.day, score.computedAt == current.computedAt,
              current.recoveryMissing != .noNight, let sleep else { return nil }
        if let minutes = current.sleepActualMin, let total = sleep.totalMin, total != minutes { return nil }
        if current.sleepActualMin != nil, !current.sleepEstimated, sleep.sleepEstimated == true { return nil }
        if current.sleepEstimated && sleep.hasStages { return nil }
        return sleep
    }
}
