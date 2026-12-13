#if DEBUG
import SwiftUI

struct DirectionEmptySleep: View {
    @Environment(\.locale) private var locale
    var back: (() -> Void)?
    let sync: () -> Void
    private let fixture = DirectionStateFixtures.self

    var body: some View {
        let device = DirectionDeviceFixtures.device
        DirectionDetailPage("sleep", date: DirectionDetailFormat.text("last_night_sat_dec_12", device.dateLabel(locale: locale)), back: back) {
            DirectionEmptyState(title: Text("no_sleep_recorded", tableName: "Direction"),
                                message: Text("your_device_has_not_synced_last_night_yet", tableName: "Direction"),
                                icon: .moon, layout: .sleep, action: ("sync_now", sync), footer: AnyView(
                                    Text("add_sleep_by_hand", tableName: "Direction").directionText(.labelStrong)
                                        .foregroundStyle(DirectionColor.carbon).frame(minHeight: DirectionHeight.hitArea)
                                        .padding(.top, (DirectionHeight.actionPill - DirectionHeight.hitArea) / 2)
                                ))
            VStack(alignment: .leading, spacing: 0) {
                DirectionProfileHeading("last_recorded_night")
                let date = device.dateLabel(locale: locale, on: fixture.previousNight)
                let duration = DirectionDetailFormat.duration(minutes: fixture.previousSleepMinutes, locale: locale)
                let percent = DirectionDeviceFixtures.integer(fixture.previousSleepPercent, locale: locale)
                let summary = DirectionDetailFormat.text("recorded_sleep_summary", duration, percent)
                DirectionCard {
                    HStack(spacing: DirectionSurfaceMetrics.tileGap) {
                        DirectionIconView(.moon, size: DirectionSurfaceMetrics.settingsIcon).foregroundStyle(DirectionColor.sleep)
                            .frame(width: DirectionSurfaceMetrics.settingsTile, height: DirectionSurfaceMetrics.settingsTile)
                            .background(DirectionColor.sleep.opacity(DirectionOnboardingMetrics.listTintOpacity),
                                        in: RoundedRectangle(cornerRadius: DirectionRadius.iconTileSmall))
                        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                            Text(String(DirectionDetailFormat.text("thu_dec_10", date))).directionText(.bodyLMedium)
                            Text(String(summary)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                        }
                        Spacer()
                        DirectionIconView(.right, size: DirectionSurfaceMetrics.smallIcon).foregroundStyle(DirectionColor.inactive)
                    }.padding(.horizontal, DirectionSpacing.cardPadding).frame(minHeight: DirectionHeight.listRowTwoLines)
                        .accessibilityElement(children: .combine)
                }
            }.padding(.top, DirectionDetailMetrics.sectionGap)
        }
    }
}

#Preview { DirectionEmptySleep(sync: {}).directionPresented() }
#endif
