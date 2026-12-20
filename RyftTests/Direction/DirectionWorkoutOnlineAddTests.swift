#if DEBUG
import Foundation
import os
import SwiftUI
import Testing
@testable import Ryft

/// The owner's walk of 2026-12-17 online: the signed-in Direction root, with the library and the workout served by the
/// live `APIClient` over a routed HTTP stub. The UI tests have no server to talk to (demo data answers in process), so
/// this is the closest seam to his iPhone: the same requests, wire models, outbox and screens.
@MainActor
@Suite(.serialized)
struct DirectionWorkoutOnlineAddTests {
    /// How the platform answers the workout's `PUT`s.
    enum PutAnswer: String, CaseIterable, Sendable {
        case saved
        /// `409` with the platform's older copy, which lacks what was just added.
        case conflict
        case refused
    }

    private static let picks = [MockTrain.squat, MockTrain.curl, MockTrain.legPress]
    private static let choice = [MockTrain.bench, MockTrain.ohp]

    @Test("T1 online: the repeated workout keeps its exercises and holds the three added", arguments: PutAnswer.allCases)
    func repeatLastThenAddThree(answer: PutAnswer) async throws {
        try await walk(answer: answer, start: "repeatLast", keeps: Self.choice, adds: Self.picks)
    }

    @Test("T2 online: the empty workout holds the two added")
    func emptyThenAddTwo() async throws {
        try await walk(answer: .saved, start: "startEmpty", keeps: [], adds: Array(Self.picks.prefix(2)))
    }

    @Test(arguments: [false, true])
    func repeatingAnArchivedOnlyServerWorkoutKeepsItsExercise(wipeOwed: Bool) async throws {
        let now = MockData.today
        let plank = MockTrain.plank
        let set = SessionSet(setIndex: 0, durationSec: 45, completedAt: now, updatedAt: now)
        let previous = TrainSession(title: "Core", startedAt: now.addingTimeInterval(-3600), endedAt: now,
                                    status: .completed, exercises: [SessionExercise(exerciseId: plank.id, position: 0, sets: [set])])
        let server = WorkoutServer(previous: previous, answer: .saved, holds: 1)
        WorkoutServerProtocol.server.withLock { $0 = server }
        defer { WorkoutServerProtocol.server.withLock { $0 = nil } }
        let rig = DirectionLiveWorkoutTests.Rig(api: MockPlatformAPI(train: workoutClient()))
        defer { rig.train.live?.stop() }
        if wipeOwed { rig.store.readScope = { .nothing } }
        let options = rig.startOptions(now: now)
        guard case .choices = await options.data.onOpen(false) else {
            Issue.record("Expected the previous workout")
            return
        }
        try #require(options.data.last?.contains(previous.title) == true)
        guard case .ready(let start) = await options.data.repeatLast() else {
            Issue.record("Expected a complete repeat")
            return
        }
        start()
        try #require(await eventually { rig.train.live != nil })
        let live = try #require(rig.train.live)
        #expect(rig.api.count("exercises") == 1)
        #expect(rig.train.library.exercise(id: plank.id)?.archived == true)
        #expect(!rig.train.library.exercises.contains { $0.id == plank.id })
        #expect(live.exercises.map(\.exerciseId) == [plank.id])
        #expect(live.exercises.first?.sets.count == 1)
        #expect(live.exercises.first?.lastTime == [set])
        #expect(server.lastPut == nil)
    }

