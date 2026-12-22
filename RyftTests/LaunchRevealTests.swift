import Foundation
import Testing
@testable import Ryft

struct LaunchRevealTests {
    private let origin = Date(timeIntervalSinceReferenceDate: 1000)
    private func at(_ seconds: Double) -> Date { origin.addingTimeInterval(seconds) }

    @Test func kernelOriginRejectsPrewarmAndImplausibleSamples() {
        for (offset, prewarm, expected) in [(-0.2 as Double?, false, -0.2), (-10, false, -10), (-1, true, 0),
                                           (-10.001, false, 0), (0.01, false, 0), (nil, false, 0)] {
            #expect(LaunchOrigin.choose(kernel: offset.map(at), prewarmed: prewarm, initialized: origin) == at(expected))
        }
    }

    @Test func slowInitializationKeepsTheKernelOriginAndTheFullDrawing() {
        let start = LaunchOrigin.choose(kernel: at(-1.7), prewarmed: false, initialized: origin)
        let decision = LaunchPolicy.decide(.init(hasLaunchArguments: true, override: .play, designDirection: true))
        #expect(decision == .play(.reveal))
        #expect(start == at(-1.7))
        var sequence = LaunchSequence(decision: decision, createdAt: origin, processStart: start)
        sequence.send(.scene(.active), at: at(0.1))
        sequence.send(.firstFrame, at: at(2.04))
        #expect(sequence.processStart == start && sequence.phase(at: at(2.04)) == .playing)
        #expect(sequence.phase(at: at(4.999)) == .handingOff && sequence.phase(at: at(5.001)) == .done)
    }

    private func active(_ variant: LaunchSequence.Variant, frame: Double? = 0.1) -> LaunchSequence {
        var sequence = LaunchSequence(decision: .play(variant), createdAt: at(0.05), processStart: origin)
        sequence.send(.scene(.active), at: at(0.1))
        if let frame { sequence.send(.firstFrame, at: at(frame)) }
        return sequence
    }

    @Test(arguments: [LaunchSequence.Variant.reveal, .revealReduced])
    func exitAndCoverage(_ variant: LaunchSequence.Variant) throws {
        let full = variant == .reveal
        for ready: Double? in [0.2, 1.2, 1.48, 1.5, nil, 1.99, 2.8, 3.5] {
            let exit = full ? 2.46 : min(1.6, max(0.85, ready ?? 1.6))
            let duration = full ? 0.60 : 0.20
            var sequence = active(variant)
            sequence.setMarkTarget(true, at: at(0.2))
            if let ready { sequence.send(.contentReady, at: at(ready)) }
            #expect(!sequence.movesMark)
            #expect(abs(sequence.handOffDuration - duration) < 0.0001)
            #expect(abs(try #require(sequence.handOffStart).timeIntervalSince(at(exit))) < 0.0001)
            #expect(sequence.phase(at: at(exit - 0.001)) == .playing)
            #expect(sequence.phase(at: at(exit + 0.001)) == .handingOff)
            #expect(sequence.covers(at: at(exit + duration - 0.001)))
            #expect(sequence.phase(at: at(exit + duration + 0.001)) == .done)
            #expect(!sequence.covers(at: at(exit + duration + 0.001)))
        }
    }

    @Test func fullBudgetKeepsTheRingsMorphAndHold() throws {
        var sequence = active(.reveal, frame: 0.3)
        sequence.send(.contentReady, at: at(0.6))
        #expect(sequence.revealFrame(at: at(0.60)).arcOpacity > 0)
        #expect((0.01...0.99).contains(sequence.revealFrame(at: at(1.15)).fold))
        let exit = try #require(sequence.handOffStart)
        #expect(abs(exit.timeIntervalSince(at(1.90)) - 0.76) < 0.0001)
        for t in [1.901, 2.28, 2.659] {
            let frame = sequence.revealFrame(at: at(t))
            #expect(sequence.phase(at: at(t)) == .playing)
            #expect(frame.fold == 1 && frame.spread == 1 && (0..<3).map(frame.letter) == [1, 1, 1])
        }
        #expect(abs(try #require(sequence.doneAt).timeIntervalSince(at(3.26))) < 0.0001)
    }

