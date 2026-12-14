#if DEBUG
import Foundation
import Testing
@testable import Ryft

extension DirectionStateClock {
    /// Captures have a fixed instant. Suspending a live deadline is unnecessary in a still image.
    static var held: Self {
        let instant = Instant.now
        return Self(now: { instant }, sleepUntil: { _ in throw CancellationError() })
    }
}

/// Independent tasks can wait for the same virtual instant. Cancellation removes only that task.
@MainActor
final class DirectionTestClock {
    private struct Waiter {
        let deadline: ContinuousClock.Instant
        let continuation: CheckedContinuation<Void, Error>
    }

    private var instant = ContinuousClock.Instant.now
    private var waiters: [Int: Waiter] = [:]
    private(set) var registrations = 0
    var deadline: ContinuousClock.Instant? { waiters.values.map(\.deadline).min() }

    var clock: DirectionStateClock {
        DirectionStateClock(now: { self.instant }, sleepUntil: sleep)
    }

    private func sleep(until deadline: ContinuousClock.Instant) async throws {
        try Task.checkCancellation()
        guard deadline > instant else { return }
        registrations += 1
        let id = registrations
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                guard !Task.isCancelled else {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                waiters[id] = Waiter(deadline: deadline, continuation: continuation)
            }
        } onCancel: {
            Task { @MainActor in
                self.waiters.removeValue(forKey: id)?.continuation.resume(throwing: CancellationError())
            }
        }
        try Task.checkCancellation()
    }

    func advance(by duration: Duration) {
        instant = instant.advanced(by: duration)
        for (id, waiter) in waiters where waiter.deadline <= instant {
            waiters.removeValue(forKey: id)
            waiter.continuation.resume()
        }
    }

    func waitForSleep(count: Int = 1) async throws {
        for _ in 0..<1000 {
            if waiters.count == count { return }
            await Task.yield()
        }
        try #require(waiters.count == count)
    }
}

@Suite("Direction state deadlines") @MainActor
struct DirectionStateTimingTests {
    @Test("Every loading frame lasts 1600 ms on its first appearance", arguments: DirectionLoadingScreen.allCases)
    func firstAppearance(_ screen: DirectionLoadingScreen) async throws {
        let source = DirectionTestClock()
        let timing = DirectionStateTiming(clock: source.clock)
        let task = Task { await timing.appear(screen) }
        try await source.waitForSleep()
        source.advance(by: .milliseconds(1599))
        #expect(timing.isLoading(screen))
        source.advance(by: .milliseconds(1))
        try #require(source.deadline == nil)
        await task.value
        #expect(!timing.isLoading(screen))
        await timing.appear(screen)
        #expect(source.deadline == nil)
        #expect(DirectionLoadingScreen.allCases.filter { $0 != screen }.allSatisfy(timing.isLoading))
    }

    @Test("Cancelling one of several sleepers wakes only that task and preserves the other deadlines")
    func independentSleepers() async throws {
        let source = DirectionTestClock()
        let clock = source.clock
        let now = clock.now()
        let cancelled = Task { try await clock.sleepUntil(now.advanced(by: .seconds(2))) }
        let first = Task { try await clock.sleepUntil(now.advanced(by: .seconds(1))) }
        let second = Task { try await clock.sleepUntil(now.advanced(by: .seconds(2))) }
        try await source.waitForSleep(count: 3)
        cancelled.cancel()
        try await source.waitForSleep(count: 2)
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        source.advance(by: .seconds(1))
        try await first.value
        #expect(source.deadline == now.advanced(by: .seconds(2)))
        source.advance(by: .seconds(1))
        try await second.value
        #expect(source.deadline == nil)
    }

    @Test("Busy uses elapsed time, including missed ticks, and stops at zero")
    func busyCountdown() async throws {
        let source = DirectionTestClock()
        let timing = DirectionStateTiming(clock: source.clock)
        let task = Task { await timing.countDown() }
        try await source.waitForSleep()
        #expect(timing.secondsRemaining == 30)
        source.advance(by: .milliseconds(1250))
        try await source.waitForSleep()
        #expect(timing.secondsRemaining == 29)
        source.advance(by: .seconds(28))
        try await source.waitForSleep()
        #expect(timing.secondsRemaining == 1)
        source.advance(by: .seconds(2))
        try #require(source.deadline == nil)
        await task.value
        #expect(timing.secondsRemaining == 0)
    }
}
#endif
