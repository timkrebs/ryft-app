import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct HealthBreathTests {
    private let start = ContinuousClock.now

    private func at(_ seconds: Double) -> ContinuousClock.Instant {
        start.advanced(by: .seconds(seconds))
    }

    @Test func threeCyclesWithNoHoldOrFourthRound() {
        for index in 0..<3 {
            let time = Double(index * 10)
            let begin = HealthBreathFrame(seconds: time)
            #expect(begin.phase == .inhale)
            #expect(begin.round == index + 1)
            #expect(begin.remaining == 30 - index * 10)
            #expect(begin.scale == 1)
            #expect(HealthBreathFrame(seconds: time + 3.999).phase == .inhale)
            let peak = HealthBreathFrame(seconds: time + 4)
            #expect(peak.phase == .exhale)
            #expect(peak.remaining == 26 - index * 10)
            #expect(abs(peak.scale - 1.36) < 0.00001)
            let falling = HealthBreathFrame(seconds: time + 7)
            #expect(abs(falling.scale - 1.18) < 0.00001)
            #expect(HealthBreathFrame(seconds: time + 9.999).phase == .exhale)
        }
        #expect(HealthBreathFrame(seconds: -1) == HealthBreathFrame(seconds: 0))
        #expect(HealthBreathFrame(seconds: 29.9).remaining == 1)
        let end = HealthBreathFrame(seconds: 30)
        #expect(end.phase == .complete)
        #expect(end.remaining == 0)
        #expect(end.round == 3)
        #expect(end == HealthBreathFrame(seconds: 300))
    }

    @Test func interruptionsFreezePositionAndRequireExplicitResume() {
        var session = HealthBreathSession()
        session.start(at: start)
        session.start(at: at(1))
        session.tick(at: at(3.2))
        session.pause(at: at(3.75))
        let frozen = session.frame
        #expect(frozen == HealthBreathFrame(seconds: 3.75))
        #expect(session.cue == .paused)
        session.pause(at: at(7))
        session.start(at: at(99))
        session.tick(at: at(100))
        #expect(session.frame == frozen)
        #expect(session.nextUpdate(after: at(100), still: false) == nil)
        session.resume(at: at(100))
        #expect(session.nextUpdate(after: at(100), still: true) == at(100.25))
        session.resume(at: at(100.125))
        session.tick(at: at(100.25))
        #expect(session.frame == HealthBreathFrame(seconds: 4))
        #expect(session.cue == .exhale(1))
        session.pause(at: at(101))
        session.resume(at: at(1001))
        session.tick(at: at(1006.25))
        #expect(session.cue == .inhale(2))
    }

    @Test func oneCompletionEvenAfterSkippedFrames() {
        var session = HealthBreathSession()
        session.start(at: start)
        session.tick(at: at(29.9))
        #expect(session.frame.remaining == 1)
        let first = session.tick(at: at(30))
        let duplicate = session.tick(at: at(42))
        #expect(first && !duplicate)
        #expect(session.cue == .complete)
        #expect(session.segment == nil)
        session.resume(at: at(50))
        #expect(session.status == .complete)
        session.close()
        var reopened = HealthBreathSession()
        reopened.start(at: at(80))
        #expect(reopened.frame.remaining == 30)
        #expect(reopened.cue == .inhale(1))
    }

    @Test func closingCancelsAllFutureUpdates() {
        for paused in [true, false] {
            var session = HealthBreathSession()
            session.start(at: start)
            if paused { session.pause(at: at(5)) }
            session.close()
            session.resume(at: at(6))
            session.start(at: at(8))
            let completed = session.tick(at: at(140))
            #expect(!completed)
            #expect(session.cue == nil)
            #expect(session.status == .closed)
            #expect(session.nextUpdate(after: at(140), still: true) == nil)
        }
    }

    @Test func quietRenderingKeepsPhaseCuesWithoutSecondBySecondAnnouncements() {
        var session = HealthBreathSession()
        session.start(at: start)
        var cues: [HealthBreathSession.Cue] = []
        for second in 0...30 {
            session.tick(at: at(Double(second)))
            if let cue = session.cue, cues.last != cue { cues.append(cue) }
            let update = session.nextUpdate(after: at(Double(second)), still: true)
            #expect(update == (second < 30 ? at(Double(second + 1)) : nil))
        }
        #expect(cues == [.inhale(1), .exhale(1), .inhale(2), .exhale(2), .inhale(3), .exhale(3), .complete])
    }

    @Test func accessiblePauseResumeAndCloseUseTheSamePresentation() async throws {
        var closed = 0
        let view = HealthBreathSheet { closed += 1 }
            .directionPresented()
            .environment(\.scenePhase, .active)
            .environment(\.directionPageVisible, true)
            .environment(\.directionQuietMotion, true)
            .environment(\.locale, Locale(identifier: "en_US"))
        try await HostedWindow.run(width: 393, height: 560, view) { host in
            try await host.wait("The session is running") { host.node("Pause", exactly: true)?.isEnabled == true }
            try await host.settle()
            try #require(host.node("Pause", exactly: true)?.activate() == true)
            try await host.settle()
            let labels = host.nodes().map(\.label)
            try #require(labels.contains("Paused"), "Missing paused cue in \(labels)")
            try #require(labels.contains("Resume"), "Missing resume button in \(labels)")
            try #require(host.node("Resume", exactly: true)?.activate() == true)
            try await host.wait("Pause returns") { host.node("Pause", exactly: true) != nil }
            try #require(host.node("Close", exactly: true)?.activate() == true)
            try await host.wait("The presenting view closes once") { closed == 1 }
        }
        #expect(closed == 1)
    }

    #if DEBUG
    @Test func breathScreens() async throws {
        try await capture("inhale", seconds: 1.3)
        try await capture("peak", seconds: 4)
        try await capture("exhale", seconds: 5.2)
        try await capture("paused", seconds: 7, paused: true)
        try await capture("paused-en", seconds: 17, paused: true, large: true)
        try await capture("end", seconds: 30)
        try await capture("end-text", seconds: 30, illustrated: false)
        try await capture("end-en", seconds: 30, illustrated: false, large: true)
    }

    private func capture(_ name: String, seconds: Double, paused: Bool = false, illustrated: Bool = true, large: Bool = false) async throws {
        let sample = CompanionSample(kind: .pli, mode: illustrated ? .illustrated : .off)
        let view = HealthBreathSheet(preview: seconds, paused: paused)
            .directionPresented()
            .environment(\.scenePhase, .active)
            .environment(\.locale, Locale(identifier: large ? "en_US" : "de_DE"))
            .environment(\.companionSample, .constant(sample))
        try await HostedWindow.run(width: large ? 320 : 393, height: large ? 710 : 500,
                                   typeSize: large ? .accessibility3 : .large,
                                   category: large ? .accessibilityExtraLarge : .large,
                                   deviceInsets: .init(top: 0, left: 0, bottom: 34, right: 0), view) { host in
            try await host.settle()
            #expect(!host.window.subviews.isEmpty)
            let folder = DirectionSources.repo.appendingPathComponent("build/LakeReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            try #require(image.pngData()).write(to: folder.appendingPathComponent("breath-" + name + ".png"))
        }
    }
    #endif
}
