import SwiftUI
import Charts

/// A daily series as an instrument (`ChartStyle`): header readout, 1.5 pt linear
/// line broken at missing days, dated axes with nice bounds, threshold rules for
/// scores, dashed baseline, optional personal-range band, markers only at today
/// and the window's min / max, and scrubbing with a haptic per day. Insights' open
/// trend card (docs/work/2026-11-16-nocturne/design.md §P5-5.2) draws it without the
/// header, in its card's colour: ink for readiness, recovery teal for HRV.
struct TrendChart: View {
    let points: [TrendPoint]
    let spec: MetricSpec
    /// Defaults to the span of the points.
    var window: ChartWindow? = nil
    /// Last day of the window (`TrendSeries.to`); defaults to the newest point.
    var end: Date? = nil
    var baseline: Double? = nil
    /// Personal range, e.g. the 30-day min–max.
    var band: ClosedRange<Double>? = nil
    var showsHeader = true
    var interactive = true
    var height: CGFloat = 150
    /// The line's colour, and its band's and markers'; `nil` is the metric's (`spec.color`).
    var color: Color?
    /// Day (`YYYY-MM-DD`) → the status word, for each day the user marked (design-spec §4.2): drawn dotted with no marker,
    /// never counted in the header's change, the scrub's "vs average" or VoiceOver's average. `[:]` marks nothing.
    var statusNames: [String: String] = [:]
    /// The spans the strip under the axis brackets.
    var statusSpans: [StatusSpanMark] = []
    /// The legend's sentence under the strip; `nil` draws no legend.
    var statusLegend: String? = nil
    /// What VoiceOver adds after the chart's own sentence (the count, then one sentence per span).
    var statusSpoken: String? = nil
    /// The legend's accessibility identifier.
    var statusIdentifier: String? = nil

    @State private var selection: Date?
    /// Where each bracket sits, read from the chart's proxy.
    @State private var bracketPositions = StatusBracketPositions()
    /// The brackets whose word didn't fit: the legend names them.
    @State private var unlabelled: Set<String> = []
    @Environment(\.dynamicTypeSize) private var typeSize

    private var lineColor: Color { color ?? spec.color }

    private struct Plotted: Identifiable {
        let date: Date
        let value: Double
        /// Consecutive days share a segment; a missing day starts a new one.
        let segment: Int
        /// A day the user marked with a status.
        let marked: Bool
        var id: Date { date }
    }

    /// A point of the line as Charts draws it: one series per stretch of one style, so a stretch touching a status day is
    /// dotted and the rest solid. The point where two stretches meet is in both.
    private struct LinePoint: Identifiable {
        let id: String
        let date: Date
        let value: Double
        let series: Int
        let dotted: Bool
    }

    private var data: [Plotted] {
        var out: [Plotted] = []
        var segment = 0
        for p in points {
            guard let v = p.value else { continue }
            let d = p.date
            if let prev = out.last, d.timeIntervalSince(prev.date) > 1.5 * 86_400 { segment += 1 }
            out.append(Plotted(date: d, value: v, segment: segment, marked: statusNames[p.day] != nil))
        }
        return out
    }

    /// The values that count: every one but a status day's (all of them when nothing is marked).
    private func counted(_ data: [Plotted]) -> [Plotted] { data.filter { !$0.marked } }

    private func line(_ data: [Plotted]) -> [LinePoint] {
        var out: [LinePoint] = []
        var series = 0
        var start = 0
        while start < data.count {
            var end = start
            while end + 1 < data.count, data[end + 1].segment == data[start].segment { end += 1 }
            let run = Array(data[start...end])
            if run.count == 1 {
                out.append(LinePoint(id: "\(series)-0", date: run[0].date, value: run[0].value, series: series, dotted: run[0].marked))
                series += 1
            } else {
                for piece in TrendLine.pieces(Array(run.indices), marked: { run[$0].marked }) {
                    for k in piece.range {
                        out.append(LinePoint(id: "\(series)-\(k)", date: run[k].date, value: run[k].value, series: series,
                                             dotted: piece.dotted))
                    }
                    series += 1
                }
            }
            start = end + 1
        }
        return out
    }

