import SwiftUI

extension EnvironmentValues {
    @Entry var healthDetailDate: Date? = nil
}

struct DirectionFocusDetail: View {
    @Environment(\.healthDetailDate) private var initialDay
    @State private var plotDay: Date?
    private typealias Format = DirectionDetailFormat
    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.dynamicTypeSize) private var typeSize
    @Namespace private var segment
    @State private var selected: DirectionFocusMetric
    private let health: DirectionHealthData?
    private let readStatus: DirectionReadStatus?
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }

    init(metric: DirectionFocusMetric, health: DirectionHealthData?, calendar: Calendar = DirectionDetailFormat.utcCalendar,
         readStatus: DirectionReadStatus? = nil) {
        _selected = State(initialValue: metric)
        self.health = health
        self.readStatus = readStatus
    }

    private var info: LocalizedStringKey {
        switch selected {
        case .hrv: "focus_hrv_info"
        case .rhr: "focus_pulse_info"
        case .sleep: "focus_sleep_info"
        case .spo2: "focus_oxygen_info"
        }
    }

    var body: some View {
        DirectionDetailPage("my_focus", info: info, refresh: .health) {
            if let readStatus { readStatus }
            tabs
            VStack(spacing: DirectionSpacing.cardGap) {
                let focus = health?.detailFocus(selected, locale: locale)
                    ?? DirectionTodayFocus(metric: selected, reading: .init(value: nil), basedOnGoals: false)
                DirectionSignalCard(focus: focus, visible: true, expanded: true)
                if let health {
                    if let series = health.focusSeries(selected) {
                        DirectionFocusPlot(metric: selected, series: series, selection: Binding(
                            get: { plotDay ?? initialDay }, set: { plotDay = $0 }))
                            .directionDetailGroup(0)
                    }
                    if let comparison = comparison(health, focus) {
                        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
                            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.lineGap) {
                                Text("focus_comparison", tableName: "Direction").directionText(.cardTitle)
                                Text(String(comparison)).directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(DirectionSpacing.controlPadding)
                        }.directionDetailGroup(1)
                    }
                    related(health).directionDetailGroup(2)
                }
            }
            .id(selected)
            .transition(.opacity)
            .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: selected)
        }
    }

    private var tabs: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            ForEach(DirectionFocusMetric.allCases, id: \.self) { metric in
                Button {
                    selected = metric
                } label: {
                    Text(metric.title, tableName: "Direction").directionText(.labelStrong)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea)
                        .background {
                            if selected == metric {
                                RoundedRectangle(cornerRadius: DirectionSpacing.cardGap).fill(DirectionColor.pure)
                                    .matchedGeometryEffect(id: "selection", in: segment)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(metric == selected ? .isSelected : [])
                .accessibilityIdentifier("direction.focus.segment." + metric.rawValue)
            }
        }
        .padding(DirectionControlMetrics.segmentInset)
        .background(DirectionColor.hairline, in: RoundedRectangle(cornerRadius: DirectionSpacing.cardPadding))
        .animation(reduceMotion ? nil : DirectionMotion.select, value: selected)
    }

    private func comparison(_ health: DirectionHealthData, _ focus: DirectionTodayFocus) -> String? {
        guard let value = focus.reading.value else { return nil }
        switch selected {
        case .sleep:
            guard let coverage = focus.sleepCoverage else { return nil }
            return Format.text("sleep_coverage_value", locale: locale, Format.percent(coverage, locale: locale))
        case .spo2: return nil
        case .hrv, .rhr:
            if selected == .rhr && health.pulseCarried { return Format.text("health_week_carried", locale: locale) }
            guard focus.delta != nil, let unit = focus.reading.unit,
                  let mean = selected == .hrv ? health.focus.hrvMean : health.focus.pulseMean else { return nil }
            let now = value + " " + unit
            let previous = Format.integer(mean, locale: locale) + " " + unit
            if let count = selected == .hrv ? health.hrvComparisonCount : health.pulseComparisonCount, (1..<7).contains(count) {
                return now + " · " + previous + " · " + Format.text("health_week_partial", locale: locale, Format.integer(count, locale: locale))
            }
            if health.comparisonDays == 1 { return Format.text("focus_comparison_day", locale: locale, now, previous) }
            return Format.text("focus_comparison_values", locale: locale, now, Format.integer(health.comparisonDays, locale: locale), previous)
        }
    }

    private func related(_ health: DirectionHealthData) -> some View {
        let sleep = selected == .sleep
        let value = sleep ? health.focus.coverage : health.focus.recovery
        return DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            DirectionSettingsRow.detailLink(sleep ? "sleep" : "recovery", icon: sleep ? .bed : .heart,
                                            subtitle: Format.text(sleep ? "detail_night_last" : "today", locale: locale),
                                            formattedValue: value.map { Format.percent($0, locale: locale) },
                                            size: typeSize) { open(sleep ? .sleepDetail : .recoveryDetail) }
                .accessibilityIdentifier("direction.focus.related")
        }
    }
}

extension DirectionSettingsRow {
    static func detailLink(_ title: LocalizedStringKey, icon: DirectionIcon, subtitle: String?,
                           formattedValue: String?, size: DynamicTypeSize, action: @escaping () -> Void) -> Self {
        let stacked = size.isAccessibilitySize && formattedValue != nil
        let lines = [subtitle, formattedValue].compactMap { $0 }.joined(separator: "\n")
        return Self(title, icon: icon, subtitle: stacked ? lines : subtitle,
                    formattedValue: stacked ? nil : formattedValue, accessory: .chevron(action))
    }
}

#if DEBUG
extension DirectionFocusDetail {
    static var sample: DirectionHealthData {
        let calendar = DirectionDetailFormat.utcCalendar
        let day = DirectionDeviceFixtures.device.day
        let dates = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: day) }
        return DirectionHealthData(hrv: 68, hrvDelta: 9, restingHeartRate: 53, heartRateDelta: -3, comparisonDays: 7,
                                   sleepScore: 89, sleepDuration: .seconds(452 * 60), oxygenPercent: 98,
                                   hrvTrend: [64, 59, 65, 58, 66, 61, 68], heartRateTrend: [55, 54, 57, 55, 58, 56, 53],
                                   sleepBars: [], oxygenBars: [], trendDays: .init(dates: dates, calendar: calendar),
                                   focus: .init(sleepMinutes: [420, 400, 460, nil, 433, 421, 452], oxygen: [98, 97, 98, 98, 96, 97, 98],
                                                coverage: 91, recovery: 82, hrvMean: 62, pulseMean: 56))
    }
}

#Preview("Focus") {
    DirectionFocusDetail(metric: .hrv, health: DirectionFocusDetail.sample).directionPresented()
}

#Preview("Missing focus") {
    DirectionFocusDetail(metric: .sleep, health: nil).directionPresented()
}
#endif
