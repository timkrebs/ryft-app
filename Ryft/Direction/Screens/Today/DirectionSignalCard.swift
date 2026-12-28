import SwiftUI

/// The host owns the optional button and the originating navigation stack.
struct DirectionSignalCard: View {
    private typealias Metrics = DirectionSignalMetrics
    private typealias Format = DirectionDetailFormat

    let focus: DirectionTodayFocus
    let visible: Bool
    let actionable: Bool
    private let expanded: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var unitSize = DirectionTextStyle.bodyLMedium.size
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize = Metrics.numberSize
    @State private var onScreen = false
    private var motion = DirectionLoadingMotion()

    init(focus: DirectionTodayFocus, visible: Bool, actionable: Bool = false, expanded: Bool = false) {
        self.expanded = expanded
        self.focus = focus
        self.visible = visible
        self.actionable = actionable
    }

    var body: some View {
        let running = visible && onScreen && !motion.paused
        SignalLayout(share: Metrics.illustrationShare(typeSize), minimum: expanded ? 153 : Metrics.height) {
            copy
            TimelineView(AnimationTimelineSchedule(minimumInterval: 1 / 60, paused: !running)) { frame in
                let seconds = running ? frame.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) : Metrics.still
                DirectionFocusSignal(metric: focus.metric, seconds: seconds)
            }
            .accessibilityHidden(true)
        }
        .overlay(alignment: .topTrailing) {
            if actionable {
                DirectionIconView(.right, size: Metrics.chevron)
                    .padding(DirectionSpacing.controlPadding)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(Metrics.ink)
        .background(DirectionColor.pure)
        .clipShape(RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(spoken)))
        .accessibilityIdentifier((expanded ? "direction.detail.focus." : "direction.today.focus.") + focus.metric.rawValue)
        .onScrollVisibilityChange(threshold: 0.1) { onScreen = $0 }
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 0) {
            if expanded {
                let fullName = focus.metric == .hrv && !typeSize.isAccessibilitySize
                Text(fullName ? "focus_hrv_name" : focus.metric.measurementTitle, tableName: "Direction")
                    .directionText(.bodyMMedium)
                if let method = focus.hrvMetric, focus.reading.value != nil {
                    Text(String(method)).directionText(.captionMedium)
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Metrics.titleGap) {
                        Text("my_focus", tableName: "Direction").directionText(.cardTitle)
                        Text(String("·")).directionText(.labelMedium)
                        Text(focus.metric.title, tableName: "Direction").directionText(.labelMedium)
                    }.fixedSize()
                    VStack(alignment: .leading, spacing: Metrics.comparisonGap) {
                        Text("my_focus", tableName: "Direction").directionText(.cardTitle)
                        Text(focus.metric.title, tableName: "Direction").directionText(.labelMedium)
                    }
                }
            }
            measurement.padding(.top, expanded ? DirectionSpacing.cardPadding : Metrics.numberGap)
            if focus.reading.value != nil {
                detail.padding(.top, expanded ? DirectionSpacing.cardPadding : Metrics.comparisonGap)
            }
            if focus.sleepEstimated && focus.metric == .sleep {
                Text("estimated", tableName: "Direction").directionText(.captionMedium)
                    .padding(.top, DirectionSurfaceMetrics.lineGap)
            }
            if focus.basedOnGoals {
                Text("based_on_your_goals", tableName: "Direction").directionText(.small)
                    .padding(.top, DirectionSurfaceMetrics.lineGap)
            }
        }
        .multilineTextAlignment(.leading)
        .monospacedDigit()
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, DirectionSpacing.controlPadding)
        .padding(.vertical, DirectionSpacing.cardPadding)
    }

    @ViewBuilder private var measurement: some View {
        if let value = focus.reading.value {
            if focus.metric == .sleep, let duration = focus.sleepDuration {
                let minutes = Int(duration.components.seconds / 60)
                let row = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: Metrics.comparisonGap))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Metrics.titleGap))
                row {
                    if minutes >= 60 {
                        quantity(Format.integer(minutes / 60, locale: locale), unit: Format.text("unit_h", locale: locale))
                    }
                    quantity(Format.integer(minutes % 60, locale: locale), unit: UnitDuration.minutes.symbol)
                }
            } else {
                quantity(value, unit: focus.reading.unit)
            }
        } else {
            DirectionMeasurementText(value: nil).directionText(.scoreS)
        }
    }

    private func quantity(_ value: String, unit: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.numberGap) {
            Text(value, format: SignalReadingStyle(oxygen: focus.metric == .spo2, unitSize: unitSize, locale: locale))
                .font(DirectionTextStyle.scoreM.font(scaledSize: expanded && focus.metric != .sleep ? numberSize * 1.18 : numberSize))
                .tracking(Metrics.tracking)
            if let unit { Text(String(unit)).directionText(.bodyLMedium) }
        }
    }

    // Retain Health's complete localized value and spacing. Only style the unit glyph.
    private struct SignalReadingStyle: FormatStyle {
        let oxygen: Bool
        let unitSize: CGFloat
        let locale: Locale

        func format(_ value: String) -> AttributedString {
            var text = AttributedString(value)
            guard oxygen else { return text }
            let formatter = NumberFormatter()
            formatter.locale = locale
            if let symbol = formatter.percentSymbol, let unit = text.range(of: symbol) {
                text[unit].font = DirectionTextStyle.bodyLMedium.font(scaledSize: unitSize)
            }
            return text
        }
    }

    private func comparison(spoken: Bool) -> (change: String, period: String)? {
        guard let delta = focus.delta, let days = focus.comparisonDays, days > 0 else { return nil }
        let change = focus.metric == .hrv ? Format.percentChange(delta, locale: locale)
            : Format.text("heart_rate_bpm", locale: locale, Format.signed(delta, locale: locale))
        if days == 7, let count = focus.observationCount, (1..<days).contains(count) {
            return (change, Format.text("health_week_partial", locale: locale, Format.integer(count, locale: locale)))
        }
        let key = spoken ? "signal_average_spoken" : "signal_average"
        let period = days == 1 ? Format.text("signal_average_one", locale: locale)
            : Format.text(key, locale: locale, Format.integer(days, locale: locale))
        return (change, period)
    }

    @ViewBuilder private var detail: some View {
        let row = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Metrics.comparisonGap))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap))
        switch focus.metric {
        case .hrv, .rhr:
            if focus.pulseCarried {
                Text("health_week_carried", tableName: "Direction").directionText(.captionMedium)
            } else if let pair = comparison(spoken: false) {
                row {
                    Text(String(pair.change)).directionText(.captionStrong).layoutPriority(1)
                    Text(String(pair.period)).directionText(.captionMedium)
                }
            }
        case .sleep:
            if let coverage = focus.sleepCoverage {
                row {
                    Text("signal_sleep", tableName: "Direction").directionText(.captionMedium)
                    Text(String(Format.percent(coverage, locale: locale))).directionText(.captionStrong).layoutPriority(1)
                }
            }
        case .spo2:
            Text("signal_oxygen", tableName: "Direction").directionText(.captionMedium)
        }
    }

    private var spoken: String {
        let title = focus.metric == .rhr ? "resting_heart_rate" : focus.metric.rawValue
        var parts = [Format.text("my_focus", locale: locale), Format.text(title, locale: locale)]
        if let value = focus.reading.value {
            parts.append([value, focus.reading.unit, focus.hrvMetric].compactMap { $0 }.joined(separator: " "))
            switch focus.metric {
            case .hrv, .rhr:
                if focus.pulseCarried {
                    parts.append(Format.text("health_week_carried", locale: locale))
                } else if let pair = comparison(spoken: true) {
                    parts.append(pair.change + " " + pair.period)
                }
            case .sleep:
                if let coverage = focus.sleepCoverage {
                    parts.append(Format.text("sleep_coverage_value", locale: locale, Format.percent(coverage, locale: locale)))
                }
                if focus.sleepEstimated { parts.append(Format.text("estimated", locale: locale)) }
            case .spo2:
                parts.append(Format.text("signal_oxygen", locale: locale))
            }
        } else {
            parts.append(Format.text("live_not_available", locale: locale))
        }
        if focus.basedOnGoals { parts.append(Format.text("based_on_your_goals", locale: locale)) }
        return parts.joined(separator: ", ")
    }

    /// The text sets the card height. The drawing fills its trailing share without affecting layout.
    private struct SignalLayout: Layout {
        let share: CGFloat
        let minimum: CGFloat

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = proposal.width ?? Metrics.referenceWidth
            let copy = subviews[0].sizeThatFits(.init(width: width * (1 - share), height: nil))
            return CGSize(width: width, height: max(minimum, copy.height))
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            let art = bounds.width * share
            subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
                              proposal: .init(width: bounds.width - art, height: nil))
            subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing,
                              proposal: .init(width: art, height: bounds.height))
        }
    }
}

