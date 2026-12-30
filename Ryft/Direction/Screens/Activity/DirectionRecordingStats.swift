import SwiftUI

struct DirectionRecordingGoal: View {
    @Binding var minutes: Int?
    let range: ClosedRange<Int>
    @Environment(\.locale) private var locale

    var body: some View {
        let enabled = Binding(get: { minutes != nil }, set: { minutes = $0 ? 30 : nil })
        let value = Binding(get: { minutes ?? 30 }, set: { if minutes != nil { minutes = $0 } })
        return DirectionCard {
            VStack(spacing: 0) {
                DirectionSettingsRow("recording_goal", subtitle: DirectionDetailFormat.text("recording_goal_hint", locale: locale),
                                     accessory: .toggle(enabled))
                    .accessibilityIdentifier("direction.recording.goal")
                if minutes != nil {
                    DirectionDurationPicker(total: value, range: range, title: Text("recording_goal", tableName: "Direction"),
                                            idPrefix: "direction.recording.goal")
                        .padding(.bottom, DirectionSpacing.cardGap)
                }
            }
        }
    }
}

/// All clocks are projections of a single reading, including during a pause and after a retry.
struct DirectionRecordingStats: View {
    let reading: DirectionRecordingReading
    var summary = false
    var usesSpeed = false
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        DirectionCard {
            VStack(spacing: DirectionSpacing.cardGap) {
                let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap)) : AnyLayout(HStackLayout())
                layout {
                    time("recording_total_time", reading.elapsed ?? reading.seconds, id: "total")
                    time("recording_pauses", reading.pauseSeconds, id: "pauses")
                }
                if let goal = reading.goalMinutes {
                    divider
                    progress(minutes: goal)
                }
                if summary, let length = reading.length(locale) {
                    divider
                    // Gaps may leave only partial distance. Never pair it with the full active time for a rate.
                    layout {
                        metric(reading.partialGPS ? "recording_partial_distance" : "recording_measured_distance", length)
                        if let rate = reading.averageRate(speed: usesSpeed, locale: locale) {
                            metric(usesSpeed ? "recording_average_speed" : "recording_average_pace", rate)
                                .accessibilityIdentifier("direction.recording.average")
                        }
                    }
                }
                if !summary, let last = reading.lapSeconds.last {
                    divider
                    layout {
                        time("recording_last_lap", last, id: "lastLap")
                        time("recording_current_lap", reading.openLap, id: "currentLap")
                    }
                }
            }
            .padding(DirectionSpacing.controlPadding)
        }
    }

    private var divider: some View { DirectionColor.hairline.frame(height: DirectionStroke.hairline) }

    private func time(_ title: LocalizedStringKey, _ seconds: Double, id: String) -> some View {
        metric(title, .init(value: DirectionWorkoutFormat.clock(seconds, padded: true), unit: "", spoken: spoken(seconds)))
            .accessibilityIdentifier("direction.recording." + id)
    }

    private func spoken(_ seconds: Double) -> String {
        Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
    }

    private func metric(_ key: LocalizedStringKey, _ value: DirectionRecordingReading.Metric) -> some View {
        VStack(spacing: DirectionSurfaceMetrics.lineGap) {
            Text(key, tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
            Text(String(value.value + (value.unit.isEmpty ? "" : " " + value.unit))).directionText(.cardTitle).monospacedDigit()
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(key, tableName: "Direction"))
        .accessibilityValue(Text(String(value.spoken)))
    }

    private func progress(minutes: Int) -> some View {
        let target = Double(minutes * 60)
        let remaining = max(0, target - reading.seconds)
        let name = DirectionDetailFormat.text("recording_goal_value", locale: locale,
                                              DirectionDetailFormat.activityDuration(.seconds(target), locale: locale))
        let status = remaining == 0 ? DirectionDetailFormat.text("recording_goal_met", locale: locale)
            : DirectionDetailFormat.text("recording_goal_left", locale: locale, DirectionWorkoutFormat.clock(ceil(remaining)))
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            layout {
                Text(String(name)).directionText(.bodyMMedium).frame(maxWidth: .infinity, alignment: .leading)
                Text(String(status)).directionText(.bodyMMedium).monospacedDigit()
            }
            ProgressView(value: min(1, reading.seconds / target)).tint(DirectionColor.carbon)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(name)))
        .accessibilityValue(Text(String(remaining == 0 ? status : DirectionDetailFormat.text("recording_goal_left", locale: locale, spoken(ceil(remaining))))))
        .accessibilityIdentifier("direction.recording.progress")
    }
}

struct DirectionRecordingLaps: View {
    let times: [Double]
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        DirectionCard {
            LazyVStack(spacing: DirectionSpacing.cardGap) {
                ForEach(times.indices, id: \.self) { i in
                    let name = DirectionDetailFormat.text("recording_lap_number", locale: locale, DirectionWorkoutFormat.count(i + 1, locale: locale))
                    let seconds = times[i]
                    let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                    layout {
                        Text(String(name)).directionText(.bodyLMedium).frame(maxWidth: .infinity, alignment: .leading)
                        Text(String(DirectionWorkoutFormat.clock(seconds, padded: true))).directionText(.bodyLMedium).monospacedDigit()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(String(name)))
                    .accessibilityValue(Text(String(Duration.seconds(Int(seconds)).formatted(
                        .units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale)
                    ))))
                    .accessibilityIdentifier("direction.recording.lap.\(i + 1)")
                }
            }
            .padding(DirectionSpacing.controlPadding)
        }
    }
}

#if DEBUG
#Preview("Time goal") {
    @Previewable @State var goal: Int? = 30
    DirectionRecordingGoal(minutes: $goal, range: 1...1440).directionPresented()
}

#Preview("Recording totals") {
    DirectionRecordingStats(reading: .init(seconds: 900, signal: .off, distance: nil, secondsPerKilometre: nil,
                                           metresPerSecond: nil, goalMinutes: 30, elapsed: 1080, lapSeconds: [600]))
        .directionPresented()
}

#Preview("Outdoor ride summary") {
    DirectionRecordingStats(reading: .init(seconds: 900, signal: .off, distance: 5250, secondsPerKilometre: nil,
                                           metresPerSecond: nil, elapsed: 1080, averageMetresPerSecond: 5250.0 / 900),
                            summary: true, usesSpeed: true)
        .directionPresented().preferredColorScheme(.light)
}

#Preview("Manual laps") {
    DirectionRecordingLaps(times: [600, 300]).directionPresented()
}
#endif
