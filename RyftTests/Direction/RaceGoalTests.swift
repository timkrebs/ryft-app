#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor @Suite(.serialized) struct RaceGoalTests {
    @Test func changingDistanceRequiresANewTime() {
        let baseline = RaceDraft()
        #expect(baseline.changingCourse(to: 1) == baseline)
        #expect(baseline.changingCourse(to: -1) == baseline)
        #expect(baseline.targetTitle.contains("50"))
        for distance in [0, 2] {
            let next = baseline.changingCourse(to: distance)
            #expect(next.valid && next.target == 0)
            #expect(next.targetTitle == summit("race_goal_finish"))
            #expect(next.title.contains(next.distanceTitle) && next.title.contains(next.targetTitle))
            #expect(next.days == baseline.days && next.long == baseline.long)
            #expect(next.targetLabel(1) != next.targetLabel(2))
            #expect(!next.targetLabel(1).contains("50"))
        }
        #expect(RaceGoalRoute.route.currentPoint == CGPoint(x: 306, y: 38))
    }

    @Test func sameGoalShowsDifferentReplacementTerms() {
        let baseline = RaceDraft().approvalSummary
        for other in [RaceDraft(weeks: 10), RaceDraft(experience: 2), RaceDraft(limit: 30),
                      RaceDraft(light: true), RaceDraft(days: [1, 4, 6]), RaceDraft(long: 3)] {
            #expect(other.approvalSummary != baseline)
        }
    }

    @Test func startAdviceMatchesTraining() {
        var draft = RaceDraft()
        #expect(draft.total(1) == 95)
        #expect(draft.startExplanation == summit("race_goal_explain_regular", 45))
        draft.limit = 30
        draft.experience = 2
        #expect(draft.startExplanation == summit("race_goal_explain_often", 30))
        draft.light = true
        #expect(draft.startExplanation == summit("race_goal_explain_easy", 30))
        draft.experience = 0
        #expect(draft.startExplanation == summit("race_goal_explain_walk", 30))
        #expect(draft.run(1, 1)?.kind == .walk)
    }

    private func tap(_ id: String, _ host: HostedWindow) async throws {
        try await host.wait(id) { host.nodes().contains { $0.identifier == id } }
        let button = try #require(host.nodes().first { $0.identifier == id })
        try #require(button.activate())
        try await host.settle()
    }

    private func capture(_ host: HostedWindow, _ number: Int) async throws {
        let folder = DirectionSources.repo.appendingPathComponent("build/SummitReview")
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try await host.settle()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(bounds: host.window.bounds, format: format).image { _ in
            host.window.drawHierarchy(in: host.window.bounds, afterScreenUpdates: true)
        }
        try #require(image.pngData()).write(to: folder.appendingPathComponent("goal-\(number).png"))
    }

    private struct Harness: View {
        let model: SummitModel
        var body: some View {
            ScrollView {
                Group {
                    switch model.race.step {
                    case 0: RaceGoalPage(model: model)
                    case 1: RaceGoalStart(model: model)
                    default: RaceGoalSuccess(model: model)
                    }
                }.padding(14)
            }.background(DirectionColor.cloud).directionPresented().environment(\.directionQuietMotion, true)
        }
    }

    @Test func composerOpensConversationWithoutApplyingTheSuggestion() async throws {
        let model = SummitModel()
        let flow = model.race
        flow.begin()
        let original = flow.draft
        flow.talk.input = "   5 km   "
        try await HostedWindow.run(width: 390, height: 900, Harness(model: model)) { host in
            try await tap("race.goal.send", host)
            #expect(flow.chatting && flow.talk.turns.last?.input == "5 km")
            #expect(flow.draft == original && flow.active == nil)
        }
    }

    @Test func accessibleChoicesAndConfirmedWeek() async throws {
        let model = SummitModel()
        model.kind = .pli
        let flow = model.race
        flow.begin()
        let content = Harness(model: model)
        try await HostedWindow.run(width: 390, height: 1100, content) { host in
            try await capture(host, 0)
            try await tap("race.goal.distance.0", host)
            #expect(flow.draft.distance == 0 && flow.draft.target == 0)
            try await tap("race.goal.target.2", host)
            try await tap("race.goal.weeks.12", host)
            #expect(flow.draft.target == 2 && flow.draft.weeks == 12)
            flow.jump(1)
            try await capture(host, 3)
            try await tap("race.goal.experience.0", host)
            try await tap("race.goal.limit.30", host)
            try await tap("race.goal.light.1", host)
            #expect(flow.draft.experience == 0 && flow.draft.limit == 30 && flow.draft.light)
            flow.jump(2)
            await flow.confirm()
            #expect(flow.active == nil)
            await flow.confirm()
            #expect(flow.active == flow.draft && flow.step == 4)
            try await capture(host, 19)
            try await tap("race.unit.1", host)
            #expect(flow.detail == 1 && flow.week == 1)
        }
    }
}
#endif