    private var resolvedWindow: ChartWindow {
        if let window { return window }
        guard let first = points.first?.date, let last = points.last?.date else { return .week }
        return ChartWindow(days: Int(last.timeIntervalSince(first) / 86_400) + 1)
    }

    private var endDate: Date { end ?? data.last?.date ?? .now }

    private func nearest(to date: Date?, in data: [Plotted]) -> Plotted? {
        guard let date else { return nil }
        return data.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    @Environment(\.usesRyftScope) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// The Ryft light system (ADR 0031 §2–3): the line and today's square marker in `ink`, gridlines `line`, axis labels in
    /// Utility `muted`, no glow, gradient or area fill. The header, VoiceOver sentence and audio graph are Nocturne's.
    @ViewBuilder private var ryftBody: some View {
        let data = data
        VStack(alignment: .leading, spacing: Theme.Ryft.space(3)) {
            if showsHeader {
                ChartHeader(spec: spec, value: data.last?.value,
                            delta: data.last?.marked == true ? nil : .vsSevenDayMean(points, excluding: Set(statusNames.keys)),
                            window: resolvedWindow.title)
            }
            Group {
                if data.count < 2 {
                    Text("Not enough data yet")
                        .ryftType(.bodySmall)
                        .foregroundStyle(Theme.Ryft.muted)
                        .frame(maxWidth: .infinity, minHeight: height)
                } else {
                    ryftChart(data)
                        .chartAppear()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(spec.title))
            .accessibilityValue(Text(accessibilitySummary(data)))
            .accessibilityChartDescriptor(SeriesChartDescriptor(title: spec.title, valueName: spec.title,
                                                                points: counted(data).map { ($0.date, $0.value) },
                                                                valueText: spec.text))
            if data.count >= 2, !statusSpans.isEmpty {
                statusStrip
            }
        }
    }

    /// `chart(_:)` in the light system: everything `ink` on paper; references dashed in `muted`, thresholds and the range
    /// band flat `line` / `panel`; markers square (8 pt, the 4 pt grid), filled for today, hollow with a 1 pt `ink` edge
    /// for the min / max and a status day.
    private func ryftChart(_ data: [Plotted]) -> some View {
        let window = resolvedWindow
        let xDomain = window.domain(endingAt: endDate)
        var values = data.map(\.value)
        if let baseline { values.append(baseline) }
        if let band { values += [band.lowerBound, band.upperBound] }
        let scale = ChartStyle.scale(for: values, spec: spec)
        let selected = nearest(to: selection, in: data)
        let last = data.last
        let counted = counted(data)
        let extremes = counted.count < 3 ? [] : [counted.min { $0.value < $1.value }, counted.max { $0.value < $1.value }]
            .compactMap { $0 }
            .filter { $0.date != last?.date }

        return Chart {
            if let band {
                RectangleMark(xStart: .value("From", xDomain.lowerBound), xEnd: .value("To", xDomain.upperBound),
                              yStart: .value("Low", band.lowerBound), yEnd: .value("High", band.upperBound))
                    .foregroundStyle(Theme.Ryft.panel)
            }
            ForEach(spec.thresholds, id: \.self) { v in
                RuleMark(y: .value("Threshold", v))
                    .foregroundStyle(Theme.Ryft.line)
                    .lineStyle(ChartStyle.threshold)
            }
            if let baseline {
                RuleMark(y: .value("Baseline", baseline))
                    .foregroundStyle(Theme.Ryft.muted)
                    .lineStyle(ChartStyle.baseline)
                    .annotation(position: .top, alignment: .leading, spacing: 1) {
                        Text(String(localized: "baseline \(spec.text(baseline))"))
                            .font(ChartStyle.ryftAxisFont)
                            .foregroundStyle(Theme.Ryft.muted)
                            .padding(.horizontal, Theme.Ryft.grid)
                            .background(Theme.Ryft.paper)
                    }
            }
            ForEach(line(data)) { p in
                LineMark(x: .value("Day", p.date), y: .value(spec.title, p.value),
                         series: .value("Segment", p.series))
                    .interpolationMethod(.linear)
                    .foregroundStyle(Theme.Ryft.ink)
                    .lineStyle(p.dotted ? ChartStyle.statusLine : ChartStyle.line)
            }
            ForEach(extremes) { p in
                PointMark(x: .value("Day", p.date), y: .value(spec.title, p.value))
                    .symbol { ryftHollowMarker }
            }
            if let s = selected {
                RuleMark(x: .value("Day", s.date))
                    .foregroundStyle(Theme.Ryft.muted)
                    .lineStyle(StrokeStyle(lineWidth: Theme.Ryft.lineWidth))
                    .annotation(position: .top, spacing: Theme.Ryft.grid,
                                overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        ScrubReadout(value: spec.text(s.value),
                                     date: s.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                                     delta: s.marked ? statusName(s.date) : scrubDelta(s.value, data: data))
                    }
                PointMark(x: .value("Day", s.date), y: .value(spec.title, s.value))
                    .symbol(.square)
                    .foregroundStyle(Theme.Ryft.ink)
                    .symbolSize(ChartStyle.ryftMarker)
            } else if let last {
                if last.marked {
                    PointMark(x: .value("Day", last.date), y: .value(spec.title, last.value))
                        .symbol { ryftHollowMarker }
                        .annotation(position: .top, spacing: Theme.Ryft.grid) { ryftLastLabel(last.value) }
                } else {
                    PointMark(x: .value("Day", last.date), y: .value(spec.title, last.value))
                        .symbol(.square)
                        .foregroundStyle(Theme.Ryft.ink)
                        .symbolSize(ChartStyle.ryftMarker)
                        .annotation(position: .top, spacing: Theme.Ryft.grid) { ryftLastLabel(last.value) }
                }
            }
        }
        .chartXScale(domain: xDomain)
        .chartYScale(domain: scale.domain)
        .chartXAxis { ChartStyle.ryftXAxis(window.ticks(endingAt: endDate), format: window.format) }
        .chartYAxis { ChartStyle.ryftYAxis(scale.ticks, unit: spec.yAxisUnit, label: spec.axis) }
        .chartXSelection(value: interactive ? $selection : .constant(nil))
        .sensoryFeedback(.selection, trigger: selected?.date)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Color.clear.preference(key: StatusBracketPositionsKey.self,
                                       value: Self.positions(statusSpans, proxy: proxy, geometry: geometry))
            }
        }
        .onPreferenceChange(StatusBracketPositionsKey.self) { bracketPositions = $0 }
        .frame(height: height)
    }

