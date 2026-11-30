import Foundation
import SwiftData
import Testing
@testable import Ryft

// O1b and O3 share the serialized Train sync suite's scripted network.
extension TrainSyncTests {
    private func retryOutbox(clock: TestClock = TestClock(), debounce: Duration = .seconds(3_600),
                             defaults: UserDefaults = .standard,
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

    @Test func aTransportFailureStaysReadyForTheNextFlush() async throws {
        let clock = TestClock()
        let outbox = retryOutbox(clock: clock)
        let a = session("A")
        outbox.sessionChanged(a)
        TrainStubURLProtocol.script([.offline, .echo])
        await outbox.flush()
        #expect(outbox.retryAt == nil && clock.pendingSleeps == 0)
        #expect(outbox.state(of: a.id) == .pending(.offline))
        await outbox.flush()
        #expect(requestsSent == Array(repeating: "PUT \(path(a.id))", count: 2))
        #expect(outbox.retryAt == nil && outbox.state(of: a.id) == .confirmed)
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

    @Test func anOrphanReplaysTheExercisePutAndComplete() async throws {
        let outbox = retryOutbox()
        let s = orphan("Push")
        let e = newCustomExercise()
        store.cache(exercises: [e])
        SessionFactory.add(e, to: s, sets: 1, in: store)
        store.save()
        #expect(store.pendingOps().isEmpty)
        var completed = s.wire
        completed.status = .completed
        TrainStubURLProtocol.script([.status(201, try APIClient.jsonEncoder.encode(e)), .echo,
                                     .status(200, try APIClient.jsonEncoder.encode(completed))])

        outbox.requeueOrphans()
        #expect(await eventually { !s.pendingCompletion && !outbox.isFlushing })
        #expect(requestsSent == ["POST /v1/exercises", "PUT \(path(s.id))", "POST \(path(s.id, "/complete"))"])
        let requests = TrainStubURLProtocol.requests
        try #require(requests.count == 3)
        let exercise = try APIClient.jsonDecoder.decode(ExerciseInput.self, from: requests[0].body)
        let put = try APIClient.jsonDecoder.decode(TrainSession.self, from: requests[1].body)
        let complete = try APIClient.jsonDecoder.decode(SessionComplete.self, from: requests[2].body)
        #expect(exercise.id == e.id && put.exercises.map(\.exerciseId).contains(e.id))
        #expect(put.bodyweightKg == 82.5 && complete.bodyweightKg == 82.5)
        #expect(store.pendingOps().isEmpty)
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
    /// never reach the account. Signed in, a workout whose copy went to the demo stays the demo's.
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
        sentToDemo.uploaded = true
        sentToDemo.uploadedTo = TrainSyncService.demoOwner
        store.save()
        let outbox = retryOutbox(defaults: defaults)
        outbox.gate = { _ in .gate(.consentRequired) }
        outbox.requeueOrphans()
        #expect(store.pendingOps().map(\.sessionId) == [account.id, account.id])
        #expect(store.pendingOps().compactMap(\.account) == ["acct-alex", "acct-alex"])
        #expect(requestsSent.isEmpty)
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
