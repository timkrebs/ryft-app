#if DEBUG
import SwiftUI

struct DirectionTrainFixture {
    let steps = 3125
    let stepGoal = 10000
    let stepPercent = 31
    let activeMinutes = 18
    let minuteGoal = 150
    let activePercent = 12
    let activityCount = 2
    let strengthTime = DateComponents(hour: 18, minute: 0)
    let runTime = DateComponents(hour: 7, minute: 40)
    let runDistance = 5.0
    let runMinutes = 28
    let pace = Duration.seconds(336)
    let performance = 13.4
    let performanceDelta = 12
    let week: [LocalizedStringKey] = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    // SVG 116:1013, knots in its 334 × 88 viewBox.
    let trend: [CGPoint] = [
        .init(x: 4, y: 70), .init(x: 40, y: 52), .init(x: 72, y: 44), .init(x: 104, y: 56),
        .init(x: 136, y: 62), .init(x: 172, y: 34), .init(x: 204, y: 40), .init(x: 236, y: 28),
        .init(x: 270, y: 46), .init(x: 300, y: 36), .init(x: 326, y: 22),
    ]
}

struct DirectionMealFixture {
    let title: LocalizedStringKey
    let foods: LocalizedStringKey
    let kcal: Int
    let badgeMinWidth: CGFloat
    let icon: DirectionIcon
}

struct DirectionFuelFixture {
    let eaten = 1845
    let burned = 2382
    let remaining = 537
    let meals = [
        DirectionMealFixture(title: "breakfast", foods: "greek_yogurt_berries_oats", kcal: 420,
                             badgeMinWidth: DirectionFuelMetrics.breakfastBadgeWidth, icon: .bowl),
        DirectionMealFixture(title: "lunch", foods: "chicken_bowl_quinoa_vegetables", kcal: 640,
                             badgeMinWidth: DirectionFuelMetrics.lunchBadgeWidth, icon: .fork),
        DirectionMealFixture(title: "dinner", foods: "salmon_rice_broccoli", kcal: 785,
                             badgeMinWidth: DirectionFuelMetrics.dinnerBadgeWidth, icon: .bowl),
    ]

    let macros: [(title: LocalizedStringKey, grams: Int, goal: Int, fill: CGFloat, tint: Color)]

    init(fatTint: Color = DirectionFuelMetrics.fat) {
        macros = [
            ("protein", 112, 160, 123.2 / 176, DirectionColor.strain),
            ("carbs", 198, 260, 134.031 / 176, DirectionColor.carbon),
            ("fat", 64, 90, 125.156 / 176, fatTint),
        ]
    }
}

struct DirectionHealthFixture {
    let restingHeartRate = 53
    let heartRateDelta = -3
    let oxygenPercent = 98
    let temperature = 36.5
    let temperatureDelta = -0.2
    // SVG 116:1394/1404/1449. Heights above the lowest point on each curve.
    let hrvTrend = [0, 6.9, 2.8, 11, 6.9, 15.1, 12.4, 17.9, 15.1, 22]
    let heartRateTrend = [22, 14.7, 19.6, 9.8, 14.7, 4.9, 9.8, 2.4, 7.3, 0]
    let temperatureTrend = [0, 4.5, 9, 15.7, 13.5, 18, 15.3, 11.7]
    // 116:1413/1430, in the 30 pt plots.
    let sleepBars: [CGFloat] = [8, 10, 9, 12, 14, 11, 18, 26, 20, 14, 16]
    let oxygenBars: [CGFloat] = [12, 16, 14, 20, 22, 18, 26, 24, 28, 22, 20]
}
#endif
