import SwiftUI

struct DirectionSleepOverview: View {
    private typealias Format = DirectionDetailFormat
    let night: DirectionNightData
    let dateLabel: String
    let awakeMinutes: Int?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var onScreen = false
    private var motion = DirectionLoadingMotion()

    var body: some View {
        let moving = onScreen && !motion.paused
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            layout {
                Text("detail_night_last", tableName: "Direction").directionText(.labelStrong)
                if !typeSize.isAccessibilitySize { Spacer(minLength: DirectionSpacing.cardGap) }
                Text(String(dateLabel)).directionText(.captionStrong)
            }
            if let coverage = night.coverage {
                Text("sleep_need_covered", tableName: "Direction").directionText(.labelStrong)
                    .accessibilityHidden(true)
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(String(Format.integer(coverage, locale: locale))).directionText(.scoreL)
                    Text(String(NumberFormatter().percentSymbol)).directionText(.titleScreen)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(Format.text("sleep_coverage_value", locale: locale, Format.percent(coverage, locale: locale)))))
            }
            if let duration = night.duration {
                Text(String(Format.text("detail_night_asleep", locale: locale, Format.activityDuration(duration, locale: locale))))
                    .directionText(night.coverage == nil ? .titleScreen : .button)
                    .foregroundStyle(DirectionColor.nightDuration)
            } else if !night.hasMeasurements {
                Text("live_no_sleep_for_night", tableName: "Direction").directionText(.headline)
            }
            if let score = night.score {
                let quality = Format.integer(score, locale: locale)
                let spoken = Format.text("sleep_quality_title", locale: locale) + ", " + Format.text("sleep_points", locale: locale, quality)
                Text(String(Format.text("sleep_quality_short", locale: locale, quality)))
                    .directionText(.captionMedium)
                    .accessibilityLabel(Text(String(spoken)))
            }
            if night.estimated { Text("estimated", tableName: "Direction").directionText(.labelStrong) }
            Spacer(minLength: DirectionSpacing.cardGap)
            layout {
                if night.ticks.count >= 2, let first = night.ticks.first, let last = night.ticks.last {
                    Text(String(Format.text("sleep_time_range", locale: locale, Format.clock(first), Format.clock(last))))
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: DirectionSpacing.cardGap) }
                if let awakeMinutes, awakeMinutes >= 0 {
                    let minutes = Format.integer(awakeMinutes, locale: locale)
                    Text(String(Format.text("night_awake", locale: locale, minutes)))
                        .accessibilityLabel(Text(String(Format.text(awakeMinutes == 1 ? "night_awake_one" : "night_awake_many", locale: locale, minutes))))
                }
            }
            .directionText(.labelStrong)
        }
        .monospacedDigit()
        .foregroundStyle(DirectionColor.pure)
        .padding(DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: 185, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .background {
            TimelineView(AnimationTimelineSchedule(minimumInterval: 1 / 12, paused: !moving)) { frame in
                DirectionNightSky(seconds: moving ? frame.date.timeIntervalSinceReferenceDate : 8, quiet: !moving)
            }
            .overlay(DirectionColor.carbon.opacity(typeSize > .large || night.estimated ? 0.53 : 0.1))
        }
        .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("direction.detail.sleepDetail")
        .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
    }
}

#if DEBUG
#Preview("Recorded night") {
    DirectionSleepOverview(night: DirectionDeviceFixtures.device.night, dateLabel: "12 Dec", awakeMinutes: 14).directionPresented()
}
#endif
