import Foundation
import Observation
import Testing
@testable import Ryft

@MainActor
private final class OutdoorClientSpy: OutdoorActivityClient {
    typealias State = OutdoorActivityAttributes.ContentState
    var enabled = true
    var authorizationChanged: (@MainActor (Bool) -> Void)?
    var ids: [String] = []
    var scans = 0
    var starts: [(id: UUID, state: State, stale: Date)] = []
    var updates: [(state: State, stale: Date)] = []
    var ends: [String] = []
    var suspendUpdate = false
    var blocked: CheckedContinuation<Void, Never>?
    var returned = false

    var existing: [OutdoorActivityHandle] {
        scans += 1
        return ids.map(handle)
    }

    func observeAuthorization(_ changed: @escaping @MainActor (Bool) -> Void) async {
        authorizationChanged = changed
    }

    func request(id: UUID, state: State, staleDate: Date) throws -> OutdoorActivityHandle {
        starts.append((id, state, staleDate))
        ids.append(id.uuidString)
        return handle(id.uuidString)
    }

    private func handle(_ id: String) -> OutdoorActivityHandle {
        OutdoorActivityHandle(id: id, update: { [weak self] state, date in
            guard let self else { return }
            self.updates.append((state, date))
            if self.suspendUpdate {
                await withCheckedContinuation { self.blocked = $0 }
                self.returned = true
            }
        }, end: { [weak self] in
            // Leave IDs visible to model ActivityKit returning an activity during dismissal.
            self?.ends.append(id)
        })
    }
}

@MainActor
private final class OutdoorTestSource: ActivityRouteSource {
    private var receive: (@MainActor (ActivityLocationEvent) -> Void)?

    func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) { self.receive = receive }
    func stop() { receive = nil }
    func emit(_ event: ActivityLocationEvent) { receive?(event) }
}

@MainActor
@Observable
private final class OutdoorRecordingRig {
    let clock = TestClock(now: SyntheticTrack.t0)
    let client = OutdoorClientSpy()
    let source = OutdoorTestSource()
    let registry: OutdoorActivityRegistry
    let recorder: ActivityRouteRecorder
    var optedIn = false
    var current = true
    var available = false

    init() {
        registry = OutdoorActivityRegistry(client: client)
        recorder = ActivityRouteRecorder(source: source)
    }

    func open() -> OutdoorActivityCoordinator {
        let session = OutdoorActivityCoordinator(recorder: recorder, clock: clock, registry: registry, permitted: { [weak self] in
            self?.optedIn == true && self?.current == true
        }, availability: { [weak self] enabled in
            self?.available = enabled
            if !enabled { self?.optedIn = false }
        })
        recorder.onRecordingChange = { [weak session] date in session?.recordingChanged(at: date) }
        return session
    }
}

@MainActor
struct OutdoorActivityCoordinatorTests {
    @Test func returnIDRequiresAnActiveAndPermittedLiveActivity() throws {
        let rig = OutdoorRecordingRig()
        rig.optedIn = true
        let session = rig.open()
        #expect(session.activeReturnID == nil)
        rig.recorder.start(.yoga, gps: false, at: rig.clock.now())
        let id = try #require(rig.client.starts.first?.id)
        #expect(session.activeReturnID == id)
        rig.current = false
        #expect(session.activeReturnID == nil)
        rig.current = true
        session.end()
        #expect(session.activeReturnID == nil)
    }

    @Test func coldLaunchCleansOnceWithoutOpeningRecordingEvenIfPermissionIsOff() async throws {
        let client = OutdoorClientSpy()
        client.enabled = false
        client.ids = ["old", "older"]
        let registry = OutdoorActivityRegistry(client: client)
        registry.reconcileAtLaunch()
        client.ids.append("later")
        registry.reconcileAtLaunch()
        #expect(client.scans == 1)
        try #require(await eventually { client.ends.count == 2 })
        #expect(client.ends.sorted() == ["old", "older"])
        #expect(client.starts.isEmpty)
    }

