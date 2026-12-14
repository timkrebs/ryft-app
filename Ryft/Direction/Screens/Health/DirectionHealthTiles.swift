import SwiftUI

struct DirectionHealthTiles: View {
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.locale) private var locale
    private let health: DirectionHealthData
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionHealthData) { health = data }

    var body: some View {
        let column = GridItem(.flexible(), spacing: DirectionSpacing.cardGap)
        LazyVGrid(columns: Array(repeating: column, count: typeSize.isAccessibilitySize ? 1 : 2), spacing: DirectionSpacing.cardGap) {
            let duration = DirectionDetailFormat.duration(health.sleepDuration, locale: locale)
            metric(.sleep, value: duration, change: DirectionDetailFormat.percent(health.sleepScore, locale: locale)) {
                bars(.sleep, heights: health.sleepBars, value: duration)
            }
            .directionRoute(.sleepDetail, id: "direction.health.sleep")
            let oxygen = DirectionDetailFormat.percent(health.oxygenPercent, locale: locale)
            metric(.spo2, value: oxygen, change: nil) {
                bars(.spo2, heights: health.oxygenBars, value: oxygen)
            }
            let temperature = celsius(health.temperature)
            let delta = String.localizedStringWithFormat(String(localized: "delta_vs_days", table: "Direction"),
                                                         celsius(health.temperatureDelta), health.comparisonDays.formatted())
            metric(.temp, value: temperature, change: delta) {
                DirectionTrend("temp", samples: health.temperatureTrend, value: temperature, tint: DirectionColor.sleep,
                               size: DirectionHealthMetrics.temperaturePlot)
            }
            trends
                .directionRoute(.ryftAge, id: "direction.health.trends", comingSoon: comingSoon.contains(.ryftAge))
        }
    }

    private func celsius(_ temperature: Double) -> String {
        let value = temperature.formatted(.number.served(digits: 1).locale(locale))
            .replacingOccurrences(of: "-", with: "−")
        return String.localizedStringWithFormat(String(localized: "temperature_celsius", table: "Direction"), value)
    }

    private func bars(_ metric: DirectionFocusMetric, heights: [CGFloat], value: String) -> some View {
        let size = DirectionInstrumentMetrics.barsSize
        return DirectionBars(metric.title, fractions: heights.map { $0 / size.height }, activeCount: heights.count, value: value,
                             tint: DirectionColor.sleep.opacity(metric == .spo2 ? DirectionHealthMetrics.oxygenOpacity : 1),
                             barWidth: DirectionHealthMetrics.barsWidth, pitch: DirectionHealthMetrics.barsPitch, radius: DirectionHealthMetrics.barsRadius)
    }

    private func metric(_ metric: DirectionFocusMetric, value: String, change: String?, @ViewBuilder plot: () -> some View) -> some View {
        DirectionCard(radius: DirectionRadius.banner) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    metric.icon(size: DirectionSurfaceMetrics.smallIcon, measurement: true).accessibilityHidden(true)
                    Text(metric.title, tableName: "Direction").directionText(.labelStrong)
                }
                .frame(minHeight: DirectionHealthMetrics.metricTitleSlot, alignment: .top)
                let measurement = Text(String(value)).directionText(.headline)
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
                                plot().padding(.top, metric == .temp ? -DirectionTodayMetrics.scoreOutset : DirectionHealthMetrics.chipGap)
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

    private func changeLabel(_ change: String) -> some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.tickGap) {
            DirectionStateDot(DirectionColor.recovery, alignedTo: .smallMedium)
            Text(String(change)).directionText(.smallMedium)
        }
    }

    private var trends: some View {
        DirectionCard(radius: DirectionRadius.banner) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                    DirectionIconView(.chart, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                    Text("trends", tableName: "Direction").directionText(.labelStrong)
                }
                .frame(minHeight: DirectionHealthMetrics.trendsIconTop - DirectionSurfaceMetrics.metricTop, alignment: .top)
                HStack(alignment: .top, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text("view_all_metrics", tableName: "Direction").directionText(.caption)
                        .padding(.top, DirectionHealthMetrics.trendsLabelTop - DirectionHealthMetrics.trendsIconTop)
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