    @Test(arguments: [0.1, 0.321, 0.5, 0.70, 0.75, 0.751, 0.95, 1.05, 1.3, 1.65, 2.04, 4.99])
    func everyVisibleStartPlaysTheEntireArtworkAtHalfSpeed(_ start: Double) throws {
        var sequence = active(.reveal, frame: nil)
        sequence.send(.contentReady, at: at(0.1))
        sequence.send(.firstFrame, at: at(start))
        sequence.send(.firstFrame, at: at(start + 0.025))
        #expect(sequence.firstFrameAt == at(start) && sequence.rootScale(for: .playing) == 0.97)
        for sample in [0.0, 0.125, 0.25, 0.30, 0.425, 0.51, 0.62, 0.73, 0.801, 1.18, 1.33, 1.48] {
            let actual = sequence.revealFrame(at: at(start + 2 * sample))
            let original = DirectionRevealFrame(elapsed: sample, reduced: false)
            #expect(!actual.reduced && abs(actual.elapsed - sample) < 0.000001)
            #expect(abs(actual.arcOpacity - original.arcOpacity) < 0.000001 && abs(actual.entrance - original.entrance) < 0.000001)
            #expect(abs(actual.fold - original.fold) < 0.000001 && abs(actual.spread - original.spread) < 0.000001)
            for letter in 0..<3 { #expect(abs(actual.letter(letter) - original.letter(letter)) < 0.000001) }
        }
        let exit = try #require(sequence.nextChange(after: at(start)))
        #expect(abs(exit.timeIntervalSince(at(start)) - 2.36) < 0.000001)
        #expect(sequence.handOffDuration == 0.60)
        #expect(abs(sequence.moveTime(at: at(start + 2.66)) - 0.5) < 0.000001)
        #expect(sequence.covers(at: at(start + 2.959)) && !sequence.covers(at: at(start + 2.961)))
    }

    @Test(arguments: [0.321, 0.5, 0.70, 0.75, 0.751, 0.85, 0.95, 1.0, 1.05])
    func reducedTimingStillUsesTheProcessBudget(_ start: Double) {
        var reduced = active(.revealReduced, frame: start)
        reduced.send(.contentReady, at: at(start))
        let still = reduced.revealFrame(at: at(start + 0.1))
        #expect(still.arcOpacity == 0 && still.fold == 1 && still.letter(2) == 1)
        #expect(abs(still.entrance - 0.5) < 0.0001)
        #expect(abs(reduced.timing.duration - (start <= 0.85 ? 0.75 : 0.35)) < 0.0001)
        #expect(reduced.timing.handOff == 0.2 && reduced.rootScale(for: .playing) == 1)
    }

    @Test func shortReducedBudgetFadesTheCompleteLockup() throws {
        let variant = LaunchSequence.Variant.revealReduced
        for (start, ready, exit, end) in [(1.051, 0.9, 1.401, 1.601), (1.1, 1.5, 1.5, 1.7),
                                          (1.3, 1.4, 1.45 + 0.5 / 3, 1.45 + 1.0 / 3),
                                          (1.6, 1.61, 1.8 - 0.2 / 3, 1.8)] {
            var sequence = active(variant, frame: nil)
            if ready < start { sequence.send(.contentReady, at: at(ready)) }
            sequence.send(.firstFrame, at: at(start))
            if ready >= start { sequence.send(.contentReady, at: at(ready)) }
            #expect(sequence.firstFrameAt == at(start))
            #expect(sequence.variant == variant)
            #expect(sequence.rootScale(for: .playing) == 1)
            let fade = try #require(sequence.nextChange(after: at(start)))
            let removal = try #require(sequence.nextChange(after: fade))
            #expect(abs(fade.timeIntervalSince(at(exit))) < 0.0001)
            #expect(abs(removal.timeIntervalSince(at(end))) < 0.0001)
            #expect(removal <= at(1.8) && removal < at(2))
            #expect(sequence.revealFrame(at: at(start)).entrance == 0)
            let frame = sequence.revealFrame(at: at(start + 0.025))
            #expect(frame.arcOpacity == 0 && frame.fold == 1 && frame.spread == 1)
            #expect((0..<3).map(frame.letter) == [1, 1, 1])
            #expect((0.01...0.99).contains(frame.opacities(exit: 0, overSplash: false).word))
            #expect(sequence.revealFrame(at: fade).entrance == 1)
            #expect(sequence.covers(at: fade) && !sequence.covers(at: removal))
        }
    }

    @Test(arguments: [LaunchSequence.Variant.reveal, .revealReduced])
    func noFrameOrTooLateNeverFlashes(_ variant: LaunchSequence.Variant) {
        var sequence = active(variant, frame: nil)
        sequence.send(.contentReady, at: at(0.2))
        let deadline = variant == .reveal ? 5.1 : 1.65
        #expect(sequence.nextChange(after: at(0.2)) == at(deadline))
        #expect(sequence.phase(at: at(deadline - 0.001)) == .playing)
        #expect(sequence.ending(at: at(deadline)) == .skipped(.lateActivation))
        sequence.send(.firstFrame, at: at(deadline + 0.05))
        #expect(sequence.firstFrameAt == nil && !sequence.covers(at: at(deadline + 0.05)))
        #expect(sequence.nextChange(after: at(deadline + 0.05)) == nil)
    }

    @Test(arguments: [LaunchSequence.Variant.reveal, .revealReduced])
    func lateInterruptsNeverExtendTheCover(_ variant: LaunchSequence.Variant) throws {
        for (event, reason) in [(LaunchSequence.Event.tap, LaunchSequence.Ending.tapped), (.scene(.inactive), .systemUI),
                                (.interrupted(.presentation), .interrupted(.presentation)),
                                (.interrupted(.purposeLaunch), .interrupted(.purposeLaunch))] {
            var waiting = active(variant, frame: nil)
            waiting.send(event, at: at(1.62))
            #expect(waiting.phase(at: at(1.62)) == .done && waiting.ending(at: at(2)) == reason)
            for time in variant == .reveal ? [1.62, 1.77, 3.95, 4.1] : [1.62, 1.77] {
                var sequence = active(variant, frame: 1.6)
                sequence.send(event, at: at(time))
                #expect(sequence.ending(at: at(time)) == reason)
                let removal = try #require(sequence.doneAt)
                let expected = variant == .reveal ? (time < 3.96 ? time + 0.25 : time) : (time < 1.7 ? time + 0.2 / 3 : time)
                #expect(abs(removal.timeIntervalSince(at(expected))) < 0.0001)
                #expect(!sequence.covers(at: at(variant == .reveal ? expected + 0.001 : 1.8)))
            }
        }
    }

    @Test func readyWhileArmedKeepsTheFirstSample() {
        var sequence = LaunchSequence(decision: LaunchPolicy.decide(.init(designDirectionResolved: false)), createdAt: origin)
        sequence.send(.contentReady, at: at(0.1))
        sequence.send(.scene(.active), at: at(0.2))
        sequence.send(.firstFrame, at: at(0.3))
        sequence.send(.contentReady, at: at(0.9))
        #expect(sequence.handOffStart == at(0.3).addingTimeInterval(2.36))
        #expect(sequence.variant == .reveal)
        #expect(!sequence.movesMark)
    }

    @Test(arguments: [LaunchSequence.Variant.reveal, .revealReduced])
    func lateActivationAndBackground(_ variant: LaunchSequence.Variant) {
        var armed = LaunchSequence(decision: .play(variant), createdAt: origin)
        var late = armed
        late.send(.scene(.active), at: at(5.1))
        #expect(late.ending(at: at(5.1)) == .skipped(.lateActivation))
        armed.send(.scene(.background), at: at(0.05))
        #expect(armed.ending(at: at(0.1)) == .skipped(.backgrounded))
        for time in [0.2, 1.7, 2.6] {
            var sequence = active(variant)
            sequence.send(.scene(.background), at: at(time))
            #expect(sequence.phase(at: at(time)) == .done)
            #expect(sequence.ending(at: at(time)) == (time < (variant == .reveal ? 2.46 : 1.7) ? .backgrounded : .finished))
            sequence.send(.scene(.active), at: at(3))
            #expect(sequence.phase(at: at(3)) == .done)
        }
    }

    @Test(arguments: [LaunchSequence.Variant.reveal, .revealReduced], [LaunchInterruption.purposeLaunch, .presentation])
    func purposeOrSheet(_ variant: LaunchSequence.Variant, _ reason: LaunchInterruption) {
        var armed = LaunchSequence(decision: .play(variant), createdAt: origin)
        armed.send(.interrupted(reason), at: at(0.05))
        #expect(armed.ending(at: at(0.1)) == .skipped(reason.skip))
        var playing = active(variant)
        playing.send(.interrupted(reason), at: at(0.2))
        #expect(playing.phase(at: at(0.2)) == .handingOff)
        #expect(playing.ending(at: at(0.5)) == .interrupted(reason))
        #expect(playing.phase(at: at(0.5)) == .done)
    }

    @Test func tapDoesNotFreezeTheDrawingOrStartAMatchedMove() {
        var sequence = active(.reveal)
        sequence.send(.tap, at: at(0.2))
        #expect(sequence.ending(at: at(0.2)) == .tapped)
        #expect(sequence.progress(at: at(0.3)) > sequence.progress(at: at(0.2)))
        #expect(sequence.phase(at: at(0.451)) == .done)
        #expect(!sequence.movesMark)
    }

    @Test func reducedHasOnlyFadesAndNoRootScale() {
        let reduced = active(.revealReduced)
        #expect(reduced.contentOpacity(at: at(0.1)) == 0)
        #expect((0.01...0.99).contains(reduced.contentOpacity(at: at(0.2))))
        #expect(reduced.contentOpacity(at: at(0.301)) == 1)
        for variant in [LaunchSequence.Variant.full, .reduced, .revealReduced, .reveal] {
            let sequence = active(variant)
            for phase in [LaunchSequence.Phase.armed, .playing, .handingOff, .done, .skipped] {
                let scaled = variant == .reveal && (phase == .armed || phase == .playing)
                #expect(sequence.rootScale(for: phase) == (scaled ? 0.97 : 1))
            }
        }
        var full = active(.reveal)
        full.send(.contentReady, at: at(0.2))
        #expect(full.handOffDuration == 0.60)
        full.send(.tap, at: at(0.25))
        #expect(full.handOffDuration == 0.25)
    }
}

@MainActor
struct LaunchRevealModelTests {
    private let clock = TestClock()
    private func advance(_ seconds: Double) async {
        clock.advance(by: .seconds(seconds))
        for _ in 0..<100 { await Task.yield() }
    }