    private var ryftHollowMarker: some View {
        Rectangle()
            .strokeBorder(Theme.Ryft.ink, lineWidth: Theme.Ryft.lineWidth)
            .background(Rectangle().fill(Theme.Ryft.paper))
            .frame(width: ChartStyle.ryftMarker.width, height: ChartStyle.ryftMarker.height)
    }

    private func ryftLastLabel(_ value: Double) -> some View {
        Text(spec.number(value))
            .font(ChartStyle.ryftAxisFont)
            .foregroundStyle(Theme.Ryft.ink)
    }

    @ViewBuilder private var existingBody: some View {
        let data = data
        VStack(alignment: .leading, spacing: 10) {
            if showsHeader {
                ChartHeader(spec: spec, value: data.last?.value,
                            delta: data.last?.marked == true ? nil : .vsSevenDayMean(points, excluding: Set(statusNames.keys)),
                            window: resolvedWindow.title)
            }
            Group {
                if data.count < 2 {
                    Text("Not enough data yet")
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(maxWidth: .infinity, minHeight: height)
                } else {
                    chart(data)
                        .chartAppear()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(spec.title))
            .accessibilityValue(Text(accessibilitySummary(data)))
            // The audio graph lists the counted points only.
            .accessibilityChartDescriptor(SeriesChartDescriptor(title: spec.title, valueName: spec.title,
                                                                points: counted(data).map { ($0.date, $0.value) },
                                                                valueText: spec.text))
            if data.count >= 2, !statusSpans.isEmpty {
                statusStrip
            }
        }
    }

    /// The brackets under the axis (4 pt below its labels), then the legend. From AX1 every name goes to the legend.
    @ViewBuilder private var statusStrip: some View {
        let labels = !typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: 4) {
            StatusBracketStrip(marks: statusSpans, positions: bracketPositions, labels: labels)
                .onPreferenceChange(StatusBracketUnlabelledKey.self) { unlabelled = $0 }
            if let statusLegend {
                StatusBracketLegend(sentence: statusLegend,
                                    unlabelled: statusSpans.filter { !labels || unlabelled.contains($0.id) }.map(\.legendLabel))
                    .accessibilityIdentifier(statusIdentifier ?? "trend.status.legend")
            }
        }
        .padding(.top, StatusBracketSpec.topGap - 10)
    }

