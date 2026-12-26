#if DEBUG
import SwiftUI
import Testing
import UIKit
@testable import Ryft

@MainActor
@Suite(.serialized)
struct SummitPlanTests {
    @Test func chaptersSetSundayButMetricsPreserveTheDay() {
        let plan = SummitPlan()
        #expect(plan.chapter == 0 && plan.metric == .distance && plan.reviewDay == 6)
        #expect(plan.distances == [0, 6, 0, 8, 0, 0, 10])
        #expect(plan.total(.distance) == 24)
        #expect(plan.total(.sleep) == 438)
        #expect(plan.total(.recovery) == 78)
        plan.moveChapter(-1)
        #expect(plan.chapter == 0)
        plan.reviewDay = 3
        plan.metric = .sleep
        #expect(plan.reviewDay == 3 && plan.values(.sleep)[3] == 445)
        plan.moveChapter(1)
        #expect(plan.reviewDay == 6 && plan.metric == .sleep && plan.values(.sleep)[6] == 398)
        plan.moveChapter(1)
        #expect(plan.reviewDay == 6 && plan.metric == .recovery && plan.values(.recovery)[6] == 80)
        plan.moveChapter(1)
        #expect(plan.chapter == 2)
        plan.moveChapter(-1)
        #expect(plan.chapter == 1 && plan.metric == .sleep)
        for tag in ["de", "en"] {
            let locale = Locale(identifier: tag)
            let metric = SummitPlan.Metric.distance
            #expect(metric.value(0, locale: locale) != metric.value(nil, locale: locale))
            #expect(metric.value(0, locale: locale) == "0 km")
            #expect(SummitPlan.Metric.sleep.value(438, locale: locale) == "7 h 18 min")
            #expect(SummitPlan.Metric.recovery.value(78, locale: locale).contains("%"))
        }
    }

    @Test(arguments: [0, 1, 2])
    func allEightWeeksUseTheSelectedRace(goal: Int) {
        let plan = SummitPlan()
        plan.chooseGoal(goal)
        let easy = 20 + 10 * goal
        let long = 30 + 15 * goal
        let tempo = easy + 10
        let sunday = [0, 5, 0, 5, 15, 20, 5, 0]
        #expect(plan.total(.distance) == [15, 24, 32][goal])
        #expect(plan.unit(4, 1).repeats == [2, 4, 6][goal])
        #expect(plan.canApply(2) == (goal != 0))
        for week in 1...8 {
            for i in [0, 4] { #expect(plan.unit(week, i) == .rest) }
            #expect(plan.unit(week, 2) == .mobility)
            #expect(plan.unit(week, 5) == .walk)
            if week == 3 {
                for day in [1, 3, 6] { #expect(plan.unit(week, day) == .logged(plan.distances[day])) }
                continue
            }
            if week == 4 {
                #expect(plan.unit(week, 1) == .intervals(tempo))
                #expect(plan.unit(week, 3) == .easy(easy))
            } else {
                let minutes = easy + [-5, 0, 0, 0, 5, 5, 0, -5][week - 1]
                #expect(plan.unit(week, 1) == .easy(minutes))
                let thursday: SummitPlan.Unit = week == 8 ? .easy(15) : .intervals(tempo)
                #expect(plan.unit(week, 3) == thursday)
            }
            let expected: SummitPlan.Unit = week == 8 ? .race : .long(long + sunday[week - 1])
            #expect(plan.unit(week, 6) == expected)
        }
        plan.moveWeek(-10)
        #expect(plan.week == 1)
        plan.moveWeek(10)
        #expect(plan.week == 8)
    }

    @Test func comparisonIsReadOnlyAndChangesAreIndependent() {
        let plan = SummitPlan()
        let history = (0..<7).map { plan.unit(3, $0) }
        #expect(plan.unit(5, 1, proposal: 4) == .easy(20))
        #expect(plan.unit(5, 1) == .easy(35))
        #expect(plan.delta(4) == -15)
        #expect(plan.apply(4, expected: 0))
        #expect(plan.week == 5 && plan.shortened && plan.unit(4, 1) == .intervals(40))
        for (id, value) in [SummitPlan.Unit.easy(30), .easy(20), .rest].enumerated() {
            let version = plan.revision
            #expect(plan.apply(id + 1, expected: version))
            #expect(!plan.apply(id + 1, expected: version))
            #expect(plan.unit(4, 1) == value && plan.unit(4, 3) == .intervals(40))
            #expect(plan.unit(5, 1) == .easy(20))
        }
        #expect(plan.apply(5, expected: plan.revision))
        #expect(plan.unit(5, 1) == .easy(35) && plan.unit(4, 1) == .rest)
        #expect(plan.apply(0, expected: plan.revision))
        #expect(plan.unit(4, 1) == .intervals(40) && plan.unit(4, 3) == .easy(30))
        #expect(history == (0..<7).map { plan.unit(3, $0) })
    }

    @Test func goalConflictAndCancelledEditsPreserveTheCurrentPlan() {
        let model = SummitModel()
        let plan = model.plan
        #expect(plan.apply(2, expected: 0))
        let version = plan.revision
        model.present(.goal)
        model.close()
        #expect(plan.revision == version && plan.adjustment == 2)
        model.present(.weeks)
        model.present(.unit)
        model.back()
        #expect(model.current == .weeks)
        plan.chooseGoal(2)
        #expect(!plan.apply(1, expected: version))
        #expect(plan.unit(4, 1) == .intervals(50))
        #expect(plan.adjustment == 0 && !plan.shortened)
    }

    @Test func planViews() async throws {
        let directory = DirectionSources.repo.appendingPathComponent("build/SummitReview")
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        let model = SummitModel()
        model.reduced = true
        for id in 0...7 {
            let content = ScrollView {
                VStack(spacing: 10) {
                    switch id {
                    case 0: SummitTraining(model: model)
                    case 1...3: SummitReview(model: model)
                    case 4: SummitPlanDetail(model: model, route: .weeks)
                    case 5: SummitPlanDetail(model: model, route: .unit)
                    case 6: SummitPlanDetail(model: model, route: .proposal(1))
                    default: SummitPlanDetail(model: model, route: .proposal(4))
                    }
                }.padding(15)
            }
            .background(DirectionColor.cloud)
            .environment(\.directionQuietMotion, true)
            .directionPresented()
            try await HostedWindow.run(width: 377, height: 825, content) { host in
                try await host.settle()
                let rect = host.window.bounds
                let shot = UIGraphicsImageRenderer(bounds: rect).image { _ in
                    host.window.drawHierarchy(in: rect, afterScreenUpdates: true)
                }
                try #require(shot.pngData()).write(to: directory.appendingPathComponent("plan-native-\(id).png"))
            }
            if (1...2).contains(id) { model.plan.moveChapter(1) }
        }
    }
}
#endif