    @Test(arguments: [false, true])
    func legacyHasNoMeasurementOrMeasurementDeadline(skip: Bool) async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(context: .init(hasLaunchArguments: skip), clock: clock, signposts: false,
                                        processStart: clock.now(), report: { samples.append($0) })
        #expect(model.sequence.decision == (skip ? .skip(.harness) : .play(.full)))
        #expect(!model.readyAction.isPending)
        if !skip {
            model.send(.scene(.active))
            model.send(.firstFrame)
            await advance(7)
        }
        await advance(0.01)
        #expect(!model.isOnScreen)
        #expect(clock.pendingDeadlines.isEmpty)
        model.readyAction.signal()
        await advance(11)
        #expect(samples.isEmpty)
    }

    @Test func legacyInterruptStillHandsOffWithoutReadiness() {
        let model = LaunchSequenceModel(decision: .play(.full), clock: clock, signposts: false)
        let interrupt = model.interruptAction
        model.send(.scene(.active))
        model.send(.firstFrame)
        model.readyAction.signal()
        #expect(model.sequence.contentReadyAt == nil)
        interrupt(.presentation)
        #expect(model.phase == .handingOff && model.ending == .interrupted(.presentation))
        #expect(!model.coversRoot && !model.movesFocusToRoot)
    }

