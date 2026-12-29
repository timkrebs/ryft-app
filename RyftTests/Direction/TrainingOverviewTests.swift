#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct TrainingOverviewTests {
    private let locale = Locale(identifier: "de_DE")

    private func week(_ minutes: [Int?]) -> DirectionTrainData {
        let known = minutes.compactMap { $0 }
        let total = known.isEmpty ? nil : known.reduce(0, +)
        var data = DirectionTrainData(steps: 6400, stepGoal: 10000, stepPercent: 64, activeMinutes: total, minuteGoal: 150,
                                      activePercent: total.map { $0 * 100 / 150 }, activities: [], performance: 12, performanceDelta: nil,
                                      comparisonDays: 7, week: ["So", "Mo", "Di", "Mi", "Do", "Fr", "Sa"],
                                      dailyStrain: [10, nil, nil, nil, nil, nil, 14], dailyMinutes: minutes, live: true)
        data.dailySteps = [nil, 0, nil, 100, nil, nil, 32]
        return data
    }

    @Test func rollingGoalDistinguishesZeroFromPartialAndMissing() {
        let full = week([8, 25, 0, 16, 19, 8, 42])
        #expect(full.remainingMinutes == 32)
        #expect(full.trainingTitle(locale) == "Noch 32 min zum Ziel")
        #expect(TrainingMetric.steps.values(full) == [nil, 0, nil, 100, nil, nil, 6400])
        #expect(TrainingMetric.minutes.values(full) == [8, 25, 0, 16, 19, 8, 42])
        #expect(week([8, 25, 0, 16, 19, 8, 142]).remainingMinutes == 0)
        #expect(week(Array(repeating: 0, count: 7)).remainingMinutes == 150)
        let partial = week([8, 25, nil, 16, 19, 8, 42])
        #expect(partial.remainingMinutes == nil)
        #expect(partial.basis(locale).contains("6 von 7"))
        #expect(week([]).activeMinutes == nil)
        #expect(week([]).trainingTitle(locale) == "Bereit für dein Training?")
    }

    @Test func trainingViews() async throws {
        let data = week([8, 25, 0, 16, 19, 8, 42])
        let companion = TrainingCompanion(CompanionSample(kind: .pli, mode: .illustrated, motion: false), level: 9)
        let content = DirectionTrain(data: data).trainingWeek(data: data).padding(14).directionPresented()
            .environment(\.locale, locale).environment(\.trainingCompanion, companion).environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 393, height: 900, content) { host in
            try await host.wait("ring") { host.nodes().contains { $0.identifier == "direction.train.minutes" } }
            try await capture(host, name: "partial")
        }
        let input = DirectionRecordingInput(title: { _ in "Laufen" }, hasGPS: true, usesSpeed: false, startedAt: { .now },
                                            paused: { false }, reading: { _ in
                                                .init(seconds: 4342, signal: .active, distance: 0, secondsPerKilometre: nil, metresPerSecond: nil)
                                            }, trace: { nil }, start: { _, _ in }, pause: { _ in }, resume: { _ in },
                                            finish: { _ in }, save: { _, _ in false }, close: {}, minimize: {})
        let page = DirectionRecordingPage(input: input).directionPresented()
            .environment(\.locale, locale).environment(\.trainingCompanion, companion)
        try await HostedWindow.run(width: 393, height: 852, page) { host in
            try await host.wait("clock") { host.nodes().contains { $0.identifier == "direction.recording.elapsed" } }
            #expect(input.reading(.now)?.rate(speed: false, locale: locale) == nil)
            try await capture(host, name: "cardio")
        }
    }

    private func capture(_ host: HostedWindow, name: String) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/TrainReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.waitForTransitions()
        try await host.settle()
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
    }
}
#endif
