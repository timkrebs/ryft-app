import Foundation
import SwiftData
import Testing
@testable import Ryft

/// Scripted replies for Train; separate from `StubURLProtocol` so suites can run in parallel.
final class TrainStubURLProtocol: URLProtocol {
    enum Reply {
        /// No network.
        case offline
        /// No answer in time, the path up (`URLError.timedOut`).
        case timedOut
        case status(Int, Data)
        /// 200 with the request body (the platform answering a PUT with the document).
        case echo
        /// `URLError.cancelled`, as a cancelled request ends (`APIClient` makes it a `CancellationError`).
        case cancelled
        /// Like `echo`, once `release()` is called: a PUT still in flight meanwhile.
        case hold
        /// Like `status`, once `release()` is called.
        case holdThen(Int, Data)
        /// Like `offline`, once `release()` is called: the path can go down while the request is out.
        case holdOffline
        /// Like `status`, with response headers (`X-Request-ID` on a `409`, whose body is a session).
        case headed(Int, Data, [String: String])
    }

    /// Lets a `hold` reply answer.
    private static let gate = DispatchSemaphore(value: 0)

    static func release() {
        gate.signal()
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var replies: [Reply] = []
    nonisolated(unsafe) private static var seen: [(method: String, path: String, body: Data)] = []

    static func script(_ r: [Reply]) {
        lock.withLock { replies = r }
    }

    static func reset() {
        lock.withLock { replies = []; seen = [] }
        while gate.wait(timeout: .now()) == .success {}
    }

    static var requests: [(method: String, path: String, body: Data)] { lock.withLock { seen } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        // URLSession moves the body into a stream before it reaches a protocol.
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read) ?? Data()
        let reply = Self.lock.withLock { () -> Reply in
            Self.seen.append((request.httpMethod ?? "", request.url?.path ?? "", body))
            return Self.replies.isEmpty ? .offline : Self.replies.removeFirst()
        }
        switch reply {
        case .offline:
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        case .timedOut:
            client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
        case .status(let code, let data):
            respond(code, data)
        case .echo:
            respond(200, body)
        case .cancelled:
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
        case .hold:
            // Blocks this loader's thread only (the suite is serialized); a missing release ends it.
            _ = Self.gate.wait(timeout: .now() + 10)
            respond(200, body)
        case .holdThen(let code, let data):
            _ = Self.gate.wait(timeout: .now() + 10)
            respond(code, data)
        case .holdOffline:
            _ = Self.gate.wait(timeout: .now() + 10)
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        case .headed(let code, let data, let headers):
            respond(code, data, headers: headers)
        }
    }

    private func respond(_ code: Int, _ data: Data, headers: [String: String]? = nil) {
        let response = HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let n = stream.read(&buffer, maxLength: buffer.count)
            guard n > 0 else { break }
            data.append(buffer, count: n)
        }
        return data
    }
}

@MainActor
@Suite("Train sync", .serialized)
struct TrainSyncTests {
    let store = TrainStore(inMemory: true)
    let api: APIClient
    let service: TrainSyncService

