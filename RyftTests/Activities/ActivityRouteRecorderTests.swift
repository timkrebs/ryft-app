import CoreLocation
import Foundation
import Synchronization
import Testing
@testable import Ryft

@MainActor
private final class FakeActivityRouteSource: ActivityRouteSource {
    private(set) var callbacks: [@MainActor (ActivityLocationEvent) -> Void] = []
    private(set) var stops = 0
    var background: ActivityLocationBackground?

    func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) {
        callbacks.append(receive)
        receive(.requesting)
        background?.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
    }

    // Intentionally keep every callback to simulate queued deliveries after cancellation.
    func stop() {
        stops += 1
        background?.stop()
    }

    func emit(_ fix: LocationFix, received: Date? = nil) {
        callbacks.last?(.fix(fix, receivedAt: received ?? fix.timestamp))
    }
}

@MainActor
struct ActivityRouteRecorderTests {
    private let start = SyntheticTrack.t0

    private func time(_ seconds: Double) -> Date { start.addingTimeInterval(seconds) }

    @Test(arguments: [true, false])
    func storageKeepsStartZoneAndClosedPausesAcrossRecovery(gps: Bool) throws {
        let clock = TestClock()
        let store = ActivityStore(store: TrainStore(inMemory: true), clock: clock, account: { "owner" })
        let t = clock.now().addingTimeInterval(-240)
        func at(_ seconds: Double) -> Date { t.addingTimeInterval(seconds) }
        let zone = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let recorder = ActivityRouteRecorder(source: FakeActivityRouteSource())
        recorder.start(.walking, gps: gps, at: t, timezone: zone)
        recorder.pause(at: at(10.25))
        recorder.resume(at: at(15.75))
        let first = try #require(recorder.checkpoint(id: UUID(), grant: "grant", at: at(40)))
        try #require(store.checkpointRecording(first, owner: "owner", replacing: nil))
        #expect(store.snapshot(id: first.id)?.timezone == zone.identifier)
        let saved = try #require(store.interruptedRecording(owner: "owner", grant: "grant"))
        let restored = ActivityRouteRecorder(source: FakeActivityRouteSource())
        try #require(restored.restore(saved))
        restored.resume(at: at(60))
        restored.pause(at: at(100))
        restored.finish(at: at(110))
        let frozen = try #require(restored.snapshot(at: at(110)))
        func save(_ snapshot: TrackSnapshot) -> LocalActivitySnapshot? {
            // No fix. The presentation layer passes false for measured distance.
            store.saveRecording(id: first.id, owner: "owner", sport: .walking, startedAt: t, endedAt: at(110),
                                snapshot: snapshot, gps: false, replacing: saved)
        }
        let row = try #require(save(frozen))
        #expect(row.timezone == zone.identifier && row.inputRaw == (gps ? "gps" : "timer"))
        #expect(row.distanceM == nil && row.createdAt == clock.now() && row.updatedAt == row.createdAt)
        #expect(row.movingSec == 74.5 && row.localOnly && row.serverRevision == nil)
        #expect(row.pauses == [DateInterval(start: at(10.25), end: at(15.75)), DateInterval(start: at(40), end: at(60)),
                               DateInterval(start: at(100), end: at(110))])
        #expect(save(frozen) == row)
        var changed = frozen
        changed.timezone = "Europe/Berlin"
        #expect(save(changed) == nil)
        changed = frozen
        changed.pauses?[0] = PauseInterval(kind: .manual, start: at(11), end: at(16.5))
        #expect(save(changed) == nil)
        #expect(store.snapshot(id: row.id) == row)
    }

    @Test func preUpgradeCheckpointDoesNotInheritTodaysTimezoneOrInventAnInterruption() throws {
        let recorder = ActivityRouteRecorder(source: FakeActivityRouteSource())
        recorder.start(.yoga, gps: false, at: start)
        var old = try #require(recorder.checkpoint(id: UUID(), grant: "g", at: time(55)))
        old.timezone = nil
        let data = try JSONEncoder().encode(old)
        let recovered = try JSONDecoder().decode(RecordingCheckpoint.self, from: data)
        let restored = ActivityRouteRecorder(source: FakeActivityRouteSource())
        try #require(restored.restore(recovered))
        restored.finish(at: recovered.time)
        let result = try #require(restored.snapshot(at: recovered.time))
        #expect(result.timezone == nil && result.movingSec == 55)
        let store = ActivityStore(store: TrainStore(inMemory: true), clock: TestClock(now: time(80)), account: { "owner" })
        try #require(store.checkpointRecording(recovered, owner: "owner", replacing: nil))
        let row = try #require(store.saveRecording(id: old.id, owner: "owner", sport: .yoga, startedAt: start, endedAt: recovered.time,
                                                   snapshot: result, gps: false, replacing: recovered))
        #expect(row.timezone == nil && row.pauses == [] && row.localOnly)
    }

    @Test func changesReportSettledControlStatesSynchronously() {
        let recorder = ActivityRouteRecorder(source: FakeActivityRouteSource())
        var times: [Date] = []
        var states: [TrackPipeline.State?] = []
        recorder.onRecordingChange = { [weak recorder] date in
            times.append(date)
            states.append(recorder?.snapshot(at: date)?.state)
        }
        recorder.reset()
        recorder.start(.pilates, gps: false, at: start)
        recorder.start(.cycling, gps: true, at: time(1))
        recorder.pause(at: time(10))
        recorder.pause(at: time(11))
        recorder.resume(at: time(20))
        recorder.resume(at: time(21))
        recorder.finish(at: time(30))
        recorder.finish(at: time(40))
        #expect(times == [start, time(10), time(20), time(30)])
        #expect(states == [.recording, .paused, .recording, .finished])
        recorder.reset()
        recorder.reset()
        #expect(times == [start, time(10), time(20), time(30), time(30)])
        #expect(states == [.recording, .paused, .recording, .finished, nil])
    }

    @Test(arguments: [true, false])
    func gpsRollbackKeepsTheTimerAndPartialDistanceWithoutReacquiring(_ active: Bool) throws {
        let source = FakeActivityRouteSource()
        var granted = true
        let recorder = ActivityRouteRecorder(source: source) { _ in granted }
        let fixes = SyntheticTrack.fixes([.init(seconds: 40, speed: 3)])
        recorder.start(.running, gps: true, at: start)
        for fix in fixes.prefix(15) { source.emit(fix) }
        let measured = try #require(recorder.snapshot(at: time(15))).distanceM
        #expect(measured > 0)
        granted = false
        if active { recorder.revokeGPS(at: time(15)) }
        recorder.pause(at: time(16))
        recorder.resume(at: time(20))
        #expect(!recorder.paused && recorder.locationState == .unavailable)
        granted = true
        recorder.pause(at: time(22))
        recorder.resume(at: time(24))
        source.emit(fixes[26])
        recorder.finish(at: time(30))
        let result = try #require(recorder.snapshot(at: time(30)))
        #expect(result.distanceM == measured && result.partialGPS && result.movingSec == 24)
        #expect(source.stops == 1 && source.callbacks.count == 1)
        recorder.reset()
        recorder.start(.running, gps: true, at: time(31))
        #expect(source.callbacks.count == 2)
    }

    @Test func gpsChangesIgnoreDuplicatesRejectedFixesAndCancelledSources() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        var states: [ActivityRouteRecorder.LocationState] = []
        var times: [Date] = []
        recorder.onRecordingChange = { [weak recorder] date in
            guard let recorder else { return }
            states.append(recorder.locationState)
            times.append(date)
        }
        recorder.start(.running, gps: true, at: start)
        let first = try #require(source.callbacks.first)
        first(.requesting)
        first(.searching)
        first(.searching)
        source.emit(SyntheticTrack.fixes([], accuracy: 80)[0])
        let fixes = SyntheticTrack.fixes([.init(seconds: 20, speed: 3)])
        source.emit(fixes[1], received: time(2))
        source.emit(fixes[1], received: time(3))
        #expect(states == [.requesting, .searching, .active])
        #expect(times.last == time(2))
        first(.interrupted(time(5)))
        #expect(states == [.requesting, .searching, .active, .interrupted])
        #expect(times.last == time(5) && recorder.paused)
        recorder.resume(at: time(10))
        first(.fix(fixes[11], receivedAt: time(12)))
        first(.denied)
        source.emit(fixes[8], received: time(13))
        source.emit(fixes[12], received: time(13))
        let second = try #require(source.callbacks.last)
        second(.denied)
        second(.searching)
        second(.interrupted(time(16)))
        #expect(states == [.requesting, .searching, .active, .interrupted, .requesting, .active, .denied])
        #expect(!recorder.paused && source.stops == 2)
    }

    @Test func synchronousLocationFailurePublishesOneStart() {
        let recorder = ActivityRouteRecorder(source: ActivityCoreLocationSource(usageDescription: { nil }))
        var states: [ActivityRouteRecorder.LocationState] = []
        recorder.onRecordingChange = { [weak recorder] _ in
            if let recorder { states.append(recorder.locationState) }
        }
        recorder.start(.running, gps: true, at: start)
        #expect(states == [.unavailable])
    }

    @Test func resetNotifiesAfterClearingPrivateStateAndRejectsLateOwnerEvents() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        var changes: [Date] = []
        var cleared = false
        let notify: (Date) -> Void = { [weak recorder] date in
            guard let recorder else { return }
            changes.append(date)
            cleared = recorder.route.isEmpty && recorder.sport == nil && recorder.startedAt == nil
                && recorder.snapshot(at: date) == nil && recorder.locationState == .off
        }
        recorder.onRecordingChange = notify
        recorder.start(.walking, gps: true, at: start)
        let old = try #require(source.callbacks.first)
        let fix = SyntheticTrack.fixes([])[0]
        source.emit(fix, received: time(1))
        try #require(!recorder.route.isEmpty)
        #expect(changes == [start, time(1)])
        let before = Date.now
        recorder.reset()
        let ended = try #require(changes.last)
        #expect(ended >= before && ended <= Date.now && cleared)
        old(.fix(fix, receivedAt: time(2)))
        old(.interrupted(time(3)))
        #expect(changes.count == 3 && cleared)
        recorder.start(.pilates, gps: false, at: time(4))
        old(.denied)
        #expect(changes.count == 4 && recorder.locationState == .off)
    }

    @Test(arguments: [Sport.pilates, .indoorRunning, .running, .cycling])
    func timersNeverStartLocation(_ sport: Sport) throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        #expect(recorder.snapshot(at: start) == nil)
        recorder.start(sport, gps: !sport.hasGPS, at: start)
        recorder.start(.cycling, gps: true, at: time(1))
        #expect(recorder.sport == sport && recorder.startedAt == start)
        recorder.pause(at: time(15))
        recorder.pause(at: time(20))
        recorder.resume(at: time(30))
        recorder.resume(at: time(31))
        recorder.finish(at: time(60))
        let result = try #require(recorder.snapshot(at: time(200)))
        #expect(result.movingSec == 45 && result.elapsedSec == 60)
        #expect(result.gps == .off && result.distanceM == 0 && result.state == .finished)
        #expect(source.callbacks.isEmpty && recorder.route.isEmpty && recorder.locationState == .off)
    }

    @Test(arguments: [nil, "", "  \n"] as [String?])
    func absentPurposeFailsBeforeCreatingTheManager(_ purpose: String?) {
        let source = ActivityCoreLocationSource(usageDescription: { purpose })
        let recorder = ActivityRouteRecorder(source: source)
        recorder.start(.running, gps: true, at: start)
        #expect(recorder.locationState == .unavailable)
        #expect(recorder.snapshot(at: time(5))?.movingSec == 5)
    }

    @Test func evenAShortGapAcrossMidnightDoesNotOfferResume() throws {
        let recorder = ActivityRouteRecorder(source: FakeActivityRouteSource())
        let midnight = Calendar.current.startOfDay(for: start)
        recorder.start(.yoga, gps: false, at: midnight.addingTimeInterval(-300))
        let saved = try #require(recorder.checkpoint(id: UUID(), grant: "grant", at: midnight.addingTimeInterval(-30)))
        #expect(saved.canResume(at: midnight.addingTimeInterval(-1)))
        #expect(!saved.canResume(at: midnight))
        #expect(!saved.canResume(at: midnight.addingTimeInterval(30)))
    }

    @Test func restoredGPSStartsPausedWithoutCoordinatesAndNeverBridgesTheGap() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        recorder.start(.cycling, gps: true, at: start)
        let fixes = SyntheticTrack.fixes([.init(seconds: 140, speed: 8)])
        for fix in fixes where fix.timestamp <= time(40) { source.emit(fix) }
        let saved = try #require(recorder.checkpoint(id: UUID(), grant: "grant", at: time(40)))
        try #require(saved.pipeline.distanceM > 0 && !recorder.route.isEmpty)
        let data = try JSONEncoder().encode(saved)
        let text = try #require(String(data: data, encoding: .utf8)).lowercased()
        for key in ["latitude", "longitude", "coordinate", "anchorpoint", "lastposition", "kalman"] {
            #expect(!text.contains(key))
        }
        let reopened = try JSONDecoder().decode(RecordingCheckpoint.self, from: data)
        let next = FakeActivityRouteSource()
        let restored = ActivityRouteRecorder(source: next)
        try #require(restored.restore(reopened))
        #expect(restored.paused && next.callbacks.isEmpty && restored.route.isEmpty)
        #expect(restored.snapshot(at: time(120))?.movingSec == 40)
        restored.resume(at: time(120))
        #expect(next.callbacks.count == 1)
        next.emit(fixes[120])
        #expect(restored.snapshot(at: time(120))?.distanceM == saved.pipeline.distanceM)
        for fix in fixes where fix.timestamp > time(120) { next.emit(fix) }
        let result = try #require(restored.snapshot(at: time(140)))
        #expect(result.movingSec == 60 && result.elapsedSec == 140)
        #expect(result.distanceM > saved.pipeline.distanceM && result.distanceM < saved.pipeline.distanceM + 200)
    }

    @Test(arguments: [Sport.walking, .running, .trailRunning, .hiking, .cycling, .mountainBiking, .gravel])
    func plausibleMovementAcrossMissingSamplesIsNotDistance(_ sport: Sport) throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        let speed = sport.family == .cycle ? 8.0 : (sport == .walking || sport == .hiking ? 1.5 : 3.0)
        recorder.start(sport, gps: true, at: start)
        let fixes = SyntheticTrack.fixes([.init(seconds: 85, speed: speed)])
        for fix in fixes where fix.timestamp <= time(25) { source.emit(fix) }
        let first = try #require(recorder.snapshot(at: time(25)))
        #expect(!first.partialGPS && first.distanceM > 0)
        let lost = try #require(recorder.snapshot(at: time(50)))
        #expect(lost.partialGPS && lost.averagePace == nil)
        for fix in fixes where fix.timestamp >= time(55) {
            source.emit(fix)
            if fix.timestamp == time(55) {
                let acquired = try #require(recorder.snapshot(at: time(55)))
                #expect(acquired.distanceM == first.distanceM && acquired.currentPace == nil)
            }
        }
        recorder.finish(at: time(85))
        let result = try #require(recorder.snapshot(at: time(100)))
        #expect(result.movingSec == 85 && result.partialGPS && recorder.route.count == 2)
        #expect(result.averagePace == nil && result.averageSpeed == nil)
        #expect(result.distanceM > first.distanceM && result.distanceM < speed * 65)
        #expect(OutdoorActivityCoordinator.content(result, sport: sport, location: .off).distanceMetres == nil)
    }

    @Test(arguments: [Sport.walking, .running, .trailRunning, .hiking, .cycling, .mountainBiking, .gravel])
    func liveStopClearsRateUntilFreshMovementWithoutPausing(_ sport: Sport) throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        let riding = sport.family == .cycle
        let speed = riding ? 8.0 : (sport == .hiking || sport == .walking ? 1.5 : 3.0)
        let fixes = SyntheticTrack.fixes([.init(seconds: 40, speed: speed), .init(seconds: 4, speed: 0, stationary: true),
                                         .init(seconds: 40, speed: speed * 0.8)])
        recorder.start(sport, gps: true, at: start)
        for fix in fixes.prefix(41) { source.emit(fix) }
        let moving = try #require(recorder.snapshot(at: time(40)))
        try #require(moving.currentSpeed != nil && moving.currentPace != nil)
        for fix in fixes[41...44] { source.emit(fix) }
        let stopped = try #require(recorder.snapshot(at: time(44)))
        #expect(stopped.currentSpeed == nil && stopped.currentPace == nil)
        #expect(stopped.distanceM == moving.distanceM && stopped.movingSec == 44 && !recorder.paused)
        #expect(stopped.averageSpeed != nil && !stopped.partialGPS)
        for fix in fixes[45...50] { source.emit(fix) }
        let restarting = try #require(recorder.snapshot(at: time(50)))
        #expect(restarting.currentSpeed == nil && restarting.currentPace == nil)
        for fix in fixes[51...] { source.emit(fix) }
        let resumed = try #require(recorder.snapshot(at: time(84)))
        let speedAfterStop = try #require(resumed.currentSpeed)
        #expect(abs(speedAfterStop - speed * 0.8) < 0.15)
        let banner = OutdoorActivityCoordinator.content(resumed, sport: sport, location: .active)
        #expect((banner.speedKmh != nil) == riding && (banner.secondsPerKilometre != nil) != riding)
        recorder.finish(at: time(84))
        let result = try #require(recorder.snapshot(at: time(84)))
        #expect(result.movingSec == 84 && result.elapsedSec == 84 && recorder.route.count == 1)
        #expect(result.averageSpeed == resumed.averageSpeed && !result.partialGPS && result.ascentM == nil)
    }

    @Test func lateFirstFixAndMissingTailSurviveFinishButNotReset() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        let fixes = SyntheticTrack.fixes([.init(seconds: 60, speed: 3)])
        for missing in [0, 15, 45] {
            recorder.start(.running, gps: true, at: start)
            for fix in fixes {
                if missing == 15, fix.timestamp < time(15) { continue }
                if missing == 45, fix.timestamp > time(45) { continue }
                source.emit(fix)
            }
            recorder.finish(at: time(60))
            let result = try #require(recorder.snapshot(at: time(600)))
            #expect(result.partialGPS == (missing != 0))
            #expect((result.averagePace == nil) == (missing != 0))
            recorder.reset()
        }
    }

    @Test func roadRideUsesOnlyAcceptedFilteredPointsAndSplitsGaps() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        recorder.start(.cycling, gps: true, at: start)
        #expect(recorder.locationState == .requesting)
        source.callbacks[0](.searching)
        let fixes = SyntheticTrack.fixes([.init(seconds: 40, speed: 8)])
        source.emit(fixes[0], received: time(11))
        source.emit(fixes[1], received: start)
        source.emit(SyntheticTrack.fixes([], accuracy: 80)[0])
        #expect(recorder.locationState == .searching && recorder.route.isEmpty)
        var reference = TrackPipeline(configuration: .liveGPS(Sport.cycling.trackProfile))
        reference.start(at: start)
        var filtered: [Coordinate] = []
        for fix in fixes where fix.timestamp <= time(15) || fix.timestamp >= time(30) {
            for event in reference.ingest(fix, receivedAt: fix.timestamp) {
                if case .route(let point) = event { filtered.append(point.coordinate) }
            }
            source.emit(fix)
            source.emit(fix)
        }
        let snapshot = try #require(recorder.snapshot(at: time(40)))
        #expect(recorder.sport == .cycling && recorder.locationState == .active)
        #expect(snapshot.distanceM > 0 && snapshot.distanceM == reference.snapshot(at: time(40)).distanceM)
        #expect(recorder.route.count == 2)
        #expect(recorder.route.flatMap { $0 } == filtered)
    }

    @Test(arguments: [false, true])
    func interruptionAndPauseRequireExplicitResumeAndRejectLateFixes(_ background: Bool) throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        let fixes = SyntheticTrack.fixes([.init(seconds: 30, speed: 3)])
        recorder.start(.running, gps: true, at: start)
        let first = try #require(source.callbacks.first)
        for fix in fixes.prefix(12) { source.emit(fix) }
        if background {
            first(.interrupted(time(12)))
            #expect(recorder.locationState == .interrupted)
        } else {
            recorder.pause(at: time(12))
        }
        #expect(recorder.paused && source.stops == 1)
        let paused = try #require(recorder.snapshot(at: time(22)))
        #expect(paused.movingSec == 12 && paused.state == .paused)
        recorder.resume(at: time(22))
        first(.denied)
        first(.fix(fixes[23], receivedAt: time(23)))
        source.emit(fixes[21], received: time(23))
        #expect(recorder.route.count == 1 && recorder.locationState == .requesting)
        source.emit(fixes[24])
        #expect(recorder.route.count == 2 && recorder.route.last?.count == 1)
        #expect(recorder.snapshot(at: time(24))?.distanceM == paused.distanceM)
        recorder.finish(at: time(25))
        let final = try #require(recorder.snapshot(at: time(25)))
        let route = recorder.route
        #expect(final.movingSec == 15 && source.stops == 2)
        source.emit(fixes[26])
        recorder.finish(at: time(30))
        recorder.resume(at: time(40))
        #expect(recorder.snapshot(at: time(100)) == final && recorder.route == route)
    }

    @Test func finishDuringAuthorizationDiscardsPendingDeliveries() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        recorder.start(.cycling, gps: true, at: start)
        let first = try #require(source.callbacks.first)
        recorder.pause(at: time(10))
        recorder.finish(at: time(18))
        first(.searching)
        source.emit(SyntheticTrack.fixes([], start: time(20))[0])
        let result = try #require(recorder.snapshot(at: time(100)))
        #expect(result.state == .finished && result.movingSec == 10 && result.elapsedSec == 18)
        #expect(recorder.locationState == .off && recorder.route.isEmpty && source.stops == 1)
    }

    @Test func revokedAccessStopsGPSAndResetInvalidatesPriorOwner() throws {
        let source = FakeActivityRouteSource()
        let recorder = ActivityRouteRecorder(source: source)
        let fixes = SyntheticTrack.fixes([.init(seconds: 4, speed: 2)])
        recorder.start(.walking, gps: true, at: start)
        let old = try #require(source.callbacks.first)
        source.emit(fixes[0])
        old(.denied)
        source.emit(fixes[1])
        #expect(recorder.locationState == .denied && source.stops == 1)
        #expect(recorder.route.first?.count == 1 && recorder.snapshot(at: time(2))?.movingSec == 2)
        recorder.reset()
        #expect(recorder.route.isEmpty && recorder.snapshot(at: time(2)) == nil)
        #expect(recorder.startedAt == nil && recorder.sport == nil && !recorder.paused)
        recorder.start(.cycling, gps: true, at: time(2))
        old(.fix(fixes[3], receivedAt: time(3)))
        old(.interrupted(time(3)))
        #expect(!recorder.paused && recorder.route.isEmpty && recorder.locationState == .requesting)
        recorder.reset()
        source.emit(fixes[4])
        #expect(source.stops == 2 && recorder.route.isEmpty && recorder.locationState == .off)
    }

    @Test func sourceCarriesDopplerAndStationaryMetadataWithoutInvalidAltitude() {
        let location = CLLocation(coordinate: .init(latitude: 0, longitude: 0), altitude: 10,
                                  horizontalAccuracy: 5, verticalAccuracy: -1, course: 0, courseAccuracy: 1,
                                  speed: 4, speedAccuracy: 0.4, timestamp: start)
        let fix = ActivityCoreLocationSource.fix(location, stationary: true)
        #expect(fix.timestamp == start && fix.altitude == nil && fix.horizontalAccuracy == 5)
        #expect(fix.isStationary && fix.dopplerSpeed == 4 && fix.speedAccuracy == 0.4)
    }
}

