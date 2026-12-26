#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor struct PantryAccessibilityTests {
    @Test func largeTextAndQuietMotion() async throws {
        let model = SummitModel()
        model.kind = nil
        model.reduced = true
        let view = PantryStudio(model: model).directionPresented().environment(\.directionQuietMotion, true)
        try await HostedWindow.run(width: 375, height: 812, typeSize: .accessibility3, category: .accessibilityExtraLarge, view) { host in
            for tab in 0 ... 2 {
                model.pantry.go(tab)
                try await host.settle()
                let next = try #require(host.nodes().first { $0.identifier == "pantry.next" })
                #expect(next.frame.height >= 44)
                #expect(next.frame.maxY <= host.window.bounds.maxY + 1)
                let folder = DirectionSources.repo.appendingPathComponent("build/SummitReview")
                guard FileManager.default.fileExists(atPath: folder.path) else { continue }
                let format = UIGraphicsImageRendererFormat()
                format.scale = 2
                let shot = UIGraphicsImageRenderer(bounds: host.window.bounds, format: format).image { _ in
                    host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
                }
                try #require(shot.pngData()).write(to: folder.appendingPathComponent("menu-ax-\(tab).png"))
            }
        }
    }

    @Test func sharedCompanionAndTrainingOrigin() {
        let model = SummitModel()
        let flow = model.pantry
        model.plan.goal = 2
        flow.begin(goal: model.plan.goal)
        #expect(flow.draft.race == 2)
        flow.advance()
        flow.toggle(5)
        for kind in CompanionKind.allCases {
            model.kind = kind
            #expect(model.name == kind.name && flow.isChecked(5) && flow.messages.count == 1)
        }
        flow.close()
        flow.begin(day: 6, raceWeek: true, goal: 0, source: RaceDraft(distance: 0, weeks: 12))
        #expect(flow.failure == .missing && flow.phase == 1 && flow.day == 6)
        flow.recover()
        #expect(flow.draft.race == 2 && flow.messages.count == 1)
    }
}
#endif
