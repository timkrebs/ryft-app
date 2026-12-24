import SwiftUI

/// The panorama's native, static foreground. Only the decorative strokes observe the clock.
struct DirectionNightContent: View {
    let night: DirectionNightData
    let canAdd: Bool
    let clock: DirectionNightClock
    let dayCaption: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Format = DirectionDetailFormat
    private typealias Metrics = DirectionTodayMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            pair {
                Text("sleep", tableName: "Direction").directionText(.cardTitle)
            } trailing: {
                if let subtitle { Text(String(subtitle)).directionText(.captionStrong) }
            }
            if night.hasMeasurements {
                readings
                if window != nil || awake != nil {
                    pair {
                        if let window { Text(String(window)).directionText(.captionMedium) }
                    } trailing: {
                        if let awake { Text(String(awake)).directionText(.captionMedium) }
                    }
                    .foregroundStyle(DirectionColor.nightFooter)
                    .padding(.top, DirectionSurfaceMetrics.unitGap)
                }
            } else {
                Text("night_empty", tableName: "Direction").directionText(.headline)
                if canAdd {
                    Text("add_sleep", tableName: "Direction").directionText(.labelStrong)
                        .padding(.horizontal, DirectionSpacing.controlPadding)
                        .frame(minHeight: DirectionHeight.hitArea)
                        .foregroundStyle(DirectionColor.carbon)
                        .background(DirectionColor.volt, in: Capsule())
                }
            }
        }
        .multilineTextAlignment(.leading)
        .monospacedDigit()
        .foregroundStyle(DirectionColor.pure)
        .padding(Metrics.nightInset)
        .padding(.top, window == nil ? DirectionSurfaceMetrics.iconGap : 0)
        .frame(maxWidth: .infinity, minHeight: Metrics.nightHeight, alignment: window == nil ? .topLeading : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spoken)))
        .accessibilityHint(Text(String(hint)))
    }

    private func pair<L: View, R: View>(@ViewBuilder leading: () -> L, @ViewBuilder trailing: () -> R) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                leading().fixedSize()
                Spacer(minLength: DirectionSpacing.cardGap)
                trailing().fixedSize()
            }
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.unitGap) {
                leading()
                trailing()
            }
        }
    }

    @ViewBuilder private var readings: some View {
        if let coverage = night.coverage {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
                let row = typeSize > .large
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.unitGap))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSpacing.cardPadding))
                row {
                    HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                        Text(String(Format.integer(coverage, locale: locale))).directionText(.scoreM)
                        Text(String(NumberFormatter().percentSymbol)).directionText(.button)
                    }
                    if let duration {
                        Text(String(duration)).directionText(.button).foregroundStyle(DirectionColor.nightDuration)
                    }
                }
                meter(coverage)
            }
        } else if let duration {
            Text(String(duration)).directionText(.scoreM)
        } else if window == nil {
            Text("night_recorded", tableName: "Direction").directionText(.headline)
        }
        if night.estimated && night.stages.isEmpty && minutes == nil {
            Text("night_missing_stages", tableName: "Direction").directionText(.labelMedium)
        }
    }

    private var subtitle: String? {
        let bedtime = night.bedBy.map { Format.text("bed_by_time", locale: locale, Format.clock($0)) }
        let estimate = night.hasMeasurements && night.estimated ? Format.text("estimated", locale: locale) : nil
        let parts = [estimate, dayCaption ?? (night.hasMeasurements ? bedtime : nil)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var duration: String? { night.duration.map { Format.activityDuration($0, locale: locale) } }

    private func range(_ key: String) -> String? {
        guard night.hasMeasurements, night.ticks.count >= 2, let first = night.ticks.first, let last = night.ticks.last,
              first.hour != nil, first.minute != nil, last.hour != nil, last.minute != nil else { return nil }
        return Format.text(key, locale: locale, Format.clock(first), Format.clock(last))
    }

    private var window: String? { range("sleep_time_range") }

    private var minutes: Int? {
        guard night.hasMeasurements, let value = night.awakeMinutes, value >= 0 else { return nil }
        return value
    }

    private var awake: String? {
        minutes.map { Format.text("night_awake", locale: locale, Format.integer($0, locale: locale)) }
    }

    private var spoken: String {
        var parts: [String?] = [Format.text("sleep", locale: locale), subtitle]
        if night.hasMeasurements {
            if let coverage = night.coverage {
                parts.append(Format.text("sleep_coverage_value", locale: locale, Format.percent(coverage, locale: locale)))
            }
            parts.append(duration)
            parts.append(range("night_window"))
            if let minutes {
                parts.append(Format.text(minutes == 1 ? "night_awake_one" : "night_awake_many", locale: locale, Format.integer(minutes, locale: locale)))
            }
            if night.stages.isEmpty && minutes == nil { parts.append(Format.text("live_no_sleep_stages", locale: locale)) }
        } else {
            parts.append(Format.text("night_empty", locale: locale))
            if canAdd { parts.append(Format.text("add_sleep", locale: locale)) }
        }
        return parts.compactMap { $0 }.joined(separator: ", ")
    }

    private var hint: String {
        if !canAdd { return Format.text("night_detail_hint", locale: locale) }
        return night.hasMeasurements ? Format.text("night_edit_hint", locale: locale) : ""
    }

    private static let count = 30

    static func activeBars(_ coverage: Int) -> Int {
        Int((Double(min(100, max(0, coverage))) * Double(count) / 100).rounded())
    }

    private func meter(_ coverage: Int) -> some View {
        let active = Self.activeBars(coverage)
        return TimelineView(clock.schedule) { frame in
            let time = clock.seconds(at: frame.date)
            Canvas { context, size in
                // Match the prototype's 142 × 20 view box, including its half-stroke cap insets.
                let dx = size.width * 0.45 / 142
                let dy = size.height / 20
                for index in 0..<Self.count {
                    let start = 0.18 + Double(index) * 0.042
                    let progress = DirectionMotion.Reveal.step(start, start + 0.35, time)
                    let half = 8 * (0.4 + 0.6 * progress)
                    let x = CGFloat(index) * 4.7
                    var stroke = Path()
                    stroke.move(to: CGPoint(x: (x + 3) * dx, y: (10 - half) * dy))
                    stroke.addLine(to: CGPoint(x: (x + 2) * dx, y: (10 + half) * dy))
                    let color = index < active && progress > 0 ? DirectionColor.nightLit : DirectionColor.nightUnlit
                    context.opacity = 0.32 + progress * 0.68
                    context.stroke(stroke, with: .color(color), style: StrokeStyle(lineWidth: 2.8 * dx, lineCap: .round))
                }
            }
        }
        .frame(height: Metrics.nightMeterHeight)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Night • readings and actions") {
    let full = DirectionNightData(
        score: 82, duration: .seconds(27_120), bedBy: .init(hour: 22, minute: 50),
        ticks: [.init(hour: 23, minute: 38), .init(hour: 7, minute: 22)],
        stages: [.init(start: 0, stage: .light), .init(start: 270, stage: .awake)], coverage: 91, awakeMinutes: 12)
    let duration = DirectionNightData(score: nil, duration: .seconds(25_200), bedBy: nil, ticks: [], stages: [])
    let estimated = DirectionNightData(score: nil, duration: .seconds(24_840), bedBy: nil, ticks: [], stages: [], estimated: true)
    let empty = DirectionNightData(score: nil, duration: nil, bedBy: nil, ticks: [], stages: [])
    let partial = DirectionNightData(score: nil, duration: .seconds(21_600), bedBy: nil, ticks: [], stages: [], coverage: 75)
    let states = [(full, false), (estimated, false), (duration, false), (partial, false), (empty, true), (empty, false), (estimated, true)]
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(states.indices, id: \.self) { i in
                DirectionNightContent(night: states[i].0, canAdd: states[i].1, clock: DirectionNightClock(), dayCaption: nil)
                    .background { DirectionNightSky(seconds: 8, quiet: true) }
                    .clipShape(RoundedRectangle(cornerRadius: DirectionRadius.card))
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .directionPresented()
}
#endif
