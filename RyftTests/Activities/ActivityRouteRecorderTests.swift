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
        var reference = TrackPipeline(configuration: .gps(Sport.cycling.trackProfile, autoPause: false, barometer: false))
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