private final class FakeActivityBackgroundSession: ActivityBackgroundSession {
    private let count = Mutex(0)

    var invalidations: Int { count.withLock { $0 } }

    func invalidate() {
        count.withLock { $0 += 1 }
    }
}

@MainActor
struct ActivityLocationBackgroundTests {
    @Test(arguments: [nil, [], ["fetch", "processing", "remote-notification"], ["Location"]] as [[String]?])
    func missingLocationModeAlwaysInterrupts(_ modes: [String]?) {
        var starts = 0
        let background = ActivityLocationBackground(modes: modes) {
            starts += 1
            return FakeActivityBackgroundSession()
        }
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        #expect(!background.canContinueWhileBackgrounded(authorized: true))
        #expect(starts == 0)
    }

    @Test func explicitAuthorizedForegroundStartIsRequiredAndIdempotent() {
        var sessions: [FakeActivityBackgroundSession] = []
        let background = ActivityLocationBackground(modes: ["fetch", "location"]) {
            let session = FakeActivityBackgroundSession()
            sessions.append(session)
            return session
        }
        background.beginIfAllowed(recording: false, authorized: true, foregroundActive: true)
        background.beginIfAllowed(recording: true, authorized: false, foregroundActive: true)
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: false)
        #expect(sessions.isEmpty)
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        #expect(sessions.count == 1)
        background.stop()
        background.stop()
        #expect(sessions.first?.invalidations == 1)
        #expect(!background.canContinueWhileBackgrounded(authorized: true))
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        #expect(sessions.count == 2)
        background.beginIfAllowed(recording: true, authorized: false, foregroundActive: true)
        #expect(sessions.last?.invalidations == 1)
    }

    @Test func switchingAppsAndUnlockingKeepTheSameSessionUntilRevoked() {
        let session = FakeActivityBackgroundSession()
        var starts = 0
        let background = ActivityLocationBackground(modes: ["location"]) {
            starts += 1
            return session
        }
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        for _ in 0..<3 {
            #expect(background.canContinueWhileBackgrounded(authorized: true))
            background.beginIfAllowed(recording: true, authorized: true, foregroundActive: false)
            #expect(background.canContinueWhileBackgrounded(authorized: true))
            background.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        }
        #expect(starts == 1 && session.invalidations == 0)
        #expect(!background.canContinueWhileBackgrounded(authorized: false))
        #expect(session.invalidations == 1)
        background.beginIfAllowed(recording: true, authorized: true, foregroundActive: false)
        #expect(!background.canContinueWhileBackgrounded(authorized: true))
        #expect(starts == 1)
    }

    @Test func recorderTearsDownEachAuthorizedSessionExactlyOnce() throws {
        var sessions: [FakeActivityBackgroundSession] = []
        let source = FakeActivityRouteSource()
        source.background = ActivityLocationBackground(modes: ["location"]) {
            let session = FakeActivityBackgroundSession()
            sessions.append(session)
            return session
        }
        let recorder = ActivityRouteRecorder(source: source)
        let start = SyntheticTrack.t0
        recorder.start(.pilates, gps: false, at: start)
        #expect(sessions.isEmpty)
        recorder.reset()
        recorder.start(.cycling, gps: true, at: start)
        recorder.pause(at: start.addingTimeInterval(10))
        #expect(sessions.map(\.invalidations) == [1])
        recorder.resume(at: start.addingTimeInterval(20))
        recorder.finish(at: start.addingTimeInterval(30))
        #expect(sessions.map(\.invalidations) == [1, 1])
        recorder.reset()
        recorder.start(.running, gps: true, at: start)
        let callback = try #require(source.callbacks.last)
        callback(.denied)
        #expect(sessions.map(\.invalidations) == [1, 1, 1])
        recorder.reset()
        recorder.start(.walking, gps: true, at: start)
        recorder.reset()
        #expect(sessions.map(\.invalidations) == [1, 1, 1, 1])
    }

    @Test func interruptionEndsTheSessionAndLateDeliveriesCannotRestartIt() throws {
        let session = FakeActivityBackgroundSession()
        let source = FakeActivityRouteSource()
        let background = ActivityLocationBackground(modes: ["location"]) { session }
        source.background = background
        let recorder = ActivityRouteRecorder(source: source)
        recorder.start(.running, gps: true, at: SyntheticTrack.t0)
        let callback = try #require(source.callbacks.first)
        #expect(background.canContinueWhileBackgrounded(authorized: true))
        callback(.interrupted(SyntheticTrack.t0.addingTimeInterval(10)))
        callback(.searching)
        #expect(recorder.paused && recorder.locationState == .interrupted)
        #expect(!background.canContinueWhileBackgrounded(authorized: true))
        #expect(session.invalidations == 1 && source.callbacks.count == 1)
    }

    @Test func ownerReleaseInvalidatesTheSession() {
        let released = FakeActivityBackgroundSession()
        do {
            let active = ActivityLocationBackground(modes: ["location"]) { released }
            active.beginIfAllowed(recording: true, authorized: true, foregroundActive: true)
        }
        #expect(released.invalidations == 1)
    }
}
