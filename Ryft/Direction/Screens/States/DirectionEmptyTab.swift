import SwiftUI

enum DirectionEmptyJournal: String { case train, fuel, health }

struct DirectionEmptyTab: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let tab: DirectionEmptyJournal
    /// The goals the empty train tiles count towards, and the meals the empty Fuel offers.
    let trainData: DirectionTrainData
    let fuelData: DirectionFuelData
    /// What an empty count shows.
    let emptyCount: Int
    var showDevice: () -> Void = {}
    @Environment(\.directionOpen) private var open

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            switch tab {
            case .train: train
            case .fuel: fuel
            case .health:
                DirectionEmptyState(title: Text("your_measurements_appear_here", tableName: "Direction"),
                                    message: Text("after_your_first_night_with_a_device_hrv_res", tableName: "Direction"),
                                    icon: .pulse, layout: .health, action: ("check_devices", { open(.devices) }))
            }
        }
    }

    @ViewBuilder private var train: some View {
        DirectionDetailPair {
            DirectionMetricTile("steps", icon: .walk, value: emptyCount.formatted(),
                                unit: DirectionDetailFormat.text("of_step_goal", trainData.stepGoal.formatted()), delta: "", state: nil)
            DirectionMetricTile("active_time", icon: .clock, value: emptyCount.formatted(),
                                unit: DirectionDetailFormat.text("of_minutes_target", trainData.minuteGoal.formatted()), delta: "", state: nil)
        }
        DirectionEmptyState(title: Text("no_activity_yet", tableName: "Direction"),
                            message: Text("start_a_workout_or_add_one_you_did_earlier", tableName: "Direction"), icon: .dumbbell,
                            layout: .train, heading: "today", action: ("start_workout", {
                                showDevice()
                                open(.selectActivity)
                            }))
        DirectionDetailCard(height: DirectionStateMetrics.trendHeight) {
            Text("strain_performance", tableName: "Direction").directionText(.cardTitle)
                .frame(minHeight: DirectionStateMetrics.trendTitleSlot, alignment: .top)
            Text("your_trend_appears_after_your_first_workout", tableName: "Direction").directionText(.label)
                .foregroundStyle(DirectionColor.muted).frame(minHeight: DirectionStateMetrics.trendBodySlot, alignment: .top)
            Capsule().fill(DirectionColor.cloud).frame(height: DirectionStateMetrics.nightBarHeight).accessibilityHidden(true)
        }
    }

    @ViewBuilder private var fuel: some View {
        DirectionEmptyState(title: Text("nothing_logged_yet", tableName: "Direction"),
                            message: Text("log_your_first_meal_to_see_today_s_balance", tableName: "Direction"),
                            icon: .bowl, layout: .fuel, heading: "daily_balance", action: ("log_meal", showDevice))
        DirectionCard {
            VStack(spacing: 0) {
                let meals = fuelData.meals
                ForEach(meals.indices, id: \.self) { index in
                    DirectionSettingsRow(meals[index].title, icon: .fork,
                                         subtitle: typeSize.isAccessibilitySize ? DirectionDetailFormat.text("add") : nil,
                                         value: typeSize.isAccessibilitySize ? nil : "add", accessory: .readout)
                        .directionProfileDivider(after: index != meals.indices.last, leading: DirectionSpacing.cardPadding + DirectionHeight.hitArea)
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    let device = DirectionDeviceFixtures.device
    DirectionTabPage(.train, day: device.day) {
        DirectionEmptyTab(tab: .train, trainData: device.trainData, fuelData: device.fuelData, emptyCount: DirectionStateFixtures.data.emptyCount)
    }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
