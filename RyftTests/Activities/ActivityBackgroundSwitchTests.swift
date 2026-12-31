#if targetEnvironment(simulator)
import CoreLocation
import Testing
import UIKit
@testable import Ryft

/// Run alone with simulated movement and a second app. Never capture coordinates or ask for access.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["RYFT_GPS_SWITCH_TEST"] == "1"))
struct ActivityBackgroundSwitchTests {
    @Test func foregroundToBackgroundAndBack() async throws {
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
        try await wait { UIApplication.shared.applicationState == .background }
        let before = pointCount()
        try await wait { UIApplication.shared.applicationState == .background && pointCount() >= before + 3 }
        try #require(!recorder.paused && recorder.locationState == .active)
        print("GPS_SWITCH_RETURN")
        try await wait { UIApplication.shared.applicationState == .active }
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

    private func wait(for condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        let deadline = ContinuousClock.now + .seconds(16)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
        try #require(condition(), sourceLocation: sourceLocation)
    }
}
#endif
