#if DEBUG
import SwiftUI

/// The scroll content of 116:494 and its scenario variants. The shell owns the scroll view so tabs keep their positions.
struct DirectionToday: View {
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.dynamicTypeSize) private var typeSize

    let fixture: DirectionDeviceFixtures
    let store: DirectionScenarioStore
    private var scenario: DirectionScenario { store.scenario }

    var body: some View {
        DirectionTabPage(.today, fixture: fixture, status: [.calibrating, .offline, .syncError].contains(scenario) ? scenario : nil) {
            VStack(spacing: DirectionSpacing.cardGap) {
                briefing
                if store.showsAnnouncement {
                    DirectionAnnouncementCard("bedtime_and_wake", badge: "new", detail: "set_when_you_want_to_go_to_bed_and_when_you_get_up",
                                              link: "take_a_look", open: { open(.bedtime) }, close: store.dismissAnnouncement)
                }
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
                layout {
                    Group {
                        switch scenario {
                        case .calibrating: DirectionCalibratingScore()
                        case .offline, .syncError: DirectionTodayScores(fixture: fixture, recovery: true, comparison: "last_sync_delta_vs_days")
                        default: DirectionTodayScores(fixture: fixture, recovery: true)
                        }
                    }
                        .directionRoute(.recoveryDetail, id: "direction.today.recovery")
                    DirectionTodayScores(fixture: fixture, recovery: false)
                }
                DirectionTodaySleep(fixture: fixture)
                    .directionRoute(.sleepDetail, id: "direction.today.sleep")
                focus
            }
        }
    }

    @ViewBuilder private var briefing: some View {
        switch scenario {
        case .calibrating:
            DirectionBannerRow(DirectionDetailFormat.text("building_your_baseline"),
                               subtitle: DirectionDetailFormat.text("recovery_appears_after_7_nights", DirectionStateFixtures.nights),
                               tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
                DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
            }
        case .offline, .syncError:
            let subtitle: String.LocalizationValue = scenario == .offline
                ? "showing_your_last_sync_ryft_retries_on_its_o" : "showing_your_last_sync_tap_to_try_again"
            DirectionBannerRow(DirectionDetailFormat.text(scenario == .offline ? "you_re_offline" : "couldn_t_update"),
                               subtitle: DirectionDetailFormat.text(subtitle),
                               icon: .info, tint: scenario == .offline ? DirectionColor.muted : DirectionColor.carbon, tile: DirectionColor.cloud,
                               stateDot: DirectionStateFixtures.tint(scenario),
                               action: scenario == .syncError ? { store.retryLoading(.today) } : { open(.recoveryDetail) })
        default:
            DirectionBannerRow(DirectionDetailFormat.text("morning_briefing"), subtitle: DirectionDetailFormat.text("recovery_is_high_great_day_for_a_workout"),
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
            Text(String(fixture.hrv.formatted())).directionText(.cardTitle)
            Text(String(UnitDuration.milliseconds.symbol)).directionText(.small)
            HStack(spacing: DirectionControlMetrics.dotGap) {
                Circle().fill(DirectionColor.recovery)
                    .frame(width: DirectionControlMetrics.dot, height: DirectionControlMetrics.dot).accessibilityHidden(true)
                Text(String(fixture.signedDelta(locale: locale))).directionText(.small)
            }
        }
    }
}

#Preview {
    ScrollView { DirectionToday(fixture: .device, store: DirectionScenarioStore(options: .init(scenario: .announcement), defaults: .standard)) }
        .background(DirectionColor.cloud)
        .directionPresented(typeface: .inter)
}
#endif
