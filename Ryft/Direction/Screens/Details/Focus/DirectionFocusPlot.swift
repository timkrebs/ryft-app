import SwiftUI

struct DirectionFocusPlot: View {
    private typealias Format = DirectionDetailFormat
    let metric: DirectionFocusMetric
    let series: DirectionTrendSeries
    @Binding var selection: Date?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    private var selected: Int {
        series.days.dates.firstIndex { $0 == selection } ?? series.days.dates.indices.last ?? 0
    }

    private func label(_ index: Int) -> String {
        let calendar = series.days.calendar
        let format = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        let date = series.days.dates[index].formatted(format.month(.abbreviated).day())
        guard let value = series.values[index], let integer = Int(exactly: value.rounded()) else {
            return date + " · " + Format.text("health_missing", locale: locale)
        }
        let reading: String = switch metric {
        case .hrv: Format.integer(integer, locale: locale) + " " + UnitDuration.milliseconds.symbol
        case .rhr: Format.text("heart_rate_bpm", locale: locale, Format.integer(integer, locale: locale))
        case .sleep: Format.activityDuration(.seconds(Double(integer) * 60), locale: locale)
        case .spo2: Format.percent(integer, locale: locale)
        }
        let estimate = series.estimatedIndices.contains(index) ? " · " + Format.text("estimated", locale: locale) : ""
        return date + " · " + reading + estimate
    }

    var body: some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(spacing: DirectionSurfaceMetrics.lineGap) {
                DirectionDetailHeading("journal_last_seven_days", note: label(selected))
                ViewThatFits(in: .horizontal) {
                    chart.frame(minWidth: 7 * DirectionHeight.hitArea)
                    ScrollView(.horizontal) {
                        chart.frame(width: 7 * DirectionHeight.hitArea)
                    }
                    .defaultScrollAnchor(.trailing)
                    .scrollIndicators(.hidden)
                }
            }
            .padding(DirectionSpacing.cardPadding)
        }
    }

    private var chart: some View {
        VStack(spacing: DirectionSurfaceMetrics.lineGap) {
            Canvas { context, size in
                draw(context, size)
            }
            .frame(height: 94)
            .accessibilityHidden(true)
            .overlay {
                HStack(spacing: 0) {
                    ForEach(series.values.indices, id: \.self) { index in
                        Color.clear.contentShape(Rectangle())
                            .onTapGesture { select(index) }
                    }
                }
            }
            HStack(spacing: 0) {
                ForEach(series.values.indices, id: \.self) { index in
                    let calendar = series.days.calendar
                    let style = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                    let date = series.days.dates[index].formatted(style.weekday(typeSize > .large ? .narrow : .short))
                    Button { select(index) } label: {
                        Text(String(date)).directionText(.captionStrong)
                            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                            .background(index == selected ? DirectionColor.volt : .clear, in: RoundedRectangle(cornerRadius: 12))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(String(label(index))))
                    .accessibilityAddTraits(index == selected ? .isSelected : [])
                    .accessibilityIdentifier("direction.focus.day." + String(index))
                }
            }
        }
    }

    private func select(_ index: Int) {
        guard series.values.indices.contains(index) else { return }
        withAnimation(reduceMotion ? nil : DirectionMotion.select) { selection = series.days.dates[index] }
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize) {
        let values = series.values.compactMap { $0 }
        guard let low = values.min(), let high = values.max() else { return }
        let width = size.width / CGFloat(series.values.count)
        let ink = GraphicsContext.Shading.color(DirectionColor.carbon)
        for n in 1...3 {
            let rule = CGRect(x: 0, y: size.height * CGFloat(n) / 4, width: size.width, height: 1)
            context.fill(Path(rule), with: .color(DirectionColor.hairline))
        }
        var previous: CGPoint?
        var points: [(Int, CGPoint)] = []
        for (index, reading) in series.values.enumerated() {
            guard let reading else { previous = nil; continue }
            let ratio = high == low ? 0.5 : (high - reading) / (high - low)
            let point = CGPoint(x: (CGFloat(index) + 0.5) * width, y: 10 + ratio * (size.height - 20))
            if let previous {
                // Both controls remain inside the endpoints' bounds. A missing slot starts a new path.
                let middle = (previous.x + point.x) / 2
                var line = Path()
                line.move(to: previous)
                line.addCurve(to: point, control1: CGPoint(x: middle, y: previous.y), control2: CGPoint(x: middle, y: point.y))
                var fill = line
                fill.addLine(to: CGPoint(x: point.x, y: size.height))
                fill.addLine(to: CGPoint(x: previous.x, y: size.height))
                fill.closeSubpath()
                let tint = Gradient(colors: [DirectionColor.volt.opacity(0.45), .clear])
                context.fill(fill, with: .linearGradient(tint, startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                context.stroke(line, with: ink, lineWidth: 2)
            }
            points.append((index, point))
            previous = point
        }
        for (index, point) in points {
            let radius: CGFloat = index == selected ? 6 : 3
            let dot = Path(ellipseIn: CGRect(x: point.x-radius, y: point.y-radius, width: radius*2, height: radius*2))
            context.fill(dot, with: .color(index == selected ? DirectionColor.volt : DirectionColor.pure))
            context.stroke(dot, with: ink, lineWidth: 2)
        }
    }
}

#if DEBUG
#Preview("Sleep trend") {
    if let series = DirectionFocusDetail.sample.focusSeries(.sleep) {
        DirectionFocusPlot(metric: .sleep, series: series, selection: .constant(nil)).directionPresented()
    }
}
#endif
