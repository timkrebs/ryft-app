#if DEBUG
import SwiftUI

/// The scroll content of 116:494. The shell owns the scroll view so tabs keep their positions.
struct DirectionToday: View {
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    private let fixture: DirectionDeviceFixtures
    @Environment(\.dynamicTypeSize) private var typeSize

    init(fixture: DirectionDeviceFixtures) {
        self.fixture = fixture
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            VStack(spacing: DirectionSpacing.cardGap) {
                DirectionBannerRow(String(localized: "morning_briefing", table: "Direction"),
                                   subtitle: String(localized: "recovery_is_high_great_day_for_a_workout", table: "Direction"),
                                   tint: DirectionColor.strain, tile: DirectionQuickAddMetrics.warmTile, action: { open(.recoveryDetail) }) {
                    DirectionGlyph.sunrise.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
                }
                .accessibilityIdentifier("direction.today.briefing")
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
                layout {
                    DirectionTodayScores(fixture: fixture, recovery: true)
                        .directionRoute(.recoveryDetail, id: "direction.today.recovery")
                    DirectionTodayScores(fixture: fixture, recovery: false)
                }
                DirectionTodaySleep(fixture: fixture)
                    .directionRoute(.sleepDetail, id: "direction.today.sleep")
                focus
            }
        }
        .padding(.horizontal, DirectionSpacing.cardPadding)
        .foregroundStyle(DirectionColor.carbon)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                DirectionWordmark()
                    .frame(width: DirectionWordmark.size.width, height: DirectionWordmark.size.height)
                    .accessibilityHidden(true)
                Spacer()
                DirectionProfileAvatar()
            }
            .padding(.trailing, DirectionTodayMetrics.avatarInset)
            Text(String(fixture.dateLabel(locale: locale))).directionText(.label).foregroundStyle(DirectionColor.muted)
                .padding(.top, DirectionTodayMetrics.headerGap)
                .frame(minHeight: DirectionTodayMetrics.dateHeight, alignment: .topLeading)
            Text("today", tableName: "Direction").directionText(.titleScreen).accessibilityAddTraits(.isHeader)
        }
        .padding(.leading, DirectionTodayMetrics.titleInset)
        .frame(minHeight: DirectionTodayMetrics.headerHeight, alignment: .topLeading)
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
    ScrollView { DirectionToday(fixture: .device) }
        .background(DirectionColor.cloud)
        .directionPresented(typeface: .inter)
}
#endif
