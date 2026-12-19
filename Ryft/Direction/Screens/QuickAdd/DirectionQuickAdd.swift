import SwiftUI

struct DirectionQuickAdd: View {
    private let data: DirectionQuickAddData?
    private let startWorkout: (() -> Void)?
    private let addActivity: (() -> Void)?
    @Environment(\.directionOpen) private var open
    private let logMeal: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.directionComingSoon) private var comingSoon

    init(data: DirectionQuickAddData?, startWorkout: (() -> Void)? = nil, addActivity: (() -> Void)? = nil, logMeal: @escaping () -> Void) {
        self.data = data
        self.startWorkout = startWorkout
        self.addActivity = addActivity
        self.logMeal = logMeal
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectionSheetHeader("quick_add", subtitle: Text("log_a_workout_a_meal_or_a_note", tableName: "Direction")) { dismiss() }
                VStack(alignment: .leading, spacing: 0) {
                    if data != nil { field.padding(.top, DirectionQuickAddMetrics.fieldTop) }
                    tiles.padding(.top, DirectionSpacing.cardPadding)
                    if let data { recent(data).padding(.top, DirectionQuickAddMetrics.recentTop) }
                }
                .padding(.horizontal, DirectionSpacing.controlPadding)
            }
        }
        .scrollIndicators(.hidden)
        .foregroundStyle(DirectionColor.carbon)
    }

    private var field: some View {
        HStack(spacing: 0) {
            DirectionIconView(.sparkle).accessibilityHidden(true)
                .padding(.trailing, DirectionQuickAddMetrics.fieldTextGap)
            Text("describe_a_meal_or_workout", tableName: "Direction").directionText(.bodyL)
                .foregroundStyle(DirectionColor.muted).frame(maxWidth: .infinity, alignment: .leading)
            DirectionIconView(.up)
                .frame(width: DirectionSurfaceMetrics.bannerTile, height: DirectionSurfaceMetrics.bannerTile)
                .background(DirectionColor.volt, in: Circle()).accessibilityHidden(true)
        }
        .padding(.leading, DirectionSpacing.controlPadding)
        .padding(.trailing, DirectionQuickAddMetrics.sendInset)
        .frame(minHeight: DirectionQuickAddMetrics.fieldHeight)
        .background(DirectionColor.pure, in: Capsule())
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var tiles: some View {
        let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: DirectionQuickAddMetrics.tileColumnGap),
                            count: typeSize.isAccessibilitySize ? 2 : 3)
        return LazyVGrid(columns: columns, spacing: DirectionSpacing.cardGap) {
            ForEach(DirectionQuickAddAction.allCases, id: \.self) { action in
                if comingSoon.contains(.fuel), action == .logMeal || action == .barcode {
                    tile(action, comingSoon: true)
                } else if comingSoon.contains(.activities), action == .addActivity {
                    // Without manual logging the picker has nothing to log, so the row says so instead of opening it.
                    tile(action, comingSoon: true).accessibilityIdentifier("direction.quick.activity.comingSoon")
                } else if action == .logMeal {
                    Button(action: logMeal) { tile(action) }
                        .buttonStyle(.plain)
                } else if action == .startWorkout {
                    Button(action: startWorkout ?? { open(.selectActivity) }) { tile(action) }
                        .buttonStyle(.plain).accessibilityIdentifier("direction.quick.start")
                } else if action == .addActivity {
                    Button(action: addActivity ?? { open(.selectActivity) }) { tile(action) }
                        .buttonStyle(.plain).accessibilityIdentifier("direction.quick.activity")
                } else if action == .journal {
                    tile(action).directionRoute(.journal, id: "direction.quick.journal")
                } else if action == .addSleep {
                    tile(action).directionRoute(.addSleep, id: "direction.quick.sleep")
                } else {
                    tile(action)
                }
            }
        }
    }

    private func tile(_ action: DirectionQuickAddAction, comingSoon: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: DirectionQuickAddMetrics.tileTextGap) {
            DirectionIconView(action.icon)
                .frame(width: DirectionHeight.circleButton, height: DirectionHeight.circleButton)
                .background(DirectionColor.cloud, in: Circle()).accessibilityHidden(true)
                .padding(.leading, DirectionSpacing.cardPadding)
            Text(action.label, tableName: "Direction").directionText(.labelStrong)
                .padding(.horizontal, action.centered ? 0 : DirectionSpacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: action.centered ? .center : .leading)
            if comingSoon {
                DirectionComingSoonTag()
                    .padding(.horizontal, DirectionSpacing.cardPadding)
                    .frame(maxWidth: .infinity, alignment: action.centered ? .center : .leading)
            }
        }
        .padding(.vertical, DirectionSpacing.cardPadding)
        // Fills its grid row, so a tile with a Coming soon tag doesn't leave its neighbours shorter.
        .frame(maxWidth: .infinity, minHeight: DirectionQuickAddMetrics.tileHeight, maxHeight: .infinity, alignment: .topLeading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionSpacing.titlePadding, style: .circular))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func recent(_ data: DirectionQuickAddData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("recent", tableName: "Direction").directionText(.cardTitle)
                .padding(.leading, DirectionSpacing.titlePadding - DirectionSpacing.controlPadding)
                .frame(minHeight: DirectionQuickAddMetrics.recentTitleHeight, alignment: .topLeading)
                .accessibilityAddTraits(.isHeader)
            recentRow(data.workoutTitle, detail: String.localizedStringWithFormat(String(localized: "workout_minutes_rpe", table: "Direction"),
                                                                                      data.workoutMinutes.formatted(), data.exertion.formatted()),
                      icon: .dumbbell, workout: true)
            DirectionColor.hairline.frame(height: DirectionStroke.hairline).padding(.leading, DirectionQuickAddMetrics.recentRuleInset)
            recentRow(data.mealTitle, detail: DirectionDetailFormat.text("meal_type_and_energy", data.mealType, data.mealEnergy.formatted()),
                      icon: .bowl, workout: false, comingSoon: comingSoon.contains(.fuel))
        }
    }

    private func recentRow(_ title: String, detail: String, icon: DirectionIcon, workout: Bool, comingSoon: Bool = false) -> some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            DirectionIconView(icon)
                .foregroundStyle(workout ? DirectionColor.strain : DirectionColor.carbon)
                .frame(width: DirectionHeight.circleButton, height: DirectionHeight.circleButton)
                .background(workout ? DirectionQuickAddMetrics.warmTile : DirectionColor.pure,
                            in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                Text(String(title)).directionText(.bodyMStrong)
                Text(String(detail)).directionText(.small).foregroundStyle(DirectionColor.muted)
                if comingSoon { DirectionComingSoonTag() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !comingSoon {
                DirectionIconView(.plus)
                    .frame(width: DirectionControlMetrics.closeDiameter, height: DirectionControlMetrics.closeDiameter)
                    .background(DirectionColor.pure, in: Circle()).accessibilityHidden(true)
            }
        }
        .frame(minHeight: DirectionQuickAddMetrics.recentHeight)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private enum DirectionQuickAddAction: CaseIterable {
    case startWorkout, addActivity, logMeal, barcode, journal, addSleep

    var icon: DirectionIcon {
        switch self {
        case .startWorkout: .dumbbell
        case .addActivity: .run
        case .logMeal: .bowl
        case .barcode: .scan
        case .journal: .note
        case .addSleep: .moon
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .startWorkout: "start_workout_tile"
        case .addActivity: "add_activity_tile"
        case .logMeal: "log_meal_tile"
        case .barcode: "scan_barcode_tile"
        case .journal: "journal_tile"
        case .addSleep: "add_sleep_tile"
        }
    }

    var centered: Bool { self == .startWorkout || self == .barcode }
}

#if DEBUG
#Preview {
    DirectionRoot(arguments: ["RYFT"], showsQuickAdd: true)
}
#endif
