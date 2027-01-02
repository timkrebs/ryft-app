import SwiftUI

struct DirectionScoreDay {
    let recovery: Int?
    let strain: Double?
    let target: ClosedRange<Double>?
    let hrv: Double?
    let pulse: Double?

    init(recovery: Int? = nil, strain: Double? = nil, target: ClosedRange<Double>? = nil, hrv: Double? = nil, pulse: Double? = nil) {
        self.recovery = recovery.flatMap { (0...100).contains($0) ? $0 : nil }
        self.strain = DirectionScoreStatus.validStrain(strain)
        self.target = DirectionScoreStatus.validTarget(target)
        self.hrv = hrv
        self.pulse = pulse
    }

    var status: DirectionScoreStatus? { DirectionScoreStatus.strain(strain, target: target) }
    var strainFraction: Double? { strain.map { $0 / 21 } }
    var targetFraction: ClosedRange<Double>? { target.map { ($0.lowerBound / 21)...($0.upperBound / 21) } }
}

struct DirectionScoreContext {
    let week: [DirectionScoreDay]
    let night: DirectionNightData?
    let activeMinutes: Int?
    let energy: Int?
    let current: Bool
    let activities: [DirectionTrainBrowserRow]

    init(week: [DirectionScoreDay] = [], night: DirectionNightData? = nil,
         activeMinutes: Int? = nil, energy: Int? = nil, current: Bool = true, activities: [DirectionTrainBrowserRow] = []) {
        self.week = Array((Array(repeating: DirectionScoreDay(), count: 7) + week).suffix(7))
        self.night = night
        self.activeMinutes = activeMinutes
        self.energy = energy
        self.current = current
        self.activities = activities
    }
}

struct DirectionScoreWeek: View {
    let data: DirectionScoreContext
    let day: Date
    let calendar: Calendar
    let strain: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selected = 6
    @State private var appeared = false
    var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused }
    private typealias Format = DirectionDetailFormat

    var body: some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
                let header = Text("journal_last_seven_days", tableName: "Direction").directionText(.button).accessibilityAddTraits(.isHeader)
                let value = Text(String(caption(selected))).directionText(.labelStrong).monospacedDigit()
                ViewThatFits(in: .horizontal) {
                    HStack { header.fixedSize(); Spacer(); value.fixedSize() }
                    VStack(alignment: .leading) { header; value }
                }
                // A compact device may need a little more width than its safe area for seven 44 pt hit targets.
                ViewThatFits(in: .horizontal) {
                    bars
                    ScrollView(.horizontal) { bars }.defaultScrollAnchor(.trailing)
                }
            }
            .padding(DirectionSpacing.cardPadding)
        }
        .onAppear { appeared = true }
        .onChange(of: day) { selected = 6 }
    }

    private var bars: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(data.week.indices, id: \.self) { i in
                let sample = data.week[i]
                let amount = strain ? sample.strainFraction : sample.recovery.map { Double($0) / 100 }
                let chosen = selected == i
                Button { selected = i } label: {
                    VStack(spacing: DirectionSurfaceMetrics.valueChevronGap) {
                        ZStack(alignment: .bottom) {
                            if let amount {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(strain && chosen ? (sample.status?.tint ?? DirectionColor.muted) : DirectionColor.hairline)
                                    .frame(width: 26, height: max(2, 80 * amount))
                                    .scaleEffect(x: 1, y: appeared || motion.paused ? 1 : 0, anchor: .bottom)
                                    .animation(reduceMotion ? nil : DirectionMotion.detailBar(index: i), value: appeared)
                            } else {
                                Text(String("—")).directionText(.smallMedium)
                            }
                        }
                        .frame(width: 34, height: 80, alignment: .bottom)
                        .overlay {
                            // A tap selects a date. A historical score can lack an approved band.
                            if chosen && !strain {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(DirectionColor.carbon, lineWidth: DirectionStroke.selected)
                                    .padding(.vertical, -4)
                                    .accessibilityHidden(true)
                            }
                        }
                        Text(String(weekday(i))).directionText(chosen ? .smallStrong : .smallMedium)
                            .foregroundStyle(chosen ? DirectionColor.carbon : DirectionColor.muted)
                            .underline(chosen)
                    }
                    .animation(reduceMotion ? nil : DirectionMotion.select, value: chosen)
                    .frame(minWidth: DirectionHeight.hitArea, maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(caption(i, spoken: true))))
                .accessibilityIdentifier("direction." + (strain ? "strain" : "recovery") + ".day." + String(i))
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .frame(minWidth: 7 * DirectionHeight.hitArea)
    }

    private func date(_ i: Int) -> Date { calendar.date(byAdding: .day, value: i - 6, to: day) ?? day }

    private func weekday(_ i: Int) -> String {
        let names = calendar.component(.weekday, from: date(i)) - 1
        var localized = calendar
        localized.locale = Format.dateLocale(locale)
        if textSize.isAccessibilitySize { return localized.veryShortStandaloneWeekdaySymbols[names] }
        return localized.shortStandaloneWeekdaySymbols[names].trimmingCharacters(in: .punctuationCharacters)
    }

    private func caption(_ i: Int, spoken: Bool = false) -> String {
        let sample = data.week[i]
        let value: String?
        if strain {
            value = sample.strain.map { number in
                let score = Format.decimal(number, locale: locale)
                guard spoken else { return score }
                let rating = sample.status.map { Format.text($0.key, locale: locale) }
                return [Format.text("arc_strain_value", locale: locale, score), rating].compactMap { $0 }.joined(separator: ", ")
            }
        } else {
            value = sample.recovery.map { Format.percent($0, locale: locale) }
        }
        return Format.dayLabel(date(i), locale: locale, calendar: calendar) + " · " + (value ?? Format.text("score_no_day", locale: locale))
    }
}

#if DEBUG
#Preview("Recovery • week") {
    let data = DirectionDeviceFixtures.device.recoveryData
    DirectionScoreWeek(data: data.scores, day: data.day, calendar: DirectionDetailFormat.utcCalendar, strain: false).directionPresented()
}
#endif
