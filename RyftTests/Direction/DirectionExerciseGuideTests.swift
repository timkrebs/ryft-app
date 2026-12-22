#if DEBUG
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct DirectionExerciseGuideTests {
    @Test(arguments: ["en", "de"])
    func localizedControlsAndProfileArtwork(language: String) async throws {
        let locale = Locale(identifier: language)
        let guide = DirectionExerciseGuide(title: language == "de" ? "Kurzhantel-Curl" : "Dumbbell curl",
                                           muscle: language == "de" ? "Bizeps" : "Biceps")
            .environment(\.directionAthlete, language == "de" ? .female : .male)
            .environment(\.locale, locale)
            .directionPresented()
        try await HostedWindow.run(width: 402, height: 874, guide) { window in
            let reset = language == "de" ? "Startbild" : "First frame"
            let scrub = language == "de" ? "Bewegung durchgehen" : "Scrub movement"
            try await window.wait("localized guide") { window.nodes().contains { $0.label == reset && $0.traits.contains(.button) } }
            let ground = try #require(window.pixel(at: CGPoint(x: 8, y: 120)))
            #expect(ground.r > 0.96 && ground.g > 0.96 && ground.b > 0.96)
            let slider = try #require(window.nodes().first { $0.label == scrub && $0.traits.contains(.adjustable) })
            let initial = try #require(slider.value)
            #expect(initial.contains("0"))
            if let folder = ProcessInfo.processInfo.environment["RYFT_MOTION_A_SHOTS"] {
                let image = UIGraphicsImageRenderer(bounds: window.window.bounds).image { _ in
                    window.window.drawHierarchy(in: window.window.bounds, afterScreenUpdates: true)
                }
                let url = URL(fileURLWithPath: folder).appendingPathComponent("guide-\(language).png")
                try #require(image.pngData()).write(to: url)
            }
            slider.increment()
            try await window.wait("manual frame") { window.nodes().contains { $0.label == scrub && $0.value != initial } }
            let button = try #require(window.nodes().first { $0.label == reset })
            #expect(button.activate())
            try await window.wait("reset to start") { window.nodes().contains { $0.label == scrub && $0.value == initial } }
        }
    }

    @Test func exactBuiltInCurlOnly() {
        func eligible(_ slug: String, custom: Bool = false, region: String = "biceps") -> Bool {
            DirectionExerciseTarget(name: "Bizeps", region: region, slug: slug, custom: custom).showsCurl
        }
        #expect(eligible("dumbbell-curl"))
        #expect(!eligible("dumbbell-curl", custom: true))
        #expect(!eligible("incline-dumbbell-curl"))
        #expect(!eligible("dumbbell-curl", region: "triceps"))
        #expect(!eligible(""))
    }

    @Test func muscleCoverage() {
        for muscle in Muscle.allCases {
            #expect(DirectionExerciseTarget(name: "", region: muscle.rawValue, slug: "", custom: false).studioKey != nil)
        }
        #expect(DirectionExerciseTarget(name: "", region: "unknown", slug: "", custom: false).studioKey == nil)
    }

    @Test func playbackIsManualAndStopsAtEnd() {
        var state = DirectionCurlPlayback()
        state.advance(seconds: 1)
        #expect(state.progress == 0)
        #expect(state.angle == 78)
        state.toggle()
        state.halfSpeed = true
        state.advance(seconds: 3.6)
        #expect(state.angle == -55)
        state.toggle()
        state.advance(seconds: 2)
        #expect(state.progress == 0.5)
        state.toggle()
        state.advance(seconds: 4)
        #expect(!state.playing)
        #expect(state.progress == 1)
        state.toggle()
        #expect(state.progress == 0)
        #expect(state.playing)
        state.seek(0.75)
        #expect(!state.playing)
        #expect(state.progress == 0.75)
        state.seek(0)
        #expect(state.progress == 0)
    }
}
#endif
