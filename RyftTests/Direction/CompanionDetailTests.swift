#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct CompanionDetailTests {
    private typealias Progress = CompanionDetailProgress

    @Test func cumulativeProgressUsesTheDisplayedTarget() {
        var sample = CompanionSample(kind: .pli, mode: .illustrated)
        let progress = Progress(sample: sample, override: nil)
        #expect(progress.current == 480)
        #expect(progress.target == 500)
        #expect(progress.fraction == 0.96)
        #expect(progress.next == 10)
        sample.advance()
        let next = Progress(sample: sample, override: nil)
        #expect(next.current == 500)
        #expect(next.target == 600)
        #expect(next.fraction == 500.0 / 600)
        #expect(next.next == 11)
    }

    @Test func missingOrInvalidXPAndFinalLevel() {
        for level in [1, 9, 10, 29] {
            let progress = Progress(level: level)
            #expect(progress.next == level + 1)
            #expect(progress.fraction == nil)
        }
        let maximum = Progress(level: 30, current: 2000, target: 2000)
        #expect(maximum.next == nil)
        #expect(maximum.fraction == nil)
        #expect(Progress(level: 9, current: 100, target: 0).fraction == nil)
        #expect(Progress(level: 9, current: 501, target: 500).fraction == nil)
        #expect(Progress(level: 9, current: 0, target: 500).fraction == 0)
        #expect(Progress(sample: CompanionSample(), override: 29).fraction == nil)
    }

    @Test(arguments: CompanionKind.allCases)
    func previewHasFiveNamedFormsAndCannotAwardXP(kind: CompanionKind) {
        let sample = CompanionSample(kind: kind, mode: .illustrated)
        let progress = Progress(sample: sample, override: nil)
        var form: CompanionDetail.Form? = .init(id: 1)
        for level in [1, 5, 10, 20, 30] {
            #expect(form?.id == level)
            #expect(progress.unlocked(level) == (level <= 9))
            if let key = form?.key(kind) {
                for language in ["de", "en"] {
                    #expect(DirectionDetailFormat.text(key, locale: Locale(identifier: language)) != key)
                }
            }
            form = form?.next
        }
        #expect(form == nil)
        #expect(sample.kind == kind && sample.level == 9 && sample.total == 480)
    }

    @Test func goalsRequireExplicitInputsAndWaterIsReversible() {
        #expect(CompanionDetailGoals().movement == nil)
        #expect(CompanionDetailGoals().water == nil)
        #expect(CompanionDetailGoals(steps: 100, target: 0).movement == nil)
        #expect(CompanionDetailGoals(steps: 0, target: 8000).movement == 0)
        let water = CompanionWaterPreview()
        let goals = CompanionDetailGoals.preview(water: water)
        #expect(goals.movement == 80)
        let start = ContinuousClock.now
        water.toggle(now: start)
        water.toggle(now: start.advanced(by: .milliseconds(50)))
        #expect(goals.water?.milliliters == 1450)
        water.toggle(now: start.advanced(by: .seconds(1)), succeeds: false)
        #expect(water.failed && water.milliliters == 1450)
        water.toggle(now: start.advanced(by: .seconds(2)))
        #expect(!water.failed && water.milliliters == 1200)
    }

    @Test(arguments: [false, true])
    func panoramaAndAccessibleActions(large: Bool) async throws {
        let sample = CompanionSample(kind: .pli, mode: .illustrated, motion: false)
        let view = CompanionDetail(data: DirectionDeviceFixtures.device.today, goals: .preview(water: CompanionWaterPreview()))
            .environment(\.companionSample, .constant(sample))
            .environment(\.companionDay, CompanionDayContext(previewMinute: 910))
            .environment(\.directionQuietMotion, true)
            .environment(\.locale, Locale(identifier: large ? "en_US" : "de_DE"))
            .directionPresented()
        try await HostedWindow.run(width: large ? 320 : 391, height: 900,
                                   typeSize: large ? .accessibility2 : .large,
                                   category: large ? .accessibilityLarge : .large, view) { host in
            try await host.wait("change") { host.nodes().contains { $0.identifier == "companion.detail.change" } }
            let change = try #require(host.nodes().first { $0.identifier == "companion.detail.change" })
            #expect(change.frame.width >= 44 && change.frame.height >= 44)
            #expect(change.frame.minX >= 0 && change.frame.maxX <= (large ? 320 : 391))
            let folder = DirectionSources.repo.appendingPathComponent("build/DetailsReview")
            guard FileManager.default.fileExists(atPath: folder.path) else { return }
            try await host.settle()
            let image = UIGraphicsImageRenderer(bounds: host.window.bounds).image { _ in
                host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
            }
            let filename = large ? "companion-accessible.png" : "companion-reference.png"
            try #require(image.pngData()).write(to: folder.appendingPathComponent(filename))
        }
    }
}
#endif
