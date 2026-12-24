import SwiftUI

enum DirectionFocusMetric: String, CaseIterable {
    case hrv, rhr, sleep, spo2

    var title: LocalizedStringKey { .init(rawValue) }
    var measurementTitle: LocalizedStringKey { self == .rhr ? "resting_heart_rate" : title }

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
    @Environment(\.directionDetailBackdrop) private var backdrop
    private let health: DirectionHealthData
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var heartValueWidth = DirectionHealthMetrics.heartValueWidth
    @Binding private var selected: DirectionFocusMetric
    @State private var choseFocus = false
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    init(data: DirectionHealthData, selected: Binding<DirectionFocusMetric>) {
        health = data
        _selected = selected
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            DirectionHealthAge()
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
                        focusCaption
                            .directionText(.small).foregroundStyle(DirectionColor.muted)
                            .contentTransition(.opacity)
                            .animation(reduceMotion ? nil : DirectionMotion.Week.titleCrossfade(reduceMotion: false),
                                       value: choseFocus ? selected : nil)
                    }
                    Spacer(minLength: DirectionSurfaceMetrics.iconGap)
                }
                .padding(.horizontal, DirectionTodayMetrics.cardInset)
                .padding(.top, DirectionSurfaceMetrics.tileGap)
                .frame(minHeight: DirectionHealthMetrics.focusHeader, alignment: .top)
                .contentShape(Rectangle()).accessibilityElement(children: .combine)
                let columns = Array(repeating: GridItem(.flexible(minimum: DirectionHeight.hitArea), spacing: DirectionHealthMetrics.chipGap),
                                    count: typeSize.isAccessibilitySize ? 2 : DirectionFocusMetric.allCases.count)
                LazyVGrid(columns: columns, spacing: DirectionHealthMetrics.chipGap) {
                    ForEach(DirectionFocusMetric.allCases, id: \.self) { metric in
                        DirectionFilterChip(metric.title, selected: metric == selected, action: {
                            selected = metric
                            choseFocus = true
                        }) {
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

    /// Only a chip tap changes the caption. Reading updates keep the same identity and are immediate.
    private var focusCaption: Text {
        guard choseFocus else { return Text("key_measurements_for_your_goals", tableName: "Direction") }
        let reading = health.reading(for: selected, locale: locale)
        let value = [reading.value ?? "—", reading.value == nil ? nil : reading.unit].compactMap { $0 }.joined(separator: " ")
        let name = DirectionUnwiredNotice.localized(selected == .rhr ? "resting_heart_rate" : selected.rawValue, locale: locale)
        return Text(String([name, value].joined(separator: " · ")))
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
        let title = metric.measurementTitle
        let reading = health.reading(for: metric, locale: locale)
        let number = hrv ? health.hrv : health.restingHeartRate
        let value = reading.value
        let unit = [reading.unit, hrv ? health.hrvMetric : nil].compactMap { $0 }.joined(separator: " ")
        let delta = reading.changeLabel
        let samples = (hrv ? health.hrvTrend : health.heartRateTrend).map { $0?.isFinite == true ? $0 : nil }
        let series = backdrop ? nil : DirectionTrendSeries(days: health.trendDays, values: samples)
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
                        .accessibilityHidden(true)
                        .overlay {
                            if let series {
                                DirectionTrendInspection(series: series, metric: metric, unit: reading.unit ?? "",
                                                         variant: hrv ? health.hrvMetric : nil)
                                    .id(series)
                            }
                        }
                        .padding(.top, hrv ? -DirectionTodayMetrics.scoreOutset : -DirectionControlMetrics.tickGap)
                        .offset(y: typeSize.isAccessibilitySize ? 0 : -DirectionHealthMetrics.heartPlotLift)
                }
            }
            .padding(.leading, DirectionSurfaceMetrics.smallIcon + DirectionSurfaceMetrics.iconGap)
        }
        .padding(.top, hrv ? DirectionSurfaceMetrics.metricTop : DirectionSpacing.cardGap)
        .accessibilityElement(children: series == nil ? .combine : .contain)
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

/// Uses the same gated presentation as the destination. No model reads or age estimates here.
struct DirectionHealthAge: View {
    @Environment(\.directionLiveAge) private var entry
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    private var motion = DirectionInteractionMotion()

    var body: some View {
        if let entry, entry.visibility == .available, let page = entry.page {
            DirectionCard {
                VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
                    HStack(spacing: DirectionSurfaceMetrics.iconGap) {
                        DirectionIconView(.chart, size: DirectionSurfaceMetrics.smallIcon).accessibilityHidden(true)
                        Text("ryft_age", tableName: "Direction").directionText(.cardTitle)
                            .accessibilityHidden(includesSpokenTitle(page))
                        Spacer(minLength: 0)
                        DirectionIconView(.right).accessibilityHidden(true)
                    }
                    summary(page)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(DirectionSpacing.cardPadding)
            }
            .accessibilityElement(children: .combine)
            .directionRoute(.ryftAge, id: "direction.health.trends")
        }
    }

    private func includesSpokenTitle(_ page: DirectionAgePage) -> Bool {
        if case .reading(_, let copy) = page { return copy.spoken != nil }
        return false
    }

    @ViewBuilder private func summary(_ page: DirectionAgePage) -> some View {
        switch page {
        case .reading(let data, let copy):
            let layout = typeSize >= .xxLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.tileGap))
            layout {
                let units = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap))
                units {
                    Text(String(DirectionDetailFormat.decimal(data.age, locale: locale))).directionText(.scoreM)
                        .directionNumericTransition(motion.reduceMotion ? nil : data.age)
                    Text("years", tableName: "Direction").directionText(.bodyLMedium)
                }
                .layoutPriority(1)
                Text(String(copy.delta ?? DirectionRyftAge.comparison(data.delta, locale: locale)))
                    .directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(copy.spoken ?? DirectionDetailFormat.decimal(data.age, locale: locale))))
            note(copy.spokenRange ?? copy.qualifier)
            if let stale = copy.stale {
                note(stale)
            } else if let day = data.day {
                note(DirectionDetailFormat.text("as_of_date", locale: locale, DirectionDetailFormat.dayLabel(day, locale: locale)))
            }
        case .locked(let title, let detail, let progress, _, let stale):
            Text(String(title)).directionText(.labelStrong)
            if let progress {
                ProgressView(value: progress).tint(DirectionColor.recovery).accessibilityHidden(true)
            }
            // The first line is the served week count. The full explanation is on the detail page.
            note(detail?.components(separatedBy: "\n").first)
            note(stale)
        case .loading(let status):
            note(status.text(locale: locale))
        case .failed:
            Text("couldn_t_update", tableName: "Direction").directionText(.labelMedium)
        }
    }

    @ViewBuilder private func note(_ text: String?) -> some View {
        if let text { Text(String(text)).directionText(.caption).foregroundStyle(DirectionColor.muted) }
    }
}

#if DEBUG
#Preview("Health · RYFT Age") {
    DirectionHealthAge()
        .environment(\.directionLiveAge, DirectionAgeEntry(visibility: .available,
                                                         page: .reading(DirectionDeviceFixtures.device.ageData, DirectionAgeCopy())))
        .directionPresented()
}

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