    private func workoutClient() -> APIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [WorkoutServerProtocol.self]
        return APIClient(session: URLSession(configuration: config), tokens: FakeTokens(), sleep: { _ in },
                         baseURL: URL(string: "https://api.test"))
    }

    private func fiveExercises(_ rig: DirectionLiveWorkoutTests.Rig) async throws -> SessionController {
        let controller = try await rig.open()
        for exercise in [MockTrain.squat, MockTrain.row, MockTrain.deadlift] { controller.add(exercise) }
        let actions = rig.adapter(controller).actions { _ in }
        for row in controller.exercises.prefix(2) {
            for set in row.orderedSets {
                actions.edit(set.id, .weight)
                actions.setWeight(60)
                actions.nextField()
                actions.type("8")
                actions.check(set.id)
                actions.skipRest()
            }
        }
        try #require(controller.exercises.count == 5 && controller.session.completedSetCount == 6)
        return controller
    }

    @Test("T1: the queued PUT and relaunched workout keep the original sets and both additions")
    func addingTwoKeepsSelectionSetsAndQueuedWorkoutAcrossRelaunch() async throws {
        let disk = try StoreOnDisk()
        let previous = TrainSession(title: "Earlier workout", startedAt: MockData.today.addingTimeInterval(-3600),
                                    endedAt: MockData.today, status: .completed, exercises: [])
        let server = WorkoutServer(previous: previous, answer: .saved, holds: 7)
        WorkoutServerProtocol.server.withLock { $0 = server }
        defer { WorkoutServerProtocol.server.withLock { $0 = nil } }
        let rig = DirectionLiveWorkoutTests.Rig(store: disk.store, api: MockPlatformAPI(train: workoutClient()))
        rig.api.faults["putSession"] = .init(.offline)
        let controller = try await fiveExercises(rig)
        defer { controller.stop() }
        await rig.train.sync.flush()
        let first = controller.exercises[0]
        let second = controller.exercises[1]
        let completed = [first, second].map { Set($0.orderedSets.map(\.id)) }
        var selected = second.id
        let adapter = DirectionWorkoutAdapter(controller: controller, library: rig.train.library, locale: Locale(identifier: "en"),
                                             selected: selected) { true }
        let actions = adapter.actions { selected = $0 }
        let additions = [MockTrain.curl.id, MockTrain.legPress.id]
        let expected = controller.exercises.map(\.exerciseId) + additions
        #expect(actions.add(additions) == 2)
        #expect(selected == second.id)
        #expect(rig.store.pendingOps().contains { $0.sessionId == controller.id })
        func verify(_ workout: TrainSession) {
            let rows = workout.exercises.sorted { $0.position < $1.position }
            #expect(rows.map(\.exerciseId) == expected)
            #expect(rows.prefix(2).map { Set($0.sets.filter { $0.completedAt != nil }.map(\.id)) } == completed)
        }
        verify(controller.session.wire)
        disk.relaunch()
        let relaunched = DirectionLiveWorkoutTests.Rig(store: disk.store, api: rig.api)
        let restored = try #require(relaunched.train.active)
        verify(restored.wire)
        #expect(relaunched.store.pendingOps().contains { $0.sessionId == restored.id })
        rig.api.faults["putSession"] = nil
        await relaunched.train.sync.flush()
        let sent = try #require(server.lastPut)
        #expect(sent.id == controller.id)
        verify(sent)
    }

    @Test("T2: a finished exercise opens from the list and the swipe moves forward")
    func listOpensCheckedFirstExerciseThenSwipeShowsSecond() async throws {
        let rig = DirectionLiveWorkoutTests.Rig()
        let controller = try await fiveExercises(rig)
        defer { controller.stop() }
        var selected = controller.exercises[1].id
        func adapter() -> DirectionWorkoutAdapter {
            DirectionWorkoutAdapter(controller: controller, library: rig.train.library, locale: Locale(identifier: "en"),
                                    selected: selected) { true }
        }
        let actions = adapter().actions { selected = $0 }
        try #require(actions.add([MockTrain.curl.id, MockTrain.legPress.id]) == 2)
        let page = DirectionWorkout(data: adapter().data, actions: actions, initialSheet: .reorder)
            .environment(\.locale, Locale(identifier: "en"))
        try await HostedWindow.run(width: 393, height: 852, page) { window in
            let row = "direction.workout.exerciseList.row.0"
            try await tap(row, in: window)
            try await window.wait("list closed") { node(row, in: window) == nil }
            let data = adapter().data
            #expect(data.current?.id == data.exercises[0].id)
            #expect(data.current?.sets.filter(\.checked).count == 3)
            actions.showNeighbour(1, in: data)
            #expect(adapter().data.current?.id == data.exercises[1].id)
        }
    }

    private func walk(answer: PutAnswer, start: String, keeps: [Exercise], adds: [Exercise]) async throws {
        let now = MockData.today
        let previous = TrainSession(title: "Earlier workout", startedAt: now.addingTimeInterval(-90_000), endedAt: now.addingTimeInterval(-86_400),
                                    status: .completed, exercises: Self.choice.enumerated().map { index, exercise in
                                        SessionExercise(exerciseId: exercise.id, position: index, sets: (0..<3).map {
                                            SessionSet(setIndex: $0, reps: 5, weightKg: 60, completedAt: now.addingTimeInterval(-87_000),
                                                       updatedAt: now.addingTimeInterval(-87_000))
                                        })
                                    })
        let server = WorkoutServer(previous: previous, answer: answer, holds: keeps.count + adds.count)
        WorkoutServerProtocol.server.withLock { $0 = server }
        defer { WorkoutServerProtocol.server.withLock { $0 = nil } }
        let client = workoutClient()
        let rig = DirectionLiveHostedTests.Rig(api: MockPlatformAPI(train: client), extraFlags: [.trainEnabled: true], isolatedTrain: true)
        defer { rig.train.live?.stop() }
        try #require(await eventually { rig.auth.isSignedIn })
        await rig.screens.onboarding.check()

        try await rig.withWindow(DirectionLiveRoot().environment(\.locale, Locale(identifier: "en_US"))) { window in
            try await tap("direction.quick-add", in: window)
            try await tap("direction.quick.start", in: window)
            try await tap("direction.workout.\(start)", in: window)
            try await window.wait("the running workout") { node("direction.workout.more", in: window) != nil }
            let controller = try #require(rig.train.live)
            #expect(controller.exercises.map(\.exerciseId) == keeps.map(\.id), "the choice starts with its exercises")

            if keeps.isEmpty {
                try await tap("direction.workout.addExercise", in: window)
            } else {
                try await tap("direction.workout.more", in: window)
                try await tap("direction.workout.more.picker", in: window)
            }
            for exercise in adds {
                // The list is lazy: search brings the row up, as it does for a person.
                let row = "direction.workout.exercise.\(exercise.id.uuidString)"
                try await search(exercise.nameEn, in: window)
                try await tap(row, in: window)
            }
            try await window.wait("the button counts") {
                node("direction.workout.confirmExercises", in: window)?.label == "Add \(adds.count) exercises"
            }
            try await tap("direction.workout.confirmExercises", in: window)
            try await window.wait("Add exercise closes") { node("direction.workout.confirmExercises", in: window) == nil }

            let expected = (keeps + adds).map(\.id)
            @MainActor func check(_ moment: String) {
                let held = rig.train.live === controller ? controller.exercises : []
                let sets = held.map(\.sets.count)
                #expect(held.map(\.exerciseId) == expected, "\(moment)")
                #expect(sets == expected.map { _ in 3 }, "each has its sets, \(moment)")
            }
            check("after the button")
            await rig.train.sync.flush()
            await rig.train.sync.flush()
            check("after the platform answered")
            try await window.wait("the first exercise stays on screen, counted in the whole workout") {
                let labels = window.presentedNodes()?.map(\.label) ?? []
                return labels.contains { $0.contains((keeps.first ?? adds[0]).nameEn) }
                    && labels.contains { $0.contains("Exercise 1 of \(expected.count)") }
            }
            #expect(nodes(in: window).filter { $0.identifier == "direction.workout.checkSet" }.count == 3)
            let sent = try #require(server.lastPut, "the workout went up")
            #expect(sent.exercises.sorted { $0.position < $1.position }.map(\.exerciseId) == expected)
        }
    }

    // MARK: the screen

    private func nodes(in window: HostedWindow) -> [HostedWindow.Node] { window.presentedNodes() ?? window.nodes() }

    private func node(_ id: String, in window: HostedWindow) -> HostedWindow.Node? {
        nodes(in: window).first { $0.identifier == id }
    }

    private func tap(_ id: String, in window: HostedWindow) async throws {
        try await window.wait(id) { node(id, in: window)?.isEnabled == true }
        try #require(node(id, in: window)?.activate() == true)
    }

    private func search(_ text: String, in window: HostedWindow) async throws {
        func field(in view: UIView) -> UITextField? {
            if let field = view as? UITextField { return field }
            return view.subviews.lazy.compactMap { field(in: $0) }.first
        }
        try await window.wait("the search field") { window.presentedView.flatMap { field(in: $0) } != nil }
        let search = try #require(window.presentedView.flatMap { field(in: $0) })
        search.text = text
        search.sendActions(for: .editingChanged)
    }
}