    @Test(arguments: [false, true])
    func skippedDirectionOrPendingStillMeasures(resolved: Bool) async {
        var samples: [LaunchMeasurement] = []
        let context = LaunchContext(hasLaunchArguments: true, designDirection: resolved, designDirectionResolved: resolved)
        let model = LaunchSequenceModel(context: context, clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        let ready = model.readyAction
        #expect(ready.isPending)
        await advance(0.25)
        ready.signal()
        #expect(!ready.isPending)
        #expect(ready === model.readyAction)
        ready.signal()
        #expect(samples == [.init(content: 250, removal: -1)])
    }

    @Test func firstFrameStartsTheMinimumAndFocusWaitsForRemoval() async {
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        model.send(.scene(.active))
        model.send(.contentReady)
        await advance(0.2)
        model.send(.firstFrame)
        await advance(2.361)
        #expect(model.phase == .handingOff && model.coversRoot && !model.movesFocusToRoot)
        await advance(0.60)
        #expect(model.phase == .done && model.movesFocusToRoot)
        model.send(.scene(.active))
        #expect(!model.isOnScreen)
    }

    @Test func armedDeadlineWithoutAnyEvents() async {
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        await advance(4.999)
        #expect(model.phase == .armed)
        await advance(0.002)
        #expect(!model.isOnScreen && model.ending == .skipped(.lateActivation))
    }

    @Test(arguments: [false, true])
    func onlyExplicitDebugPlaybackCanPreviewWithoutTiming(explicit: Bool) async {
        let start = clock.now().addingTimeInterval(-2)
        var samples: [LaunchMeasurement] = []
        let context = LaunchContext(hasLaunchArguments: true, override: .play, designDirection: true)
        let model = LaunchSequenceModel(context: context, clock: clock, signposts: false, processStart: start,
                                        arguments: explicit ? ["Ryft", "-RyftLaunchSequence", "play"] : ["Ryft", "-demoMode", "YES"],
                                        report: { samples.append($0) })
        model.send(.scene(.active))
        if explicit { await advance(2.1) }
        model.send(.firstFrame)
        model.readyAction.signal()
        #expect(abs(model.sequence.timing.duration - 2.36) < 0.0001 && model.sequence.handOffDuration == 0.60)
        #expect(model.phase == .playing && model.sequence.revealFrame(at: clock.now().addingTimeInterval(0.25)).arcOpacity > 0)
        await advance(2.961)
        #expect(model.phase == .done && model.movesFocusToRoot)
        model.send(.scene(.active))
        #expect(!model.isOnScreen && clock.pendingDeadlines.isEmpty)
        #if DEBUG
        if explicit {
            #expect(samples.isEmpty)
            return
        }
        #endif
        #expect(model.sequence.processStart == start)
        #expect(samples == [.init(content: explicit ? 4100 : 2000, removal: explicit ? 7061 : 4961)])
    }

    #if DEBUG
    @Test func explicitPreviewKeepsAccessibilityAndSkips() async {
        let arguments = ["Ryft", "-RyftLaunchSequence", "play"]
        var samples: [LaunchMeasurement] = []
        let context = LaunchContext(hasLaunchArguments: true, override: .play, lowPower: true, designDirection: true)
        let model = LaunchSequenceModel(context: context, clock: clock, processStart: clock.now().addingTimeInterval(-2),
                                        arguments: arguments, report: { samples.append($0) })
        model.send(.scene(.active))
        await advance(2)
        model.send(.firstFrame)
        model.readyAction.signal()
        #expect(model.sequence.variant == .revealReduced && model.sequence.timing.duration == 0.75)
        #expect(model.sequence.revealFrame(at: clock.now()).reduced)
        model.send(.tap)
        await advance(0.201)
        #expect(!model.isOnScreen && model.ending == .tapped && samples.isEmpty)
        var background = context
        background.launchedInBackground = true
        let skipped = LaunchSequenceModel(context: background, clock: clock, processStart: clock.now(),
                                          arguments: arguments, report: { samples.append($0) })
        #expect(skipped.ending == .skipped(.backgroundLaunch) && samples.isEmpty)
    }
    #endif

    @Test func readinessAtTheTargetStillGetsTheRootFade() async {
        let start = clock.now()
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false)
        model.send(.scene(.active))
        model.send(.firstFrame)
        await advance(1.5)
        model.readyAction.signal()
        #expect(model.sequence.contentReadyAt == start.addingTimeInterval(1.5))
        #expect(model.phase == .playing && model.sequence.handOffStart == start.addingTimeInterval(2.36))
        await advance(0.861)
        #expect(model.phase == .handingOff && model.coversRoot && !model.movesFocusToRoot)
        #expect(model.sequence.handOffDuration == 0.60)
        await advance(0.60)
        #expect(!model.coversRoot && model.movesFocusToRoot)
    }

