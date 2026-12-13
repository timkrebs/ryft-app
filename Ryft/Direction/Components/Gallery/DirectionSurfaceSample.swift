#if DEBUG
import SwiftUI

@MainActor
enum DirectionSurfaceSample {
    // All three master times use the same frozen 24-hour clock, independent of the capture date or time zone.
    private static func clock(_ hour: Int, _ minute: Int) -> String {
        let instant = Date(timeIntervalSinceReferenceDate: TimeInterval((hour * 60 + minute) * 60))
        let format: Date.FormatString = "\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)"
        return instant.formatted(.verbatim(format, locale: .current, timeZone: .gmt, calendar: .init(identifier: .gregorian)))
    }

    static var banner: some View {
        DirectionBannerRow(String.localizedStringWithFormat(String(localized: "bed_by_22_50", table: "Direction"), clock(22, 50)),
                           subtitle: String.localizedStringWithFormat(String(localized: "recommended_for_a_07_10_wake_up", table: "Direction"), clock(7, 10)),
                           icon: .moon, tint: DirectionColor.sleep, tile: DirectionSurfaceMetrics.sleepTint) {}
    }

    static var devices: some View {
        DirectionSettingsRow("devices_and_sync", icon: .watch,
                             subtitle: String.localizedStringWithFormat(String(localized: "last_sync_07_12", table: "Direction"), clock(7, 12)),
                             tint: DirectionColor.recovery, tile: DirectionSurfaceMetrics.recoveryTint, accessory: .chevron {})
    }

    static func metric(_ state: DirectionMetricState) -> some View {
        let percent = NumberFormatter()
        percent.numberStyle = .percent
        let signed = 2.formatted(.percent.scale(1).sign(strategy: .always()).locale(DirectionDeviceFixtures.readoutLocale))
        let delta = String.localizedStringWithFormat(String(localized: "delta_vs_days", table: "Direction"), signed, 7.formatted())
        return DirectionMetricTile("efficiency", icon: .gauge, value: 97.formatted(), unit: percent.percentSymbol, delta: delta, state: state)
    }

    static var stage: some View {
        let duration = Duration.seconds(104 * 60).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
        return DirectionStageRow("rem", duration: duration, percentage: 23.formatted(.percent.scale(1)),
                                 fraction: 69 / 150, tint: DirectionColor.sleep)
    }

    static var macro: some View {
        let target = Measurement(value: 160, unit: UnitMass.grams)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.served(digits: 0)))
        return DirectionMacroRow("protein", amount: "\(112.formatted()) / \(target)", fraction: 123 / 176,
                                 tint: DirectionColor.strain, amountMinWidth: DirectionSurfaceMetrics.macroAmountWidth)
    }

    static var notification: some View {
        let message = String.localizedStringWithFormat(String(localized: "82_a_good_day_for_a_hard_session", table: "Direction"), Int64(82))
        return DirectionNotificationPreview("recovery_is_ready", message: message, time: "now",
                                          monogram: String(localized: "ryft_monogram", table: "Direction"))
    }
}

#Preview {
    DirectionComponentSpecimen.notification.preview
}
#endif
