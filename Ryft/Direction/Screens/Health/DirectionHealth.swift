import SwiftUI

enum DirectionFocusMetric: String, CaseIterable {
    case hrv, rhr, sleep, spo2

    var title: LocalizedStringKey { .init(rawValue) }

    @ViewBuilder func icon(size: CGFloat, measurement: Bool = false) -> some View {
        switch self {
        case .hrv: DirectionIconView(measurement ? .pulse : .heart, size: size)
        case .rhr: DirectionIconView(.heart, size: size)
        case .sleep: DirectionIconView(.bed, size: size)
        case .spo2:
            (measurement ? DirectionGlyph.spo2Measurement : DirectionGlyph.spo2Lungs).frame(width: size, height: size)
        }
    }
}

struct DirectionHealth: View {
    @Environment(\.locale) private var locale
    private let health: DirectionHealthData
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var heartValueWidth = DirectionHealthMetrics.heartValueWidth
    @Binding private var selected: DirectionFocusMetric

    init(data: DirectionHealthData, selected: Binding<DirectionFocusMetric>) {
        health = data
        _selected = selected
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            focus
            heart
            DirectionHealthTiles(data: health)
            timeline
        }
    }

    private var focus: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("my_focus", tableName: "Direction").directionText(.cardTitle)
                            .frame(minHeight: DirectionHealthMetrics.focusLabelSlot, alignment: .topLeading)
                        Text("key_measurements_for_your_goals", tableName: "Direction").directionText(.small).foregroundStyle(DirectionColor.muted)
                    }
                    Spacer(minLength: DirectionSurfaceMetrics.iconGap)
                    DirectionIconView(.right)
                        .padding(.top, DirectionHealthMetrics.focusChevronInset)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, DirectionTodayMetrics.cardInset)
                .padding(.top, DirectionSurfaceMetrics.tileGap)
                .frame(minHeight: DirectionHealthMetrics.focusHeader, alignment: .top)
                .contentShape(Rectangle()).accessibilityElement(children: .combine)
                let columns = Array(repeating: GridItem(.flexible(minimum: DirectionHeight.hitArea), spacing: DirectionHealthMetrics.chipGap),
                                    count: typeSize.isAccessibilitySize ? 2 : DirectionFocusMetric.allCases.count)
                LazyVGrid(columns: columns, spacing: DirectionHealthMetrics.chipGap) {
                    ForEach(DirectionFocusMetric.allCases, id: \.self) { metric in
                        DirectionFilterChip(metric.title, selected: metric == selected, action: { selected = metric }) {
                            metric.icon(size: DirectionControlMetrics.circleIcon)
                        }
                    }
                }
                .padding(.leading, DirectionSurfaceMetrics.tileGap)
                .padding(.trailing, DirectionSpacing.cardPadding)
                .padding(.bottom, DirectionSpacing.cardGap)
            }
            .frame(minHeight: DirectionHealthMetrics.focusHeight, alignment: .top)
        }
    }

    private var heart: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                heartRow(hrv: true)
                    .frame(minHeight: DirectionHealthMetrics.firstHeartRow, alignment: .top)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                heartRow(hrv: false)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .frame(minHeight: DirectionHealthMetrics.heartHeight, alignment: .topLeading)
        }
    }

    private func heartRow(hrv: Bool) -> some View {
        let metric: DirectionFocusMetric = hrv ? .hrv : .rhr
        let title: LocalizedStringKey = hrv ? "hrv" : "resting_heart_rate"
        let number = hrv ? health.hrv : health.restingHeartRate
        let value = number.map { DirectionDetailFormat.integer($0, locale: locale) }
        let unit = hrv ? [UnitDuration.milliseconds.symbol, health.hrvMetric].compactMap { $0 }.joined(separator: " ")
            : String(localized: "unit_bpm", table: "Direction")
        let signed = if hrv {
            health.hrvDelta.map { DirectionDetailFormat.percentChange($0, locale: locale) }
        } else {
            health.heartRateDelta.map { DirectionDetailFormat.text("heart_rate_bpm", DirectionDetailFormat.signed($0, locale: locale)) }
        }
        let delta = signed.map { DirectionDetailFormat.text("delta_vs_days", $0, health.comparisonDays.formatted()) }
        let samples = hrv ? health.hrvTrend : health.heartRateTrend
        let hasSamples = samples.contains { $0 != nil }
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                metric.icon(size: DirectionSurfaceMetrics.smallIcon, measurement: true).accessibilityHidden(true)
                Text(title, tableName: "Direction").directionText(.labelStrong)
            }
            .frame(minHeight: DirectionHealthMetrics.heartTitleSlot, alignment: .top)
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap))
                : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSurfaceMetrics.unitGap))
            layout {
                HStack(alignment: .firstTextBaseline, spacing: DirectionControlMetrics.tickGap) {
                    DirectionMeasurementText(value: value, numericValue: number.map(Double.init)).directionText(.headline)
                        .fixedSize(horizontal: true, vertical: false)
                        .frame(minWidth: heartValueWidth, alignment: .leading)
                    if value != nil || (hrv && health.hrvMetric != nil && hasSamples) {
                        Text(String(unit)).directionText(.small).fixedSize(horizontal: true, vertical: false)
                    }
                    if let delta {
                        DirectionStateDot(DirectionColor.recovery, alignedTo: .smallMedium)
                            .padding(.leading, DirectionTodayMetrics.scoreOutset)
                        Text(String(delta)).directionText(.smallMedium)
                    }
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if hasSamples {
                    Group {
                        if samples.allSatisfy({ $0 != nil }) {
                            DirectionTrend(title, samples: samples.compactMap { $0 }, value: "", tint: DirectionColor.recovery)
                        } else {
                            DirectionTrend(title, dailySamples: samples, tint: DirectionColor.recovery)
                        }
                    }
                        .padding(.top, hrv ? -DirectionTodayMetrics.scoreOutset : -DirectionControlMetrics.tickGap)
                        .offset(y: typeSize.isAccessibilitySize ? 0 : -DirectionHealthMetrics.heartPlotLift)
                        .accessibilityHidden(true)
                }
            }
            .padding(.leading, DirectionSurfaceMetrics.smallIcon + DirectionSurfaceMetrics.iconGap)
        }
        .padding(.top, hrv ? DirectionSurfaceMetrics.metricTop : DirectionSpacing.cardGap)
        .accessibilityElement(children: .combine)
    }

    private var timeline: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("measurement_timeline", tableName: "Direction").directionText(.cardTitle)
                    .frame(minHeight: DirectionHealthMetrics.timelineTitleSlot, alignment: .topLeading)
                Text("today", tableName: "Direction").directionText(.caption).foregroundStyle(DirectionColor.muted)
                HStack(spacing: DirectionSpacing.cardGap) {
                    DirectionIconView(.bed).foregroundStyle(DirectionColor.sleep)
                        .frame(width: DirectionHealthMetrics.timelineTile, height: DirectionHealthMetrics.timelineTile)
                        .background(DirectionSurfaceMetrics.sleepTint, in: RoundedRectangle(cornerRadius: DirectionSurfaceMetrics.iconGap))
                        .accessibilityHidden(true)
                    Text("sleep", tableName: "Direction").directionText(.labelMedium)
                    Spacer(minLength: 0)
                    DirectionMeasurementText(value: health.sleepDuration.map { DirectionDetailFormat.duration($0, locale: locale) },
                                             numericValue: health.sleepDuration.map { Double($0.components.seconds) })
                        .directionText(.label).foregroundStyle(DirectionColor.muted)
                    DirectionIconView(.right).accessibilityHidden(true)
                }
                .padding(.leading, -DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionHeight.hitArea)
                .contentShape(Rectangle()).accessibilityElement(children: .combine)
            }
            .padding(.horizontal, DirectionTodayMetrics.cardInset)
            .padding(.top, DirectionSpacing.cardPadding - DirectionTodayMetrics.scoreOutset)
            .frame(minHeight: DirectionHealthMetrics.timelineHeight, alignment: .topLeading)
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var selected = DirectionFocusMetric.hrv
    DirectionTabPage(.health, day: DirectionDeviceFixtures.device.day) {
        DirectionHealth(data: DirectionDeviceFixtures.device.healthData, selected: $selected)
    }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif
