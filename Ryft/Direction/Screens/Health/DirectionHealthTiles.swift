import SwiftUI

struct DirectionHealthTiles: View {
    let data: DirectionHealthData
    let selected: DirectionFocusMetric
    let choose: (DirectionFocusMetric) -> Void
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var phase
    @State private var entered = false
    private var motion = DirectionInteractionMotion()

    private var reduceMotion: Bool { motion.reduceMotion || !visible || phase != .active }

    var body: some View {
        let count = type >= .xxLarge ? 1 : 2
        let grid = GridItem(.flexible(), spacing: HealthWeekStyle.gap, alignment: .top)
        LazyVGrid(columns: Array(repeating: grid, count: count), spacing: HealthWeekStyle.gap) {
            ForEach(Array(DirectionFocusMetric.allCases.enumerated()), id: \.element) { index, metric in
                HealthMetricTile(data: data, metric: metric, selected: selected == metric, entered: entered,
                                 reduceMotion: reduceMotion, choose: choose)
                    .opacity(entered || reduceMotion ? 1 : 0)
                    .offset(y: entered || reduceMotion ? 0 : 10)
                    .animation(reduceMotion ? nil : HealthWeekStyle.entrance(index: index), value: entered)
            }
        }
        .onChange(of: visible && phase == .active, initial: true) { _, active in
            if active { entered = true }
        }
    }
}

private struct HealthMetricTile: View {
    let data: DirectionHealthData
    let metric: DirectionFocusMetric
    let selected: Bool
    let entered: Bool
    let reduceMotion: Bool
    let choose: (DirectionFocusMetric) -> Void
    @Environment(\.locale) private var locale
    @State private var inspected: Int?

    var body: some View {
        let series = metric == .hrv || metric == .rhr ? data.focusSeries(metric) : nil
        let shape = RoundedRectangle(cornerRadius: HealthWeekStyle.radius)
        let reading = data.reading(for: metric, locale: locale)
        return Button {
            choose(metric)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    icon(metric).foregroundStyle(metric.healthTint)
                    Text(String(metric.healthTitle(locale))).directionText(.bodyMStrong)
                    if metric == .hrv, data.hrv != nil, let method = data.hrvMetric {
                        Text(String(method)).directionText(.captionStrong).foregroundStyle(HealthWeekStyle.muted)
                    }
                    Spacer(minLength: 0)
                    DirectionIconView(.down, size: 15)
                        .foregroundStyle(selected ? metric.healthTint : HealthWeekStyle.muted)
                        .animation(reduceMotion ? nil : HealthWeekStyle.change, value: selected)
                }
                HealthWeekValue(metric: metric, number: metric.healthValue(data))
                    .padding(.top, 4)
                Text(String(caption(metric, reading: reading) ?? " "))
                    .directionText(.captionMedium)
                    .foregroundStyle(HealthWeekStyle.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Keep the caption's original height so the plot does not move under the finger.
                    .opacity(inspected == nil ? 1 : 0)
                    .overlay(alignment: .leading) {
                        if let inspected, let series, let unit = reading.unit {
                            Text(String(series.label(inspected, unit: unit, locale: locale)))
                                .directionText(.captionStrong)
                                .foregroundStyle(metric.healthTint)
                                .lineLimit(1).minimumScaleFactor(0.7)
                                .accessibilityHidden(true)
                                .allowsHitTesting(false)
                        }
                    }
                HealthWeekSparkline(data: data, metric: metric, reveal: entered || reduceMotion)
                    .frame(height: 32)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .foregroundStyle(DirectionColor.pure)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .background(HealthWeekStyle.carbon, in: shape)
            .overlay {
                shape.strokeBorder(metric.healthTint, lineWidth: 2)
                    .opacity(selected ? 1 : 0)
                    .animation(reduceMotion ? nil : HealthWeekStyle.change, value: selected)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(metric.healthTitle(locale, spoken: true))))
        .accessibilityValue(Text(String(spoken(metric, reading: reading))))
        .accessibilityHint(Text("health_week_show", tableName: "Direction"))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("direction.health." + metric.rawValue)
        .overlay(alignment: .bottom) {
            // A sibling accessibility element preserves both actions: select the tile or inspect its trend.
            // Only a trend with readings reserves the bottom 44 points for inspection.
            if let series, let unit = reading.unit {
                GeometryReader { proxy in
                    DirectionTrendInspection(selected: $inspected, series: series, metric: metric, unit: unit,
                                             variant: metric == .hrv ? data.hrvMetric : nil, plotWidth: proxy.size.width)
                        .id(series)
                }
                .frame(height: DirectionHeight.hitArea)
                .padding(.horizontal, 14)
                .padding(.bottom, 5)
            }
        }
    }