    @Test func hostReconcilesLateOrphansWithoutDuplicatesOrEndingNewRecording() async throws {
        let rig = OutdoorRecordingRig()
        rig.client.ids = ["old"]
        rig.registry.reconcileAtLaunch()
        rig.client.ids.append("late")
        let session = rig.open()
        rig.optedIn = true
        rig.recorder.start(.yoga, gps: false, at: rig.clock.now())
        let id = try #require(rig.client.starts.first?.id.uuidString)
        // Another host opens before either cleanup task has had a chance to run.
        let another = OutdoorActivityCoordinator(recorder: rig.recorder, clock: rig.clock, registry: rig.registry,
                                                  permitted: { false }, availability: { _ in })
        another.end()
        try #require(await eventually { rig.client.ends.count == 2 })
        #expect(rig.client.ends.sorted() == ["late", "old"])
        session.end()
        session.end()
        try #require(await eventually { rig.client.ends.contains(id) })
        #expect(rig.client.ends.count == 3)
    }

    @Test func testAndDemoGraphsCannotReachSystemRegistry() {
        #expect(OutdoorActivityRegistry.live(in: .test()) == nil)
        #expect(OutdoorActivityRegistry.live(in: .test(demo: true)) == nil)
    }

    @Test func startRequiresOptInPermissionAndCurrentAccessAtTheTap() {
        for missing in ["optIn", "permission", "access"] {
            let rig = OutdoorRecordingRig()
            rig.client.enabled = missing != "permission"
            let session = rig.open()
            #expect(rig.available == rig.client.enabled)
            rig.optedIn = missing != "optIn"
            rig.current = missing != "access"
            rig.recorder.start(.yoga, gps: false, at: rig.clock.now())
            rig.optedIn = true
            rig.current = true
            rig.client.enabled = true
            rig.recorder.pause(at: rig.clock.now())
            rig.recorder.resume(at: rig.clock.now())
            #expect(rig.client.starts.isEmpty)
            session.end()
        }
    }

