import Testing
@testable import Ryft

struct CrewSchedulerTests {
    #if DEBUG
    @Test func evolutionRequiresAnActualNewForm() {
        for threshold in [5, 10, 20, 30] {
            #expect(CrewEvolution.crossesStage(from: threshold - 1, to: threshold))
            #expect(!CrewEvolution.crossesStage(from: threshold, to: threshold))
            #expect(!CrewEvolution.crossesStage(from: threshold, to: threshold - 1))
        }
        #expect(CrewEvolution.crossesStage(from: 4, to: 30))
        #expect(!CrewEvolution.crossesStage(from: 30, to: 31))
    }
    #endif

    @Test func noMorningPropsDuringSelection() {
        for kind in CompanionKind.allCases {
            for pose in [CompanionPose.idle, .celebrate] {
                let frame = CrewFrame.sample(kind, 12, pose, 0)
                #expect(frame.t == -1)
                #expect(frame.mode == -1)
            }
        }
    }

    private func advance(_ scheduler: inout CrewScheduler, frames: Int, fps: Int = 60) {
        for _ in 0..<frames { scheduler.advance(by: 1 / Double(fps)) }
    }

    @Test(arguments: [1, 5, 12, 20, 30])
    func allScenes(level: Int) {
        var count = 0
        for kind in CompanionKind.allCases {
            for pose in CompanionPose.day {
                var scheduler = CrewScheduler(kind: kind, level: level, pose: pose)
                count += scheduler.gestures.count
                for gesture in scheduler.gestures {
                    scheduler.trigger(gesture.key)
                    #expect(scheduler.frame.gesture == gesture.key)
                    #expect(scheduler.rate == 1)
                    advance(&scheduler, frames: Int((gesture.duration * 60).rounded(.up)))
                    #expect(scheduler.gesture == nil)
                    #expect(scheduler.rate == 1)
                    #expect((0..<6).contains(scheduler.phase))
                }
            }
        }
        #expect(count == (level >= 10 ? 61 : 60))
    }

    @Test func pliMovementIsUntouched() {
        var scheduler = CrewScheduler(kind: .pli, level: 12, pose: .movement, mode: .preview)
        scheduler.trigger()
        advance(&scheduler, frames: 600)
        #expect(scheduler.previous == nil)
        #expect(scheduler.delay.isInfinite)
        #expect(abs(scheduler.phase - 3.3) < 1e-10)
    }

    @Test func accessoriesRequireTheirStage() {
        for level in [1, 4, 5, 9, 10, 19, 20, 29, 30] {
            var scheduler = CrewScheduler(kind: .pli, level: level, pose: .training)
            scheduler.trigger("band")
            #expect((scheduler.gesture != nil) == (level >= 10))
        }
    }

    @Test func repeatableAcrossRefreshRates() {
        func sample(_ fps: Int, half: Bool = false) -> CrewScheduler {
            var scheduler = CrewScheduler(kind: .pli, level: 10, pose: .training, mode: .preview, seed: 98)
            scheduler.halfSpeed = half
            advance(&scheduler, frames: fps * (half ? 40 : 20), fps: fps)
            return scheduler
        }
        let reference = sample(60)
        for other in [sample(30), sample(120), sample(60, half: true)] {
            #expect(other.phase == reference.phase)
            #expect(other.gesture == reference.gesture)
            #expect(other.previous == reference.previous)
            #expect(other.delay == reference.delay)
            #expect(other.age == reference.age)
        }
    }

    @Test func ratesAtGesturePeak() {
        let cases: [(CompanionKind, CompanionPose, String, Double)] = [
            (.pli, .training, "air", 0.04), (.pli, .review, "think", 0.04), (.pli, .morning, "look", 1),
            (.zip, .training, "g031", 1.32), (.zip, .movement, "g010", 0.88), (.loop, .movement, "g210", 0.97),
            (.bloc, .training, "g330", 0.57), (.moa, .training, "g430", 0.68), (.pip, .movement, "g510", 0.82),
            (.moa, .night, "g450", 1), (.pip, .review, "g540", 0.14)
        ]
        for (kind, pose, key, target) in cases {
            var scheduler = CrewScheduler(kind: kind, level: 12, pose: pose)
            scheduler.trigger(key)
            advance(&scheduler, frames: 48)
            #expect(scheduler.gesture?.key == key)
            #expect(abs(scheduler.rate - target) < 1e-12)
        }
    }

