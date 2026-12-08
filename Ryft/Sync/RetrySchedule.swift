import Foundation

/// One retry schedule for the outboxes (offline-first plan, Gap 7): `ActivityUploader` and Train's outbox
/// (`TrainSyncService`) back an item off on it after a hold, never after a refusal (ADR 0022 §1).
enum RetrySchedule {
    /// After 1, 2, 3, then any more holds in a row: 30 s, 2 min, 10 min, 1 h (the cap).
    static let backoff: [Duration] = [.seconds(30), .seconds(120), .seconds(600), .seconds(3_600)]
    /// Up to this share of the step is added at random, so phones don't retry in step.
    static let jitter = 0.2
    /// Holds in a row before the item shows "failed" (with Retry) and stops holding up the queue. Attempts go on at the
    /// backoff's pace.
    static let failedAfter = 3

    /// When an item held `failures` times in a row may go again: the step plus jitter, and at least `Retry-After`.
    /// `now` is read after the jitter is drawn (the order `ActivityUploader` always had).
    static func due(after failures: Int, retryAfter: Int?, now: @autoclosure () -> Date,
                    random: (ClosedRange<Double>) -> Double) -> Date {
        let step = backoff[min(failures, backoff.count) - 1].timeInterval
        var wait = step + random(0...(step * jitter))
        if let retryAfter { wait = max(wait, TimeInterval(retryAfter)) }
        return now().addingTimeInterval(wait)
    }
}
