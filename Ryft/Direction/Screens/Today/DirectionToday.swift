import SwiftUI

/// The scroll content of 116:494 and its state variants. The shell owns the scroll view so tabs keep their positions.
struct DirectionToday: View {
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.dynamicTypeSize) private var typeSize

    private let data: DirectionTodayData
    private let states: DirectionStateData
    private let state: DirectionScreenState
    private let showsAnnouncement: Bool
    private let actions: DirectionTodayActions

    init(data: DirectionTodayData, states: DirectionStateData, state: DirectionScreenState, showsAnnouncement: Bool = false,
         actions: DirectionTodayActions = DirectionTodayActions()) {
        self.data = data
        self.states = states
        self.state = state
        self.showsAnnouncement = showsAnnouncement
        self.actions = actions
    }

    private var status: DirectionSyncStatus? {
        switch state {
        case .calibrating: .calibrating(night: states.calibrationNight, nights: states.calibrationNights, day: data.day)
        case .offline: .offline(lastSync: states.lastSync)
        case .syncError: .syncError(lastSync: states.lastSync)
        default: nil
        }
    }

    var body: some View {
        DirectionTabPage(.today, day: data.day, status: status) {
            VStack(spacing: DirectionSpacing.cardGap) {
                briefing
                if showsAnnouncement {
                    DirectionAnnouncementCard("bedtime_and_wake", badge: "new", detail: "set_when_you_want_to_go_to_bed_and_when_you_get_up",
                                              link: "take_a_look", open: { open(.bedtime) }, close: actions.dismissAnnouncement)
                }
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
                layout {
                    Group {
                        switch state {
                        case .calibrating: DirectionCalibratingScore(night: states.calibrationNight, nights: states.calibrationNights)
                        case .offline, .syncError: DirectionTodayScores(data: data, recovery: true, comparison: "last_sync_delta_vs_days")
                        default: DirectionTodayScores(data: data, recovery: true)
                        }
                    }
                        .directionRoute(.recoveryDetail, id: "direction.today.recovery")
                    DirectionTodayScores(data: data, recovery: false)
                }
                DirectionTodaySleep(night: data.night)
                    .directionRoute(.sleepDetail, id: "direction.today.sleep")
                focus
            }
        }
    }

    @ViewBuilder private var briefing: some View {
        switch state {
        case .calibrating:
            DirectionBannerRow(DirectionDetailFormat.text("building_your_baseline"),
                               subtitle: DirectionDetailFormat.text("recovery_appears_after_nights", states.calibrationNights),
                               tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
                DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }
        case .offline, .syncError:
            let subtitle: String.LocalizationValue = state == .offline
                ? "showing_your_last_sync_ryft_retries_on_its_o" : "showing_your_last_sync_tap_to_try_again"
            DirectionBannerRow(DirectionDetailFormat.text(state == .offline ? "you_re_offline" : "couldn_t_update"),
                               subtitle: DirectionDetailFormat.text(subtitle),
                               icon: .info, tint: state == .offline ? DirectionColor.muted : DirectionColor.carbon, tile: DirectionColor.cloud,
                               stateDot: status?.tint,
                               action: state == .syncError ? actions.retry : { open(.recoveryDetail) })
        default:
            DirectionBannerRow(DirectionDetailFormat.text("morning_briefing"), subtitle: data.briefingSubtitle,
                               tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
                DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }.accessibilityIdentifier("direction.today.briefing")
        }
    }

    private var focus: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("my_focus", tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: DirectionTodayMetrics.focusTitleSlot, alignment: .topLeading)
                    .padding(.leading, DirectionSpacing.cardGap)
                Text("based_on_your_goals", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                    .frame(minHeight: DirectionTodayMetrics.focusSubtitleSlot, alignment: .topLeading)
                    .padding(.leading, DirectionSpacing.cardGap)
                HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                    DirectionIconView(.heart).accessibilityHidden(true)
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout(spacing: DirectionSurfaceMetrics.unitGap))
                    layout {
                        Text("hrv", tableName: "Direction").directionText(.bodyMStrong)
                        if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                        hrvMeasurement
                    }
                    DirectionIconView(.right).accessibilityHidden(true)
                }
                .padding(.leading, DirectionSpacing.cardPadding)
                .padding(.trailing, DirectionTodayMetrics.focusChevronInset)
                .frame(minHeight: DirectionTodayMetrics.focusRowHeight)
                .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionControlMetrics.setRadius, style: .circular))
                .accessibilityElement(children: .combine)
            }
            .padding(.horizontal, DirectionTodayMetrics.titleInset)
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionTodayMetrics.focusHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private var hrvMeasurement: some View {
        HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
            Text(String(data.hrv.formatted())).directionText(.cardTitle)
            Text(String(UnitDuration.milliseconds.symbol)).directionText(.small)
            HStack(spacing: DirectionControlMetrics.dotGap) {
                Circle().fill(DirectionColor.recovery)
                    .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot).accessibilityHidden(true)
                Text(String(DirectionDetailFormat.percentChange(data.hrvDelta, locale: locale))).directionText(.small)
            }
        }
    }
}

#if DEBUG
#Preview {
    ScrollView {
        DirectionToday(data: DirectionDeviceFixtures.device.today, states: DirectionStateFixtures.data, state: .device, showsAnnouncement: true)
    }
        .background(DirectionColor.cloud)
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
