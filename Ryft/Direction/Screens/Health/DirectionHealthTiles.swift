import SwiftUI

struct DirectionHealthTiles: View {
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.directionLiveAge) private var age
    @Environment(\.locale) private var locale
    private let health: DirectionHealthData
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionHealthData) { health = data }

    var body: some View {
        let column = GridItem(.flexible(), spacing: DirectionSpacing.cardGap)
        LazyVGrid(columns: Array(repeating: column, count: typeSize.isAccessibilitySize ? 1 : 2), spacing: DirectionSpacing.cardGap) {
            let duration = health.sleepDuration.map { DirectionDetailFormat.duration($0, locale: locale) }
            metric(.sleep, value: duration, number: health.sleepDuration.map { Double($0.components.seconds) }) {
                if !health.sleepBars.isEmpty { bars(.sleep, heights: health.sleepBars, value: duration ?? "").accessibilityHidden(true) }
            }
            .directionRoute(.sleepDetail, id: "direction.health.sleep")
            let oxygen = health.oxygenPercent.map { DirectionDetailFormat.percent($0, locale: locale) }
            metric(.spo2, value: oxygen, number: health.oxygenPercent.map(Double.init)) {
                if !health.oxygenBars.isEmpty { bars(.spo2, heights: health.oxygenBars, value: oxygen ?? "").accessibilityHidden(true) }
            }
            // A served Age leads Health in its own card (`DirectionHealthAge`); a tile that would only say Coming soon is hidden (D13).
            if age == nil, !comingSoon.contains(.ryftAge) {
                trends.directionRoute(.ryftAge, id: "direction.health.trends")
            }
        }
    }

    private func bars(_ metric: DirectionFocusMetric, heights: [CGFloat], value: String) -> some View {
        let size = DirectionInstrumentMetrics.barsSize
        return DirectionBars(metric.title, fractions: heights.map { $0 / size.height }, activeCount: heights.count, value: value,
                             tint: DirectionColor.sleep.opacity(metric == .spo2 ? DirectionHealthMetrics.oxygenOpacity : 1),
                             barWidth: DirectionHealthMetrics.barsWidth, pitch: DirectionHealthMetrics.barsPitch, radius: DirectionHealthMetrics.barsRadius)
    }

    private func metric(_ metric: DirectionFocusMetric, value: String?, number: Double?, @ViewBuilder plot: () -> some View) -> some View {
        DirectionCard(radius: DirectionRadius.banner) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    metric.icon(size: DirectionSurfaceMetrics.smallIcon, measurement: true).accessibilityHidden(true)
                    Text(metric.title, tableName: "Direction").directionText(.labelStrong)
                }
                .frame(minHeight: DirectionHealthMetrics.metricTitleSlot, alignment: .top)
                let measurement = DirectionMeasurementText(value: value, numericValue: number).directionText(.headline)
                let change = metric == .sleep ? health.sleepScore : nil
                let stacked = VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                    measurement
                    if let change { changeLabel(change) }
                    plot()
                }
                if typeSize > .large {
                    stacked
                } else {
                    ViewThatFits(in: .horizontal) {
                        ZStack(alignment: .topLeading) {
                            HStack(alignment: .top, spacing: 0) {
                                measurement.fixedSize()
                                Spacer(minLength: 0)
                                plot().padding(.top, DirectionHealthMetrics.chipGap)
                            }
                            if let change { changeLabel(change).padding(.top, DirectionHealthMetrics.metricValueSlot) }
                        }
                        stacked
                    }
                }
            }
            .padding(.leading, DirectionSpacing.cardPadding)
            .padding(.trailing, DirectionSurfaceMetrics.tileGap)
            .padding(.top, DirectionSurfaceMetrics.metricTop)
            .frame(minHeight: DirectionHealthMetrics.metricHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func changeLabel(_ value: Int) -> some View {
        let change = DirectionDetailFormat.percent(value, locale: locale)
        return HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.tickGap) {
            DirectionStateDot(DirectionColor.recovery, alignedTo: .smallMedium)
            Text(String(change)).directionText(.smallMedium).directionNumericTransition(Double(value))
                .accessibilityLabel(Text("sleep_score", tableName: "Direction"))
                .accessibilityValue(Text(String(change)))
        }
    }

    private var trends: some View {
        DirectionCard(radius: DirectionRadius.banner) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(.chart, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                    Text(age == nil ? "trends" : "ryft_age", tableName: "Direction").directionText(.labelStrong)
                }
                .frame(minHeight: DirectionHealthMetrics.trendsIconTop - DirectionSurfaceMetrics.metricTop, alignment: .top)
                HStack(alignment: .top, spacing: DirectionSurfaceMetrics.unitGap) {
                    if age == nil {
                        Text("view_all_metrics", tableName: "Direction").directionText(.caption)
                            .padding(.top, DirectionHealthMetrics.trendsLabelTop - DirectionHealthMetrics.trendsIconTop)
                    }
                    Spacer(minLength: 0)
                    DirectionIconView(.right).accessibilityHidden(true)
                }
                .padding(.leading, DirectionHealthMetrics.timelineTile)
            }
            .padding(.leading, DirectionSpacing.cardPadding)
            .padding(.trailing, DirectionHealthMetrics.trendsTrailing)
            .padding(.top, DirectionSurfaceMetrics.metricTop)
            .frame(minHeight: DirectionHealthMetrics.metricHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
