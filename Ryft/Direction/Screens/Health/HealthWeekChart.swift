import SwiftUI

struct HealthWeekChart: View {
    let data: DirectionHealthData
    let selected: DirectionFocusMetric
    @Binding var day: Date?
    let open: (DirectionFocusMetric, Date) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.directionPageVisible) private var visible
    @Environment(\.scenePhase) private var phase
    @ScaledMetric(relativeTo: .caption) private var columnWidth: CGFloat = 40
    private var motion = DirectionInteractionMotion()

    private var reduceMotion: Bool { motion.reduceMotion || !visible || phase != .active }

    var body: some View {
        let week = HealthWeek(data: data, metric: selected)
        VStack(alignment: .leading, spacing: 10) {
            if let index = week.index(day) {
                header(week, index: index)
                ViewThatFits(in: .horizontal) {
                    columns(week, index: index)
                    ScrollView(.horizontal) {
                        columns(week, index: index)
                    }
                    .defaultScrollAnchor(.trailing)
                }
                .onChange(of: week.dates, initial: true) { _, _ in
                    day = week.explicitSelection(day)
                }
                if selected == .sleep, data.respiratoryRates.count == week.dates.count,
                   data.respiratoryRates.contains(where: { $0 != nil }) {
                    let rate = data.respiratoryRates[index].map { DirectionDetailFormat.breathingRate($0, locale: locale) }
                    let label = DirectionDetailFormat.text("intro_respiratory", locale: locale)
                    let reading = rate ?? DirectionDetailFormat.text("health_week_gap", locale: locale)
                    Text(String(label + " · " + reading))
                        .directionText(.captionStrong)
                        .accessibilityIdentifier("direction.health.week.respiration")
                }
            } else {
                Text(String(title)).directionText(.button)
                Text("health_week_gap", tableName: "Direction").directionText(.bodyM)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, minHeight: 182, alignment: .leading)
        .foregroundStyle(DirectionColor.pure)
        .background(HealthWeekStyle.carbon, in: RoundedRectangle(cornerRadius: HealthWeekStyle.radius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("direction.health.week")
    }

    private var title: String {
        DirectionDetailFormat.text("health_week_title", locale: locale, selected.healthTitle(locale))
    }

    private func header(_ week: HealthWeek, index: Int) -> some View {
        let date = week.dates[index]
        let value = week.values[index].flatMap { Int(exactly: $0.rounded(.toNearestOrAwayFromZero)) }
        let layout = type >= .xxLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 5))
        return Button {
            open(selected, date)
        } label: {
            HStack(spacing: 5) {
                layout {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(title)).directionText(.button)
                        Text(String(DirectionDetailFormat.dayLabel(date, locale: locale, calendar: week.calendar)))
                            .directionText(.captionMedium).foregroundStyle(HealthWeekStyle.muted)
                        if week.estimatedIndices.contains(index) {
                            Text("estimated", tableName: "Direction").directionText(.captionMedium)
                                .foregroundStyle(HealthWeekStyle.muted)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Group {
                        if let value {
                            HealthWeekValue(metric: selected, number: value)
                        } else {
                            Text("health_week_gap", tableName: "Direction").directionText(.labelStrong)
                        }
                    }
                    .foregroundStyle(selected.healthTint)
                    .id(date)
                    .transition(.asymmetric(insertion: .modifier(active: HealthWeekNumber(progress: 0),
                                                                identity: HealthWeekNumber(progress: 1)), removal: .identity))
                    .animation(reduceMotion ? nil : HealthWeekStyle.number, value: date)
                }
                DirectionIconView(.right, size: 15)
            }
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: DirectionHeight.hitArea, alignment: .leading)
            .multilineTextAlignment(.leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(String(title)))
        .accessibilityValue(Text(String(spoken(week, index: index, number: value))))
        .accessibilityHint(Text("health_week_open", tableName: "Direction"))
        .accessibilityIdentifier("direction.health.week.open")
    }

    private func columns(_ week: HealthWeek, index: Int) -> some View {
        let heights = week.heights
        return HStack(alignment: .bottom, spacing: 0) {
            ForEach(week.dates.indices, id: \.self) { slot in
                let date = week.dates[slot]
                let value = week.values[slot].flatMap { Int(exactly: $0.rounded(.toNearestOrAwayFromZero)) }
                let active = index == slot
                Button {
                    day = week.explicitSelection(date)
                } label: {
                    VStack(spacing: 5) {
                        VStack(spacing: 4) {
                            Text(String(selected.columnValue(value, locale: locale)))
                                .directionText(.captionStrong).monospacedDigit()
                                .fontWeight(active ? .black : .semibold)
                            if let fraction = heights[slot] {
                                HealthWeekBar(index: slot, fraction: fraction, active: active, tint: selected.healthTint,
                                              reduceMotion: reduceMotion, visible: visible && phase == .active)
                                    .id(selected)
                            } else {
                                Color.clear.frame(height: 1)
                            }
                        }
                        .frame(minHeight: 86, alignment: .bottom)
                        Text(String(weekday(date, calendar: week.calendar)))
                            .directionText(active ? .captionStrong : .caption)
                            .underline(active)
                    }
                    .foregroundStyle(active ? DirectionColor.pure : HealthWeekStyle.muted)
                    .lineLimit(1)
                    .frame(minWidth: max(columnWidth, DirectionHeight.hitArea), maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(spoken(week, index: slot, number: value))))
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier("direction.health.week.day.\(slot)")
            }
        }
    }

    private func weekday(_ date: Date, calendar: Calendar) -> String {
        let format = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        return date.formatted(format.weekday(.short))
    }

    private func spoken(_ week: HealthWeek, index: Int, number: Int?) -> String {
        let date = week.dates[index]
        let style = Date.FormatStyle(locale: locale, calendar: week.calendar, timeZone: week.calendar.timeZone)
        let label = date.formatted(style.weekday(.wide).day().month(.wide))
        let method = selected == .hrv ? data.hrvMetric : nil
        let estimate = week.estimatedIndices.contains(index) ? DirectionDetailFormat.text("live_estimated_sleep", locale: locale) : nil
        return [label, selected.healthTitle(locale, spoken: true), method, selected.spokenValue(number, locale: locale), estimate]
            .compactMap { $0 }.joined(separator: ", ")
    }
}

