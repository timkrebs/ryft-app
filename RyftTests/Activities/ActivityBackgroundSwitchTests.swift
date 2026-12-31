#if targetEnvironment(simulator)
import CoreLocation
import Testing
import UIKit
@testable import Ryft

/// Run alone with simulated movement and a second app. Never capture coordinates or ask for access.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["RYFT_GPS_SWITCH_TEST"] == "1"))
struct ActivityBackgroundSwitchTests {
    @Test(.timeLimit(.minutes(35))) func foregroundToBackgroundAndBack() async throws {
        let manager = CLLocationManager()
        let environment = ProcessInfo.processInfo.environment
        let sport = try #require(Sport(rawValue: environment["RYFT_GPS_SWITCH_SPORT"] ?? "walking"))
        let recorder = ActivityRouteRecorder()
        defer { recorder.reset() }
        func pointCount() -> Int { recorder.route.reduce(0) { $0 + $1.count } }
        try await wait { UIApplication.shared.applicationState == .active }
        if environment["RYFT_GPS_SWITCH_DENIED"] == "1" {
            try #require(manager.authorizationStatus == .denied)
            let start = Date.now
            recorder.start(sport, gps: true, at: start)
            try await wait { recorder.locationState == .denied }
            try await Task.sleep(for: .seconds(1))
            recorder.finish(at: .now)
            let saved = try #require(recorder.snapshot(at: .now))
            try #require(saved.movingSec >= 1 && saved.distanceM == 0 && recorder.route.isEmpty)
            print("GPS_DENIED_TIMER_ONLY")
            return
        }
        try #require(manager.authorizationStatus == .authorizedWhenInUse)
        try #require(manager.accuracyAuthorization == .fullAccuracy)
        recorder.start(sport, gps: true, at: .now)
        try await wait { pointCount() >= 2 }
        print("GPS_SWITCH_READY")
        try await wait(seconds: 40) { UIApplication.shared.applicationState == .background }
        let before = pointCount()
        try await wait { UIApplication.shared.applicationState == .background && pointCount() >= before + 3 }
        try #require(!recorder.paused && recorder.locationState == .active)
        let mode = environment["RYFT_GPS_SWITCH_MODE"]
        if mode == "--reference" {
            try await measureBackgroundLeg(recorder, sport: sport)
        }
        if mode == "--revoke" || mode == "--relocate" {
            // The first location updates can still be inside the distance filter's dead band.
            try await wait(seconds: 40) { (recorder.snapshot(at: .now)?.distanceM ?? 0) >= 10 }
            try #require(UIApplication.shared.applicationState == .background)
            try #require(recorder.snapshot(at: .now)?.partialGPS == false)
        }
        print("GPS_SWITCH_RETURN")
        try await wait { UIApplication.shared.applicationState == .active }
        if mode == "--revoke" {
            try await verifyWithdrawal(recorder, manager: manager)
            return
        }
        if mode == "--relocate" {
            try await verifyRelocation(recorder)
            return
        }
        recorder.pause(at: .now)
        let paused = pointCount()
        try await Task.sleep(for: .seconds(3))
        #expect(recorder.paused && pointCount() == paused)
        recorder.resume(at: .now)
        try await wait { pointCount() > paused }
        recorder.finish(at: .now)
        let finished = pointCount()
        try await Task.sleep(for: .seconds(2))
        #expect(recorder.locationState == .off && pointCount() == finished)
    }

