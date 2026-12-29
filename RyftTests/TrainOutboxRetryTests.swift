import Foundation
import SwiftData
import Testing
@testable import Ryft

/// Counts a context's saves (`ModelContext.didSave`, posted in the save).
final class SaveCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var saves = 0
    private var token: NSObjectProtocol?

    init(_ context: ModelContext) {
        token = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: context, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.lock.withLock { self.saves += 1 }
        }
    }

    deinit {
        if let token { NotificationCenter.default.removeObserver(token) }
    }

    var count: Int { lock.withLock { saves } }
}

// O1b and O3 share the serialized Train sync suite's scripted network.
extension TrainSyncTests {
    // Isolated defaults: a `Retry-After` hold is kept there (`TrainSyncService.serverHoldsKey`), and must not reach
    // another test's outbox.
    private func retryOutbox(clock: TestClock = TestClock(), debounce: Duration = .seconds(3_600),
                             defaults: UserDefaults = .isolated(),
                             owner: @escaping @MainActor () -> String? = { "acct-alex" }) -> TrainSyncService {
        let outbox = TrainSyncService(store: store, remote: { [api] in api }, owner: owner, debounce: debounce,
                                      monitorsNetwork: false, defaults: defaults, clock: clock)
        outbox.gate = { _ in nil }
        outbox.random = { $0.lowerBound }
        return outbox
    }

    private var requestsSent: [String] { TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" } }

    private func holdReply(_ status: Int = 500, id: String = "req-hold") -> TrainStubURLProtocol.Reply {
        .headed(status, Data(), ["X-Request-ID": id])
    }

    private func advanceToRetry(_ clock: TestClock, in seconds: Int) async throws {
        let due = clock.now().addingTimeInterval(Double(seconds))
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(seconds))
    }

    private func orphan(_ title: String, bodyweightKg: Double = 82.5) -> LocalSession {
        let s = session(title)
        check(s.orderedExercises[0].orderedSets[0], reps: 5, kg: 60)
        s.status = .completed
        s.pendingCompletion = true
        s.endedAt = s.startedAt.addingTimeInterval(3_600)
        s.bodyweightKg = bodyweightKg
        store.save()
        return s
    }

    private func newCustomExercise() -> Exercise {
        Exercise(slug: "landmine-press", name: "Landmine press", kind: .barbell, primaryMuscles: [.frontDelts],
                 equipment: ["barbell", "landmine"], loadType: .weight, isUnilateral: true, isCustom: true)
    }

    // MARK: per-op backoff

