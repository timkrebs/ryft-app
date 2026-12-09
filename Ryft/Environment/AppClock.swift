import Foundation

/// Time behind a seam, so tests decide when "now" is and when a wait ends.
/// Not called `Clock`: that name would shadow Swift's own `Clock` protocol in this module.
protocol AppClock: AnyObject, Sendable {
    func now() -> Date
    func sleep(for duration: Duration) async throws
    /// Monotonic time since this clock was made, sleep included: what a lifetime the platform gives in seconds
    /// (`ttl_sec`) is counted on, never `now()`, which the user can set.
    func uptime() -> Duration
    func sleep(untilUptime deadline: Duration) async throws
}

extension AppClock {
    func sleep(untilUptime deadline: Duration) async throws {
        try await sleep(for: max(.zero, deadline - uptime()))
    }
}

/// The real clock.
final class SystemClock: AppClock {
    /// `ContinuousClock`, not `SuspendingClock`: that one stops while the device sleeps, so a token would look fresh.
    private let origin = ContinuousClock.now

    func now() -> Date { Date() }
    func sleep(for duration: Duration) async throws { try await Task.sleep(for: duration) }
    func uptime() -> Duration { ContinuousClock.now - origin }
    func sleep(untilUptime deadline: Duration) async throws { try await ContinuousClock().sleep(until: origin + deadline) }
}

extension Duration {
    var timeInterval: TimeInterval {
        let c = components
        return TimeInterval(c.seconds) + TimeInterval(c.attoseconds) / 1e18
    }
}

/// Tests: time moves only on `advance(by:)`. A `sleep` returns once the clock has
/// passed its deadline, or throws `CancellationError` when its task is cancelled.
/// `uptime()` moves on `advance(by:)` only: `set(_:)` is the user changing the date.
final class TestClock: AppClock, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date
    private var elapsed: Duration = .zero
    private var sleepers: [UUID: (deadline: Date, uptime: Duration?, continuation: CheckedContinuation<Void, Error>)] = [:]

    init(now: Date = Date(timeIntervalSince1970: 1_792_400_000)) {   // 2026-10-19
        current = now
    }

    func now() -> Date { lock.withLock { current } }

    func uptime() -> Duration { lock.withLock { elapsed } }

    func sleep(untilUptime deadline: Duration) async throws {
        try await wait(uptime: deadline) { $0.addingTimeInterval((deadline - elapsed).timeInterval) }
    }

    /// Waits that haven't ended yet.
    var pendingSleeps: Int { lock.withLock { sleepers.count } }

    /// When the waits that haven't ended yet end: a test that advances past one wait must know that wait registered,
    /// not just some wait (another one's sleep would count its time from after the advance).
    var pendingDeadlines: [Date] { lock.withLock { sleepers.values.map(\.deadline) } }

    func sleep(for duration: Duration) async throws {
        try await wait { $0.addingTimeInterval(duration.timeInterval) }
    }

    /// Waits until the clock reaches `deadline`, which the caller fixed before it suspended. `sleep(for:)` is
    /// nonisolated, so a caller on the main actor reaches its lock a hop later: a fake that says "uploading" and then
    /// sleeps for 2 s counts those 2 s from whenever the hop lands, and a test that saw "uploading" may have advanced
    /// the clock by then, so the wait never ends (`HomeSyncModelTests`, #151's tap test, 2026-11-29).
    func sleep(until deadline: Date) async throws {
        try await wait { _ in deadline }
    }

    /// `deadlineFrom`: the deadline, from the clock's time when the wait registers.
    private func wait(uptime: Duration? = nil, _ deadlineFrom: (Date) -> Date) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                let resumeNow: Bool = lock.withLock {
                    if Task.isCancelled { return true }
                    let deadline = deadlineFrom(current)
                    if deadline <= current { return true }
                    sleepers[id] = (deadline, uptime, c)
                    return false
                }
                if resumeNow {
                    if Task.isCancelled { c.resume(throwing: CancellationError()) } else { c.resume() }
                }
            }
        } onCancel: {
            let c = lock.withLock { sleepers.removeValue(forKey: id)?.continuation }
            c?.resume(throwing: CancellationError())
        }
    }

    /// Moves time forward and ends every wait that is now due.
    func advance(by duration: Duration) {
        let due: [CheckedContinuation<Void, Error>] = lock.withLock {
            current = current.addingTimeInterval(duration.timeInterval)
            elapsed += duration
            let ready = sleepers.filter { sleeper in
                if let uptime = sleeper.value.uptime { return uptime <= elapsed }
                return sleeper.value.deadline <= current
            }
            for id in ready.keys { sleepers.removeValue(forKey: id) }
            return ready.values.map(\.continuation)
        }
        for c in due { c.resume() }
    }

    func set(_ date: Date) {
        lock.withLock { current = date }
    }
}