private struct HealthWeekNumber: ViewModifier {
    let progress: Double
    func body(content: Content) -> some View {
        content.opacity(0.35 + progress * 0.65).offset(y: (1 - progress) * 4)
    }
}

private struct HealthWeekBar: View {
    let index: Int
    let fraction: Double
    let active: Bool
    let tint: Color
    let reduceMotion: Bool
    let visible: Bool
    @State private var entered = false

    var body: some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(active ? tint : HealthWeekStyle.bar)
            .animation(reduceMotion ? nil : HealthWeekStyle.marker, value: active)
            .frame(width: 21, height: 66 * fraction)
            .scaleEffect(x: 1, y: entered || reduceMotion ? 1 : 0, anchor: .bottom)
            .animation(reduceMotion ? nil : HealthWeekStyle.column(index), value: entered)
            .onChange(of: visible, initial: true) { _, onScreen in
                if onScreen { entered = true }
            }
    }
}

#if DEBUG
#Preview("Health · week") {
    @Previewable @State var selected = DirectionFocusMetric.sleep
    @Previewable @State var day: Date?
    ScrollView {
        VStack(spacing: HealthWeekStyle.gap) {
            DirectionHealthTiles(data: HealthWeekPreview.data, selected: selected, choose: { selected = $0 })
            HealthWeekChart(data: HealthWeekPreview.data, selected: selected, day: $day, open: { _, _ in })
        }.padding()
    }.directionPresented()
}
#endif
