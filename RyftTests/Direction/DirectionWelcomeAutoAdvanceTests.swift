#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct DirectionWelcomePlaybackTests {
    /// The original film remains in the Debug onboarding. Its probes must not drive signed-out navigation.
    private func film() -> some View {
        FilmFixture().directionPresented()
    }

    private struct FilmFixture: View {
        @State private var pushed = false
        var body: some View {
            NavigationStack {
                DirectionOnboardingFrame(route: .welcome) {
                    DirectionOnboardingWelcome(visible: !pushed)
                } actions: {
                    VStack(spacing: DirectionOnboardingMetrics.smallGap) {
                        DirectionPrimaryButton("get_started") { pushed = true }
                            .accessibilityIdentifier("direction.welcome.getStarted")
                        DirectionQuietButton("i_have_an_account") { pushed = true }
                            .accessibilityIdentifier("direction.welcome.existingAccount")
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $pushed) {
                    DirectionQuietButton("dawn_back") { pushed = false }
                        .accessibilityIdentifier("film.back")
                        .toolbar(.hidden, for: .navigationBar)
                }
            }
        }
    }

    @Test func eachAccessibilityConditionConsumesTheRunWithoutStartingIt() {
        for mask in 0..<8 {
            let playback = DirectionWelcomePlayback()
            let reduced = DirectionWelcomePlayback.reduced(reduceMotion: mask & 1 != 0, voiceOver: mask & 2 != 0, lowPower: mask & 4 != 0)
            let first = playback.claim(reduced: reduced)
            #expect(first == (mask == 0))
            #expect(!playback.claim(reduced: false))
        }
    }

    @Test func skippedCoverStillStartsTheDebugOnboardingFilm() async throws {
        let model = LaunchSequenceModel(decision: .skip(.harness), clock: TestClock(), signposts: false)
        let arguments = ["RYFT", "-DirectionStart", "onboarding"]
        #expect(DirectionSwitch.requestsFixtures(arguments))
        let host = LaunchHost(model: model) { DirectionRoot(arguments: arguments) }.environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 393, height: 852, host) { window in
            try await window.wait("uncovered fixture starts") {
                model.welcomePlayback.claimed && window.nodes().contains { $0.identifier == "direction.onboarding.welcome" }
            }
            #expect(!model.coversRoot && model.phase == .skipped)
        }
    }

    /// Simulator update intervals across the first loop join, not GPU presentation times.
    @Test func timelineSamplesDuringExport() async throws {
        guard ProcessInfo.processInfo.environment["RYFT_WELCOME_SHOTS"] != nil else { return }
        var samples = [ContinuousClock.Instant]()
        let playback = DirectionWelcomePlayback {
            let time = ContinuousClock.Instant.now
            samples.append(time)
            return time
        }
        let root = film().environment(\.scenePhase, .active).environment(\.directionWelcomePlayback, playback)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("second Recovery beat", timeout: .seconds(16)) {
                guard let first = samples.first, let last = samples.last else { return false }
                return first.duration(to: last) >= .seconds(11)
            }
            let updates = samples.dropFirst()
            let gaps = zip(updates, updates.dropFirst()).map { $0.duration(to: $1) / .milliseconds(1) }.sorted()
            try #require(!gaps.isEmpty)
            print("Welcome timeline intervals (ms) count=\(gaps.count) median=\(gaps[gaps.count / 2]) p95=\(gaps[gaps.count * 95 / 100])")
            let count = samples.count
            try await window.settle()
            #expect(samples.count > count)
        }
    }

    /// The timeline alone reads this clock after the claim. A stopped timeline makes no more reads.
    @MainActor private final class Probe {
        let start = ContinuousClock.Instant.now
        var elapsed = Duration.zero
        var reads = 0

        func now() -> ContinuousClock.Instant {
            reads += 1
            return start.advanced(by: elapsed)
        }

        func expectStopped(in window: HostedWindow) async throws {
            try await window.settle()
            let count = reads
            try await window.settle()
            #expect(reads == count)
        }
    }

    @Test func loopsWithoutADeadlineAndRecreatedSignInCannotReplay() async throws {
        let probe = Probe()
        let playback = DirectionWelcomePlayback(now: probe.now)
        for id in [false, true] {
            let root = film().id(id).environment(\.scenePhase, .active).environment(\.directionWelcomePlayback, playback)
            let initialReads = probe.reads
            try await HostedWindow.run(width: 393, height: 852, root) { window in
                if id {
                    try await window.wait("recreated Welcome") {
                        window.nodes().contains { $0.identifier == "direction.onboarding.welcome" }
                    }
                    try await window.settle()
                    #expect(probe.reads == initialReads)
                } else {
                    try await window.wait("playing") { probe.reads > 2 }
                    for time in [7000, 9300, 10400, 20200, 9500000] {
                        let count = probe.reads
                        probe.elapsed = .milliseconds(time)
                        try await window.wait("still sampling after \(time) ms") { probe.reads > count + 1 }
                    }
                    // Unmount explicitly so we can observe teardown before UIKit closes the window.
                    window.host.rootView = AnyView(Color.clear)
                    try await probe.expectStopped(in: window)
                }
                #expect(playback.claimed)
            }
        }
        #expect(DirectionWelcomePlayback().claim(reduced: false))
    }

    @Test(arguments: ["direction.welcome.getStarted", "direction.welcome.existingAccount"])
    func buttonsInterruptTheFilmAndBackDoesNotReplay(_ id: String) async throws {
        let probe = Probe()
        let playback = DirectionWelcomePlayback(now: probe.now)
        let startsPreview = id.hasSuffix("getStarted")
        let root = film().environment(\.scenePhase, .active).environment(\.directionWelcomePlayback, playback)
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("playing with active CTA") { probe.reads > 2 && node(id) != nil }
            probe.elapsed = startsPreview ? .milliseconds(9300) : .milliseconds(11700)
            let before = probe.reads
            try await window.wait("playing through unwind or second pass") { probe.reads > before }
            let control = try #require(node(id))
            #expect(control.isEnabled && control.frame.height >= 44)
            try #require(control.activate())
            try await window.wait("film interrupted") { node("film.back") != nil }
            try await probe.expectStopped(in: window)
            let stopped = probe.reads
            try #require(node("film.back")?.activate() == true)
            try await window.wait("back on Welcome") { node(id) != nil }
            try await window.settle()
            #expect(playback.claimed && probe.reads == stopped)
        }
    }

    @Test(arguments: ["direction.welcome.getStarted", "direction.welcome.existingAccount", "direction.welcome.skip"])
    func liveWelcomeBranchesAndReturnsToTheSameFigure(_ id: String) async throws {
        let rig = DirectionLiveHostedTests.Rig(signedIn: false, reachedTabs: false)
        try #require(await eventually { rig.auth.state == .signedOut })
        let existing = id.hasSuffix("existingAccount")
        let destination = existing ? "firstRun.back" : "direction.dawn.back"
        let playback = DirectionWelcomePlayback()
        let root = DirectionLiveSignIn().directionPresented().environment(\.scenePhase, .active)
            .environment(\.directionWelcomePlayback, playback)
        try await rig.withWindow(root) { window in
            @MainActor func node(_ id: String) -> HostedWindow.Node? { window.nodes().first { $0.identifier == id } }
            try await window.wait("companion choice") { node("direction.welcome.loop") != nil }
            try #require(node("direction.welcome.loop")?.activate() == true)
            try await window.wait("Loop ready") { node("direction.welcome.getStarted")?.label.contains("Loop") == true }
            let control = try #require(node(id))
            #expect(control.isEnabled && control.frame.height >= 44)
            try #require(control.activate())
            try await window.wait("chosen branch") { node(destination) != nil }
            if existing {
                try await window.wait("account") { node("welcome.google") != nil }
                #expect(node("direction.dawn.goal.next") == nil)
            } else {
                try await window.wait("select goal") { node("direction.dawn.goal.next") != nil }
                let next = try #require(node("direction.dawn.goal.next"))
                #expect(next.label.contains("Loop") == id.hasSuffix("getStarted"))
                #expect(node("welcome.google") == nil)
            }
            #expect(rig.screens.onboarding.directionPreview == nil)
            try await window.waitForTransitions()
            try #require(node(destination)?.activate() == true)
            try await window.wait("back on Welcome") { node("direction.welcome.getStarted")?.label.contains("Loop") == true }
            #expect(playback.claimed, "Returning must not replay the cold-start reveal")
        }
    }

    @MainActor @Observable fileprivate final class Scene {
        var phase = ScenePhase.active
        var visible = true
    }

    private struct Host: View {
        let scene: Scene
        var body: some View { DirectionOnboardingWelcome(visible: scene.visible).environment(\.scenePhase, scene.phase) }
    }

    @Test func outgoingWelcomeFreezesTheVisibleStrokeUntilThePushCompletes() async throws {
        let scene = Scene()
        let probe = Probe()
        let playback = DirectionWelcomePlayback(now: probe.now)
        let root = Host(scene: scene).environment(\.directionWelcomePlayback, playback).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            @MainActor func image() throws -> Data {
                let capture = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                return try #require(capture.pngData())
            }
            try await window.wait("playing") { probe.reads > 2 }
            probe.elapsed = .milliseconds(9300)
            try await window.settle()
            let unwinding = try image()
            scene.visible = false
            try await probe.expectStopped(in: window)
            probe.elapsed = .seconds(15)
            #expect(try image() == unwinding)
            let stopped = probe.reads
            scene.visible = true
            try await window.settle()
            #expect(try image() != unwinding)
            #expect(probe.reads == stopped)
        }
    }

    @Test func leavingTheSceneStopsInsteadOfCatchingUp() async throws {
        let scene = Scene()
        let probe = Probe()
        let playback = DirectionWelcomePlayback(now: probe.now)
        let root = Host(scene: scene).environment(\.directionWelcomePlayback, playback).directionPresented()
        try await HostedWindow.run(width: 393, height: 852, root) { window in
            try await window.wait("active") { probe.reads > 2 }
            scene.phase = .inactive
            try await probe.expectStopped(in: window)
            let stopped = probe.reads
            probe.elapsed = .seconds(100)
            scene.phase = .active
            try await window.settle()
            #expect(playback.claimed && probe.reads == stopped)
        }
    }

    @Test(arguments: ["en", "de"], [false, true])
    func pinnedWelcomeFrames(language: String, ax5: Bool) async throws {
        let folder = ProcessInfo.processInfo.environment["RYFT_WELCOME_SHOTS"].map { URL(fileURLWithPath: $0, isDirectory: true) }
        if let folder { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        var original: [CGRect]?
        var dial: Data?
        var pills: Data?
        for still in DirectionWelcomeStill.allCases.map(Optional.some) + [nil] {
            let playback = DirectionWelcomePlayback()
            if still == nil {
                // Exercise the same static claim as Reduce Motion, independently of simulator settings.
                #expect(!playback.claim(reduced: true))
            }
            let root = film()
                .environment(\.directionWelcomePlayback, playback)
                .environment(\.directionWelcomeMoment, still?.time)
                .environment(\.scenePhase, .active)
                .environment(\.locale, Locale(identifier: language))
            let insets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
            try await HostedWindow.run(width: 393, height: 852, typeSize: ax5 ? .accessibility5 : .large,
                                       category: ax5 ? .accessibilityExtraExtraExtraLarge : .large, deviceInsets: insets, root) { window in
                try await window.settle()
                let nodes = window.nodes(exposedOnly: true)
                let ids = ["direction.onboarding.welcome", "direction.welcome.getStarted", "direction.welcome.existingAccount"]
                let frames = try ids.map { id in try #require(nodes.first { $0.identifier == id }).frame }
                #expect(nodes.first?.identifier == ids.first)
                #expect(!nodes.contains { $0.isAdjustable || $0.identifier == "direction.welcome.pages" })
                #expect(frames[1].height >= 44 && frames[2].height >= 44 && frames[2].maxY <= 819)
                if let original { #expect(frames == original) } else { original = frames }
                #expect(playback.claimed == (still == nil))
                guard let folder else { return }
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                let data = try #require(image.pngData())
                if still == .pills { pills = data }
                if still == .returned { #expect(data == pills) }
                if still == .dial { dial = data }
                if still == nil { #expect(data == dial) }
                let name = "\(still?.rawValue ?? "reduced")-\(language)-\(ax5 ? "ax5" : "default").png"
                try data.write(to: folder.appendingPathComponent(name), options: .atomic)
            }
        }
    }
}
#endif
