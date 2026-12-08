import Foundation
import Testing

/// Runs `work` and gives up after `limit`: `nil` on timeout, the work's value or error if it finished first.
///
/// This returns at the deadline even when `work` never does. A task group cannot: it only returns once every child has
/// finished, and `cancelAll()` merely asks, which StoreKit's `purchase` and `Product.products` don't honour. So the
/// work and a timer run as separate unstructured tasks and race for a continuation that is resumed exactly once. The
/// loser is cancelled; a work task that ignores that is abandoned and may keep running (accepted, the test is failing
/// or the process ends). If the caller itself is cancelled this throws `CancellationError`.
func withDeadline<Value: Sendable>(_ limit: Duration,
                                   _ work: @escaping @Sendable () async throws -> Value) async throws -> Value? {
    let race = DeadlineRace<Value>()
    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Value?, Error>) in
            race.attach(continuation)
            race.add(Task {
                do {
                    race.finish(.success(try await work()))
                } catch {
                    race.finish(.failure(error))
                }
            })
            race.add(Task {
                do { try await Task.sleep(for: limit) } catch { return }
                race.finish(.success(nil))
            })
        }
    } onCancel: {
        race.finish(.failure(CancellationError()))
    }
}

/// The resume-once box behind `withDeadline`. The first `finish` wins: it is stored, the continuation (if already
/// attached, else `attach` does it) is resumed with it, and the tasks are cancelled. Later calls do nothing.
private final class DeadlineRace<Value: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Value?, Error>?
    private var outcome: Result<Value?, Error>?
    private var tasks: [Task<Void, Never>] = []

    func attach(_ continuation: CheckedContinuation<Value?, Error>) {
        lock.lock()
        if let outcome {
            lock.unlock()
            continuation.resume(with: outcome)
        } else {
            self.continuation = continuation
            lock.unlock()
        }
    }

    func add(_ task: Task<Void, Never>) {
        lock.lock()
        if outcome == nil {
            tasks.append(task)
            lock.unlock()
        } else {
            lock.unlock()
            task.cancel()
        }
    }

    func finish(_ result: Result<Value?, Error>) {
        lock.lock()
        guard outcome == nil else {
            lock.unlock()
            return
        }
        outcome = result
        let waiting = continuation
        continuation = nil
        let losers = tasks
        tasks = []
        lock.unlock()
        losers.forEach { $0.cancel() }
        waiting?.resume(with: result)
    }
}

/// Work that ignores cancellation, like StoreKit's purchase on a cold session: it returns only when `release()` is called.
final class UncancellableHang: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Never>?
    private var released = false

    func wait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            lock.lock()
            if released {
                lock.unlock()
                continuation.resume()
            } else {
                self.continuation = continuation
                lock.unlock()
            }
        }
    }

    func release() {
        lock.lock()
        released = true
        let waiting = continuation
        continuation = nil
        lock.unlock()
        waiting?.resume()
    }
}

struct WithDeadlineTests {
    @Test func returnsAtTheDeadlineWhenTheWorkNeverReturns() async throws {
        let hang = UncancellableHang()
        defer { hang.release() }
        let clock = ContinuousClock()
        let start = clock.now

        let value: Int? = try await withDeadline(.milliseconds(100)) {
            await hang.wait()
            return 1
        }

        #expect(value == nil)
        #expect(clock.now - start < .seconds(5))
    }

    @Test func returnsTheValueWhenTheWorkWins() async throws {
        let value = try await withDeadline(.seconds(30)) { 42 }
        #expect(value == 42)
    }

    @Test func rethrowsTheWorksError() async {
        struct Boom: Error, Equatable {}
        await #expect(throws: Boom.self) {
            try await withDeadline(.seconds(30)) { () async throws -> Int in throw Boom() }
        }
    }

    @Test func cancellingTheCallerThrowsCancellationEvenIfTheWorkIgnoresIt() async throws {
        let hang = UncancellableHang()
        defer { hang.release() }
        let caller = Task {
            try await withDeadline(.seconds(30)) {
                await hang.wait()
                return 1
            }
        }
        try await Task.sleep(for: .milliseconds(50))
        caller.cancel()

        await #expect(throws: CancellationError.self) { try await caller.value }
    }
}