    /// The driver moves the simulated phone while paused. Never print either endpoint.
    private func verifyRelocation(_ recorder: ActivityRouteRecorder) async throws {
        recorder.pause(at: .now)
        let before = try #require(recorder.snapshot(at: .now))
        let origin = try #require(recorder.route.last?.last)
        try #require(recorder.route.count == 1 && before.distanceM > 0)
        print("GPS_SWITCH_PAUSED")
        try await Task.sleep(for: .seconds(8))
        let held = try #require(recorder.snapshot(at: .now))
        try #require(recorder.paused && held.movingSec == before.movingSec && held.distanceM == before.distanceM)
        try #require(recorder.route.last?.last == origin)
        recorder.resume(at: .now)
        try await wait { recorder.route.count == 2 }
        let destination = try #require(recorder.route.last?.first)
        try #require(Geodesy.distance(origin, destination) > 1000)
        try await wait(seconds: 40) { (recorder.snapshot(at: .now)?.distanceM ?? 0) >= before.distanceM + 15 }
        recorder.finish(at: .now)
        let result = try #require(recorder.snapshot(at: .now))
        try #require(!result.partialGPS && recorder.route.count == 2 && recorder.locationState == .off)
        try #require(result.distanceM - before.distanceM < 100)
        try #require(result.elapsedSec - result.movingSec >= 7.9 && result.movingSec > before.movingSec)
        print("GPS_RELOCATION_VERIFIED")
    }

    /// The driver withdraws access in Settings while the app still has a live route.
    private func verifyWithdrawal(_ recorder: ActivityRouteRecorder, manager: CLLocationManager) async throws {
        try await wait { manager.authorizationStatus == .denied && recorder.locationState == .denied }
        let measured = try #require(recorder.snapshot(at: .now))
        try #require(measured.distanceM >= 10)
        try #require(measured.partialGPS && !recorder.paused)
        let points = recorder.route.map(\.count)
        try await Task.sleep(for: .seconds(2))
        recorder.pause(at: .now)
        let paused = try #require(recorder.snapshot(at: .now))
        try #require(paused.movingSec >= measured.movingSec + 1)
        recorder.resume(at: .now)
        try await wait { recorder.locationState == .denied && !recorder.paused }
        try await Task.sleep(for: .seconds(2))
        recorder.finish(at: .now)
        let finished = try #require(recorder.snapshot(at: .now))
        try #require(finished.movingSec >= paused.movingSec + 1 && finished.partialGPS)
        try #require(finished.distanceM == measured.distanceM && recorder.route.map(\.count) == points)
        try #require(finished.averagePace == nil && recorder.locationState == .off)
        print("GPS_REVOKED_TIMER_ONLY")
    }

    /// Synthetic reference only. The nominal speed comes from simctl, independently of the recorder.
    /// Exclude launch and warmup. A suspended process cannot claim a complete measurement.
    private func measureBackgroundLeg(_ recorder: ActivityRouteRecorder, sport: Sport) async throws {
        try #require(sport == .walking || sport == .running)
        let duration = sport == .walking ? 1875 : 1250
        let clock = ContinuousClock()
        let start = clock.now
        let baseline = try #require(recorder.snapshot(at: .now))
        try #require(!baseline.partialGPS && recorder.locationState == .active)
        print("GPS_REFERENCE_BEGIN")
        for elapsed in stride(from: 25, through: duration, by: 25) {
            try await clock.sleep(until: start.advanced(by: .seconds(elapsed)))
            try #require(UIApplication.shared.applicationState == .background)
            try #require(recorder.trackingGPS && !recorder.paused && recorder.locationState == .active)
            let reading = try #require(recorder.snapshot(at: .now))
            try #require(!reading.partialGPS)
            if elapsed % 300 == 0 { print("GPS_REFERENCE_PROGRESS seconds=\(elapsed)") }
        }
        let final = try #require(recorder.snapshot(at: .now))
        let metres = final.distanceM - baseline.distanceM
        let active = final.movingSec - baseline.movingSec
        let seconds = start.duration(to: clock.now).timeInterval
        print("GPS_REFERENCE_RESULT seconds=\(Int(seconds)) active=\(Int(active)) metres=\(metres)")
        #expect(abs(seconds - Double(duration)) < 3)
        #expect(abs(active - seconds) < 1)
        #expect(abs(metres - 3000) <= 150)
        #expect(recorder.route.count == 1)
    }

    private func wait(seconds: Int = 16, for condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let deadline = ContinuousClock.now + .seconds(seconds)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        try #require(condition(), sourceLocation: sourceLocation)
    }
}
#endif
