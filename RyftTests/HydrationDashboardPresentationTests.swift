import Foundation
import Testing
@testable import Ryft

@Suite("Hydration card presentation")
@MainActor
struct HydrationDashboardPresentationTests {
    private let locale = Locale(identifier: "en_US")

    @Test func progressClampsAtGoalAndKeepsTheActualTotal() {
        let value = HydrationDashboardPresentation(totalMl: 3_000, goal: .local(HydrationGuide.goal(bodyMassKg: nil, sweatMl: 0)))

        #expect(value.fraction == 1)
        #expect(value.progressText(locale: locale) == "3,000 of 2,500 ml")
    }

    @Test func servedAndOfflineGoalsIdentifyTheirSource() async {
        let rig = HydrationRig()
        rig.api.daily = HydrationDay(localDate: rig.today, totalMl: 0, volumeMl: 0, logCount: 0, caffeineMg: 0,
                                     goal: HydrationGoal(goalMl: 2_950, baseMl: 2_310, sweatMl: 640, bodyMassKg: 70,
                                                         fallback: false, sweatSource: "n2r", formulaVersion: "1.0.0"))
        await rig.store.refreshDaily()
        let served = HydrationDashboardPresentation(totalMl: 1_250, goal: rig.store.goal(for: rig.today))
        #expect(served.guideText(locale: locale) == "Guide value 2,950 ml")
        #expect(served.trainingText(locale: locale) == "2,310 + 640 from training")

        rig.env.connectivityMonitor.update(false)
        let offline = HydrationDashboardPresentation(totalMl: 1_250, goal: rig.store.goal(for: rig.today))
        #expect(offline.guideText(locale: locale) == "Estimated guide value 2,950 ml")
        #expect(offline.trainingText(locale: locale) == "2,310 + 640 from training")
    }

    @Test(arguments: [0, 400])
    func fallbackExplainsMissingWeightAndOnlyShowsPositiveTraining(_ sweat: Int) {
        let value = HydrationDashboardPresentation(totalMl: 0, goal: .local(HydrationGuide.goal(bodyMassKg: nil, sweatMl: sweat)))

        #expect(value.guideText(locale: locale) == (sweat == 0 ? "Guide value 2,500 ml (no weight)" : "Guide value 2,900 ml (no weight)"))
        #expect(value.trainingText(locale: locale) == (sweat == 0 ? nil : "2,500 + 400 from training"))
    }

    @Test(arguments: [0, 1_234])
    func reportsAppleHealthWaterOnlyWhenPositive(_ healthMl: Int) {
        let value = HydrationDashboardPresentation(totalMl: healthMl + 500, healthMl: healthMl,
                                                   goal: .local(HydrationGuide.goal(bodyMassKg: nil, sweatMl: 0)))

        #expect(value.healthText(locale: locale) == (healthMl == 0 ? nil : "1,234 ml from Apple Health"))
    }
}