    private func chart(_ data: [Plotted]) -> some View {
        let window = resolvedWindow
        let xDomain = window.domain(endingAt: endDate)
        var values = data.map(\.value)
        if let baseline { values.append(baseline) }
        if let band { values += [band.lowerBound, band.upperBound] }
        let scale = ChartStyle.scale(for: values, spec: spec)
        let selected = nearest(to: selection, in: data)
        let last = data.last
        // Min / max markers from the counted days, unless they are today's point.
        let counted = counted(data)
        let extremes = counted.count < 3 ? [] : [counted.min { $0.value < $1.value }, counted.max { $0.value < $1.value }]
            .compactMap { $0 }
            .filter { $0.date != last?.date }

        return Chart {
            if let band {
                RangeBand(x: xDomain, y: band, color: lineColor)
            }
            ThresholdRules(values: spec.thresholds)
            if let baseline {
                BaselineRule(value: baseline, label: String(localized: "baseline \(spec.text(baseline))"))
            }
            ForEach(line(data)) { p in
                LineMark(x: .value("Day", p.date), y: .value(spec.title, p.value),
                         series: .value("Segment", p.series))
                    .interpolationMethod(.linear)
                    .foregroundStyle(lineColor)
                    .lineStyle(p.dotted ? ChartStyle.statusLine : ChartStyle.line)
            }
            ForEach(extremes) { p in
                PointMark(x: .value("Day", p.date), y: .value(spec.title, p.value))
                    .symbol {
                        Circle()
                            .strokeBorder(lineColor, lineWidth: 1)
                            .background(Circle().fill(Theme.surface))
                            .frame(width: ChartStyle.marker.width, height: ChartStyle.marker.height)
                    }
            }
            if let s = selected {
                RuleMark(x: .value("Day", s.date))
                    .foregroundStyle(Theme.textTertiary)
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, spacing: 4,
                                overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        // On a status day the readout names the status where the change would go (not counted).
                        ScrubReadout(value: spec.text(s.value),
                                     date: s.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                                     delta: s.marked ? statusName(s.date) : scrubDelta(s.value, data: data))
                    }
                PointMark(x: .value("Day", s.date), y: .value(spec.title, s.value))
                    .foregroundStyle(lineColor)
                    .symbolSize(ChartStyle.marker)
            } else if let last {
                // Today's marker; hollow on a status day, as the min / max markers.
                if last.marked {
                    PointMark(x: .value("Day", last.date), y: .value(spec.title, last.value))
                        .symbol { hollowMarker }
                        .annotation(position: .top, spacing: 3) { lastLabel(last.value) }
                } else {
                    PointMark(x: .value("Day", last.date), y: .value(spec.title, last.value))
                        .foregroundStyle(lineColor)
                        .symbolSize(ChartStyle.marker)
                        .annotation(position: .top, spacing: 3) { lastLabel(last.value) }
                }
            }
        }
        .chartXScale(domain: xDomain)
        .chartYScale(domain: scale.domain)
        .chartXAxis { ChartStyle.xAxis(window.ticks(endingAt: endDate), format: window.format) }
        .chartYAxis { ChartStyle.yAxis(scale.ticks, unit: spec.yAxisUnit, label: spec.axis) }
        .chartXSelection(value: interactive ? $selection : .constant(nil))
        .sensoryFeedback(.selection, trigger: selected?.date)
        .chartOverlay { proxy in
            // The brackets' x positions, from the plot itself (design-spec §4.4: never re-derived).
            GeometryReader { geometry in
                Color.clear.preference(key: StatusBracketPositionsKey.self,
                                       value: Self.positions(statusSpans, proxy: proxy, geometry: geometry))
            }
        }
        .onPreferenceChange(StatusBracketPositionsKey.self) { bracketPositions = $0 }
        .frame(height: height)
    }

    private var hollowMarker: some View {
        Circle()
            .strokeBorder(lineColor, lineWidth: 1)
            .background(Circle().fill(Theme.surface))
            .frame(width: ChartStyle.marker.width, height: ChartStyle.marker.height)
    }

    private func lastLabel(_ value: Double) -> some View {
        Text(spec.number(value))
            .font(ChartStyle.axisFont)
            .foregroundStyle(Theme.textPrimary)
    }

    private func statusName(_ date: Date) -> String {
        statusNames[DayFormat.string(from: date)] ?? ""
    }

    /// Each span's first and last day on the plot's x axis, in the chart's own coordinates.
    private static func positions(_ spans: [StatusSpanMark], proxy: ChartProxy, geometry: GeometryProxy) -> StatusBracketPositions {
        guard !spans.isEmpty else { return StatusBracketPositions() }
        let plot = proxy.plotFrame.map { geometry[$0] } ?? CGRect(origin: .zero, size: geometry.size)
        var positions = StatusBracketPositions(plotMaxX: plot.maxX)
        for span in spans {
            guard let a = proxy.position(forX: span.first), let b = proxy.position(forX: span.last) else { continue }
            positions.spans[span.id] = (plot.minX + min(a, b))...(plot.minX + max(a, b))
        }
        return positions
    }

    /// "+3 ms vs baseline", or against the mean of the counted days without a baseline.
    private func scrubDelta(_ value: Double, data: [Plotted]) -> String {
        let counted = counted(data)
        let values = (counted.isEmpty ? data : counted).map(\.value)
        let reference = baseline ?? values.reduce(0, +) / Double(max(values.count, 1))
        let d = value - reference
        let signed = "\(d >= 0 ? "+" : "−")\(spec.deltaMagnitude(abs(d)))"
        return baseline != nil ? String(localized: "\(signed) vs baseline") : String(localized: "\(signed) vs average")
    }

    /// "Latest 66 ms, average 62 ms over 28 days" (the counted days only), then what the status days add.
    private func accessibilitySummary(_ data: [Plotted]) -> String {
        guard let last = data.last else { return String(localized: "No data") }
        let counted = counted(data)
        var summary: String
        if counted.isEmpty {
            summary = String(localized: "Latest \(spec.text(last.value))", comment: "VoiceOver: a trend chart's newest value when no day counts for an average.")
        } else {
            let avg = counted.map(\.value).reduce(0, +) / Double(counted.count)
            summary = String(localized: "Latest \(spec.text(last.value)), average \(spec.text(avg)) over \(counted.count)\u{00A0}days")
        }
        if let statusSpoken { summary += ". " + statusSpoken }
        return summary
    }
}