    @Test func lateReducedFrameReschedulesFromProcessStartAndReportsActualRemoval() async {
        let start = clock.now()
        clock.advance(by: .seconds(1))
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .play(.revealReduced), clock: clock, signposts: false, processStart: start,
                                        report: { samples.append($0) })
        model.send(.scene(.active))
        await advance(0.3)
        model.send(.firstFrame)
        await advance(0.34)
        #expect(model.phase == .handingOff && model.coversRoot)
        #expect(clock.pendingDeadlines == [start.addingTimeInterval(1.8)])
        await advance(0.205)
        #expect(!model.isOnScreen && !model.coversRoot)
        model.readyAction.signal()
        #expect(samples == [.init(content: 1845, removal: 1845)])
    }

    @Test func slowFrameDoesNotRebaseOrSimulateProductionMeasurements() async throws {
        let start = clock.now()
        await advance(1.3)
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(context: .init(designDirection: true), clock: clock, signposts: false,
                                        processStart: start, report: { samples.append($0) })
        model.send(.scene(.active))
        await advance(0.2)
        model.readyAction.signal()
        await advance(1.1)
        model.send(.firstFrame)
        await advance(2.361)
        #expect(model.phase == .handingOff && samples.isEmpty)
        let deadline = try #require(clock.pendingDeadlines.first)
        #expect(clock.pendingDeadlines.count == 1 && abs(deadline.timeIntervalSince(start) - 5.56) < 0.000001)
        await advance(0.68)
        #expect(model.phase == .done && samples == [.init(content: 1500, removal: 5641)])
    }

    @Test(arguments: [true, false])
    func readinessBeforeOrAfterRemovalIsReportedOnce(_ early: Bool) async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        model.send(.scene(.active))
        model.send(.firstFrame)
        await advance(0.5)
        if early { model.send(.contentReady) }
        #expect(samples.isEmpty)
        await advance(2.47)
        if !early {
            #expect(samples.isEmpty)
            await advance(1)
            model.send(.contentReady)
        }
        model.send(.contentReady)
        model.send(.scene(.background))
        await advance(12)
        #expect(samples == [.init(content: early ? 500 : 3970, removal: 2970)])
    }

    @Test(arguments: [false, true], [false, true])
    func missingContentTimesOutOrBackgrounds(background: Bool, hasFrame: Bool) async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .play(.reveal), clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        model.send(.scene(.active))
        if hasFrame { model.send(.firstFrame) }
        await advance(hasFrame ? 2.97 : 5.01)
        #expect(model.phase == (hasFrame ? .done : .skipped))
        await advance(9.99)
        #expect(samples.isEmpty)
        if background { model.send(.scene(.background)) }
        await advance(0.02)
        #expect(!model.readyAction.isPending)
        model.readyAction.signal()
        #expect(samples == [.init(content: -1, removal: hasFrame ? 2970 : -1)])
    }

    @Test func lateReadyCannotOvertakeASuspendedTimeout() async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .play(.revealReduced), clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        model.send(.scene(.active))
        model.send(.firstFrame)
        // Deliberately wake past the ceiling. Telemetry must retain the actual delay.
        await advance(2.01)
        clock.advance(by: .seconds(11))
        model.send(.contentReady)
        #expect(samples == [.init(content: -1, removal: 2010)])
    }

    @Test func aBackgroundLaunchEmitsNothingEvenWhenForegroundedLater() async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .skip(.backgroundLaunch), clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        #expect(samples.isEmpty)
        await advance(0.25)
        model.send(.scene(.active))
        model.send(.contentReady)
        model.send(.scene(.background))
        await advance(12)
        model.send(.contentReady)
        #expect(samples.isEmpty)
    }

    @Test func skippedWaitsForContentAndHasNoRemoval() async {
        var samples: [LaunchMeasurement] = []
        let model = LaunchSequenceModel(decision: .skip(.harness), clock: clock, signposts: false, processStart: clock.now(),
                                        report: { samples.append($0) })
        await advance(0.25)
        #expect(samples.isEmpty)
        model.send(.contentReady)
        model.send(.contentReady)
        #expect(samples == [.init(content: 250, removal: -1)])
    }
}
