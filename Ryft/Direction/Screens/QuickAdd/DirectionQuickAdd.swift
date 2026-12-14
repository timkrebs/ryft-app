#if DEBUG
import SwiftUI

struct DirectionQuickAdd: View {
    private let fixture: DirectionDeviceFixtures
    @Environment(\.directionOpen) private var open
    private let logMeal: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    init(fixture: DirectionDeviceFixtures, logMeal: @escaping () -> Void) {
        self.fixture = fixture
        self.logMeal = logMeal
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DirectionSheetHeader("quick_add", subtitle: Text("log_a_workout_a_meal_or_a_note", tableName: "Direction")) { dismiss() }
                VStack(alignment: .leading, spacing: 0) {
                    field.padding(.top, DirectionQuickAddMetrics.fieldTop)
                    tiles.padding(.top, DirectionSpacing.cardPadding)
                    recent.padding(.top, DirectionQuickAddMetrics.recentTop)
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
                if action == .logMeal {
                    Button(action: logMeal) { tile(action) }
                        .buttonStyle(.plain)
                } else if action == .startWorkout || action == .addActivity {
                    Button { open(.selectActivity) } label: { tile(action) }.buttonStyle(.plain)
                        .accessibilityIdentifier(action == .startWorkout ? "direction.quick.start" : "direction.quick.activity")
                } else if action == .addSleep {
                    tile(action).directionRoute(.addSleep, id: "direction.quick.sleep")
                } else {
                    tile(action)
                }
            }
        }
    }

    private func tile(_ action: DirectionQuickAddAction) -> some View {
        VStack(alignment: .leading, spacing: DirectionQuickAddMetrics.tileTextGap) {
            DirectionIconView(action.icon)
                .frame(width: DirectionHeight.circleButton, height: DirectionHeight.circleButton)
                .background(DirectionColor.cloud, in: Circle()).accessibilityHidden(true)
                .padding(.leading, DirectionSpacing.cardPadding)
            Text(action.label, tableName: "Direction").directionText(.labelStrong)
                .padding(.horizontal, action.centered ? 0 : DirectionSpacing.cardPadding)
                .frame(maxWidth: .infinity, alignment: action.centered ? .center : .leading)
        }
        .padding(.vertical, DirectionSpacing.cardPadding)
        .frame(maxWidth: .infinity, minHeight: DirectionQuickAddMetrics.tileHeight, alignment: .topLeading)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: DirectionSpacing.titlePadding, style: .circular))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("recent", tableName: "Direction").directionText(.cardTitle)
                .padding(.leading, DirectionSpacing.titlePadding - DirectionSpacing.controlPadding)
                .frame(minHeight: DirectionQuickAddMetrics.recentTitleHeight, alignment: .topLeading)
                .accessibilityAddTraits(.isHeader)
            recentRow("strength_upper_body", detail: String.localizedStringWithFormat(String(localized: "workout_minutes_rpe", table: "Direction"),
                                                                                      fixture.workoutMinutes.formatted(), fixture.exertion.formatted()),
                      icon: .dumbbell, workout: true)
            DirectionColor.hairline.frame(height: DirectionStroke.hairline).padding(.leading, DirectionQuickAddMetrics.recentRuleInset)
            recentRow("greek_yogurt_berries_oats", detail: String.localizedStringWithFormat(String(localized: "breakfast_420_kcal", table: "Direction"),
                                                                                            fixture.breakfastEnergy.formatted()),
                      icon: .bowl, workout: false)
        }
    }

    private func recentRow(_ title: LocalizedStringKey, detail: String, icon: DirectionIcon, workout: Bool) -> some View {
        HStack(spacing: DirectionSurfaceMetrics.tileGap) {
            DirectionIconView(icon)
                .foregroundStyle(workout ? DirectionColor.strain : DirectionColor.carbon)
                .frame(width: DirectionHeight.circleButton, height: DirectionHeight.circleButton)
                .background(workout ? DirectionQuickAddMetrics.warmTile : DirectionColor.pure,
                            in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileLarge, style: .circular))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                Text(title, tableName: "Direction").directionText(.bodyMStrong)
                Text(String(detail)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            DirectionIconView(.plus)
                .frame(width: DirectionControlMetrics.closeDiameter, height: DirectionControlMetrics.closeDiameter)
                .background(DirectionColor.pure, in: Circle()).accessibilityHidden(true)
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

#Preview {
    DirectionRoot(arguments: ["RYFT", DirectionLaunchOptions.fontArgument, "inter"], showsQuickAdd: true)
}
#endif
