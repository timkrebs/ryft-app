import ActivityKit
import Foundation
import SwiftUI
import WidgetKit

// Both targets share the Codable model. Only their ActivityKit adapters need this conformance.
extension OutdoorActivityAttributes: ActivityAttributes {}

/// The system's default tap returns to the app. No activity actions, links or per-second updates.
struct OutdoorLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OutdoorActivityAttributes.self) { context in
            OutdoorBanner(display: OutdoorDisplay(context))
                .activityBackgroundTint(Brand.background)
                .activitySystemActionForegroundColor(Brand.textPrimary)
        } dynamicIsland: { context in
            let display = OutdoorDisplay(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    OutdoorStatus(display: display, iconOnly: false)
                        .font(.caption.weight(.semibold))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    OutdoorClock(display: display)
                        .font(.title2.weight(.semibold))
                        .frame(maxWidth: 112)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    OutdoorMetrics(display: display, compact: true)
                }
            } compactLeading: {
                OutdoorStatus(display: display, iconOnly: true)
            } compactTrailing: {
                OutdoorClock(display: display)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: 58)
            } minimal: {
                OutdoorStatus(display: display, iconOnly: true)
            }
            .keylineTint(Brand.textPrimary.opacity(WorkoutActivityLook.keylineOpacity))
        }
    }
}

private struct OutdoorDisplay {
    let state: OutdoorActivityAttributes.ContentState
    let clock: OutdoorActivityClock

    init(_ context: ActivityViewContext<OutdoorActivityAttributes>) {
        self.init(state: context.state, stale: context.isStale)
    }

    init(state: OutdoorActivityAttributes.ContentState, stale: Bool) {
        self.state = state
        clock = OutdoorActivityClock(state: state, stale: stale)
    }

    var overdue: Bool { clock == .overdue }

    var title: LocalizedStringKey {
        if state.paused { return "Paused" }
        if overdue { return "Update overdue" }
        return state.gpsWeak ? "Weak GPS" : "Recording"
    }

    var symbol: String {
        if state.paused { return "pause.fill" }
        if overdue { return "clock.badge.exclamationmark" }
        return state.gpsWeak ? "exclamationmark.triangle.fill" : "record.circle"
    }
}

private struct OutdoorBanner: View {
    let display: OutdoorDisplay
    @Environment(\.redactionReasons) private var redaction
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if WidgetConcealment(redaction) == .none {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        if !typeSize.isAccessibilitySize {
                            Text("Activity")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(WidgetInk.secondary.colour)
                        }
                        OutdoorStatus(display: display, iconOnly: false)
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    OutdoorClock(display: display)
                        .font(.largeTitle.weight(.medium))
                        .frame(maxWidth: 176, alignment: .trailing)
                }
                OutdoorMetrics(display: display, compact: false)
            } else {
                Label("Activity", systemImage: "figure.mixed.cardio")
            }
        }
        .foregroundStyle(Brand.textPrimary)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .transaction { $0.animation = nil }
    }
}

private struct OutdoorStatus: View {
    let display: OutdoorDisplay
    let iconOnly: Bool
    @Environment(\.redactionReasons) private var redaction

    var body: some View {
        let hidden = WidgetConcealment(redaction) != .none
        let title: LocalizedStringKey = hidden ? "Activity" : display.title
        let symbol = hidden ? "figure.mixed.cardio" : display.symbol
        Group {
            if iconOnly {
                Image(systemName: symbol).accessibilityLabel(Text(title))
            } else {
                Label(title, systemImage: symbol)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
            }
        }
        .foregroundStyle(Brand.textPrimary)
        .privacySensitive()
    }
}

private struct OutdoorClock: View {
    let display: OutdoorDisplay
    @Environment(\.locale) private var locale
    @Environment(\.redactionReasons) private var redaction

    var body: some View {
        Group {
            if WidgetConcealment(redaction) != .none {
                Text("Activity")
            } else {
                switch display.clock {
                case let .running(start):
                    Text(timerInterval: min(start, .now)...Date.distantFuture, countsDown: false)
                case let .paused(elapsed):
                    let clock = Duration.seconds(elapsed)
                    Text(clock, format: .time(pattern: elapsed >= 3600 ? .hourMinuteSecond : .minuteSecond))
                        .accessibilityLabel(Text(clock.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))))
                case .overdue:
                    Text(verbatim: "—")
                        .accessibilityLabel(Text("Update overdue"))
                }
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .foregroundStyle(Brand.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .privacySensitive()
    }
}

private struct OutdoorMetrics: View {
    let display: OutdoorDisplay
    let compact: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.redactionReasons) private var redaction

