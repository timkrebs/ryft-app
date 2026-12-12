#if DEBUG
import SwiftUI

/// The master or component set is the unit Figma exports. Coordinates in the set are
/// relative to its top leading corner (figma/discovery/components-page.xml).
enum DirectionComponentSpecimen: String, CaseIterable, Sendable {
    case tabBar = "tab-bar"
    case circleButton = "circle-button"
    case progress
    case toggle
    case selectRow = "select-row"
    case chip
    case buttonPrimary = "button-primary"
    case buttonSecondary = "button-secondary"
    case buttonDark = "button-dark"
    case buttonQuiet = "button-quiet"
    case inputField = "input-field"
    case segmented
    case card
    case banner
    case listRow = "list-row"
    case listRowTwoLines = "list-row-two-lines"
    case metricTile = "metric-tile"
    case stageRow = "stage-row"
    case macroRow = "macro-row"
    case notification
    case ruler
    case scoreRing = "score-ring"
    case dial
    case trend
    case bars
    case weekDay = "week-day"
    case sheetHeader = "sheet-header"
    case sleepDial = "sleep-dial"
    case emptyState = "empty-state"
    case announcementCard = "announcement-card"
    case featureRow = "feature-row"

    private var metadata: (node: String, width: CGFloat, height: CGFloat, variants: Int) {
        switch self {
        case .tabBar: ("131:617", 1564, 102, 4)
        case .circleButton: ("131:678", 528, 80, 8)
        case .progress: ("131:722", 1144, 44, 6)
        case .toggle: ("131:730", 166, 71, 2)
        case .selectRow: ("131:780", 3096, 108, 8)
        case .chip: ("131:797", 284, 72, 3)
        case .buttonPrimary: ("131:619", 361, 56, 1)
        case .buttonSecondary: ("131:622", 361, 56, 1)
        case .buttonDark: ("131:625", 361, 56, 1)
        case .buttonQuiet: ("131:628", 361, 44, 1)
        case .inputField: ("131:782", 361, 60, 1)
        case .segmented: ("131:799", 361, 36, 1)
        case .card: ("131:805", 365, 120, 1)
        case .banner: ("131:807", 365, 58, 1)
        case .listRow: ("131:818", 365, 52, 1)
        case .listRowTwoLines: ("131:829", 365, 60, 1)
        case .metricTile: ("131:841", 178, 76, 1)
        case .stageRow: ("131:851", 329, 16, 1)
        case .macroRow: ("131:858", 329, 16, 1)
        case .notification: ("131:863", 329, 64, 1)
        case .ruler: ("131:871", 329, 20, 1)
        case .scoreRing: ("131:876", 120, 120, 1)
        case .dial: ("131:881", 140, 140, 1)
        case .trend: ("131:887", 124, 30, 1)
        case .bars: ("131:891", 70, 30, 1)
        case .weekDay: ("131:904", 46, 68, 1)
        case .sheetHeader: ("131:910", 393, 76, 1)
        case .sleepDial: ("138:1857", 250, 250, 1)
        case .emptyState: ("144:3515", 365, 250, 1)
        case .announcementCard: ("157:1769", 365, 130, 1)
        case .featureRow: ("157:1780", 361, 76, 1)
        }
    }

    var node: String { metadata.node }
    var size: CGSize { CGSize(width: metadata.width, height: metadata.height) }
    var variantCount: Int { metadata.variants }

    @MainActor var view: some View {
        content
            .frame(width: size.width, height: size.height)
            .background(variantCount > 1 ? DirectionColor.cloud : .clear)
            .clipShape(RoundedRectangle(cornerRadius: variantCount > 1 ? DirectionControlMetrics.setRadius : 0, style: .circular))
            .background(DirectionControlMetrics.canvas)
    }

    @MainActor var preview: some View {
        ScrollView(.horizontal) { view }
            .fixedSize(horizontal: false, vertical: true)
            .directionPresented(typeface: .inter)
    }

