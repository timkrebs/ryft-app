#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionLaunchSequenceTests {
    @Test("The first root claims playback, holds each boundary and hands off at 1450 ms")
    func coldStart() async throws {
        let clock = DirectionTestClock()
        let launch = DirectionLaunchSequence()
        let start = clock.clock.now()
        let first = Task { await launch.play(clock: clock.clock) }
        defer { first.cancel() }
        try await clock.waitForSleep()
        #expect(launch.phase == .appearance(1))
        #expect(clock.deadline == start + .milliseconds(350))
        await launch.play(clock: clock.clock)
        #expect(clock.registrations == 1)
        clock.advance(by: .milliseconds(350))
        try await clock.waitForSleep()
        #expect(launch.phase == .hold && clock.deadline == start + .milliseconds(950))
        clock.advance(by: .milliseconds(600))
        try await clock.waitForSleep()
        #expect(launch.phase == .handoff(1) && clock.deadline == start + .milliseconds(1450))
        #expect(clock.registrations == 3)
        clock.advance(by: .milliseconds(500))
        await first.value
        #expect(launch.phase == .finished)
        let registrations = clock.registrations
        await launch.play(clock: clock.clock)
        #expect(launch.phase == .finished && clock.registrations == registrations)
    }

    @Test("The tile eases out on appearance and eases in and out on handoff")
    func animationCurves() throws {
        let appearance = DirectionLaunchPhase.appearance(1)
        let handoff = DirectionLaunchPhase.handoff(0)
        #expect(appearance.duration == .milliseconds(350))
        #expect(handoff.duration == .milliseconds(500))
        #expect(DirectionLaunchPhase.hold.duration == .milliseconds(350))
        #expect(DirectionLaunchPhase.finished.duration == .milliseconds(350))
        #expect(appearance.animation == Animation.easeOut(duration: 0.35))
        #expect(handoff.animation == Animation.easeInOut(duration: 0.5))

        let source = try DirectionSources.file("Ryft/Direction/Root/DirectionLaunchOverlay.swift").bare
        #expect(try DirectionSources.matches(#"\.animation\(reduceMotion \? nil : phase\.animation,"#, in: source).count == 2)
        #expect(!source.contains(".linear(duration:"))
    }

    @Test("Welcome fades in place, while Today and its loading state use the mounted Quick Add target")
    func destinations() {
        let halfway = DirectionLaunchPhase.handoff(0.5)
        let welcome = halfway.travel(hasTarget: false, reduceMotion: false)
        #expect(welcome == 0 && halfway.tileOpacity(travel: welcome) == 0.5)
        let today = halfway.travel(hasTarget: true, reduceMotion: false)
        #expect(today == 0.5 && halfway.tileOpacity(travel: today) == 1)
    }

    @Test("Reduce Motion fades both phases at a constant size and position")
    func reducedMotion() {
        let arriving = DirectionLaunchPhase.appearance(0.25)
        #expect(arriving.growth(reduceMotion: true) == 1)
        #expect(arriving.growth(reduceMotion: false) == 0.25)
        #expect(arriving.tileOpacity(travel: 0) == 0.25)
        let landing = DirectionLaunchPhase.handoff(0.75)
        let travel = landing.travel(hasTarget: true, reduceMotion: true)
        #expect(travel == 0 && landing.tileOpacity(travel: travel) == 0.25)
    }

    @Test("Cancelling a disappearing root leaves the next root immediately visible")
    func cancelledRoot() async throws {
        let clock = DirectionTestClock()
        let launch = DirectionLaunchSequence()
        let task = Task { await launch.play(clock: clock.clock) }
        try await clock.waitForSleep()
        task.cancel()
        await task.value
        await launch.play(clock: clock.clock)
        #expect(launch.phase == .finished && clock.registrations == 1)
    }
}
#endif
