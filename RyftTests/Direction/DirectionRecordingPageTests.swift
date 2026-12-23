#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionRecordingPageTests {
    private let start = SyntheticTrack.t0
    private let german = Locale(identifier: "de_DE")

    @MainActor
    private final class Source: ActivityRouteSource {
        var send: (@MainActor (ActivityLocationEvent) -> Void)?
        var requests = 0

        func start(_ receive: @escaping @MainActor (ActivityLocationEvent) -> Void) {
            requests += 1
            send = receive
        }

        func stop() { send = nil }
    }

    @MainActor
    private final class Rig {
        let source = Source()
        lazy var recorder = ActivityRouteRecorder(source: source)
        var saves: [(Date, TrackSnapshot, Bool)] = []
        var closes = 0
        var succeeds = true

        func page(_ sport: Sport) -> DirectionRecordingPage {
            DirectionRecordingPage(recorder: recorder, sport: sport, save: { end, snapshot, gps in
                self.saves.append((end, snapshot, gps))
                return self.succeeds
            }, close: { self.closes += 1 })
        }
    }

    @Test(arguments: [Sport.running, .hiking, .cycling, .indoorRunning, .yoga])
    func prestartOffersGPSOnlyForOutdoorSports(_ sport: Sport) async throws {
        let rig = Rig()
        let content = rig.page(sport).directionPresented().environment(\.locale, german).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 1500, typeSize: .accessibility5, category: .accessibilityExtraExtraExtraLarge, content) { window in
            try await window.wait("timer choice") { node("timer", window) != nil }
            let gps = node("gps", window)
            #expect((gps != nil) == [Sport.running, .hiking, .cycling].contains(sport))
            #expect(rig.source.requests == 0 && rig.recorder.startedAt == nil)
            let timer = try #require(node("timer", window))
            #expect(timer.frame.height >= 44 && timer.frame.width <= 375)
            if let gps { #expect(gps.frame.height >= 44 && gps.frame.maxY <= timer.frame.minY) }
            try await tap("timer", window)
            try await window.wait("running") { node("pause", window) != nil }
            #expect(node("cancel", window) == nil && node("distance", window) == nil)
            #expect(rig.source.requests == 0 && rig.recorder.sport == sport)
            try await tap("pause", window)
            try await tap("resume", window)
            #expect(rig.source.requests == 0 && !rig.recorder.paused && rig.saves.isEmpty)
        }
    }

    @Test func discardRequiresAnotherExplicitDecision() async throws {
        let rig = Rig()
        try await HostedWindow.run(width: 393, height: 852, rig.page(.yoga).directionPresented()) { window in
            try await tap("timer", window)
            try await tap("finish", window)
            try await tap("discard", window, sheet: true)
            @MainActor func dialog() -> UIAlertController? {
                var top = window.window.rootViewController
                while let next = top?.presentedViewController { top = next }
                return top as? UIAlertController
            }
            try await window.wait("discard confirmation") { dialog() != nil }
            let alert = try #require(dialog())
            #expect(alert.actions.contains { $0.style == .destructive })
            #expect(alert.actions.contains { $0.style == .cancel })
            #expect(rig.saves.isEmpty && rig.closes == 0 && rig.recorder.paused)
        }
    }

    @Test func prestartCancelAndFinishReviewRespectExplicitActions() async throws {
        let rig = Rig()
        try await HostedWindow.run(width: 393, height: 852, rig.page(.running).directionPresented()) { window in
            try await tap("cancel", window)
            #expect(rig.closes == 1 && rig.saves.isEmpty && rig.source.requests == 0)
        }

        let run = Rig()
        run.succeeds = false
        try await HostedWindow.run(width: 393, height: 852, run.page(.running).directionPresented()) { window in
            try await tap("gps", window)
            #expect(run.source.requests == 1)
            run.source.send?(.denied)
            try await tap("finish", window)
            try await tap("keep", window, sheet: true)
            try await window.wait("back to paused workout") { window.presentedView == nil && node("resume", window) != nil }
            try await window.waitForTransitions()
            #expect(run.recorder.paused && run.saves.isEmpty && run.closes == 0)
            try await tap("finish", window)
            try await tap("confirm", window, sheet: true)
            try await window.wait("retry") { node("retry", window, sheet: true) != nil }
            #expect(run.saves.count == 1 && run.closes == 0)
            #expect(node("keep", window, sheet: true) == nil)
            run.succeeds = true
            try await tap("retry", window, sheet: true)
            try await window.wait("saved") { run.closes == 1 }
            try #require(run.saves.count == 2)
            #expect(run.saves[0].0 == run.saves[1].0 && run.saves[0].1 == run.saves[1].1)
            #expect(!run.saves[1].2 && run.saves[1].1.state == .finished)
        }
    }

    @Test func noFixOrAuthorizationIsNeverMeasuredGPS() throws {
        for event in [ActivityLocationEvent.denied, .unavailable] {
            let rig = Rig()
            let input = rig.page(.hiking).input
            input.start(true, start)
            #expect(input.reading(start)?.signal == .requesting)
            rig.source.send?(.searching)
            #expect(input.reading(start)?.signal == .searching)
            rig.source.send?(event)
            let end = start.addingTimeInterval(30)
            let reading = try #require(input.reading(end))
            if case .denied = event { #expect(reading.signal == .denied) } else { #expect(reading.signal == .unavailable) }
            #expect(reading.seconds == 30 && reading.distance == nil && input.trace() == nil)
            var review = DirectionRecordingReview()
            review.confirm(input, at: end)
            review.confirm(input, at: end.addingTimeInterval(10))
            #expect(rig.saves.count == 1 && rig.saves.first?.2 == false && rig.closes == 1)
        }
    }

    @Test func aSignalLossKeepsTheMeasuredRouteAndOnlyAnExplicitResumeRestartsGPS() throws {
        let rig = Rig()
        let input = rig.page(.cycling).input
        input.start(true, start)
        for fix in SyntheticTrack.fixes([.init(seconds: 40, speed: 8)]) {
            rig.source.send?(.fix(fix, receivedAt: fix.timestamp))
        }
        let ride = try #require(input.reading(start.addingTimeInterval(40)))
        #expect(input.usesSpeed && ride.signal == .active && input.trace() != nil)
        #expect(ride.rate(speed: true, locale: german)?.unit == "km/h")
        rig.source.send?(.interrupted(start.addingTimeInterval(42)))
        let pause = try #require(input.reading(start.addingTimeInterval(60)))
        #expect(pause.signal == .interrupted && pause.seconds == 42 && input.paused())
        #expect(rig.source.requests == 1 && pause.rate(speed: true, locale: german) == nil)
        input.resume(start.addingTimeInterval(60))
        #expect(rig.source.requests == 2)
        rig.source.send?(.denied)
        let end = start.addingTimeInterval(70)
        let revoked = try #require(input.reading(end))
        #expect(revoked.signal == .denied && revoked.seconds == 52 && revoked.distance == pause.distance)
        #expect(revoked.rate(speed: true, locale: german) == nil && input.trace() != nil)
        var review = DirectionRecordingReview()
        review.confirm(input, at: end)
        #expect(rig.saves.first?.2 == true && rig.saves.first?.1.distanceM == revoked.distance)
    }

    @Test func timeOnlyAndPausedIntervalsNeverGenerateReadings() throws {
        let rig = Rig()
        let input = rig.page(.running).input
        input.start(false, start)
        input.pause(start.addingTimeInterval(12))
        input.resume(start.addingTimeInterval(22))
        let end = start.addingTimeInterval(42)
        let reading = try #require(input.reading(end))
        #expect(reading.seconds == 32 && reading.signal == .off && reading.length(german) == nil)
        #expect(reading.rate(speed: false, locale: german) == nil)
        rig.recorder.reset()
        var review = DirectionRecordingReview()
        review.confirm(input, at: end)
        #expect(rig.saves.isEmpty && rig.closes == 0 && rig.source.requests == 0)
    }

    @Test func rateAndDistanceUseRoadUnitsAndRespectSignalQuality() {
        let us = Locale(identifier: "en_US")
        let reading = DirectionRecordingReading(seconds: 600, signal: .active, distance: 1250, secondsPerKilometre: 300, metresPerSecond: 5)
        #expect(reading.length(german)?.value == "1,25" && reading.length(german)?.unit == "km")
        #expect(reading.rate(speed: false, locale: german)?.value == "5:00")
        #expect(reading.rate(speed: true, locale: german)?.value == "18,0")
        #expect(reading.length(us)?.value == "0.78" && reading.length(us)?.unit == "mi")
        #expect(reading.rate(speed: false, locale: us)?.value == "8:03")
        #expect(reading.rate(speed: true, locale: us)?.unit == "mph")
        for signal in [DirectionRecordingReading.Signal.weak, .tooFast, .denied, .searching, .off] {
            let stale = DirectionRecordingReading(seconds: 600, signal: signal, distance: 1250, secondsPerKilometre: 300, metresPerSecond: 5)
            #expect(stale.rate(speed: false, locale: us) == nil && stale.rate(speed: true, locale: us) == nil)
        }
    }

    @Test func traceDoesNotJoinGapsOrRenderAnIsolatedFix() throws {
        let point = Coordinate(latitude: 0, longitude: 179.99)
        let next = Coordinate(latitude: 0, longitude: -179.99)
        let final = Coordinate(latitude: 0.02, longitude: -179.99)
        #expect(DirectionRecordingTrace([[point], [next]], latitude: \.latitude, longitude: \.longitude) == nil)
        let segments = [[point, next], [Coordinate(latitude: 0.01, longitude: -179.99), final]]
        let trace = try #require(DirectionRecordingTrace(segments, latitude: \.latitude, longitude: \.longitude))
        let result = trace.fitted(in: CGSize(width: 240, height: 120))
        var lines = 0
        var moves = 0
        result.path.forEach { element in
            if case .line = element { lines += 1 }
            if case .move = element { moves += 1 }
        }
        #expect(lines == 2 && moves == 2)
        #expect(abs(result.path.boundingRect.width - 120) < 0.1)
        #expect(abs(result.end.y) < 0.1)
    }

    private func node(_ action: String, _ window: HostedWindow, sheet: Bool = false) -> HostedWindow.Node? {
        let nodes = sheet ? window.presentedNodes() ?? [] : window.nodes()
        return nodes.first { $0.identifier == "direction.recording." + action }
    }

    private func tap(_ action: String, _ window: HostedWindow, sheet: Bool = false) async throws {
        try await window.wait(action) { node(action, window, sheet: sheet)?.isEnabled == true }
        let button = try #require(node(action, window, sheet: sheet))
        #expect(button.activate())
        try await window.waitForTransitions()
    }
}
#endif