#Preview("TrendChart", traits: .sizeThatFitsLayout) {
    DarkPreview {
        VStack(spacing: 28) {
            TrendChart(points: MockData.trend(.readiness, range: .week).points, spec: .readiness,
                       window: .week, height: 110)
            let hrv = MockData.trend(.hrv, range: .month)
            TrendChart(points: hrv.points, spec: .hrv, window: .month, baseline: hrv.baseline,
                       band: hrv.min.flatMap { lo in hrv.max.map { lo...$0 } })
            TrendChart(points: MockData.trend(.strain, range: .quarter).points, spec: .strain, window: .quarter)
            // Insights' open card: no header, the card's colour.
            TrendChart(points: MockData.trend(.readiness, range: .month).points, spec: .readiness, window: .month,
                       showsHeader: false, color: Theme.textPrimary)
        }
    }
}

/// Status days (design-spec §4): two adjacent spans, an open one running past today, and a one-day span at 90 days.
private struct TrendChartStatusPreview: View {
    private func marks(_ series: TrendSeries, _ periods: [StatusPeriod], days: Int) -> TrendStatusDays {
        let end = series.to.flatMap(DayFormat.date(from:)) ?? .now
        return TrendStatusDays(periods: periods, window: DayFormat.days(endingAt: end, count: days))
    }

