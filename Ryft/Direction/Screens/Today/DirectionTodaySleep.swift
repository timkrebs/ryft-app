#if DEBUG
import SwiftUI

struct DirectionTodaySleep: View {
    @Environment(\.locale) private var locale
    let fixture: DirectionDeviceFixtures
    private let detail: Bool
    @ScaledMetric(relativeTo: .caption2) private var step = DirectionTodayMetrics.stageStep

    init(fixture: DirectionDeviceFixtures, detail: Bool = false) {
        self.detail = detail
        self.fixture = fixture
    }

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(detail ? "sleep_score" : "sleep", tableName: "Direction").directionText(.cardTitle)
                    Spacer(minLength: DirectionSpacing.cardGap)
                    Text(String(subtitle)).directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.trailing, DirectionTodayMetrics.bedtimeTrailing - DirectionTodayMetrics.sleepTrailing)
                .frame(minHeight: DirectionTodayMetrics.sleepTitleSlot, alignment: .top)
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    DirectionTodayScore(value: fixture.sleepScore, style: .scoreL, numeralWidth: DirectionTodayMetrics.sleepNumeralWidth,
                                        unitWidth: DirectionTodayMetrics.sleepUnitWidth)
                    Text(String(fixture.durationLabel(locale: locale))).directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                }
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTodayMetrics.sleepScoreSlot, alignment: .topLeading)
                stages
            }
            .padding(.leading, DirectionTodayMetrics.cardInset)
            .padding(.trailing, DirectionTodayMetrics.sleepTrailing)
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionTodayMetrics.sleepHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        if detail, let first = fixture.sleepTicks.first, let last = fixture.sleepTicks.last {
            return DirectionDetailFormat.text("percent_range", fixture.clock(first), fixture.clock(last))
        }
        return DirectionDetailFormat.text("bed_by_22_50", fixture.clock(fixture.bedBy))
    }

    private var stages: some View {
        HStack(alignment: .top, spacing: 0) {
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
                    ForEach(fixture.sleepTicks.indices, id: \.self) { index in
                        if index > 0 { Spacer(minLength: 0) }
                        Text(String(fixture.clock(fixture.sleepTicks[index]))).directionText(.micro)
                    }
                }
            }
        }
        .foregroundStyle(DirectionColor.muted)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("sleep_stages", tableName: "Direction"))
        .accessibilityValue(Text(String(fixture.durationLabel(locale: locale))))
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
            for (index, sample) in fixture.stages.enumerated() {
                let end = index + 1 < fixture.stages.count ? fixture.stages[index + 1].start : metrics.plotWidth
                let y = metrics.firstStageY + CGFloat(sample.stage.rawValue) * step
                if let previous {
                    // 116:722 has half a dash at each end. One stage spans five periods, two stages span nine.
                    let length = abs(previous - y)
                    let period = length / (length > step * 1.5 ? 9 : 5)
                    let dash = period * 4 / 9
                    let style = StrokeStyle(lineWidth: DirectionStroke.hairline, dash: [dash, period - dash], dashPhase: dash / 2)
                    line(from: CGPoint(x: sample.start * scale, y: previous), to: CGPoint(x: sample.start * scale, y: y),
                         color: DirectionColor.inactive, style: style)
                }
                let inset = sample.stage == .awake ? DirectionStroke.hairline : metrics.stageCap
                line(from: CGPoint(x: (sample.start + inset) * scale, y: y), to: CGPoint(x: (end - inset) * scale, y: y),
                     color: sample.stage.color,
                     style: StrokeStyle(lineWidth: sample.stage == .awake ? 2 * metrics.stageCap : metrics.stageStroke, lineCap: .round))
                previous = y
            }
            let baseline = size.height - (metrics.plotHeight - metrics.baselineY)
            // Vector_32 spans 44 periods, with 6/13 of each period painted.
            let period = size.width / 44
            let dash = period * 6 / 13
            line(from: CGPoint(x: 0, y: baseline), to: CGPoint(x: size.width, y: baseline), color: DirectionColor.inactive,
                 style: StrokeStyle(lineWidth: DirectionStroke.hairline, dash: [dash, period - dash], dashPhase: dash / 2))
        }
        .frame(height: DirectionTodayMetrics.plotHeight + (step - DirectionTodayMetrics.stageStep) * 3)
    }
}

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
#endif
