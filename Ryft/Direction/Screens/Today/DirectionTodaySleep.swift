import SwiftUI

struct DirectionTodaySleep: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    let night: DirectionNightData
    private let detail: Bool
    private let dayCaption: String?
    private let noNight: DirectionTodayNoNight?
    @ScaledMetric(relativeTo: .caption2) private var step = DirectionTodayMetrics.stageStep
    @ScaledMetric(relativeTo: .caption2) private var tickHeight = DirectionTodayMetrics.tickHeight

    init(night: DirectionNightData, detail: Bool = false, dayCaption: String? = nil,
         noNight: DirectionTodayNoNight? = nil) {
        self.detail = detail
        self.night = night
        self.dayCaption = dayCaption
        self.noNight = noNight
    }

    /// Spec §2.1: a morning without a night says so in words (never a bare dash); with the check-in offered or skipped, "Add sleep".
    static func showsNoNight(_ noNight: DirectionTodayNoNight?, night: DirectionNightData) -> Bool {
        noNight != nil && !night.hasMeasurements
    }

    /// The card opens Add sleep when it offers it, else the Sleep detail.
    static func route(_ noNight: DirectionTodayNoNight?, night: DirectionNightData) -> DirectionRoute {
        showsNoNight(noNight, night: night) && noNight?.offersAddSleep == true ? .addSleep : .sleepDetail
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                let stacked = typeSize.isAccessibilitySize
                let header = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                header {
                    Text(night.score != nil ? "sleep_quality_title" : "sleep", tableName: "Direction").directionText(.cardTitle)
                    if !stacked { Spacer(minLength: DirectionSpacing.cardGap) }
                    if let subtitle { Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
                }
                .padding(.trailing, DirectionTodayMetrics.bedtimeTrailing - DirectionTodayMetrics.sleepTrailing)
                .frame(minHeight: DirectionTodayMetrics.sleepTitleSlot, alignment: .top)
                if !detail, Self.showsNoNight(noNight, night: night) {
                    noNightContent
                } else {
                    content
                }
            }
            .padding(.leading, DirectionTodayMetrics.cardInset)
            .padding(.trailing, DirectionTodayMetrics.sleepTrailing)
            .padding(.top, DirectionSpacing.cardPadding)
            // Without a night the card closes up (spec §0.3), as the no-device Today's sleep card does (139:1231).
            .frame(minHeight: !detail && Self.showsNoNight(noNight, night: night) ? nil : DirectionTodayMetrics.sleepHeight,
                   alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var noNightContent: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            Text("no_sleep_recorded", tableName: "Direction").directionText(.cardTitle)
            if noNight?.offersAddSleep == true {
                Text("add_sleep", tableName: "Direction").directionText(.labelStrong)
                    .frame(minWidth: DirectionNoDeviceMetrics.sleepActionWidth, minHeight: DirectionHeight.actionPill)
                    .background(DirectionColor.volt, in: Capsule())
            }
        }
        .padding(.bottom, DirectionSpacing.cardPadding)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            measurements
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTodayMetrics.sleepScoreSlot, alignment: .topLeading)
            if night.estimated {
                Text("live_estimated_sleep", tableName: "Direction").directionText(.caption)
            }
            if detail {
                if !night.stages.isEmpty { stages }
            } else if night.stages.isEmpty {
                emptyChart
            } else {
                stages.directionScoreReveal(.sleep, measured: night.score != nil, plot: true)
            }
        }
    }

    var measurements: some View {
        let row = typeSize > .large ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap))
            : AnyLayout(HStackLayout(alignment: .center, spacing: DirectionSpacing.cardPadding))
        return row {
            if let quality = night.score {
                let points = DirectionDetailFormat.integer(quality, locale: locale)
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(String(points)).directionText(.scoreL).directionNumericTransition(Double(quality))
                    Text("sleep_points_unit", tableName: "Direction").directionText(.cardTitle)
                }
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(DirectionDetailFormat.text("sleep_points", locale: locale, points))))
            }
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                DirectionMeasurementText(value: duration, numericValue: night.duration.map { Double($0.components.seconds) })
                    .directionText(night.score == nil ? (duration == nil ? .scoreL : .headline) : .bodyMStrong)
                    .accessibilityLabel(Text("live_duration", tableName: "Direction"))
                    .accessibilityValue(spokenDuration)
                if let coverage = night.coverage {
                    let label = DirectionDetailFormat.percent(coverage, locale: locale)
                    Text(String(DirectionDetailFormat.text("sleep_coverage_value", locale: locale, label)))
                        .directionText(.small).foregroundStyle(DirectionColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var duration: String? { night.duration.map { DirectionDetailFormat.duration($0, locale: locale) } }

    private var spokenDuration: Text {
        guard let duration else { return Text("live_not_available", tableName: "Direction") }
        return Text(String([duration, dayCaption].compactMap { $0 }.joined(separator: ", ")))
    }

    private var subtitle: String? {
        if detail, let first = night.ticks.first, let last = night.ticks.last {
            return DirectionDetailFormat.text("percent_range", locale: locale, DirectionDetailFormat.clock(first), DirectionDetailFormat.clock(last))
        }
        return night.bedBy.map { DirectionDetailFormat.text("bed_by_time", locale: locale, DirectionDetailFormat.clock($0)) }
    }

    private var stages: some View {
        HStack(alignment: .top, spacing: typeSize.isAccessibilitySize ? DirectionSurfaceMetrics.iconGap : 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(DirectionSleepStage.allCases, id: \.self) { stage in
                    Text(stage.label, tableName: "Direction").directionText(.tiny)
                        .frame(minHeight: step, alignment: .leading)
                }
            }
            .offset(y: DirectionTodayMetrics.firstStageY - step / 2)
            .frame(minWidth: DirectionTodayMetrics.sleepLabelWidth, alignment: .leading)
            VStack(spacing: DirectionTodayMetrics.tickGap) {
                plot
                HStack(spacing: 0) {
                    ForEach(night.ticks.indices, id: \.self) { index in
                        if !typeSize.isAccessibilitySize || index == 0 || index == night.ticks.count - 1 {
                            if index > 0 { Spacer(minLength: DirectionSurfaceMetrics.unitGap) }
                            Text(String(DirectionDetailFormat.clock(night.ticks[index]))).directionText(.micro)
                        }
                    }
                }
                .frame(minHeight: detail ? nil : tickHeight, alignment: .top)
            }
        }
        .foregroundStyle(DirectionColor.muted)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("sleep_stages", tableName: "Direction"))
        .accessibilityValue(stageSummary)
    }

    private var stageSummary: Text {
        let times = night.ticks.map(DirectionDetailFormat.clock)
        if let start = times.first, let end = times.last, times.count > 1 {
            return Text(String(DirectionDetailFormat.text("percent_range", locale: locale, start, end)))
        }
        return duration.map { Text(String($0)) } ?? Text("live_not_available", tableName: "Direction")
    }

    private var chartHeight: CGFloat {
        DirectionTodayMetrics.plotHeight + (step - DirectionTodayMetrics.stageStep) * 3
    }

    private var emptyChart: some View {
        Text(night.hasMeasurements ? "live_no_sleep_stages" : "live_no_sleep_for_night", tableName: "Direction")
            .directionText(.caption)
            .foregroundStyle(DirectionColor.muted)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: chartHeight)
            .padding(.bottom, DirectionTodayMetrics.tickGap + tickHeight)
    }

    private var plot: some View {
        let metrics = DirectionTodayMetrics.self
        return Canvas { context, size in
            let scale = size.width / metrics.plotWidth
            func line(from start: CGPoint, to end: CGPoint, color: Color, style: StrokeStyle) {
                var path = Path()
                path.move(to: start)
                path.addLine(to: end)
                context.stroke(path, with: .color(color), style: style)
            }
            var previous: CGFloat?
            var previousEnd: CGFloat?
            for (index, sample) in night.stages.enumerated() {
                let end = sample.end ?? (index + 1 < night.stages.count ? night.stages[index + 1].start : metrics.plotWidth)
                let y = metrics.firstStageY + CGFloat(sample.stage.rawValue) * step
                if let previous, previousEnd == sample.start {
                    // 116:722 has half a dash at each end. One stage spans five periods, two stages span nine.
                    let length = abs(previous - y)
                    let period = length / (length > step * 1.5 ? 9 : 5)
                    let dash = period * 4 / 9
                    let style = StrokeStyle(lineWidth: DirectionStroke.hairline, dash: [dash, period - dash], dashPhase: dash / 2)
                    line(from: CGPoint(x: sample.start * scale, y: previous), to: CGPoint(x: sample.start * scale, y: y),
                         color: DirectionColor.inactive, style: style)
                }
                let inset = sample.stage == .awake ? DirectionStroke.hairline : metrics.stageCap
                let padding = min(inset, (end - sample.start) / 2)
                line(from: CGPoint(x: (sample.start + padding) * scale, y: y), to: CGPoint(x: (end - padding) * scale, y: y),
                     color: sample.stage.color,
                     style: StrokeStyle(lineWidth: sample.stage == .awake ? 2 * metrics.stageCap : metrics.stageStroke, lineCap: .round))
                previous = y
                previousEnd = end
            }
            let baseline = size.height - (metrics.plotHeight - metrics.baselineY)
            // Vector_32 spans 44 periods, with 6/13 of each period painted.
            let period = size.width / 44
            let dash = period * 6 / 13
            line(from: CGPoint(x: 0, y: baseline), to: CGPoint(x: size.width, y: baseline), color: DirectionColor.inactive,
                 style: StrokeStyle(lineWidth: DirectionStroke.hairline, dash: [dash, period - dash], dashPhase: dash / 2))
        }
        .frame(height: chartHeight)
    }
}

#if DEBUG
#Preview {
    DirectionTodaySleep(night: DirectionDeviceFixtures.device.night)
        .padding(DirectionSpacing.cardPadding)
        .background(DirectionColor.cloud)
        .directionPresented()
}
#endif

extension DirectionSleepStage {
    var label: LocalizedStringKey {
        switch self {
        case .awake: "awake"
        case .rem: "rem"
        case .light: "light"
        case .deep: "deep"
        }
    }

    var color: Color {
        switch self {
        case .awake: DirectionColor.strain
        case .rem: DirectionColor.sleep
        case .light: DirectionColor.inactive
        case .deep: DirectionColor.carbon
        }
    }
}