    @Test func previewOnlyShortensTheCurrentGestureAndKeepsLatestTap() {
        for mode in [CrewScheduler.Mode.preview, .home] {
            var scheduler = CrewScheduler(kind: .pli, level: 12, pose: .training, mode: mode)
            scheduler.trigger("band")
            scheduler.trigger("air")
            scheduler.trigger("look")
            scheduler.trigger("invalid")
            scheduler.automatic = false
            #expect(scheduler.pending?.key == "look")
            advance(&scheduler, frames: 66)
            #expect(scheduler.gesture?.key == (mode == .preview ? "look" : "band"))
            advance(&scheduler, frames: 600)
            #expect(scheduler.pending == nil)
            #expect(scheduler.gesture == nil)
            #expect(scheduler.previous == "look")
        }
    }

    @Test func windowsAndIntervals() {
        for pose in [CompanionPose.morning, .water, .review, .night] {
            var scheduler = CrewScheduler(kind: .zip, level: 1, pose: pose)
            let multiplier = pose == .night ? 2.0 : 1
            #expect((8...15).contains(scheduler.delay / multiplier))
            scheduler.seek(1)
            #expect(scheduler.ready == (pose == .review || pose == .night))
            scheduler.seek(5.5)
            #expect(scheduler.ready == (pose != .review))
            #expect((25...50).contains(scheduler.delay / multiplier))
            scheduler.trigger()
            let first = scheduler.gesture
            advance(&scheduler, frames: 120)
            #expect((25...50).contains(scheduler.delay / multiplier))
            scheduler.trigger()
            #expect((scheduler.gesture == first) == (scheduler.gestures.count == 1))
        }
    }

    @Test func spontaneousGestureWaitsForSafeWindow() {
        var scheduler = CrewScheduler(kind: .zip, level: 1, pose: .water, mode: .preview)
        advance(&scheduler, frames: 298)
        #expect(scheduler.previous == nil)
        advance(&scheduler, frames: 2)
        #expect(scheduler.gesture?.key == "g020")
        advance(&scheduler, frames: 120)
        #expect((3.6...7.7).contains(scheduler.delay))
    }

    @Test func suspensionAndSceneReplacement() {
        let before = CrewScene(kind: .pli, level: 12, pose: .training)
        let after = CrewScene(kind: .loop, level: 1, pose: .water)
        var player = CrewPlayback(scene: before, automatic: false, seed: 42)
        player.react(CrewReaction("air"))
        player.react(CrewReaction("look"))
        player.change(to: after, animated: true)
        player.tick(0)
        player.tick(0.06)
        #expect(player.frame.kind == .pli)
        #expect(player.opacity == 0.5)
        #expect(player.scheduler.pending == nil)
        player.tick(0.12)
        #expect(player.frame.kind == .loop)
        #expect(player.frame.gesture == nil)
        #expect(player.opacity == 0)
        for i in 3...5 { player.tick(Double(i) * 0.06) }
        #expect(player.opacity > 0.999)
        player.react(CrewReaction())
        player.suspend()
        let phase = player.frame.phase
        player.tick(8000)
        #expect(player.frame.phase == phase)
        #expect(player.frame.gesture == nil)
        player.change(to: before, animated: false)
        #expect(player.frame.kind == .pli)
        #expect(player.opacity == 1)
        #expect(player.scheduler.automatic == false)
    }

    @Test func clockDoesNotCatchUpAfterBackgrounding() {
        var clock = CrewClock()
        #expect(clock.sample(1) == 0)
        #expect(clock.sample(1.25) == 0.25)
        clock.pause()
        #expect(clock.sample(300) == 0)
        var scheduler = CrewScheduler(kind: .zip, level: 1, pose: .movement)
        scheduler.advance(by: 4)
        scheduler.advance(by: .nan)
        #expect(abs(scheduler.phase - 0.07 * scheduler.speed) < 1e-10)
    }
}