    @MainActor @ViewBuilder private var content: some View {
        switch self {
        case .tabBar: tabs
        case .circleButton: circles
        case .progress: progressSteps
        case .toggle: toggles
        case .selectRow: selectRows
        case .chip: chips
        case .buttonPrimary: DirectionPrimaryButton("continue") {}
        case .buttonSecondary: DirectionSecondaryButton("connect_another_device") {}
        case .buttonDark: DirectionDarkButton("sign_in_with_apple") {}
        case .buttonQuiet: DirectionQuietButton("not_now") {}
        case .inputField: DirectionLabeledField("label", value: .constant(String(localized: "value", table: "Direction")))
        case .segmented: DirectionSegmentedSwitch(["muscular_load", "muscle_freshness"], selection: .constant(0))
        case .card: DirectionCard { Color.clear }
        case .banner: DirectionSurfaceSample.banner
        case .listRow: DirectionSettingsRow("notifications", icon: .bell, value: "on", accessory: .chevron {})
        case .listRowTwoLines: DirectionSurfaceSample.devices
        case .metricTile: DirectionSurfaceSample.metric(.recovery)
        case .stageRow: DirectionSurfaceSample.stage
        case .macroRow: DirectionSurfaceSample.macro
        case .notification: DirectionSurfaceSample.notification
        case .ruler: DirectionInstrumentSample.ruler
        case .scoreRing: DirectionInstrumentSample.score
        case .dial: DirectionInstrumentSample.load
        case .trend: DirectionInstrumentSample.trend
        case .bars: DirectionInstrumentSample.bars(activeCount: 11)
        case .weekDay: DirectionInstrumentSample.weekDay
        case .sheetHeader: DirectionSheetHeader("select_activity") {}
        case .sleepDial: DirectionSleepDialSample()
        case .emptyState:
            DirectionEmptyState("couldn_t_load_this_page", message: "something_went_wrong_on_our_side_your_data_i",
                                icon: .info, action: ("try_again", {}))
        case .announcementCard:
            DirectionAnnouncementCard("bedtime_and_wake", badge: "new", detail: "set_when_you_want_to_go_to_bed_and_when_you_get_up",
                                      link: "take_a_look", open: {}, close: {})
        case .featureRow: DirectionFeatureRow("a_lighter_design", detail: "cards_type_and_colour_reworked", icon: .sparkle)
        }
    }

    @MainActor private func variantStrip(@ViewBuilder _ variants: () -> some View) -> some View {
        HStack(alignment: .top, spacing: DirectionControlMetrics.variantGap, content: variants)
            .padding(DirectionControlMetrics.setInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @MainActor private var tabs: some View {
        variantStrip {
            ForEach(DirectionTab.allCases, id: \.self) { tab in
                DirectionTabBar(active: .constant(tab), backdrop: DirectionColor.cloud) {}
                    .frame(width: DirectionControlMetrics.tabBarWidth)
            }
        }
    }

    @MainActor private var circles: some View {
        let icons: [(DirectionIcon, LocalizedStringKey)] = [
            (.left, "back"), (.x, "close"), (.more, "more"), (.plus, "add"),
            (.share, "share"), (.calendar, "calendar"), (.info, "info"), (.sliders, "settings"),
        ]
        return variantStrip {
            ForEach(icons.indices, id: \.self) { index in
                DirectionCircleButton(icons[index].0, label: icons[index].1, backdrop: DirectionColor.cloud) {}
                    .padding((DirectionHeight.circleButton - DirectionHeight.hitArea) / 2)
            }
        }
    }

    @MainActor private var progressSteps: some View {
        variantStrip {
            ForEach(DirectionOnboardingProgress.steps, id: \.self) { DirectionOnboardingProgress(step: $0) }
        }
    }

    @MainActor private var toggles: some View {
        variantStrip {
            ForEach([true, false], id: \.self) { isOn in
                Toggle(isOn: .constant(isOn)) { Text("switch_control", tableName: "Direction") }
                    .toggleStyle(DirectionToggleStyle(showsLabel: false))
                    .padding(.vertical, (DirectionControlMetrics.switchHeight - DirectionHeight.hitArea) / 2)
            }
        }
    }

    @MainActor private var selectRows: some View {
        variantStrip {
            ForEach(DirectionSelectSample.allCases, id: \.self) { $0.view }
        }
    }

    @MainActor private var chips: some View {
        variantStrip {
            ForEach(DirectionChipState.allCases, id: \.self) { state in
                DirectionFilterChip("label", state: state) {}
                    .padding(.vertical, (DirectionHeight.chip - DirectionHeight.hitArea) / 2)
            }
        }
    }
}

struct DirectionSelectSample: Hashable, CaseIterable {
    let kind: DirectionSelectKind
    let selected: Bool
    let twoLines: Bool

    static let allCases = DirectionSelectKind.allCases.flatMap { kind in
        [false, true].flatMap { selected in
            [false, true].map { DirectionSelectSample(kind: kind, selected: selected, twoLines: $0) }
        }
    }

    @MainActor var view: some View {
        DirectionSelectRow("option_title", subtitle: twoLines ? "supporting_line" : nil, kind: kind, selected: selected) {}
            .frame(width: DirectionControlMetrics.rowWidth)
    }
}

#Preview {
    ScrollView {
        VStack {
            ForEach(DirectionComponentSpecimen.allCases, id: \.self) { $0.preview }
        }
    }
}
#endif