    @Test func a500ArmsTheFirstRetry() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), .echo])
        await outbox.flush()

        let due = clock.now().addingTimeInterval(30)
        #expect(outbox.retryAt == due)
        #expect(outbox.state(of: a.id) == .pending(.retrying(at: due)))
        await outbox.flush()
        #expect(requestsSent == ["PUT \(path(a.id))"])

        try await advanceToRetry(clock, in: 30)
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 2))
        #expect(outbox.retryAt == nil && outbox.state(of: a.id) == .confirmed)
    }

    @Test func retryAfterExtendsTheFirstWait() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        let unavailable = APIClient.maxUnavailableRetries + 1
        let response = TrainStubURLProtocol.Reply.headed(503, Data(), ["Retry-After": "120"])
        TrainStubURLProtocol.script(Array(repeating: response, count: unavailable) + [.echo])
        await outbox.flush()

        let due = clock.now().addingTimeInterval(120)
        #expect(outbox.retryAt == due)
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(119))
        await outbox.flush(upTo: .seconds(1))
        #expect(requestsSent.count == unavailable)
        clock.advance(by: .seconds(1))
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: unavailable + 1))
        #expect(outbox.retryAt == nil)
    }

    @Test func theTimerRearmsForTheNextDueOp() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A"), b = session("B")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), holdReply(), .echo, .echo])
        await outbox.flush()
        let first = clock.now().addingTimeInterval(30)
        try #require(await eventually { clock.pendingDeadlines == [first] })

        clock.advance(by: .seconds(5))
        outbox.sessionChanged(b)
        await outbox.flush()
        #expect(clock.pendingDeadlines == [first])
        try await advanceToRetry(clock, in: 25)
        try #require(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(!b.uploaded)

        try await advanceToRetry(clock, in: 5)
        #expect(await eventually { b.uploaded && !outbox.isFlushing })
        #expect(requestsSent == ["PUT \(path(a.id))", "PUT \(path(b.id))", "PUT \(path(a.id))", "PUT \(path(b.id))"])
    }

    @Test func aThirdHoldShowsFailureAndLetsTheNextSessionGo() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A"), b = session("B")
        outbox.sessionChanged(a)
        outbox.sessionChanged(b)
        TrainStubURLProtocol.script([holdReply(), holdReply(), holdReply(id: "req-third"), .echo])
        await outbox.flush()
        #expect(requestsSent == ["PUT \(path(a.id))"])
        try await advanceToRetry(clock, in: 30)
        try #require(await eventually { requestsSent.count == 2 && !outbox.isFlushing })
        #expect(!b.uploaded)

        try await advanceToRetry(clock, in: 120)
        #expect(await eventually { b.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 3) + ["PUT \(path(b.id))"])
        #expect(outbox.retryAt == clock.now().addingTimeInterval(600))
        let attempt = UploadAttempt(at: clock.now(), request: .put, status: 500, code: nil,
                                    requestID: "req-third", kind: .transient)
        #expect(outbox.state(of: a.id) == .failed(attempt))
        #expect(a.lastAttempt == nil && store.pendingOps().map(\.sessionId) == [a.id])
    }

    @Test func anEditClearsTheBackoffAndSendsTheNewPut() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock, debounce: .zero)
        let a = session("A")
        store.enqueue(.put, sessionID: a.id, account: outbox.binding.owner)
        TrainStubURLProtocol.script([holdReply(), .echo])
        await outbox.flush()
        try #require(outbox.retryAt != nil)

        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 60)
        outbox.sessionChanged(a)
        #expect(outbox.retryAt == nil)
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        let requests = TrainStubURLProtocol.requests
        try #require(requests.count == 2)
        let put = try APIClient.jsonDecoder.decode(TrainSession.self, from: requests[1].body)
        #expect(put.exercises[0].sets.compactMap(\.reps) == [5])
        #expect(clock.pendingSleeps == 0)
    }

    @Test func retryClearsTheSessionAndExerciseBackoffs() async throws {
        let outbox = retryOutbox()
        let a = session("A")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: a, sets: 1, in: store)
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply()])
        await outbox.flush()
        try #require(outbox.retryAt != nil)

        store.enqueueAhead(.exercise, subject: e.id, account: outbox.binding.owner)
        TrainStubURLProtocol.script([holdReply(), .status(201, try APIClient.jsonEncoder.encode(e)), .echo])
        await outbox.flush()
        #expect(requestsSent == ["PUT \(path(a.id))", "POST /v1/exercises"])
        await outbox.retry(sessionID: a.id)
        #expect(requestsSent == ["PUT \(path(a.id))", "POST /v1/exercises", "POST /v1/exercises", "PUT \(path(a.id))"])
        #expect(outbox.retryAt == nil && a.uploaded)
    }

    @Test func accountChangeClearsTheBackoffAndCancelsItsTimer() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), .echo])
        await outbox.flush()
        try #require(await eventually { clock.pendingSleeps == 1 })
        let generation = outbox.generation

        outbox.accountChanged()
        #expect(outbox.generation != generation)
        #expect(outbox.retryAt == nil && clock.pendingSleeps == 0)
        clock.advance(by: .seconds(60))
        await Task.yield()
        #expect(requestsSent == ["PUT \(path(a.id))"])
        #expect(store.pendingOps().map(\.sessionId) == [a.id])
    }

    @Test func aCompleteWaitsForItsBackingOffPut() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A"), b = session("B")
        a.uploaded = true
        TrainStubURLProtocol.script([holdReply()])
        _ = await outbox.finish(a)
        #expect(requestsSent == ["PUT \(path(a.id))"])
        #expect(a.pendingCompletion)
        outbox.sessionChanged(b)
        var completed = a.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.echo, .echo, .status(200, try APIClient.jsonEncoder.encode(completed))])
        await outbox.flush()
        #expect(requestsSent == ["PUT \(path(a.id))", "PUT \(path(b.id))"])
        #expect(store.pendingOps().map(\.kind) == [.put, .complete])

        try await advanceToRetry(clock, in: 30)
        #expect(await eventually { !a.pendingCompletion && !outbox.isFlushing })
        #expect(requestsSent.suffix(2) == ["PUT \(path(a.id))", "POST \(path(a.id, "/complete"))"])
    }

    /// A transport failure holds no op back: the next flush sends at once. With the path up (no monitor here), a timer
    /// tries again in 30 s, and the session reads "retrying" then, not offline (Codex round 2 on #164, S2); the answer
    /// cancels it.
    @Test func aTransportFailureStaysReadyForTheNextFlush() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([.offline, .echo])
        await outbox.flush()
        let due = clock.now().addingTimeInterval(30)
        #expect(outbox.retryAt == due)
        #expect(await eventually { clock.pendingDeadlines == [due] })
        #expect(!outbox.isOnline && outbox.state(of: a.id) == .pending(.retrying(at: due)))
        await outbox.flush()
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 2))
        #expect(outbox.retryAt == nil && outbox.state(of: a.id) == .confirmed)
        #expect(await eventually { clock.pendingSleeps == 0 })
    }

    /// Codex round 1 on #164, finding 5: a timed retry after a `500` times out with the path up. No path change will come,
    /// so the outbox arms its own retry on the clock, and the third try goes with no flush from outside.
    @Test func aTimeoutAfterATimedRetryArmsTheNextOne() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), .timedOut, .echo])
        await outbox.flush()
        #expect(requestsSent.count == 1)

        try await advanceToRetry(clock, in: 30)
        try #require(await eventually { requestsSent.count == 2 && !outbox.isFlushing })
        #expect(!a.uploaded && !outbox.isOnline)
        #expect(outbox.retryAt == clock.now().addingTimeInterval(30))

        try await advanceToRetry(clock, in: 30)
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 3))
        #expect(outbox.isOnline && outbox.retryAt == nil && outbox.state(of: a.id) == .confirmed)
    }

    /// Codex round 2 on #164, S2: the path went down while the request was out. NWPathMonitor starts the replay when it
    /// comes back, so no timer is armed, and the session reads offline. The path back sends it.
    @Test func aTransportFailureWithThePathDownArmsNoTimer() async throws {
        let clock = TestClock()
        let connectivity = ConnectivityMonitor.preview(online: true)
        let outbox = TrainSyncService(store: store, remote: { [api] in api }, owner: { TrainSyncTests.account },
                                      debounce: .seconds(3_600), monitorsNetwork: true, connectivity: connectivity,
                                      defaults: .isolated(), clock: clock)
        outbox.gate = { _ in nil }
        outbox.random = { $0.lowerBound }
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([.holdOffline, .echo])
        let replay = Task { await outbox.flush() }
        try #require(await eventually { requestsSent.count == 1 })
        connectivity.update(false)
        TrainStubURLProtocol.release()
        await replay.value

        #expect(!outbox.isOnline && outbox.retryAt == nil)
        #expect(outbox.state(of: a.id) == .pending(.offline))
        await Task.yield()
        #expect(clock.pendingDeadlines.isEmpty)

        connectivity.update(true)
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 2))
    }

    /// Transport failures in a row back off on `RetrySchedule` (30 s, then 2 min), never a tight loop.
    @Test func transportRetriesBackOff() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([.timedOut, .timedOut, .echo])
        await outbox.flush()
        try await advanceToRetry(clock, in: 30)
        try #require(await eventually { requestsSent.count == 2 && !outbox.isFlushing })
        try await advanceToRetry(clock, in: 120)
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent.count == 3)
    }

    // MARK: Retry-After past edits, Retry and relaunch (Codex round 1 on #164, finding 4)

    /// `429` with `Retry-After: 120`, more than the client's own retries take.
    private var limitedReplies: [TrainStubURLProtocol.Reply] {
        Array(repeating: .headed(429, Data(), ["Retry-After": "120"]), count: APIClient.maxUnavailableRetries + 3)
    }

    /// After a `429` with `Retry-After: 120`: the session's PUT, whatever comes in between, waits for the platform's time.
    /// `act` is the edit, or Retry.
    private func holdsAfterA429(_ act: (TrainSyncService, LocalSession) async -> Void) async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script(limitedReplies)
        await outbox.flush()
        let limitedCount = requestsSent.count
        try #require(limitedCount >= 1 && !a.uploaded)
        let due = clock.now().addingTimeInterval(120)

        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 60)
        await act(outbox, a)
        await outbox.flush()
        #expect(requestsSent.count == limitedCount)
        #expect(outbox.retryAt == due && outbox.state(of: a.id) == .pending(.retrying(at: due)))
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(119))
        await outbox.flush(upTo: .seconds(1))
        #expect(requestsSent.count == limitedCount)

        TrainStubURLProtocol.script([.echo, .echo])
        clock.advance(by: .seconds(1))
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        let put = try APIClient.jsonDecoder.decode(TrainSession.self, from: try #require(TrainStubURLProtocol.requests.last).body)
        #expect(put.exercises[0].sets.compactMap(\.reps) == [5])
    }

    @Test func anEditAfterA429WaitsOutItsRetryAfter() async throws {
        try await holdsAfterA429 { outbox, a in outbox.sessionChanged(a) }
    }

    @Test func retryAfterA429WaitsOutItsRetryAfter() async throws {
        try await holdsAfterA429 { outbox, a in await outbox.retry(sessionID: a.id) }
    }

    /// The hold is in `defaults`: the next launch's outbox (a new instance on the same store and defaults) waits out what's
    /// left of it, then sends.
    @Test func aRelaunchHonoursTheRemainingRetryAfter() async throws {
        let defaults = UserDefaults.isolated()
        let before = TestClock()
        let first = retryOutbox(clock: before, defaults: defaults)
        let a = session("A")
        first.sessionChanged(a)
        TrainStubURLProtocol.script(limitedReplies)
        await first.flush()
        let limitedCount = requestsSent.count
        try #require(limitedCount >= 1 && !a.uploaded)
        let due = before.now().addingTimeInterval(120)

        // 40 s later, relaunched: a clock of its own, so the first instance's timer never fires.
        let clock = TestClock(now: before.now().addingTimeInterval(40))
        let outbox = retryOutbox(clock: clock, defaults: defaults)
        TrainStubURLProtocol.script([.echo])
        await outbox.flush()
        #expect(requestsSent.count == limitedCount)
        #expect(outbox.retryAt == due)
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(79))
        await outbox.flush(upTo: .seconds(1))
        #expect(requestsSent.count == limitedCount)
        clock.advance(by: .seconds(1))
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent.count == limitedCount + 1)
        withExtendedLifetime(first) {}
    }

    /// Codex round 2 on #164, S1: within a launch the hold runs on uptime. The clock set back an hour after a `Retry-After:
    /// 120` still sends 120 s later, not an hour and 120 s.
    @Test func aClockSetBackDoesNotStretchTheRetryAfter() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script(limitedReplies)
        await outbox.flush()
        let limitedCount = requestsSent.count
        try #require(limitedCount >= 1 && !a.uploaded)

        clock.set(clock.now().addingTimeInterval(-3_600))
        await outbox.flush()
        let due = clock.now().addingTimeInterval(120)
        #expect(requestsSent.count == limitedCount)
        #expect(outbox.retryAt == due && outbox.state(of: a.id) == .pending(.retrying(at: due)))
        try #require(await eventually { clock.pendingDeadlines.contains(due) })
        clock.advance(by: .seconds(119))
        await outbox.flush(upTo: .seconds(1))
        #expect(requestsSent.count == limitedCount)

        TrainStubURLProtocol.script([.echo])
        clock.advance(by: .seconds(1))
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent.count == limitedCount + 1)
    }

    /// Copilot on #164: an op's own backoff too. Held 30 s by a 500, the clock set back an hour: the timer wakes 30 s
    /// later on uptime (when `drain` lets the op go), not an hour and 30 s later.
    @Test func aClockSetBackDoesNotStretchAnOpsBackoff() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply()])
        await outbox.flush()
        try #require(requestsSent.count == 1 && !a.uploaded)

        clock.set(clock.now().addingTimeInterval(-3_600))
        await outbox.flush()
        let due = clock.now().addingTimeInterval(30)
        #expect(requestsSent.count == 1)
        #expect(outbox.retryAt == due)
        try #require(await eventually { clock.pendingDeadlines.contains(due) })

        TrainStubURLProtocol.script([.echo])
        clock.advance(by: .seconds(30))
        #expect(await eventually { a.uploaded && !outbox.isFlushing })
        #expect(requestsSent.count == 2)
    }

    enum StoredHold {
        /// Set after the launch's clock: written under a clock that was ahead, or tampered with.
        case setInTheFuture
        /// More left than the 24 h cap (`TrainSyncService.maxServerHold`).
        case overTheCap
    }

    /// S1, at launch: a stored hold that can't be right is dropped, and the workout goes.
    @Test(arguments: [StoredHold.setInTheFuture, .overTheCap])
    func aRelaunchDropsAHoldThatCantBeRight(_ stored: StoredHold) async throws {
        let defaults = UserDefaults.isolated()
        let clock = TestClock()
        let now = clock.now()
        let dates: [Date] = switch stored {
        case .setInTheFuture: [now.addingTimeInterval(60), now.addingTimeInterval(120)]
        case .overTheCap: [now, now.addingTimeInterval(TrainSyncService.maxServerHold + 60)]
        }
        defaults.set([TrainSyncTests.account: dates], forKey: TrainSyncService.serverHoldsKey)

        let outbox = retryOutbox(clock: clock, defaults: defaults)
        #expect(outbox.retryAt == nil)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([.echo])
        await outbox.flush()
        #expect(a.uploaded && requestsSent == ["PUT \(path(a.id))"])
    }

    /// A hold is its binding's: another account signed in doesn't wait for it, and the previous one's goes.
    @Test func anAccountChangeDropsTheEndedBindingsHold() async throws {
        let defaults = UserDefaults.isolated()
        let clock = TestClock()
        let side = SideSwitch([:], start: TrainSyncTests.account)
        let outbox = retryOutbox(clock: clock, defaults: defaults, owner: { side.owner })
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script(limitedReplies)
        await outbox.flush()
        try #require(outbox.retryAt != nil)
        try #require(defaults.dictionary(forKey: TrainSyncService.serverHoldsKey)?.keys.sorted() == [TrainSyncTests.account])

        side.owner = "acct-sam"
        outbox.accountChanged()
        #expect(await eventually { defaults.dictionary(forKey: TrainSyncService.serverHoldsKey) == nil })
        #expect(outbox.retryAt == nil)
    }

    @Test func a429PausesTheWholePassUntilItsDueDate() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A"), b = session("B")
        outbox.sessionChanged(a)
        outbox.sessionChanged(b)
        let limited = TrainStubURLProtocol.Reply.headed(429, Data(), ["Retry-After": "45"])
        TrainStubURLProtocol.script([limited, limited, .echo, .echo])
        await outbox.flush()
        await outbox.flush()
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 2))
        try await advanceToRetry(clock, in: 45)
        #expect(await eventually { b.uploaded && !outbox.isFlushing })
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 3) + ["PUT \(path(b.id))"])
    }

    @Test func aPlanWaitEndsWhenItsExerciseHasFailedThreeTimes() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let e = newCustomExercise()
        let a = session("A")
        SessionFactory.add(e, to: a, sets: 1, in: store)
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), holdReply(), holdReply(id: "req-exercise")])
        outbox.queueExercise(e)
        try #require(await eventually { requestsSent.count == 1 && !outbox.isFlushing })
        try await advanceToRetry(clock, in: 30)
        try #require(await eventually { requestsSent.count == 2 && !outbox.isFlushing })
        try await advanceToRetry(clock, in: 120)
        try #require(await eventually { requestsSent.count == 3 && !outbox.isFlushing })

        let attempt = UploadAttempt(at: clock.now(), request: .create, status: 500, code: nil,
                                    requestID: "req-exercise", kind: .transient)
        #expect(outbox.state(of: a.id) == .failed(attempt))
        #expect(requestsSent == Array(repeating: "POST /v1/exercises", count: 3))
        let b = session("B")
        outbox.sessionChanged(b)
        TrainStubURLProtocol.script([.hold])
        let replay = Task { await outbox.flush() }
        #expect(await eventually { requestsSent.count == 4 })

        var ended = false
        let wait = Task {
            await outbox.exercisesSent([e.id], upTo: .seconds(10))
            ended = true
        }
        #expect(await eventually { ended || outbox.exerciseWaiterCount > 0 })
        #expect(ended && outbox.exerciseWaiterCount == 0)
        TrainStubURLProtocol.release()
        await replay.value
        await wait.value
        #expect(!a.uploaded && b.uploaded)
    }

    @Test func aReusedSequenceDoesNotInheritADeletedOpsBackoff() async throws {
        let outbox = retryOutbox()
        let a = session("A"), b = session("B")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([holdReply(), .echo])
        await outbox.flush()
        let op = try #require(store.pendingOps().first)
        let seq = op.seq
        store.dequeue(op)
        outbox.sessionChanged(b)
        #expect(store.pendingOps().first?.seq == seq)
        await outbox.flush()
        #expect(requestsSent == ["PUT \(path(a.id))", "PUT \(path(b.id))"])
        #expect(outbox.retryAt == nil && b.uploaded)
    }

    // MARK: orphan recovery

    /// Codex round 1 on #164, finding 3: the account's exercise list, read this launch, has the orphan's custom exercise,
    /// so recovery sends no `POST` (it would un-archive or overwrite it, T12): `PUT` and `complete` go.
    @Test func anOrphanWithAListedCustomExerciseReplaysPutAndCompleteOnly() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        #expect(store.pendingOps().isEmpty)
        outbox.exercisesListed([MockTrain.bench, e], by: outbox.binding)
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.echo, .status(200, try APIClient.jsonEncoder.encode(completed))])

        outbox.requeueOrphans()
        #expect(await eventually { !s.pendingCompletion && !outbox.isFlushing })
        #expect(requestsSent == ["PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
        let requests = TrainStubURLProtocol.requests
        try #require(requests.count == 2)
        let put = try APIClient.jsonDecoder.decode(TrainSession.self, from: requests[0].body)
        let complete = try APIClient.jsonDecoder.decode(SessionComplete.self, from: requests[1].body)
        #expect(put.exercises.map(\.exerciseId).contains(e.id))
        #expect(put.bodyweightKg == 82.5 && complete.bodyweightKg == 82.5)
        #expect(store.pendingOps().isEmpty && s.lastAttempt == nil)
    }

    /// Codex rounds 1 (finding 3) and 2 (B1) on #164: with no list read this launch, recovery queues the workout but sends
    /// nothing, not the `POST` (it could un-archive what the user archived elsewhere, T12) and not the workout.
    /// `state(of:)` says why; Sync details counts it. Once a list read has it, it goes, still without a `POST`.
    @Test func anOrphanWithAnUnconfirmedCustomExerciseWaitsAndSaysWhy() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()

        outbox.requeueOrphans()
        await outbox.flush()
        #expect(requestsSent.isEmpty)
        #expect(store.pendingOps().map(\.kind) == [.put, .complete])
        #expect(store.pendingOps().compactMap(\.account) == [TrainSyncTests.account, TrainSyncTests.account])
        let held = UploadAttempt.exerciseUnconfirmed(at: clock.now())
        #expect(outbox.state(of: s.id) == .failed(held))
        #expect(held.isRefusal && held.isExerciseUnconfirmed && !held.isOwnerUnknown && held.requestID == nil)
        #expect(outbox.exerciseHeldCount == 1)
        // An edit doesn't send it either: the exercise is still unconfirmed.
        outbox.sessionChanged(s)
        await outbox.flush()
        #expect(requestsSent.isEmpty && s.lastAttempt == held)

        // The edit queued a PUT behind the completion: it goes last.
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.echo, .status(200, try APIClient.jsonEncoder.encode(completed)), .echo])
        outbox.exercisesListed([MockTrain.bench, e], by: outbox.binding)
        #expect(await eventually { !s.pendingCompletion && store.pendingOps().isEmpty && !outbox.isFlushing })
        #expect(requestsSent == ["PUT \(path(s.id))", "POST \(path(s.id, "/complete"))", "PUT \(path(s.id))"])
        #expect(outbox.exerciseHeldCount == 0 && s.lastAttempt == nil)
    }

    /// Codex round 2 on #164, B1: `GET /v1/exercises` lists archived exercises too, so one the account's list read this
    /// launch lacks isn't on the platform. Recovery queues its `POST` ahead, then the workout's `PUT` and completion.
    @Test func anOrphanWhoseCustomExerciseTheListLacksCreatesItFirst() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        outbox.exercisesListed([MockTrain.bench], by: outbox.binding)
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.status(201, try APIClient.jsonEncoder.encode(e)), .echo,
                                     .status(200, try APIClient.jsonEncoder.encode(completed))])

        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.kind) == [.exercise, .put, .complete])
        #expect(store.pendingOps().first?.sessionId == e.id)
        #expect(s.lastAttempt == nil && outbox.exerciseHeldCount == 0)
        #expect(await eventually { !s.pendingCompletion && !outbox.isFlushing })
        #expect(requestsSent == ["POST /v1/exercises", "PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
        #expect(store.pendingOps().isEmpty)
    }

    /// B1, later: a workout held while no list was read goes once a list arrives without its exercise, the `POST` first,
    /// in the save that released it.
    @Test func aHeldWorkoutGoesWithItsExerciseWhenTheListLacksIt() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        outbox.requeueOrphans()
        await outbox.flush()
        try #require(requestsSent.isEmpty && outbox.exerciseHeldCount == 1)

        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.status(201, try APIClient.jsonEncoder.encode(e)), .echo,
                                     .status(200, try APIClient.jsonEncoder.encode(completed))])
        outbox.exercisesListed([MockTrain.bench], by: outbox.binding)
        #expect(store.pendingOps().map(\.kind) == [.exercise, .put, .complete])
        #expect(s.lastAttempt == nil && outbox.exerciseHeldCount == 0)
        #expect(await eventually { !s.pendingCompletion && store.pendingOps().isEmpty && !outbox.isFlushing })
        #expect(requestsSent == ["POST /v1/exercises", "PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
    }

    /// API.md: `GET /v1/exercises` lists archived exercises only with `include_archived=true`, and a `POST` of an existing
    /// id un-archives it and replaces its fields. The library's read asks for them, and one the list has archived is there:
    /// recovery sends the workout naming it (archived ids are valid in sessions) and never re-posts it, nor does Retry.
    @Test func anArchivedCustomExerciseIsThereAndNeverPostedAgain() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        var archived = e
        archived.archived = true
        outbox.exercisesListed([MockTrain.bench, archived], by: outbox.binding)

        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.kind) == [.put, .complete], "no POST of the archived one")
        #expect(s.lastAttempt == nil && outbox.exerciseHeldCount == 0, "not held: it's there")
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.echo, .status(200, try APIClient.jsonEncoder.encode(completed)), .echo])
        #expect(await eventually { !s.pendingCompletion && store.pendingOps().isEmpty && !outbox.isFlushing })
        #expect(requestsSent == ["PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
        #expect(s.wire.exercises.map(\.exerciseId).contains(e.id), "the workout still names it")

        // The user's Retry doesn't re-post it either.
        await outbox.retry(sessionID: s.id)
        #expect(await eventually { store.pendingOps().isEmpty && !outbox.isFlushing })
        #expect(!requestsSent.contains("POST /v1/exercises"))
    }

    /// Held with no list read; the list then shows one custom exercise archived and lacks the other. That settles both:
    /// the missing one's `POST` goes ahead of the workout, in the save that releases it; the archived one's never does.
    @Test func aListWithOneArchivedAndOneMissingPostsOnlyTheMissingOne() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let archivedOne = newCustomExercise(), missing = newCustomExercise()
        try #require(archivedOne.id != missing.id)
        store.cache(exercises: [archivedOne, missing])
        SessionFactory.add(archivedOne, to: s, sets: 1, in: store)
        SessionFactory.add(missing, to: s, sets: 1, in: store)
        store.save()
        outbox.requeueOrphans()
        await outbox.flush()
        try #require(requestsSent.isEmpty && outbox.exerciseHeldCount == 1)

        var archived = archivedOne
        archived.archived = true
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.status(201, try APIClient.jsonEncoder.encode(missing)), .echo,
                                     .status(200, try APIClient.jsonEncoder.encode(completed))])
        outbox.exercisesListed([MockTrain.bench, archived], by: outbox.binding)

        #expect(s.lastAttempt == nil && outbox.exerciseHeldCount == 0)
        #expect(store.pendingOps().map(\.kind) == [.exercise, .put, .complete])
        #expect(store.pendingOps().first?.sessionId == missing.id)
        #expect(store.pendingOps().first?.account == "acct-alex")
        #expect(await eventually { !s.pendingCompletion && store.pendingOps().isEmpty && !outbox.isFlushing })
        #expect(requestsSent == ["POST /v1/exercises", "PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
    }

    /// A list read for another binding, or one that ended, is no evidence for this one.
    @Test func anotherBindingsListReleasesNothing() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        outbox.requeueOrphans()
        let other = TrainSyncService.Binding(generation: outbox.generation, owner: "acct-sam")
        outbox.exercisesListed([e], by: other)
        await outbox.flush()
        #expect(requestsSent.isEmpty && outbox.exerciseHeldCount == 1)
    }

    /// Codex on #164 after #163 (privacy): an account's held workout isn't counted in Sync details for whoever comes
    /// next (demo, signed out over a refused wipe), and the store's read scope is asked too. Back to the account, it is.
    @Test func aHeldWorkoutIsCountedOnlyForItsOwnAccount() async throws {
        var current: String? = "acct-alex"
        let outbox = retryOutbox(owner: { current })
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        outbox.requeueOrphans()
        try #require(outbox.exerciseHeldCount == 1)

        // Whoever comes next: demo, nobody. Each time from the account's own count, so each drop is this rule's.
        for next in [TrainSyncService.demoOwner, nil] {
            current = next
            // At once, before any refresh runs (Codex's narrow round): the count was made for the account.
            #expect(outbox.exerciseHeldCount == 0, "\(next ?? "nobody") sees no count of A's, not even for a moment")
            outbox.accountChanged()
            #expect(await eventually { outbox.exerciseHeldCount == 0 }, "\(next ?? "nobody") sees no count of A's")
            current = "acct-alex"
            outbox.accountChanged()
            try #require(await eventually { outbox.exerciseHeldCount == 1 })
        }

        // The account itself, while the store keeps its rows out (an owed wipe): nothing either.
        store.readScope = { .nothing }
        #expect(outbox.exerciseHeldCount == 0, "at once, before a refresh")
        outbox.accountChanged()
        #expect(await eventually { outbox.exerciseHeldCount == 0 })
        store.readScope = { .everything }
    }

    /// The user's Retry may re-create it (they asked): the `POST`, then the workout.
    @Test func retrySendsTheHeldWorkoutsExercise() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        outbox.requeueOrphans()
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.status(201, try APIClient.jsonEncoder.encode(e)), .echo,
                                     .status(200, try APIClient.jsonEncoder.encode(completed))])
        await outbox.retry(sessionID: s.id)
        #expect(requestsSent == ["POST /v1/exercises", "PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
        #expect(!s.pendingCompletion && s.lastAttempt == nil && outbox.exerciseHeldCount == 0)
    }

    /// The demo's platform is in memory and starts over with every launch, so what it lacks is created there, ahead.
    @Test func aDemoOrphanStillCreatesItsCustomExercise() async {
        let s = orphan("Demo")
        s.owner = TrainSyncService.demoOwner
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        let outbox = retryOutbox(owner: { TrainSyncService.demoOwner })
        outbox.gate = { _ in .gate(.consentRequired) }
        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.kind) == [.exercise, .put, .complete])
        #expect(store.pendingOps().compactMap(\.account) == Array(repeating: TrainSyncService.demoOwner, count: 3))
        #expect(s.lastAttempt == nil)
        // D338 also holds the exercise. The live demo gate opens for its in-memory account.
        await outbox.flush()
        #expect(requestsSent.isEmpty)
        outbox.gate = { _ in nil }
        await outbox.flush()
        #expect(requestsSent == ["POST /v1/exercises"])
    }

    /// Codex round 1 on #164, finding 2: recovery deletes the old ops and queues the new ones in one save, so a kill
    /// can't leave the session with neither.
    @Test func orphanRecoveryCommitsInOneSave() throws {
        let outbox = retryOutbox()
        outbox.gate = { _ in .gate(.consentRequired) }
        let s = orphan("Push")
        let saves = SaveCounter(store.context)
        outbox.requeueOrphans()
        #expect(saves.count == 1)
        #expect(store.pendingOps().map(\.kind) == [.put, .complete] && store.pendingOps().allSatisfy { $0.sessionId == s.id })
    }

    @Test func orphanRecoveryQueuesEachWorkoutOnce() {
        let outbox = retryOutbox()
        outbox.gate = { _ in .gate(.consentRequired) }
        let s = orphan("Push")

        outbox.requeueOrphans()
        let first = store.pendingOps()
        #expect(first.map(\.kind) == [.put, .complete])
        #expect(first.map(\.sessionId) == [s.id, s.id])
        #expect(first.compactMap(\.account) == ["acct-alex", "acct-alex"])
        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.persistentModelID) == first.map(\.persistentModelID))
        #expect(requestsSent.isEmpty)
    }

    @Test func orphanRecoveryLeavesOtherBindingsRefusalsAndOpenWorkoutsAlone() throws {
        let suiteName = "train-recovery-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let demo = orphan("Demo")
        demo.owner = TrainSyncService.demoOwner
        defaults.set([demo.id.uuidString], forKey: TrainSyncService.demoSessionsKey)
        let outbox = retryOutbox(defaults: defaults)
        let other = orphan("Other")
        store.enqueue(.put, sessionID: other.id, account: "acct-sam")
        let unknown = orphan("Unknown op")
        store.enqueue(.put, sessionID: unknown.id, account: "acct-alex")
        let op = try #require(store.pendingOps().last)
        op.kindRaw = "future_kind"
        let refused = orphan("Refused")
        refused.lastAttempt = UploadAttempt(at: .now, request: .put, status: 422, code: nil,
                                           requestID: "req-refused", kind: .other)
        let open = session("Open")
        open.pendingCompletion = true
        let held = orphan("Held")
        outbox.hold(held.id)
        store.save()

        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.sessionId) == [other.id, unknown.id])
        #expect(store.pendingOps().map(\.kindRaw) == ["put", "future_kind"])
        #expect(requestsSent.isEmpty)
    }

    /// With Demo data on, an account's orphan isn't the demo's: sent through the mock platform it would read done and
    /// never reach the account. Signed in, an older build's workout (no owner) whose copy went to the demo isn't
    /// requeued for the account either: where a copy went says nothing about its owner (RFT-124), so it's #163's legacy
    /// path, quarantined here (no session list read).
    @Test func orphanRecoveryKeepsEachWorkoutWithItsBinding() throws {
        let suiteName = "train-recovery-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let account = orphan("Account's")
        let demoOutbox = retryOutbox(defaults: defaults, owner: { TrainSyncService.demoOwner })
        demoOutbox.gate = { _ in .gate(.consentRequired) }
        demoOutbox.requeueOrphans()
        #expect(store.pendingOps().isEmpty)

        let sentToDemo = orphan("Sent to the demo")
        sentToDemo.owner = nil
        sentToDemo.uploaded = true
        sentToDemo.uploadedTo = TrainSyncService.demoOwner
        store.save()
        let outbox = retryOutbox(defaults: defaults)
        outbox.gate = { _ in .gate(.consentRequired) }
        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.sessionId) == [account.id, account.id])
        #expect(store.pendingOps().compactMap(\.account) == ["acct-alex", "acct-alex"])
        #expect(requestsSent.isEmpty)
        #expect(sentToDemo.owner == nil && outbox.state(of: sentToDemo.id) == .failed(.ownerUnknown(at: sentToDemo.updatedAt)))
    }

    @Test func orphanRecoveryDoesNotDuplicateAnOlderUnboundOp() {
        let outbox = retryOutbox()
        let s = orphan("Older")
        store.enqueue(.complete, sessionID: s.id, bodyweightKg: s.bodyweightKg)

        outbox.requeueOrphans()
        let queue = store.pendingOps()
        #expect(queue.map(\.kind) == [.complete])
        #expect(queue.map(\.sessionId) == [s.id])
        #expect(queue.first?.account == nil && queue.first?.lastAttempt == nil)
        #expect(requestsSent.isEmpty)
    }

    @Test func orphanRecoveryWaitsForAReadableStore() {
        struct UnreadableStore: Error {}
        let outbox = retryOutbox()
        let s = orphan("Push")
        outbox.fetchSessions = { _, _ in throw UnreadableStore() }

        outbox.requeueOrphans()
        #expect(store.pendingOps().isEmpty && s.pendingCompletion)
        #expect(!outbox.isFlushing && requestsSent.isEmpty)
    }
}
