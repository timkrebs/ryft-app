#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct DawnWelcomeTests {
    @Test func sixIntervalsAndStaleTicks() {
        var rotation = DawnRotation(initial: nil)
        #expect(rotation.current == .pli && !rotation.paused)
        for kind in [CompanionKind.loop, .bloc, .moa, .pip, .zip, .pli] {
            let token = rotation.interval
            rotation.advance(ifCurrent: token)
            rotation.advance(ifCurrent: token)
            #expect(rotation.current == kind)
        }
        let beforeTouch = rotation.interval
        rotation.pause()
        rotation.advance(ifCurrent: beforeTouch)
        #expect(rotation.current == .pli)
        rotation.select(.zip)
        rotation.select(.moa)
        rotation.resume()
        rotation.advance(ifCurrent: beforeTouch)
        #expect(rotation.current == .moa)
        rotation.advance(ifCurrent: rotation.interval)
        #expect(rotation.current == .pip)
        #expect(DawnRotation(initial: .moa).paused)
    }

    @Test func scenesAndGoalSamples() {
        #expect(CompanionKind.allCases.map(\.dawnPose) == [.movement, .water, .training, .training, .morning, .review])
        #expect(DawnGoal.allCases.map(\.pose) == [.movement, .night, .training, .morning])
        #expect(DawnPanorama.drift(0, duration: 10) == 0)
        #expect(DawnPanorama.drift(10, duration: 10) == 26)
        #expect(DawnPanorama.drift(14, duration: 7) == 0)
        for goal in DawnGoal.allCases {
            #expect(goal.curve.currentPoint?.x == 340)
        }
        for language in ["de", "en"] {
            let locale = Locale(identifier: language)
            let keys = CompanionKind.allCases.flatMap { ["dawn_" + $0.rawValue, "dawn_quote_" + $0.rawValue] }
            let samples = DawnGoal.allCases.flatMap { ["dawn_goal_" + $0.rawValue, "dawn_value_" + $0.rawValue, "dawn_unit_" + $0.rawValue] }
            for key in keys + samples {
                let text = DirectionUnwiredNotice.localized(key, locale: locale)
                #expect(!text.isEmpty && text != key)
            }
        }
    }

    @Test func noChoiceUntilConfirmation() async throws {
        var choices: [CompanionKind?] = []
        var logins = 0
        let welcome = DawnWelcome(initial: nil, choose: { choices.append($0) }, login: { logins += 1 })
            .directionPresented().environment(\.directionQuietMotion, true).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, welcome) { host in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                host.nodes().first { $0.identifier == "direction.welcome." + id }
            }
            try await host.wait("Pli") { node("getStarted")?.label.contains("Pli") == true }
            #expect(node("pause") == nil)
            try await save(host, "welcome")
            for kind in CompanionKind.allCases {
                try #require(node(kind.rawValue)?.activate() == true)
                try await host.wait(kind.name) { node("getStarted")?.label.contains(kind.name) == true }
                #expect(choices.isEmpty)
            }
            try #require(node("existingAccount")?.activate() == true)
            #expect(logins == 1 && choices.isEmpty)
            try #require(node("getStarted")?.activate() == true)
            try #require(node("skip")?.activate() == true)
            #expect(choices == [.pip, nil])
        }
    }

    @Test func goalChoicesStayLocal() async throws {
        var goal = DawnGoal.fit
        var next = 0
        var later = 0
        let page = DawnGoalPage(kind: .pli, goal: Binding(get: { goal }, set: { goal = $0 }),
                                next: { next += 1 }, back: {}, deferGoal: { later += 1 })
            .directionPresented().environment(\.directionQuietMotion, true).environment(\.locale, Locale(identifier: "de_DE"))
        try await HostedWindow.run(width: 393, height: 852, page) { host in
            @MainActor func node(_ id: String) -> HostedWindow.Node? {
                host.nodes().first { $0.identifier == "direction.dawn.goal." + id }
            }
            try await host.wait("Goal") { node("next")?.label.contains("Pli") == true }
            for item in DawnGoal.allCases {
                try #require(node(item.rawValue)?.activate() == true)
                #expect(goal == item)
                #expect(next == 0 && later == 0)
            }
            try #require(node("later")?.activate() == true)
            try #require(node("next")?.activate() == true)
            #expect(next == 1 && later == 1)
        }
    }

    @Test func goalReview() async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        for goal in DawnGoal.allCases {
            let page = DawnGoalPage(kind: goal == .recovery ? nil : .pli, goal: .constant(goal), next: {}, back: {}, deferGoal: {})
                .directionPresented().environment(\.directionQuietMotion, true).environment(\.locale, Locale(identifier: "de_DE"))
            try await HostedWindow.run(width: 393, height: 852, page) { host in
                try await save(host, "goal-" + goal.rawValue)
            }
        }
    }

    private var folder: URL { DirectionSources.repo.appendingPathComponent("build/DawnReview") }

    private func save(_ host: HostedWindow, _ name: String) async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