    var body: some View {
        if WidgetConcealment(redaction) == .none, display.overdue || display.state.measuredDistance != nil {
            HStack(spacing: 12) {
                if let metres = display.state.measuredDistance {
                    let distance = Measurement(value: Double(metres), unit: UnitLength.meters)
                        .converted(to: locale.measurementSystem == .metric ? .kilometers : .miles)
                    measurement("Distance", distance, digits: 2)
                    if !typeSize.isAccessibilitySize, !display.overdue {
                        rate
                    }
                }
                if display.overdue {
                    Text("Open RYFT to check recording")
                        .font(.caption)
                        .lineLimit(2)
                }
            }
            .foregroundStyle(Brand.textPrimary)
            .privacySensitive()
        }
    }

    @ViewBuilder private var rate: some View {
        switch display.state.rate(stale: display.overdue, locale: locale) {
        case let .speed(speed):
            measurement("Speed", speed, digits: 1)
        case let .pace(seconds, miles):
            let time = Duration.seconds(seconds)
            let clock = time.formatted(.time(pattern: .minuteSecond).locale(locale))
            let spoken = time.formatted(.units(allowed: [.minutes, .seconds], width: .wide).locale(locale))
            metric("Pace", value: miles ? Text("\(clock) /mi") : Text("\(clock) /km"),
                   spoken: miles ? Text("\(spoken) per mile") : Text("\(spoken) per kilometre"))
        case nil:
            EmptyView()
        }
    }

    private func measurement<Unit: Dimension>(_ title: LocalizedStringKey, _ value: Measurement<Unit>, digits: Int) -> some View {
        let number = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(digits))
        let short = value.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: number).locale(locale))
        let spoken = value.formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: number).locale(locale))
        return metric(title, value: Text(verbatim: short), spoken: Text(verbatim: spoken))
    }

    private func metric(_ title: LocalizedStringKey, value: Text, spoken: Text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if !compact, !typeSize.isAccessibilitySize {
                Text(title).font(.caption).foregroundStyle(WidgetInk.secondary.colour)
            }
            value.font(compact ? .callout.weight(.medium) : .title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(spoken)
    }
}

#if DEBUG
private extension OutdoorActivityAttributes {
    static let preview = OutdoorActivityAttributes(id: UUID())
}

private extension OutdoorActivityAttributes.ContentState {
    static let running = Self(elapsedSeconds: 3782, runningSince: .now, distanceMetres: 10520,
                              secondsPerKilometre: 354, speedKmh: nil, paused: false, gpsWeak: false)
    static let cycling = Self(elapsedSeconds: 950, runningSince: .now, distanceMetres: 6030,
                              secondsPerKilometre: nil, speedKmh: 22.8, paused: false, gpsWeak: false)
    static let stopped = Self(elapsedSeconds: 3782, runningSince: nil, distanceMetres: 10520,
                              secondsPerKilometre: nil, speedKmh: nil, paused: true, gpsWeak: false)
    static let weak = Self(elapsedSeconds: 150, runningSince: .now, distanceMetres: 325,
                           secondsPerKilometre: nil, speedKmh: nil, paused: false, gpsWeak: true)
}

#Preview("Recording", as: .content, using: OutdoorActivityAttributes.preview) {
    OutdoorLiveActivity()
} contentStates: {
    OutdoorActivityAttributes.ContentState.running
    OutdoorActivityAttributes.ContentState.cycling
    OutdoorActivityAttributes.ContentState.stopped
    OutdoorActivityAttributes.ContentState.weak
}

#Preview("Stale · Deutsch") {
    OutdoorBanner(display: OutdoorDisplay(state: .running, stale: true))
        .background(Brand.background)
        .environment(\.locale, Locale(identifier: "de_DE"))
}

#Preview("Paused beyond stale deadline") {
    OutdoorBanner(display: OutdoorDisplay(state: .stopped, stale: true))
        .background(Brand.background)
}

#Preview("Locked") {
    OutdoorBanner(display: OutdoorDisplay(state: .running, stale: false))
        .background(Brand.background)
        .redacted(reason: .privacy)
}

#Preview("Expanded", as: .dynamicIsland(.expanded), using: OutdoorActivityAttributes.preview) {
    OutdoorLiveActivity()
} contentStates: {
    OutdoorActivityAttributes.ContentState.running
    OutdoorActivityAttributes.ContentState.stopped
    OutdoorActivityAttributes.ContentState.weak
}

#Preview("Compact", as: .dynamicIsland(.compact), using: OutdoorActivityAttributes.preview) {
    OutdoorLiveActivity()
} contentStates: {
    OutdoorActivityAttributes.ContentState.running
    OutdoorActivityAttributes.ContentState.stopped
}

#Preview("Minimal", as: .dynamicIsland(.minimal), using: OutdoorActivityAttributes.preview) {
    OutdoorLiveActivity()
} contentStates: {
    OutdoorActivityAttributes.ContentState.running
    OutdoorActivityAttributes.ContentState.stopped
}
#endif