    @ViewBuilder private func icon(_ metric: DirectionFocusMetric) -> some View {
        switch metric {
        case .sleep: DirectionIconView(.moon, size: 18)
        case .spo2: DirectionIconView(.drop, size: 18)
        default: metric.icon(size: 18, measurement: true)
        }
    }

    private func caption(_ metric: DirectionFocusMetric, reading: DirectionHealthReading) -> String? {
        switch metric {
        case .spo2: return DirectionDetailFormat.text("health_week_oxygen", locale: locale)
        case .sleep: return reading.change
        case .rhr where data.pulseCarried: return reading.change
        default:
            let count = metric == .hrv ? data.hrvComparisonCount : data.pulseComparisonCount
            if let count, (1..<7).contains(count), let change = reading.change {
                let partial = DirectionDetailFormat.text("health_week_partial", locale: locale, DirectionDetailFormat.integer(count, locale: locale))
                return change + " · " + partial
            }
            return reading.change.map { DirectionDetailFormat.text("health_week_delta", locale: locale, $0) }
        }
    }

    private func spoken(_ metric: DirectionFocusMetric, reading: DirectionHealthReading) -> String {
        let count: Int? = switch metric {
        case .hrv: data.hrvComparisonCount
        case .rhr: data.pulseComparisonCount
        default: nil
        }
        var coverage: String?
        if let count, (1..<7).contains(count), reading.change != nil, !(metric == .rhr && data.pulseCarried) {
            coverage = DirectionDetailFormat.text("health_week_partial", locale: locale, DirectionDetailFormat.integer(count, locale: locale))
        }
        let method = metric == .hrv ? data.hrvMetric : nil
        let value = metric.spokenValue(metric.healthValue(data), locale: locale)
        return [method, value, reading.changeLabel, coverage].compactMap { $0 }.joined(separator: ", ")
    }
}

struct HealthWeekValue: View {
    let metric: DirectionFocusMetric
    let number: Int?
    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if let number {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    if metric == .sleep {
                        digits(number / 60)
                        Text("unit_h", tableName: "Direction").directionText(.bodyMStrong)
                        digits(number % 60)
                        Text(String(UnitDuration.minutes.symbol)).directionText(.bodyMStrong)
                    } else {
                        digits(number)
                        Text(String(unit)).directionText(.bodyMStrong)
                    }
                }
            } else {
                Text(String("–")).directionText(.scoreS)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }

    private var unit: String {
        switch metric {
        case .hrv: UnitDuration.milliseconds.symbol
        case .rhr: DirectionDetailFormat.text("unit_bpm", locale: locale)
        case .spo2: String(NumberFormatter().percentSymbol)
        case .sleep: ""
        }
    }

    private func digits(_ number: Int) -> some View {
        Text(String(DirectionDetailFormat.integer(number, locale: locale)))
            .directionText(.scoreS).fontWeight(.bold).monospacedDigit()
    }
}

struct HealthWeekSparkline: View {
    let data: DirectionHealthData
    let metric: DirectionFocusMetric
    var reveal = true
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let reduceMotion = motion.reduceMotion
        let runs = HealthWeek(data: data, metric: metric).segments
        let tint = metric.healthTint
        Canvas { context, size in
            guard size.width > 8, size.height > 8 else { return }
            for run in runs {
                let points = run.map { CGPoint(x: 4 + $0.x * (size.width - 8), y: 4 + $0.y * (size.height - 8)) }
                guard let first = points.first, let last = points.last else { continue }
                var path = Path()
                path.move(to: first)
                for (start, end) in zip(points, points.dropFirst()) {
                    let x = (start.x + end.x) / 2
                    path.addCurve(to: end, control1: CGPoint(x: x, y: start.y), control2: CGPoint(x: x, y: end.y))
                }
                var fill = path
                fill.addLine(to: CGPoint(x: last.x, y: size.height))
                fill.addLine(to: CGPoint(x: first.x, y: size.height))
                fill.closeSubpath()
                context.fill(fill, with: .linearGradient(Gradient(colors: [tint.opacity(0.34), tint.opacity(0)]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                context.stroke(path, with: .color(tint), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                if points.count == 1 || run.last == runs.last?.last {
                    context.fill(Path(ellipseIn: CGRect(x: last.x - 3.6, y: last.y - 3.6, width: 7.2, height: 7.2)), with: .color(tint))
                }
            }
        }
        .mask(alignment: .leading) {
            Rectangle().scaleEffect(x: reveal ? 1 : 0, anchor: .leading)
                .animation(reduceMotion ? nil : HealthWeekStyle.trace, value: reveal)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Health · tiles") {
    @Previewable @State var selected = DirectionFocusMetric.hrv
    DirectionHealthTiles(data: HealthWeekPreview.data, selected: selected, choose: { selected = $0 })
        .padding().directionPresented()
}
#endif