#if DEBUG
#Preview("Signal • four metrics and missing readings") {
    let locale = Locale(identifier: "de_DE")
    let duration = Duration.seconds(27_120)
    let choices: [DirectionTodayFocus] = [
        .init(metric: .hrv, reading: .init(value: "68", unit: "ms"), basedOnGoals: false, delta: 9, comparisonDays: 7),
        .init(metric: .rhr, reading: .init(value: "52", unit: "bpm"), basedOnGoals: true, delta: -3, comparisonDays: 7),
        .init(metric: .sleep, reading: .init(value: DirectionDetailFormat.duration(duration, locale: locale)),
              basedOnGoals: true, sleepCoverage: 91, sleepDuration: duration),
        .init(metric: .spo2, reading: .init(value: DirectionDetailFormat.percent(98, locale: locale)), basedOnGoals: true),
        .init(metric: .hrv, reading: .init(value: "55", unit: "ms"), basedOnGoals: false),
        .init(metric: .rhr, reading: .init(value: nil), basedOnGoals: true),
    ]
    ScrollView {
        VStack(spacing: DirectionSpacing.cardGap) {
            ForEach(choices.indices, id: \.self) { i in
                DirectionSignalCard(focus: choices[i], visible: true, actionable: choices[i].reading.value != nil)
            }
        }
        .padding(DirectionSpacing.cardPadding)
    }
    .environment(\.locale, locale)
    .background(DirectionColor.cloud)
    .directionPresented()
}

#Preview("Signal • large text, still") {
    let focus = DirectionTodayFocus(metric: .rhr, reading: .init(value: "53", unit: "bpm"), basedOnGoals: true,
                                    delta: 0, comparisonDays: 14)
    ScrollView {
        DirectionSignalCard(focus: focus, visible: true, actionable: false)
            .padding(DirectionSpacing.cardPadding)
    }
    .environment(\.locale, Locale(identifier: "en_US"))
    .environment(\.directionQuietMotion, true)
    .dynamicTypeSize(.accessibility3)
    .background(DirectionColor.cloud)
    .directionPresented()
}
#endif