    private func period(_ status: AthleteStatus, _ from: Int, _ until: Int?) -> StatusPeriod {
        let day = { (shift: Int) in DayFormat.string(from: DayFormat.shift(.now, days: shift)) }
        return StatusPeriod(status: status, from: day(from), until: until.map(day), updatedAt: .now)
    }

    private func chart(_ metric: TrendMetric, _ range: TrendRange, _ periods: [StatusPeriod]) -> some View {
        let series = MockData.trend(metric, range: range)
        let marks = marks(series, periods, days: range.days)
        return TrendChart(points: series.points, spec: metric.spec, window: ChartWindow(days: range.days), showsHeader: false,
                          color: TrendCardStyle(metric).line, statusNames: marks.names(locale: Locale(identifier: "en_GB")),
                          statusSpans: marks.marks(locale: Locale(identifier: "en_GB")),
                          statusLegend: TrendStatusDays.legend(locale: Locale(identifier: "en_GB")),
                          statusSpoken: marks.spoken(locale: Locale(identifier: "en_GB")))
    }

    var body: some View {
        VStack(spacing: 28) {
            chart(.hrv, .month, [period(.travelling, -14, -10), period(.sick, -9, -7)])
            chart(.readiness, .month, [period(AthleteStatus(rawValue: "parental_leave"), -3, nil)])
            chart(.rhr, .quarter, [period(.injured, -40, -40)])
        }
    }
}

#Preview("TrendChart · Ryft", traits: .sizeThatFitsLayout) {
    VStack(spacing: 28) {
        TrendChart(points: MockData.trend(.readiness, range: .week).points, spec: .readiness,
                   window: .week, interactive: false, height: 110)
        let hrv = MockData.trend(.hrv, range: .month)
        TrendChart(points: hrv.points, spec: .hrv, window: .month, baseline: hrv.baseline,
                   band: hrv.min.flatMap { lo in hrv.max.map { lo...$0 } })
        TrendChart(points: [], spec: .readiness, window: .week, height: 110)
    }
    .padding()
    .ryftDesignPreview()
}

#Preview("TrendChart · status days", traits: .sizeThatFitsLayout) {
    DarkPreview { TrendChartStatusPreview() }
}

#Preview("TrendChart · status days · AX3", traits: .sizeThatFitsLayout) {
    DarkPreview { TrendChartStatusPreview() }
        .environment(\.dynamicTypeSize, .accessibility3)
}