    @Test(arguments: [Sport.pilates, .running])
    func timerSurvivesSuspensionAndRestoresSystemClockOnResume(sport: Sport) async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        rig.optedIn = true
        let start = rig.clock.now()
        #expect(rig.client.starts.isEmpty)
        rig.recorder.start(sport, gps: false, at: start)
        let initial = try #require(rig.client.starts.first)
        #expect(initial.state.runningSince == start && initial.state.elapsedSeconds == 0)
        #expect(initial.state.distanceMetres == nil && !initial.state.gpsWeak)
        #expect(initial.stale == start.addingTimeInterval(28_800))
        rig.clock.advance(by: .seconds(180))
        let anchor = try #require(initial.state.timerStart(stale: rig.clock.now() >= initial.stale))
        #expect(rig.clock.now().timeIntervalSince(anchor) == 180)
        #expect(rig.client.updates.isEmpty && rig.clock.pendingSleeps == 0)
        rig.clock.advance(by: .milliseconds(500))
        rig.recorder.pause(at: rig.clock.now())
        try #require(await eventually { rig.client.updates.last?.state.paused == true })
        let frozen = try #require(rig.client.updates.last?.state)
        #expect(frozen.elapsedSeconds == 180 && frozen.runningSince == nil)
        #expect(rig.client.updates.last?.stale == rig.clock.now().addingTimeInterval(28_800))
        rig.clock.advance(by: .seconds(12))
        rig.recorder.resume(at: rig.clock.now())
        try #require(await eventually { rig.client.updates.last?.state.paused == false })
        let resumed = try #require(rig.client.updates.last?.state)
        #expect(resumed.elapsedSeconds == 180 && resumed.runningSince == start.addingTimeInterval(192))
        #expect(rig.client.updates.last?.stale == rig.clock.now().addingTimeInterval(28_800))
        #expect(rig.client.updates.count == 2 && rig.clock.pendingSleeps == 0)
        rig.recorder.finish(at: rig.clock.now())
        try #require(await eventually { rig.client.ends == [initial.id.uuidString] })
        session.end()
        #expect(rig.client.starts.count == 1)
    }

    @Test(arguments: [false, true])
    func prolongedPauseKeepsFrozenContentUntilResume(gps: Bool) async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        defer { session.end() }
        rig.optedIn = true
        rig.recorder.start(.running, gps: gps, at: rig.clock.now())
        rig.clock.advance(by: .seconds(5))
        let pausedAt = rig.clock.now()
        rig.recorder.pause(at: pausedAt)
        try #require(await eventually { rig.client.updates.last?.state.paused == true && rig.clock.pendingSleeps == 0 })
        let frozen = try #require(rig.client.updates.last)
        #expect(frozen.stale == pausedAt.addingTimeInterval(28_800))
        rig.clock.advance(by: .seconds(600))
        #expect(rig.clock.now() < frozen.stale)
        #expect(frozen.state.runningSince == nil && frozen.state.elapsedSeconds == 5)
        #expect(OutdoorActivityClock(state: frozen.state, stale: rig.clock.now() >= frozen.stale) == .paused(5))
        #expect(rig.client.updates.count == 1 && rig.client.ends.isEmpty)

        let resumedAt = rig.clock.now()
        rig.recorder.resume(at: resumedAt)
        try #require(await eventually { rig.client.updates.last?.state.paused == false })
        let resumed = try #require(rig.client.updates.last)
        #expect(resumed.state.elapsedSeconds == 5 && resumed.state.runningSince == resumedAt)
        #expect(resumed.stale == resumedAt.addingTimeInterval(gps ? 90 : 28_800))
    }

    @Test(arguments: [false, true])
    func lossOfPreciseAccessEndsLiveActivityButRetainsTheTimer(_ reduced: Bool) async throws {
        let rig = OutdoorRecordingRig()
        rig.optedIn = true
        let session = rig.open()
        defer { session.end() }
        rig.recorder.start(.walking, gps: true, at: rig.clock.now())
        try #require(session.activeReturnID != nil)
        for fix in SyntheticTrack.fixes([.init(seconds: 40, speed: 1.6)]) {
            rig.clock.set(fix.timestamp)
            rig.source.emit(.fix(fix, receivedAt: fix.timestamp))
        }
        let metres = try #require(rig.recorder.snapshot(at: rig.clock.now())).distanceM
        try #require(metres > 0)
        rig.source.emit(reduced ? .reducedAccuracy : .denied)
        try #require(await eventually { rig.client.ends.count == 1 })
        #expect(session.activeReturnID == nil)
        #expect(rig.recorder.locationState == (reduced ? .reducedAccuracy : .denied))
        rig.clock.advance(by: .seconds(20))
        let result = try #require(rig.recorder.snapshot(at: rig.clock.now()))
        #expect(result.movingSec == 60 && result.distanceM == metres && result.partialGPS)
        #expect(result.averagePace == nil && result.averageSpeed == nil)
        rig.recorder.pause(at: rig.clock.now())
        rig.recorder.resume(at: rig.clock.now())
        #expect(rig.client.starts.count == 1 && session.activeReturnID == nil)
    }

    @Test(arguments: [Sport.gravel, .trailRunning])
    func stopWithoutAnotherLocationClearsLiveRateImmediately(_ sport: Sport) async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        defer { session.end() }
        rig.optedIn = true
        rig.recorder.start(sport, gps: true, at: rig.clock.now())
        let fixes = SyntheticTrack.fixes([.init(seconds: 30, speed: sport.family == .cycle ? 8 : 3)])
        for (index, fix) in fixes.enumerated() {
            if index > 0 { rig.clock.advance(by: .seconds(1)) }
            rig.source.emit(.fix(fix, receivedAt: fix.timestamp))
        }
        try #require(await eventually {
            guard let state = rig.client.updates.last?.state else { return false }
            return sport.family == .cycle ? state.speedKmh != nil : state.secondsPerKilometre != nil
        })
        let before = try #require(rig.recorder.snapshot(at: rig.clock.now()))
        let points = rig.recorder.route
        rig.clock.advance(by: .seconds(1))
        rig.source.emit(.stationary(rig.clock.now()))
        try #require(await eventually {
            guard let state = rig.client.updates.last?.state else { return false }
            return state.speedKmh == nil && state.secondsPerKilometre == nil && !state.paused && state.runningSince != nil
        })
        let held = try #require(rig.recorder.snapshot(at: rig.clock.now()))
        #expect(held.movingSec == before.movingSec + 1 && held.distanceM == before.distanceM)
        #expect(rig.recorder.route == points && held.averageSpeed != nil && !held.partialGPS)
        rig.clock.advance(by: .seconds(11))
        let silent = try #require(rig.recorder.snapshot(at: rig.clock.now()))
        #expect(silent.partialGPS && silent.averageSpeed == nil)
    }

    @Test func gpsThrottlesMetricsButPublishesSignalLossInterruptionAndResume() async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        defer { session.end() }
        rig.optedIn = true
        rig.recorder.start(.running, gps: true, at: rig.clock.now())
        #expect(rig.client.starts.first?.stale == rig.clock.now().addingTimeInterval(90))
        #expect(rig.client.starts.first?.state.gpsWeak == true)
        #expect(rig.client.starts.first?.state.distanceMetres == nil)
        let fixes = SyntheticTrack.fixes([.init(seconds: 19, speed: 3)])
        for (index, fix) in fixes.enumerated() {
            if index > 0 { rig.clock.advance(by: .seconds(1)) }
            rig.source.emit(.fix(fix, receivedAt: fix.timestamp))
            if index == 0 { try #require(await eventually { rig.client.updates.count == 1 }) }
            if index == 10 { try #require(await eventually { rig.client.updates.count == 2 }) }
        }
        let measured = try #require(rig.client.updates.last?.state)
        #expect(!measured.gpsWeak && (measured.distanceMetres ?? 0) > 0)
        #expect(rig.client.updates.count == 2)
        rig.clock.advance(by: .seconds(11))
        try #require(await eventually { rig.client.updates.last?.state.gpsWeak == true })
        #expect(rig.client.updates.last?.state.secondsPerKilometre == nil)
        rig.source.emit(.interrupted(rig.clock.now()))
        try #require(await eventually { rig.client.updates.last?.state.paused == true })
        #expect(rig.client.updates.last?.state.runningSince == nil)
        rig.recorder.resume(at: rig.clock.now())
        try #require(await eventually { rig.client.updates.last?.state.paused == false })
        #expect(rig.client.updates.last?.stale == rig.clock.now().addingTimeInterval(90))
        #expect(rig.client.starts.count == 1)
    }

    @Test func ratesUseSportUnitsAndAutomaticPauseFreezesClock() throws {
        let fixes = SyntheticTrack.fixes([.init(seconds: 30, speed: 3), .init(seconds: 2, speed: 0, stationary: true)])
        var pipeline = TrackPipeline(configuration: .gps(.run, barometer: false))
        pipeline.start(at: SyntheticTrack.t0)
        _ = SyntheticTrack.run(&pipeline, Array(fixes.prefix(31)))
        let running = pipeline.snapshot(at: fixes[30].timestamp)
        let run = OutdoorActivityCoordinator.content(running, sport: .running, location: .active)
        let ride = OutdoorActivityCoordinator.content(running, sport: .cycling, location: .active)
        let pace = try #require(running.currentPace)
        let speed = try #require(running.currentSpeed)
        #expect(run.secondsPerKilometre == Int((pace / 5).rounded() * 5) && run.speedKmh == nil)
        #expect(ride.speedKmh == (speed * 36).rounded() / 10 && ride.secondsPerKilometre == nil)
        _ = SyntheticTrack.run(&pipeline, Array(fixes.suffix(2)))
        let pending = pipeline.snapshot(at: fixes[32].timestamp)
        try #require(pending.state == .recording && pending.movingAnchor == nil)
        let held = OutdoorActivityCoordinator.content(pending, sport: .running, location: .active)
        #expect(!held.paused && held.runningSince == nil && held.elapsedSeconds == 31)
        let now = SyntheticTrack.t0.addingTimeInterval(36)
        _ = pipeline.advance(to: now)
        let paused = pipeline.snapshot(at: now)
        try #require(paused.state == .autoPaused)
        let frozen = OutdoorActivityCoordinator.content(paused, sport: .running, location: .active)
        #expect(frozen.paused && frozen.runningSince == nil && frozen.secondsPerKilometre == nil)
        #expect(frozen.elapsedSeconds == held.elapsedSeconds)
        let later = pipeline.snapshot(at: now.addingTimeInterval(600))
        let stillPaused = OutdoorActivityCoordinator.content(later, sport: .running, location: .active)
        #expect(stillPaused.paused && stillPaused.runningSince == nil && stillPaused.elapsedSeconds == frozen.elapsedSeconds)
    }

    @Test func pendingPauseReleasesTheClockWhenGPSWeakens() throws {
        let fixes = SyntheticTrack.fixes([.init(seconds: 60, speed: 3), .init(seconds: 7, speed: 0)])
        var pipeline = TrackPipeline(configuration: .gps(.run, barometer: false))
        pipeline.start(at: SyntheticTrack.t0)
        _ = SyntheticTrack.run(&pipeline, fixes)
        let last = try #require(fixes.last)
        let pending = pipeline.snapshot(at: last.timestamp)
        try #require(pending.state == .recording && pending.movingAnchor == nil)
        let held = OutdoorActivityCoordinator.content(pending, sport: .running, location: .active)
        #expect(!held.paused && held.runningSince == nil)

        let now = last.timestamp.addingTimeInterval(11)
        let running = OutdoorActivityCoordinator.content(pipeline.snapshot(at: now), sport: .running, location: .active)
        #expect(running.gpsWeak && !running.paused && running.elapsedSeconds > held.elapsedSeconds)
        #expect(running.timerStart(stale: false) == SyntheticTrack.t0)
    }

    @Test func permissionRevocationEndsWithoutAnotherFixOrAutomaticRestart() async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        try #require(await eventually { rig.client.authorizationChanged != nil })
        rig.optedIn = true
        rig.recorder.start(.walking, gps: true, at: rig.clock.now())
        rig.client.enabled = false
        rig.client.authorizationChanged?(false)
        #expect(!rig.optedIn && !rig.available)
        try #require(await eventually { rig.client.ends.count == 1 })
        rig.client.enabled = true
        rig.client.authorizationChanged?(true)
        rig.recorder.pause(at: rig.clock.now())
        #expect(rig.client.starts.count == 1 && rig.client.updates.isEmpty)
        session.end()
    }

    @Test(arguments: [false, true])
    func withdrawalEndsSilentTimerAndPreventsQueuedPublication(queuePause: Bool) async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        rig.optedIn = true
        rig.recorder.start(.yoga, gps: false, at: rig.clock.now())
        if queuePause { rig.recorder.pause(at: rig.clock.now()) }
        rig.current = false
        try #require(await eventually { rig.client.ends.count == 1 })
        #expect(rig.client.updates.isEmpty)
        session.end()
    }

    @Test func disableEndsImmediatelyWithSuspendedWriteAndDropsQueuedResume() async throws {
        let rig = OutdoorRecordingRig()
        let session = rig.open()
        rig.optedIn = true
        rig.client.suspendUpdate = true
        rig.recorder.start(.yoga, gps: false, at: rig.clock.now())
        rig.recorder.pause(at: rig.clock.now())
        try #require(await eventually { rig.client.blocked != nil })
        let blocked = try #require(rig.client.blocked)
        rig.recorder.resume(at: rig.clock.now())
        rig.optedIn = false
        session.disable()
        session.end()
        #expect(await eventually { rig.client.ends.count == 1 })
        blocked.resume()
        try #require(await eventually { rig.client.returned })
        #expect(rig.client.updates.count == 1 && rig.client.ends.count == 1)
    }
}