/// The platform's Train routes (API.md): the library with an archived exercise, no plan, one earlier session, and the
/// running workout's `PUT`.
private final class WorkoutServer: @unchecked Sendable {
    private let lock = NSLock()
    private let previous: TrainSession
    private let answer: DirectionWorkoutOnlineAddTests.PutAnswer
    private let holds: Int
    private var conflicted = false
    private var puts: [TrainSession] = []

    init(previous: TrainSession, answer: DirectionWorkoutOnlineAddTests.PutAnswer, holds: Int) {
        self.previous = previous
        self.answer = answer
        self.holds = holds
    }

    var lastPut: TrainSession? { lock.withLock { puts.last } }

    func reply(_ method: String, _ path: String, _ body: Data) -> (Int, Data) {
        do {
            switch (method, path) {
            case ("GET", "/v1/exercises"):
                var archived = MockTrain.plank
                archived.archived = true
                return (200, try APIClient.jsonEncoder.encode(MockTrain.exercises.filter { $0.id != archived.id } + [archived]))
            case ("GET", "/v1/plans"):
                return (200, try APIClient.jsonEncoder.encode(PlansOverview(builtin: [], mine: [], active: nil)))
            case ("GET", "/v1/plans/today"):
                return (204, Data())
            case ("GET", "/v1/sessions"):
                return (200, try APIClient.jsonEncoder.encode([SessionSummary(previous)]))
            case ("GET", "/v1/sessions/\(previous.id.uuidString.lowercased())"):
                return (200, try APIClient.jsonEncoder.encode(previous))
            case ("PUT", _):
                return try put(try APIClient.jsonDecoder.decode(TrainSession.self, from: body), body)
            default:
                return (404, Data(#"{"error":"not found"}"#.utf8))
            }
        } catch {
            return (500, Data(#"{"error":"stub"}"#.utf8))
        }
    }

    private func put(_ session: TrainSession, _ body: Data) throws -> (Int, Data) {
        try lock.withLock {
            puts.append(session)
            switch answer {
            case .saved:
                return (200, body)
            case .refused:
                return (422, Data(#"{"error":"refused","request_id":"req-workout"}"#.utf8))
            case .conflict:
                guard !conflicted, session.exercises.count == holds else { return (200, body) }
                conflicted = true
                var older = session
                older.exercises = Array(session.exercises.sorted { $0.position < $1.position }.prefix(1))
                older.updatedAt = session.startedAt.addingTimeInterval(3_600)
                return (409, try APIClient.jsonEncoder.encode(older))
            }
        }
    }
}

private final class WorkoutServerProtocol: URLProtocol {
    static let server = OSAllocatedUnfairLock<WorkoutServer?>(initialState: nil)

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let body = request.httpBody ?? request.httpBodyStream.map(Self.read) ?? Data()
        let server = Self.server.withLock { $0 }
        guard let server, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        let (status, data) = server.reply(request.httpMethod ?? "GET", url.path, body)
        guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil) else { return }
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
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }
}
#endif
