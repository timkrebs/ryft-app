import SwiftUI

extension EnvironmentValues {
    @Entry var directionScoreActivities: [DirectionTrainBrowserRow] = []
}

/// Daily strain is measured on 0…21. Weekly training load remains on its own page.
struct DirectionStrainDetail: View {
    private typealias Format = DirectionDetailFormat
    private let today: DirectionTodayData
    private let scores: DirectionScoreContext
    private let calendar: Calendar
    private let readStatus: DirectionReadStatus?
    private let day: DirectionScoreDay
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.directionDetailBackdrop) private var backdrop
    @Environment(\.directionScoreActivities) private var entries
    @State private var selected: Activity?
    private var motion = DirectionLoadingMotion()
    private var reduceMotion: Bool { motion.paused }

    private struct Activity: Identifiable {
        let id: String
        let destination: DirectionTrainBrowserLink
    }

    init(today: DirectionTodayData, recovery: DirectionRecoveryData, calendar: Calendar = DirectionDetailFormat.utcCalendar,
         readStatus: DirectionReadStatus? = nil) {
        self.today = today
        scores = recovery.scores
        self.calendar = calendar
        self.readStatus = readStatus
        day = DirectionScoreDay(recovery: today.recovery, strain: today.strain, target: today.strainTarget)
    }

    private var activities: [DirectionTrainBrowserRow] {
        guard scores.current else { return [] }
        return scores.activities.isEmpty ? entries : scores.activities
    }

    var body: some View {
        DirectionDetailPage("strain", info: "score_strain_info", refresh: .today) {
            if let readStatus { readStatus }
            hero.accessibilityIdentifier("direction.strain.detail")
            training.directionDetailGroup(0)
            if !activities.isEmpty { sessions.directionDetailGroup(1) }
            DirectionScoreWeek(data: scores, day: today.day, calendar: calendar, strain: true).directionDetailGroup(2)
            link("companion_review", icon: .heart, value: day.recovery.map { Format.percent($0, locale: locale) })
                .directionRoute(.recoveryDetail, id: "direction.strain.recovery").directionDetailGroup(3)
            link("score_weekly", icon: .chart, value: nil)
                .directionRoute(.trainLoad, id: "direction.strain.more").directionDetailGroup(4)
        }
        .sheet(item: $selected) { activity in
            NavigationStack { activity.destination.content { selected = nil } }.directionPresented()
        }
        .onChange(of: today.day) { selected = nil }
    }

    private var date: String {
        today.measurementDayCaption ?? Format.text("today_date", locale: locale, Format.dayLabel(today.day, locale: locale, calendar: calendar))
    }

    private var zone: String {
        guard let range = day.target else { return Format.text("arc_no_target", locale: locale) }
        let bounds = Format.text("percent_range", locale: locale, Format.decimal(range.lowerBound, locale: locale),
                                 Format.decimal(range.upperBound, locale: locale))
        return Format.text("arc_target", locale: locale) + " " + bounds
    }

    private var hero: some View {
        let tint = day.status?.tint ?? DirectionColor.scoreSecondary
        return VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            DirectionScoreHeader(date: date, status: day.status)
                .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: day.status)
            if let amount = day.strain {
                let value = Format.decimal(amount, locale: locale)
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(String(value)).directionText(.scoreXL).monospacedDigit()
                    Text("arc_unit", tableName: "Direction").directionText(.titleSection)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(String(Format.text("arc_strain_value", locale: locale, value))))
            } else {
                Text(today.measurementDayCaption == nil ? "live_no_strain_today" : "live_no_strain_for_day", tableName: "Direction")
                    .directionText(.bodyMStrong)
            }
            scale(tint: tint)
            HStack(alignment: .firstTextBaseline) {
                Text(String(Format.integer(0, locale: locale))).directionText(.captionMedium).accessibilityHidden(true)
                Spacer(minLength: DirectionSurfaceMetrics.unitGap)
                if !textSize.isAccessibilitySize {
                    Text(String(zone)).directionText(.labelStrong).multilineTextAlignment(.center)
                }
                Spacer(minLength: DirectionSurfaceMetrics.unitGap)
                Text(String(Format.integer(21, locale: locale))).directionText(.captionMedium).accessibilityHidden(true)
            }
            if textSize.isAccessibilitySize {
                Text(String(zone)).directionText(.labelStrong).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DirectionSpacing.controlPadding)
        .frame(maxWidth: .infinity, minHeight: 206)
        .foregroundStyle(DirectionColor.pure)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: DirectionTodayMetrics.arcCorner, style: .circular))
        .accessibilityElement(children: .combine)
    }

    private func scale(tint: Color) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            ZStack(alignment: .leading) {
                ZStack {
                    Stripes(fraction: 1).fill(DirectionColor.scoreTrack)
                    if let fraction = day.strainFraction {
                        Stripes(fraction: fraction).fill(tint)
                            .animation(reduceMotion ? nil : DirectionMotion.detailChange, value: fraction)
                            .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: day.status)
                    }
                }
                .padding(.vertical, DirectionSurfaceMetrics.valueChevronGap)
                .directionDetailReveal()
                if let target = day.targetFraction {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(tint, lineWidth: DirectionStroke.selected)
                        .frame(width: width * (target.upperBound - target.lowerBound), height: height)
                        .offset(x: width * target.lowerBound)
                        .animation(reduceMotion ? nil : DirectionMotion.stateSwap, value: day.status)
                }
            }
        }
        .frame(height: 54)
        .accessibilityHidden(true)
    }

    private struct Stripes: Shape {
        var fraction: Double
        var animatableData: Double {
            get { fraction }
            set { fraction = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let count = max(0, min(40, Int((fraction * 40).rounded())))
            let step = (rect.width - 3) / 40
            var lines = Path()
            for i in 0..<count {
                let x = step * (CGFloat(i) + 0.5)
                lines.move(to: CGPoint(x: x, y: rect.height - 2))
                lines.addLine(to: CGPoint(x: x + 3, y: 2))
            }
            return lines.strokedPath(StrokeStyle(lineWidth: max(1, step * 0.6), lineCap: .round))
        }
    }

    private var training: some View {
        VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.iconGap) {
            Text("score_training", tableName: "Direction").directionText(.button).accessibilityAddTraits(.isHeader)
                .padding(.leading, DirectionSurfaceMetrics.unitGap)
            DirectionDetailPair {
                stat("active_time", value: scores.activeMinutes, unit: UnitDuration.minutes.symbol)
                stat("active_energy", value: scores.energy, unit: Format.text("unit_kcal", locale: locale))
            }
        }
    }

    private func stat(_ key: LocalizedStringKey, value: Int?, unit: String) -> some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(alignment: .leading, spacing: DirectionSurfaceMetrics.valueChevronGap) {
                Text(key, tableName: "Direction").directionText(.bodyMStrong)
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    DirectionMeasurementText(value: value.map { Format.integer($0, locale: locale) }).directionText(.titleSheet)
                    if value != nil { Text(String(unit)).directionText(.labelStrong) }
                }
                Text(String(today.measurementDayCaption ?? Format.text("today", locale: locale))).directionText(.caption)
                    .foregroundStyle(DirectionColor.muted)
            }
            .padding(DirectionSpacing.cardPadding)
            .accessibilityElement(children: .combine)
        }
    }

    private var sessions: some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            VStack(spacing: 0) {
                ForEach(activities, id: \.row.id) { item in
                    if item.row.id != activities.first?.row.id { Divider() }
                    let row = DirectionScoreRow(icon: item.row.icon, title: item.row.title, note: item.row.detail,
                                                value: nil, link: item.destination != nil)
                    if let destination = item.destination, !backdrop {
                        Button {
                            guard selected == nil else { return }
                            selected = Activity(id: item.row.id, destination: destination)
                        } label: { row }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("direction.strain.activity." + item.row.id)
                    } else { row }
                }
            }
            .padding(.horizontal, DirectionSpacing.cardPadding)
        }
    }

    private func link(_ key: String, icon: DirectionIcon, value: String?) -> some View {
        DirectionCard(radius: DirectionTodayMetrics.arcCorner) {
            DirectionScoreRow(icon: icon, title: Format.text(key, locale: locale), note: nil, value: value, link: true)
                .padding(.horizontal, DirectionSpacing.cardPadding)
        }
    }
}

#if DEBUG
#Preview("Daily strain") {
    let device = DirectionDeviceFixtures.device
    DirectionStrainDetail(today: device.today, recovery: device.recoveryData).directionPresented()
}
#endif