    init() {
        TrainStubURLProtocol.reset()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [TrainStubURLProtocol.self]
        let api = APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                            baseURL: URL(string: "https://api.test"))
        self.api = api
        service = TrainSyncService(store: store, remote: { api }, owner: { TrainSyncTests.account },
                                   debounce: .milliseconds(30), monitorsNetwork: false)
        service.gate = { _ in nil } // open: these tests are about what happens past it
    }

    /// The suite's binding, and its sessions' owner (RFT-124: a session with no owner goes nowhere).
    static let account = "acct-alex"

    func session(_ title: String) -> LocalSession {
        let s = SessionFactory.empty(owner: Self.account, in: store)
        s.title = title
        SessionFactory.add(MockTrain.bench, to: s, sets: 2, in: store)
        return s
    }

    func path(_ id: UUID, _ suffix: String = "") -> String {
        "/v1/sessions/\(id.uuidString.lowercased())\(suffix)"
    }

    func check(_ set: LocalSet, reps: Int, kg: Double) {
        set.reps = reps
        set.weightKg = kg
        set.completedAt = .now
        set.updatedAt = .now
    }

    @Test(arguments: [false, true])
    func offlineFinishPersistsTheLastEditAndBothOperationsInOneSave(alreadyQueued: Bool) async throws {
        let disk = try StoreOnDisk()
        let id: UUID
        do {
            let sync = TrainSyncService(store: disk.store, remote: { [api] in api }, owner: { Self.account },
                                        debounce: .seconds(3_600), monitorsNetwork: false)
            // Closed consent gate keeps the queue on disk without a transport request.
            let workout = SessionFactory.empty(owner: Self.account, in: disk.store)
            id = workout.id
            let row = SessionFactory.add(MockTrain.bench, to: workout, sets: 2, in: disk.store)
            if alreadyQueued { sync.sessionChanged(workout) }
            check(row.orderedSets[0], reps: 9, kg: 55)
            let saves = SaveCounter(disk.store.context)
            _ = await sync.finish(workout, bodyweightKg: 77)
            #expect(saves.count == 1)
        }
        disk.relaunch()
        let restored = try #require(disk.store.session(id: id))
        #expect(restored.status == .completed && restored.pendingCompletion)
        #expect(restored.orderedExercises.first?.orderedSets.first?.reps == 9)
        let ops = try disk.store.fetchPendingOps()
        #expect(ops.map(\.kind) == [.put, .complete])
        #expect(ops.allSatisfy { $0.account == Self.account && $0.sessionId == id })
        #expect(ops.last?.bodyweightKg == 77)
        #expect(TrainStubURLProtocol.requests.isEmpty)
    }

    /// Simulate two process boundaries with a real store. The second reconnect must not replay a confirmed finish.
    @Test func offlineSetsSurviveReopenAndFinishOnlyOnceAcrossReconnects() async throws {
        let disk = try StoreOnDisk()
        func outbox() -> TrainSyncService {
            let sync = TrainSyncService(store: disk.store, remote: { [api] in api }, owner: { Self.account },
                                        debounce: .seconds(3_600), monitorsNetwork: false)
            sync.gate = { _ in nil }
            return sync
        }

        let id: UUID
        let setIDs: [UUID]
        do {
            let sync = outbox()
            let workout = SessionFactory.empty(owner: Self.account, in: disk.store)
            id = workout.id
            SessionFactory.add(MockTrain.bench, to: workout, sets: 2, in: disk.store)
            let sets = workout.orderedExercises[0].orderedSets
            setIDs = sets.map(\.id)
            check(sets[0], reps: 8, kg: 75)
            sync.sessionChanged(workout)
            TrainStubURLProtocol.script([.offline])
            await sync.flush()
            #expect(!sync.isOnline)
        }
        disk.relaunch()
        do {
            let sync = outbox()
            let resumed = try #require(disk.store.session(id: id))
            let sets = try #require(resumed.orderedExercises.first?.orderedSets)
            try #require(sets.map(\.id) == setIDs)
            #expect(sets[0].reps == 8 && sets[0].weightKg == 75)
            #expect(sets[0].completedAt != nil && sets[1].completedAt == nil)
            check(sets[1], reps: 6, kg: 80)
            sync.sessionChanged(resumed)
            TrainStubURLProtocol.script([.offline])
            let result = await sync.finish(resumed)
            #expect(result == nil && resumed.pendingCompletion)
        }
        disk.relaunch()
        let replay = outbox()
        let saved = try #require(disk.store.session(id: id))
        var completed = saved.wire
        completed.status = .completed
        TrainStubURLProtocol.reset()
        TrainStubURLProtocol.script([.echo, .status(200, try APIClient.jsonEncoder.encode(completed))])
        await replay.flush()
        await replay.flush()
        let requests = TrainStubURLProtocol.requests
        try #require(requests.map { "\($0.method) \($0.path)" } == ["PUT \(path(id))", "POST \(path(id, "/complete"))"])
        let body = try APIClient.jsonDecoder.decode(TrainSession.self, from: requests[0].body)
        let sent = try #require(body.exercises.first?.sets)
        #expect(sent.map(\.id) == setIDs)
        #expect(sent.compactMap(\.reps) == [8, 6])
        #expect(sent.compactMap(\.weightKg) == [75, 80])
        disk.relaunch()
        let confirmed = try #require(disk.store.session(id: id))
        #expect(confirmed.status == .completed && !confirmed.pendingCompletion)
        #expect(disk.store.pendingOps().isEmpty)
    }

    @Test func offlineFinishSurvivesExpiryAndReplaysOnlyForTheConsentingOwner() async throws {
        let disk = try StoreOnDisk()
        func outbox(_ account: String, allowed: Bool) -> TrainSyncService {
            let sync = TrainSyncService(store: disk.store, remote: { [api] in api }, owner: { account },
                                        debounce: .seconds(3_600), monitorsNetwork: false)
            if allowed { sync.gate = { _ in nil } }
            return sync
        }

        let id: UUID
        let end: Date
        do {
            let workout = SessionFactory.empty(owner: Self.account, in: disk.store)
            id = workout.id
            let row = SessionFactory.add(MockTrain.bench, to: workout, sets: 1, in: disk.store)
            check(row.orderedSets[0], reps: 6, kg: 55)
            TrainStubURLProtocol.script([.offline])
            _ = await outbox(Self.account, allowed: true).finish(workout, bodyweightKg: 77)
            end = try #require(workout.endedAt)
            try #require(workout.pendingCompletion)
        }
        try #require(disk.store.wipe(parkingActivitiesOf: nil, workoutsOf: Self.account, at: end, demoSessions: []))
        disk.relaunch()
        TrainStubURLProtocol.reset()
        #expect(disk.store.unpark(account: "other") == 0)
        #expect(disk.store.session(id: id) == nil)
        await outbox("other", allowed: true).flush()
        #expect(TrainStubURLProtocol.requests.isEmpty)

        disk.relaunch()
        try #require(disk.store.unpark(account: Self.account) == 1)
        await outbox(Self.account, allowed: false).flush()
        #expect(TrainStubURLProtocol.requests.isEmpty)
        #expect(try disk.store.fetchPendingOps().map(\.kind) == [.put, .complete])
        disk.relaunch()
        var completed = try #require(disk.store.session(id: id)).wire
        completed.status = .completed
        TrainStubURLProtocol.script([.echo, .status(200, try APIClient.jsonEncoder.encode(completed))])
        await outbox(Self.account, allowed: true).flush()
        disk.relaunch()
        await outbox(Self.account, allowed: true).flush()
        let sent = TrainStubURLProtocol.requests
        try #require(sent.map(\.path) == [path(id), path(id, "/complete")])
        let finish = try APIClient.jsonDecoder.decode(SessionComplete.self, from: sent[1].body)
        #expect(finish.bodyweightKg == 77)
        let recorded = try #require(finish.endedAt)
        #expect(abs(recorded.timeIntervalSince(end)) < 1)
        #expect(disk.store.session(id: id)?.pendingCompletion == false)
        #expect(try disk.store.fetchPendingOps().isEmpty)
    }

    @Test func lostPutAndCompletionAnswersKeepTheSameSessionAcrossRestarts() async throws {
        let disk = try StoreOnDisk()
        func outbox() -> TrainSyncService {
            let sync = TrainSyncService(store: disk.store, remote: { [api] in api }, owner: { Self.account },
                                        debounce: .seconds(3_600), monitorsNetwork: false)
            sync.gate = { _ in nil }
            return sync
        }
        let id: UUID
        do {
            let workout = SessionFactory.empty(owner: Self.account, in: disk.store)
            id = workout.id
            SessionFactory.add(MockTrain.bench, to: workout, sets: 1, in: disk.store)
            check(workout.orderedExercises[0].orderedSets[0], reps: 6, kg: 60)
            TrainStubURLProtocol.script([.timedOut])
            _ = await outbox().finish(workout)
        }
        let first = try #require(TrainStubURLProtocol.requests.first)
        var stored = try APIClient.jsonDecoder.decode(TrainSession.self, from: first.body)
        let headers = ["X-RYFT-Already-Stored": "true"]
        disk.relaunch()
        TrainStubURLProtocol.script([.headed(200, first.body, headers), .timedOut])
        await outbox().flush()
        try #require(TrainStubURLProtocol.requests.count == 3)
        stored.status = .completed
        let workoutID = UUID()
        stored.workoutId = workoutID
        disk.relaunch()
        TrainStubURLProtocol.script([.headed(200, try APIClient.jsonEncoder.encode(stored), headers)])
        await outbox().flush()
        disk.relaunch()
        await outbox().flush()
        #expect(TrainStubURLProtocol.requests.map(\.path) == [path(id), path(id), path(id, "/complete"), path(id, "/complete")])
        #expect(disk.store.session(id: id)?.workoutId == workoutID)
        #expect(disk.store.pendingOps().isEmpty)
    }

    @Test func offlineQueueReplaysInOrderOnReconnect() async throws {
        let a = session("A"), b = session("B")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        service.sessionChanged(a)
        check(b.orderedExercises[0].orderedSets[0], reps: 8, kg: 80)
        service.sessionChanged(b)

        // In the gym without signal: nothing gets through, nothing is lost.
        TrainStubURLProtocol.script([.offline])
        await service.flush()
        #expect(!service.isOnline)
        #expect(service.pendingCount == 2)

        // More sets on A while offline: still one PUT for A, at its original place.
        check(a.orderedExercises[0].orderedSets[1], reps: 5, kg: 100)
        service.sessionChanged(a)
        #expect(service.pendingCount == 2)

        TrainStubURLProtocol.script([.offline])
        let done = await service.finish(a)
        #expect(done == nil) // "will sync"
        #expect(a.pendingCompletion)
        #expect(a.status == .completed)
        #expect(service.pendingCount == 3)
        let finishedAt = try #require(a.endedAt)

        // Back online: PUT A, PUT B, then complete A — in the order they were queued.
        TrainStubURLProtocol.reset()
        TrainStubURLProtocol.script([.echo, .echo, .status(200, try Fixture.data("train_session_completed"))])
        await service.flush()
        let sent = TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }
        #expect(sent == ["PUT \(path(a.id))", "PUT \(path(b.id))", "POST \(path(a.id, "/complete"))"])
        #expect(service.pendingCount == 0)
        #expect(service.isOnline)
        #expect(!a.pendingCompletion)
        #expect(a.status == .completed)
        #expect(a.strain == 10.6)
        #expect(a.muscularTrimp == 55.3)
        #expect(a.prs.count == 2)

        // The PUT for A carried both sets checked off offline, still `in_progress`:
        // the platform takes `completed` only from `…/complete`.
        let putA = try APIClient.jsonDecoder.decode(TrainSession.self, from: TrainStubURLProtocol.requests[0].body)
        #expect(putA.exercises[0].sets.compactMap(\.reps) == [5, 5])
        #expect(putA.status == .inProgress)
        #expect(putA.deviceId == Settings.shared.deviceId)
        // …and complete sends the workout's own end time, not the replay time.
        let complete = try APIClient.jsonDecoder.decode(SessionComplete.self, from: TrainStubURLProtocol.requests[2].body)
        let sentEnd = try #require(complete.endedAt)
        #expect(abs(sentEnd.timeIntervalSince(finishedAt)) < 1)
    }

    /// Code review blocker 1: a PUT that comes back cancelled is never a refusal. It and `complete`
    /// stay queued, and replay in order later (they used to be dequeued and lost).
    @Test func aCancelledPutKeepsTheQueue() async throws {
        let a = session("A")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        TrainStubURLProtocol.script([.cancelled])
        let done = await service.finish(a)
        #expect(done == nil)
        #expect(service.pendingCount == 2)                      // the PUT and `complete`
        #expect(a.pendingCompletion)

        TrainStubURLProtocol.reset()
        TrainStubURLProtocol.script([.echo, .status(200, try Fixture.data("train_session_completed"))])
        await service.flush()
        let sent = TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }
        #expect(sent == ["PUT \(path(a.id))", "POST \(path(a.id, "/complete"))"])
        #expect(service.pendingCount == 0 && !a.pendingCompletion)
    }

    /// Finish while the debounced PUT is in flight: Finish cancels the 2 s wait, never the PUT, and
    /// waits for the replay; the last state goes up and the workout completes.
    @Test func finishDuringAPutInFlightLosesNothing() async throws {
        let a = session("A")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        TrainStubURLProtocol.script([.hold, .echo, .status(200, try Fixture.data("train_session_completed"))])
        service.sessionChanged(a)
        #expect(await eventually { TrainStubURLProtocol.requests.count == 1 })   // the debounced PUT, held
        check(a.orderedExercises[0].orderedSets[1], reps: 5, kg: 100)
        let finishing = Task { await service.finish(a) }
        #expect(await eventually { a.pendingCompletion })      // Finish ran: the wait is cancelled
        TrainStubURLProtocol.release()

        let done = await finishing.value
        #expect(done != nil)
        let sent = TrainStubURLProtocol.requests.map { "\($0.method) \($0.path)" }
        #expect(sent == ["PUT \(path(a.id))", "PUT \(path(a.id))", "POST \(path(a.id, "/complete"))"])
        #expect(service.pendingCount == 0 && !a.pendingCompletion)
        let last = try APIClient.jsonDecoder.decode(TrainSession.self, from: TrainStubURLProtocol.requests[1].body)
        #expect(last.exercises[0].sets.compactMap(\.reps) == [5, 5])
    }

    /// Security should-fix: the sign-out's wipe (`AuthService.apply`, before the app's account-change
    /// handler runs) while `complete` is in flight, whose answer is a real completed session arriving
    /// after it. Nothing is written into the wiped store and no summary answer is kept. Without the
    /// guard after `completeSession`, the answer would write the deleted session and its sets back.
    @Test func aWipeMidCompleteWritesNothing() async throws {
        let a = session("A")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        TrainStubURLProtocol.script([.echo, .holdThen(200, try Fixture.data("train_session_completed"))])
        let finishing = Task { await service.finish(a) }
        #expect(await eventually { TrainStubURLProtocol.requests.count == 2 })   // the PUT, then `complete` held
        store.wipe()
        TrainStubURLProtocol.release()

        #expect(await finishing.value == nil)
        #expect(service.lastCompletion == nil)
        #expect(try store.context.fetchCount(FetchDescriptor<LocalSession>()) == 0)
        #expect(try store.context.fetchCount(FetchDescriptor<LocalSessionExercise>()) == 0)
        #expect(try store.context.fetchCount(FetchDescriptor<LocalSet>()) == 0)
        #expect(await eventually { !service.isFlushing })
        #expect(TrainStubURLProtocol.requests.count == 2)
    }

    /// Another account while `complete` is in flight: the replay stops at once (its request is
    /// cancelled), and nothing of the previous account's shows or is sent afterwards.
    @Test func anAccountChangeStopsTheReplay() async throws {
        let a = session("A")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        TrainStubURLProtocol.script([.echo, .hold])
        let finishing = Task { await service.finish(a) }
        #expect(await eventually { TrainStubURLProtocol.requests.count == 2 })
        service.accountChanged()
        TrainStubURLProtocol.release()

        #expect(await finishing.value == nil)
        #expect(service.lastCompletion == nil && !service.isFlushing)
        try? await Task.sleep(for: .milliseconds(100))
        #expect(TrainStubURLProtocol.requests.count == 2)
    }

    /// Code review should-fix: Finish waits for the upload at most its cap, then says "will sync"; the
    /// replay goes on and completes the workout when the network answers.
    @Test func finishWaitsAtMostItsCap() async throws {
        let quick = TrainSyncService(store: store, remote: { [api] in api }, owner: { TrainSyncTests.account },
                                     debounce: .milliseconds(30), finishWait: .milliseconds(200), monitorsNetwork: false)
        quick.gate = { _ in nil } // open: these tests are about what happens past it
        let a = session("A")
        check(a.orderedExercises[0].orderedSets[0], reps: 5, kg: 100)
        TrainStubURLProtocol.script([.hold, .status(200, try Fixture.data("train_session_completed"))])
        let started = ContinuousClock.now
        let done = await quick.finish(a)
        #expect(done == nil && a.pendingCompletion)             // "will sync"
        #expect(ContinuousClock.now - started < .seconds(5))

        TrainStubURLProtocol.release()
        #expect(await eventually { !a.pendingCompletion && quick.pendingCount == 0 })
        #expect(TrainStubURLProtocol.requests.filter { $0.path.hasSuffix("/complete") }.count == 1)
    }

    @Test func changesAreDebouncedIntoOnePut() async throws {
        let a = session("A")
        TrainStubURLProtocol.script([.echo, .echo])
        for (i, set) in a.orderedExercises[0].orderedSets.enumerated() {
            check(set, reps: 5 + i, kg: 100)
            service.sessionChanged(a)
        }
        // The outcome, not a fixed 300 ms: a loaded runner took longer for the debounce and the PUT.
        #expect(await eventually { service.pendingCount == 0 && a.uploaded })
        #expect(TrainStubURLProtocol.requests.count == 1) // every change in one PUT
    }

    @Test func conflictMergesBySetIDAndPutsAgain() async throws {
        let a = session("A")
        let ex = a.orderedExercises[0]
        let t1 = Date(timeIntervalSinceNow: -600), t2 = Date(timeIntervalSinceNow: -300), t3 = Date(timeIntervalSinceNow: -60)
        let mine = ex.orderedSets[0], localOnly = ex.orderedSets[1]
        check(mine, reps: 5, kg: 100)
        mine.updatedAt = t2
        check(localOnly, reps: 8, kg: 90)
        localOnly.updatedAt = t2
        let deletedHere = UUID()
        a.deletedSetIDs = [deletedHere]

        // The server's copy: an older version of `mine`, a set from another device, and one deleted here.
        var server = a.wire
        server.exercises[0].sets = [
            SessionSet(id: mine.id, setIndex: 0, reps: 3, weightKg: 100, completedAt: t1, updatedAt: t1),
            SessionSet(id: UUID(), setIndex: 2, reps: 6, weightKg: 95, completedAt: t3, updatedAt: t3),
            SessionSet(id: deletedHere, setIndex: 3, reps: 1, weightKg: 20, completedAt: t1, updatedAt: t1),
        ]
        let fromOtherDevice = server.exercises[0].sets[1].id
        TrainStubURLProtocol.script([.status(409, try APIClient.jsonEncoder.encode(server)), .echo])

        service.sessionChanged(a)
        await service.flush()

        let puts = TrainStubURLProtocol.requests
        #expect(puts.map(\.method) == ["PUT", "PUT"])
        let second = try APIClient.jsonDecoder.decode(TrainSession.self, from: puts[1].body)
        let sets = second.exercises[0].sets
        #expect(Set(sets.map(\.id)) == [mine.id, localOnly.id, fromOtherDevice])
        #expect(sets.first { $0.id == mine.id }?.reps == 5) // later updated_at wins
        #expect(!sets.contains { $0.id == deletedHere })
        // The local copy has the other device's set too.
        #expect(ex.sets.contains { $0.id == fromOtherDevice })
        #expect(service.pendingCount == 0)
    }

    /// O2: a refused op is kept (it used to be dequeued and lost), and the queue moves on to the other session's.
    @Test func refusedOpIsKeptAndTheQueueMovesOn() async throws {
        let a = session("A"), b = session("B")
        service.sessionChanged(a)
        service.sessionChanged(b)
        TrainStubURLProtocol.script([.status(422, Data(#"{"error":"reps out of range"}"#.utf8)), .echo])
        await service.flush()
        #expect(TrainStubURLProtocol.requests.map(\.path) == [path(a.id), path(b.id)])
        #expect(service.pendingCount == 1)
        #expect(store.pendingOps().map(\.sessionId) == [a.id])
        #expect(b.uploaded && !a.uploaded)
    }

    @Test func discardBeforeUploadSendsNothing() async {
        let a = session("A")
        service.sessionChanged(a)
        service.discard(a)
        try? await Task.sleep(for: .milliseconds(100))
        #expect(TrainStubURLProtocol.requests.isEmpty)
        #expect(store.session(id: a.id) == nil)
        #expect(service.pendingCount == 0)
    }
}

@Suite("Session merge")
struct SessionMergeTests {
    let t1 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    var t2: Date { t1.addingTimeInterval(60) }

    private func doc(_ sets: [SessionSet], exerciseID: UUID = UUID(uuidString: "4d5e6f7a-8b9c-4d0e-9f1a-2b3c4d5e6f01")!) -> TrainSession {
        TrainSession(id: UUID(uuidString: "3c4d5e6f-7a8b-4c9d-8e0f-1a2b3c4d5e01")!, title: "Upper A", startedAt: t1,
                     status: .inProgress,
                     exercises: [SessionExercise(id: exerciseID, exerciseId: MockTrain.bench.id, position: 0, sets: sets)])
    }

    @Test func newerServerSetWins() {
        let id = UUID()
        let merged = SessionMerge.merge(local: doc([SessionSet(id: id, setIndex: 0, reps: 5, updatedAt: t1)]),
                                        server: doc([SessionSet(id: id, setIndex: 0, reps: 6, updatedAt: t2)]))
        #expect(merged.exercises[0].sets.map(\.reps) == [6])
    }

    @Test func tieKeepsTheLocalSet() {
        let id = UUID()
        let merged = SessionMerge.merge(local: doc([SessionSet(id: id, setIndex: 0, reps: 5, updatedAt: t1)]),
                                        server: doc([SessionSet(id: id, setIndex: 0, reps: 6, updatedAt: t1)]))
        #expect(merged.exercises[0].sets.map(\.reps) == [5])
    }

    @Test func serverOnlyExerciseIsKeptInPosition() {
        var server = doc([])
        server.exercises.append(SessionExercise(exerciseId: MockTrain.row.id, position: 1,
                                                     sets: [SessionSet(setIndex: 0, reps: 8, updatedAt: t1)]))
        let merged = SessionMerge.merge(local: doc([SessionSet(setIndex: 0, reps: 5, updatedAt: t1)]), server: server)
        #expect(merged.exercises.map(\.exerciseId) == [MockTrain.bench.id, MockTrain.row.id])
    }

    @Test func setsComeBackInOrder() {
        let merged = SessionMerge.merge(local: doc([SessionSet(setIndex: 2, updatedAt: t1), SessionSet(setIndex: 0, updatedAt: t1)]),
                                        server: doc([SessionSet(setIndex: 1, updatedAt: t1)]))
        #expect(merged.exercises[0].sets.map(\.setIndex) == [0, 1, 2])
    }

    @Test func scoresComeFromTheServer() {
        var server = doc([])
        server.strain = 9.4
        server.muscularTrimp = 70
        let merged = SessionMerge.merge(local: doc([]), server: server)
        #expect(merged.strain == 9.4 && merged.muscularTrimp == 70)
    }
}
