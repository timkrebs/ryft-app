#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
@Suite("Dawn XP lesson", .serialized)
struct DawnXPTests {
    @Test func oneTimelineAndRepeat() {
        var example = DawnXPExercise.ready
        #expect(example.points == 490 && example.level == 9 && example.fraction == 0.9)
        example.tap(quiet: false)
        example.advance(to: 380)
        example.tap(quiet: false)
        #expect(example.elapsed == 380 && example.points == 495 && example.level == 9)
        #expect(abs(example.fraction - 0.95) < 0.00001)
        example.advance(to: 650)
        #expect(example.lime == 1)
        example.advance(to: 759)
        #expect(example.points == 499 && example.level == 9 && example.scale == 1)
        example.advance(to: 760)
        #expect(example.points == 500 && example.level == 10 && example.fraction == 1)
        #expect(example.scale == 0.72 && example.opacity == 0.2)
        example.advance(to: 1_057)
        #expect(abs(example.scale - 1.13) < 0.00001)
        example.advance(to: 1_300)
        #expect(example == .complete && example.scale == 1 && example.opacity == 1)
        example.tap(quiet: false)
        #expect(example == .ready && example.points == 490 && example.lime == 0)
    }

    @Test func interruptionAndQuietMode() {
        var example = DawnXPExercise.ready
        example.tap(quiet: false)
        example.advance(to: 500)
        example.interrupt()
        example.advance(to: 1_300)
        #expect(example == .ready)
        example.tap(quiet: false)
        example.advance(to: 900)
        example.interrupt()
        #expect(example == .complete && example.level == 10 && example.scale == 1)
        example.tap(quiet: true)
        #expect(example == .ready)
        example.tap(quiet: true)
        #expect(example == .complete && example.points == 500 && !example.running)
    }

    @Test func formsAndGoals() {
        #expect(CompanionDrawing.levels == [1, 5, 10, 20, 30])
        for kind in CompanionKind.allCases {
            for level in 1...30 {
                let drawing = CompanionDrawing(kind: kind, level: level, pose: .celebrate, seconds: 1.3)
                let expected = [1, 5, 10, 20, 30].last { $0 <= level }
                #expect(CompanionDrawing.levels[drawing.stage] == expected)
            }
        }
        #expect(DawnGoal.allCases.count == 4)
        for language in ["de", "en"] {
            let locale = Locale(identifier: language)
            var seen = Set<String>()
            for goal in DawnGoal.allCases {
                for key in [goal.exerciseKey, goal.suggestionKey] {
                    let title = DirectionDetailFormat.text(key, locale: locale)
                    #expect(!title.isEmpty && title != key)
                    seen.insert(title)
                }
            }
            #expect(seen.count == 8)
        }
    }

    @Test func quietLessonAndIndependentNavigation() async throws {
        var stages = 0, signup = 0
        let lesson = DawnXPPage(kind: .pli, goal: .strength, stages: { stages += 1 }, signup: { signup += 1 }, back: {})
            .directionPresented().environment(\.directionQuietMotion, true).environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 375, height: 812, lesson) { window in
            @MainActor func node(_ part: String) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.dawn.xp." + part }
            }
            try await window.wait("initial example") { node("points")?.label.contains("490") == true }
            #expect(node("stages")?.isEnabled == true && node("signup")?.isEnabled == true)
            try #require(node("task")?.activate() == true)
            try await window.wait("finished example") { node("points")?.label.contains("500") == true }
            #expect(stages == 0 && signup == 0)
            try #require(node("task")?.activate() == true)
            try await window.wait("repeat returns to ready") { node("points")?.label.contains("490") == true }
            try #require(node("stages")?.activate() == true)
            try #require(node("signup")?.activate() == true)
            #expect(stages == 1 && signup == 1)
        }
    }

    @Test func previewChangesOnlyTheLocalSelection() async throws {
        var signup = 0
        let view = DawnStagesPage(kind: .zip, goal: .recovery, change: {}, signup: { signup += 1 }, back: {})
            .directionPresented().environment(\.directionQuietMotion, true).environment(\.scenePhase, .active)
        try await HostedWindow.run(width: 320, height: 640, view) { window in
            @MainActor func form(_ level: Int) -> HostedWindow.Node? {
                window.nodes().first { $0.identifier == "direction.dawn.stages.level.\(level)" }
            }
            try await window.wait("starts at level one") { form(1)?.isSelected == true }
            for level in [5, 10, 20, 30] {
                let target = try #require(form(level))
                #expect(target.frame.height >= 44 && target.frame.width >= 44)
                try #require(target.activate())
                try await window.wait("preview selected") { form(level)?.isSelected == true }
                #expect(form(1)?.isSelected == false)
            }
            #expect(signup == 0)
            let button = try #require(window.nodes().first { $0.identifier == "direction.dawn.stages.signup" })
            try #require(button.activate())
            #expect(signup == 1)
        }
    }
}
#endif
