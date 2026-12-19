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
            case .train: DirectionEmptyTrain(data: trainData, emptyCount: emptyCount, showDevice: showDevice)
            case .fuel: fuel
            case .health:
                DirectionEmptyState(title: Text("your_measurements_appear_here", tableName: "Direction"),
                                    message: Text("after_your_first_night_with_a_device_hrv_res", tableName: "Direction"),
                                    icon: .pulse, layout: .health, action: ("check_devices", { open(.devices) }))
            }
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

struct DirectionEmptyTrain: View {
    let data: DirectionTrainData
    var emptyCount: Int?
    var showDevice: () -> Void = {}
    @Environment(\.directionOpen) private var open
    @Environment(\.locale) private var locale

    private var strainTitle: LocalizedStringKey { data.live ? "train_average_daily_strain" : "strain_performance" }

    var body: some View {
        let steps = emptyCount?.formatted() ?? "—"
        let minutes = emptyCount?.formatted() ?? "—"
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionDetailPair {
                DirectionMetricTile("steps", icon: .walk, value: steps,
                                    unit: goal(active: false), delta: "", state: nil)
                DirectionMetricTile("active_time", icon: .clock, value: minutes,
                                    unit: goal(active: true), delta: "", state: nil)
            }
            DirectionEmptyState(title: Text("no_activity_yet", tableName: "Direction"),
                                message: Text("start_a_workout_or_add_one_you_did_earlier", tableName: "Direction"), icon: .dumbbell,
                                layout: .train, heading: "today", action: ("start_workout", {
                                    showDevice()
                                    open(.selectActivity)
                                }))
            DirectionDetailCard(height: DirectionStateMetrics.trendHeight) {
                Text(strainTitle, tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: DirectionStateMetrics.trendTitleSlot, alignment: .top)
                Text("your_trend_appears_after_your_first_workout", tableName: "Direction").directionText(.label)
                    .foregroundStyle(DirectionColor.muted).frame(minHeight: DirectionStateMetrics.trendBodySlot, alignment: .top)
                Capsule().fill(DirectionColor.cloud).frame(height: DirectionStateMetrics.nightBarHeight).accessibilityHidden(true)
            }
        }
    }

    private func goal(active: Bool) -> String {
        let key = if active {
            data.live ? "train_weekly_default_goal" : "of_minutes_target"
        } else {
            data.live ? "train_daily_default_goal" : "of_step_goal"
        }
        let target = active ? data.minuteGoal : data.stepGoal
        return String(format: DirectionUnwiredNotice.localized(key, locale: locale), locale: locale, Double(target).formatted(.number.served(digits: 0).locale(locale)))
    }
}

#if DEBUG
#Preview("Empty Train") {
    let device = DirectionDeviceFixtures.device
    DirectionTabPage(.train, day: device.day) {
        DirectionEmptyTab(tab: .train, trainData: device.trainData, fuelData: device.fuelData, emptyCount: DirectionStateFixtures.data.emptyCount)
    }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
