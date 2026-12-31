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

struct HealthNavigation {
    var focusDay: Binding<Date?>
    var week: Binding<Bool>
    var reveal: () -> Void
    var active = true
}

extension EnvironmentValues {
    @Entry var healthNavigation: HealthNavigation? = nil
}

struct DirectionHealth: View {
    private enum Panel: String, Identifiable {
        case week, history, breathe
        var id: String { rawValue }
    }

    @Environment(\.locale) private var locale
    @Environment(\.directionOpen) private var open
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.healthNavigation) private var navigation
    @Environment(\.directionLiveAge) private var age
    @Environment(\.directionComingSoon) private var comingSoon
    @Environment(\.dynamicTypeSize) private var size
    @Binding private var selected: DirectionFocusMetric
    @State private var selectedDay: Date?
    @State private var panel: Panel?
    @State private var pending: DirectionRoute?
    @State private var clipped = false
    private let health: DirectionHealthData

    init(data: DirectionHealthData, selected: Binding<DirectionFocusMetric>) {
        health = data
        _selected = selected
    }

    var body: some View {
        VStack(spacing: 9) {
            HealthLakeHero { show(.breathe) }
            DirectionHealthTiles(data: health, selected: selected) { metric in
                selected = metric
                if clipped { navigation?.reveal() }
            }
            HealthWeekChart(data: health, selected: selected, day: $selectedDay) { metric, day in
                focus(metric, day: day)
            }
            .id("health.week")
            .onScrollVisibilityChange(threshold: 0.99) { clipped = !$0 }
            KnowledgeSection(context: .health(selected))
            timeline
            if age == nil, !comingSoon.contains(.ryftAge) {
                DirectionCard {
                    HStack {
                        DirectionIconView(.chart, size: 20)
                        Text("ryft_age", tableName: "Direction").directionText(.labelStrong)
                        Spacer()
                        DirectionIconView(.right, size: 16)
                    }.padding(16)
                }.directionRoute(.ryftAge, id: "direction.health.trends")
            } else {
                DirectionHealthAge()
            }
        }
        .environment(\.directionPageVisible, visible && panel == nil)
        .onChange(of: navigation?.week.wrappedValue) { _, requested in
            if requested == true {
                navigation?.week.wrappedValue = false
                show(.week)
            }
        }
        .onChange(of: visible) { _, active in
            if !active { pending = nil; panel = nil }
        }
        .sheet(item: $panel, onDismiss: dismissed) { item in
            Group {
                if item == .breathe {
                    HealthBreathSheet { panel = nil }
                } else {
                    list(week: item == .week)
                }
            }
            .environment(\.directionPageVisible, true)
            .directionPresented()
        }
    }

    private func show(_ item: Panel) {
        guard visible, panel == nil, pending == nil else { return }
        panel = item
    }

    private func dismissed() {
        defer { pending = nil }
        if visible, let pending { open(pending) }
    }

    private func route(_ target: DirectionRoute) {
        if panel != nil {
            pending = target
            panel = nil
        } else if pending == nil {
            open(target)
        }
    }

    private func focus(_ metric: DirectionFocusMetric, day: Date? = nil) {
        navigation?.focusDay.wrappedValue = day ?? health.trendDays?.dates.last
        route(.focusDetail(metric))
    }

    private var readings: [DirectionFocusMetric] {
        DirectionFocusMetric.allCases.filter { health.reading(for: $0, locale: locale).value != nil }
    }

    private var timeline: some View {
        DirectionCard(radius: 23) {
            VStack(alignment: .leading, spacing: 6) {
                Button { show(.history) } label: {
                    HStack {
                        Text("today", tableName: "Direction").directionText(.cardTitle)
                        Spacer(minLength: 4)
                        Text("health_history", tableName: "Direction").directionText(.label)
                        DirectionIconView(.right, size: 14)
                    }.frame(minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityIdentifier("direction.health.history")
                if readings.isEmpty && health.respiratoryRate == nil { empty }
                if readings.contains(.sleep) {
                    row(.sleep, week: false) { route(.sleepDetail) }
                        .accessibilityIdentifier("direction.health.timeline.sleep")
                }
                if let metric = readings.first(where: { $0 != .sleep }) {
                    row(metric, week: false) { focus(metric) }
                }
                respiration
            }.padding(.horizontal, 16).padding(.vertical, 10)
        }.buttonStyle(.plain)
    }

    @ViewBuilder private var respiration: some View {
        if let rate = health.respiratoryRate {
            DirectionScoreRow(icon: .wind, title: DirectionDetailFormat.text("intro_respiratory", locale: locale),
                              note: DirectionDetailFormat.text("health_night", locale: locale),
                              value: DirectionDetailFormat.breathingRate(rate, locale: locale))
                .accessibilityIdentifier("direction.health.respiration")
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: DirectionOnboardingMetrics.smallGap) {
            Text("health_empty", tableName: "Direction").directionText(.bodyM).foregroundStyle(DirectionColor.muted)
            if navigation?.active == true {
                DirectionQuietButton("check_devices") { route(.devices) }
                    .accessibilityIdentifier("direction.health.devices")
            }
        }
    }

    private func list(week: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(week ? "health_my_week" : "health_history", tableName: "Direction")
                        .directionText(.titleScreen).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 4)
                    Button { panel = nil } label: { Text("health_dismiss", tableName: "Direction") }
                        .directionText(.labelStrong).frame(minWidth: 44, minHeight: 44)
                }
                if let days = health.trendDays, let last = days.dates.last {
                    let end = DirectionDetailFormat.dayLabel(last, locale: locale, calendar: days.calendar)
                    let start = week ? days.dates.first.map { DirectionDetailFormat.dayLabel($0, locale: locale, calendar: days.calendar) } : nil
                    Text(String([start, end].compactMap { $0 }.joined(separator: " – "))).directionText(.label)
                }
                if !week && readings.isEmpty && health.respiratoryRate == nil { empty }
                ForEach(week ? DirectionFocusMetric.allCases : readings, id: \.self) { metric in
                    row(metric, week: week) { focus(metric) }
                }
                if !week { respiration }
                if !week && readings.contains(.sleep) {
                    DirectionPrimaryButton("health_to_sleep") { route(.sleepDetail) }
                }
            }.padding(18)
        }
        .buttonStyle(.plain)
        .presentationDetents(size.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationBackground(DirectionColor.pure)
        .presentationDragIndicator(.visible)
    }

    private func row(_ metric: DirectionFocusMetric, week: Bool, action: @escaping () -> Void) -> some View {
        let reading = health.reading(for: metric, locale: locale)
        let text = [reading.value, reading.value == nil ? nil : reading.unit].compactMap { $0 }.joined(separator: " ")
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
        return Button(action: action) {
            layout {
                HStack {
                    metric.icon(size: 20, measurement: true).accessibilityHidden(true)
                    VStack(alignment: .leading) {
                        Text(metric.measurementTitle, tableName: "Direction").directionText(.bodyMStrong)
                        if !week {
                            let day: LocalizedStringKey = health.pulseCarried ? "health_week_carried" : "health_daily"
                            Text(metric == .rhr ? day : "health_night", tableName: "Direction")
                                .directionText(.caption).foregroundStyle(DirectionColor.muted)
                        }
                    }
                }
                Spacer(minLength: 0)
                if week {
                    HealthWeekSparkline(data: health, metric: metric)
                        .frame(width: 60, height: 30).padding(5)
                        .background(HealthWeekStyle.carbon, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                }
                HStack {
                    Group {
                        if text.isEmpty { Text("health_missing", tableName: "Direction") }
                        else { Text(String(text)) }
                    }.directionText(.labelStrong)
                    DirectionIconView(.right, size: 14).accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }.accessibilityElement(children: .combine)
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
