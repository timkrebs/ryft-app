import SwiftUI

struct DirectionTrain: View {
    @Environment(\.locale) private var locale
    private let train: DirectionTrainData
    @Environment(\.dynamicTypeSize) private var typeSize
    private let openEffort: ((String) -> Void)?

    init(data: DirectionTrainData, openEffort: ((String) -> Void)? = nil) {
        train = data
        self.openEffort = openEffort
    }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
            layout {
                summary(active: false)
                summary(active: true)
            }
            if let section = train.activitySection {
                section()
            } else {
                activities
            }
            performance
                .directionRoute(.trainLoad, id: "direction.train.strain")
        }
    }

    private func summary(active: Bool) -> some View {
        let title: LocalizedStringKey = active ? "active_time" : "steps"
        let percent = (active ? train.activePercent : train.stepPercent).map { DirectionDetailFormat.percent($0, locale: locale) }
        let value = (active ? train.activeMinutes : train.steps).map { DirectionDetailFormat.integer($0, locale: locale) }
        let goal = goalCaption(active: active)
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(title, tableName: "Direction").directionText(.bodyMStrong)
                        .accessibilityLabel(Text(train.live && active ? "train_weekly_active_time" : title, tableName: "Direction"))
                    Spacer(minLength: 0)
                    if let percent {
                        DirectionJournalBadge(percent, dot: active ? DirectionColor.strain : nil)
                            .padding(.trailing, -DirectionTodayMetrics.scoreOutset)
                    }
                }
                .frame(minHeight: DirectionTrainMetrics.titleSlot, alignment: .top)
                HStack(alignment: .firstTextBaseline, spacing: DirectionTrainMetrics.minuteUnitGap) {
                    DirectionMeasurementText(value: value).directionText(.scoreM)
                    if active, value != nil { Text(String(UnitDuration.minutes.symbol)).directionText(.label).foregroundStyle(DirectionColor.muted) }
                }
                .padding(.leading, -DirectionStroke.hairline)
                .frame(minHeight: DirectionTrainMetrics.scoreSlot, alignment: .topLeading)
                Group {
                    if active {
                        minuteBars(title, value: percent)
                    } else {
                        GeometryReader { proxy in
                            Capsule().fill(DirectionColor.cloud).overlay(alignment: .leading) {
                                Capsule().fill(DirectionColor.carbon).frame(width: proxy.size.width * stepFill)
                            }
                        }
                        .frame(height: DirectionTrainMetrics.trackHeight)
                        .padding(.top, DirectionTodayMetrics.cardInset)
                        .accessibilityHidden(true)
                    }
                }
                .frame(minHeight: DirectionTrainMetrics.plotSlot, alignment: .topLeading)
                Text(String(goal)).directionText(.tiny).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.top, DirectionTrainMetrics.badgeTop)
            .padding(.bottom, typeSize.isAccessibilitySize ? DirectionTodayMetrics.cardInset : 0)
            .frame(minHeight: DirectionTrainMetrics.tileHeight, alignment: .topLeading)
        }
        .accessibilityElement(children: .combine)
    }

    private var stepFill: CGFloat {
        train.live ? min(1, max(0, CGFloat(train.stepPercent ?? 0) / 100)) : DirectionTrainMetrics.stepFill
    }

    private func goalCaption(active: Bool) -> String {
        let key = if active {
            train.live ? "train_weekly_default_goal" : "active_minutes_target"
        } else {
            train.live ? "train_daily_default_goal" : "step_goal"
        }
        let goal = DirectionDetailFormat.integer(active ? train.minuteGoal : train.stepGoal, locale: locale)
        let format = DirectionUnwiredNotice.localized(key, locale: locale)
        return String(format: format, locale: locale, goal)
    }

    private func minuteBars(_ title: LocalizedStringKey, value: String?) -> some View {
        let paints = DirectionTrainMetrics.minuteOpacities
        let plot = DirectionTrainMetrics.minutePlot
        return GeometryReader { proxy in
            if train.live {
                let peak = max(1, train.dailyMinutes.compactMap { $0 }.max() ?? 0)
                let fractions = train.dailyMinutes.map { CGFloat($0 ?? 0) / CGFloat(peak) }
                DirectionBars(title, fractions: fractions, activeCount: fractions.count, tint: DirectionColor.strain,
                              size: proxy.size, barWidth: DirectionTrainMetrics.minuteWidth)
                    .accessibilityHidden(true)
            } else {
                // Distribute the extra width between bars, keeping the read's bar width and end inset.
                let pitch = DirectionTrainMetrics.minutePitch + (proxy.size.width - plot.width) / CGFloat(paints.count - 1)
                DirectionBars(title, fractions: Array(repeating: 1, count: paints.count), activeCount: paints.count, value: value,
                              tint: DirectionColor.strain, size: proxy.size, barWidth: DirectionTrainMetrics.minuteWidth, pitch: pitch, opacities: paints)
            }
        }
        .frame(height: plot.height)
        .frame(minWidth: typeSize.isAccessibilitySize ? nil : plot.width)
    }

    private var activities: some View {
        DirectionTrainActivityList(rows: train.activities, unavailable: train.activitiesUnavailable, openEffort: openEffort)
    }

    private var performance: some View {
        let value = train.performance.map { DirectionDetailFormat.decimal($0, locale: locale) }
        let period = String.localizedStringWithFormat(String(localized: "last_days", table: "Direction", locale: locale), train.comparisonDays)
        let title: LocalizedStringKey = train.live ? "train_average_daily_strain" : "strain_performance"
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(title, tableName: "Direction").directionText(.cardTitle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DirectionJournalBadge(period)
                        .frame(minWidth: DirectionTrainMetrics.periodSlot, alignment: .leading)
                }
                .padding(.leading, DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTrainMetrics.titleSlot, alignment: .top)
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) :
                    AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSpacing.controlPadding))
                layout {
                    DirectionMeasurementText(value: value).directionText(.scoreL)
                    if let delta = train.performanceDelta {
                        HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.tickGap) {
                            DirectionStateDot(DirectionColor.recovery, alignedTo: .captionMedium)
                            Text(String(Self.performanceCaption(delta, days: train.comparisonDays, locale: locale)))
                                .directionText(.captionMedium)
                        }
                    }
                }
                .frame(minHeight: DirectionTrainMetrics.performanceScoreSlot, alignment: .topLeading)
                if train.live, train.trend.isEmpty {
                    DirectionTrend(title, dailySamples: train.dailyStrain, tint: DirectionColor.recovery,
                                   size: DirectionTrainMetrics.trendSize, value: value ?? "")
                        .accessibilityHidden(true)
                } else {
                    DirectionTrend(title, areaPoints: train.trend, value: value ?? "", tint: DirectionColor.recovery)
                }
                DirectionWeekAxis {
                    ForEach(train.week.indices, id: \.self) { index in
                        let last = index == train.week.indices.last
                        Text(train.week[index], tableName: "Direction").directionText(last ? .microStrong : .micro)
                            .foregroundStyle(last ? DirectionColor.carbon : DirectionColor.muted)
                    }
                }
                .padding(.horizontal, -DirectionSpacing.controlPadding)
                .padding(.top, DirectionSurfaceMetrics.tileGap)
            }
            .padding(.horizontal, DirectionSpacing.controlPadding)
            .padding(.top, DirectionTrainMetrics.badgeTop)
            .frame(minHeight: DirectionTrainMetrics.performanceHeight, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    /// "+12% vs. prior 7d", in the frame's language.
    static func performanceCaption(_ delta: Int?, days: Int, locale: Locale) -> String {
        guard let delta else { return "" }
        let format = Bundle.main.localizedString(forKey: "percent_vs_prior_days", value: nil, table: "Direction", localizations: [locale.language])
        return String(format: format, locale: locale, DirectionDetailFormat.percentChange(delta, locale: locale),
                      DirectionDetailFormat.integer(days, locale: locale))
    }
}

/// The first six labels align left at the read anchors. Saturday aligns right in both languages.
private struct DirectionWeekAxis: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? DirectionTrainMetrics.cardWidth, height: subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, pair) in zip(subviews, DirectionTrainMetrics.weekdayAnchors).enumerated() {
            let (label, anchor) = pair
            let x = bounds.minX + anchor * bounds.width / DirectionTrainMetrics.cardWidth
            label.place(at: CGPoint(x: x, y: bounds.minY), anchor: index == subviews.count - 1 ? .topTrailing : .topLeading, proposal: .unspecified)
        }
    }
}

#if DEBUG
#Preview {
    DirectionTabPage(.train, day: DirectionDeviceFixtures.device.day) { DirectionTrain(data: DirectionDeviceFixtures.device.trainData) }
        .directionTabScroll()
        .environment(\.directionProfileInitials, DirectionProfileFixtures.data.initials)
        .directionPresented()
}
#endif

/// A row opens one thing: its own page through `open`, or else its own effort editor through `openEffort`. A row with
/// neither is not a button and has no chevron.
struct DirectionTrainActivityList: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @Environment(\.directionDetailBackdrop) private var isBackdrop
    let rows: [DirectionTrainActivity]
    let unavailable: Bool
    var title = Text("today", tableName: "Direction")
    var empty = Text("train_no_activities_today", tableName: "Direction")
    var open: ((String) -> Void)?
    var openEffort: ((String) -> Void)?

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                layout {
                    title.directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                    if !typeSize.isAccessibilitySize { Spacer() }
                    Text(String(DirectionDetailFormat.text("activity_count", locale: locale, rows.count)))
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.leading, DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTrainMetrics.activityTitleSlot, alignment: .top)
                if rows.isEmpty {
                    if unavailable {
                        DirectionMeasurementText(value: nil).directionText(.small).foregroundStyle(DirectionColor.muted)
                    } else {
                        empty.directionText(.small).foregroundStyle(DirectionColor.muted)
                    }
                }
                ForEach(rows) { row in
                    if row.id != rows.first?.id {
                        DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                            .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding)
                            .padding(.top, DirectionTrainMetrics.activityRuleTop)
                            .padding(.bottom, DirectionTrainMetrics.activityRuleBottom)
                    }
                    if row.canOpen, let open {
                        Button { open(row.id) } label: { activityRow(row) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("direction.train.activity")
                    } else if let openEffort, row.destination != nil, !isBackdrop {
                        Button { openEffort(row.id) } label: { activityRow(row) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("direction.train.activity." + row.id)
                    } else {
                        activityRow(row)
                    }
                }
            }
            .padding(.leading, DirectionSpacing.controlPadding)
            .padding(.trailing, DirectionTodayMetrics.cardInset)
            .padding(.top, DirectionSpacing.cardPadding)
            .padding(.bottom, open != nil || rows.count > 2 ? DirectionSpacing.cardPadding : 0)
            .frame(minHeight: DirectionTrainMetrics.activitiesHeight, alignment: .top)
        }
        .contentShape(Rectangle())
    }

    private func activityRow(_ row: DirectionTrainActivity) -> some View {
        let strength = row.strength
        return HStack(spacing: DirectionSpacing.cardPadding) {
            Group {
                if row.icon == .run {
                    DirectionGlyph.trainTab.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
                } else {
                    DirectionIconView(row.icon)
                }
            }
            .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
            .background(strength ? DirectionQuickAddMetrics.warmTile : DirectionTrainMetrics.runTile,
                        in: RoundedRectangle(cornerRadius: DirectionSpacing.cardPadding, style: .circular))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionTrainMetrics.activityTextGap) {
                Text(String(row.title)).directionText(.bodyMStrong)
                Text(String(row.detail)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .offset(y: -DirectionTodayMetrics.scoreOutset)
            Spacer(minLength: 0)
            if strength && row.completed && (!row.canOpen || !typeSize.isAccessibilitySize) {
                DirectionIconView(.check).foregroundStyle(DirectionColor.pure)
                    .frame(width: DirectionTrainMetrics.checkSize, height: DirectionTrainMetrics.checkSize)
                    .background(DirectionColor.carbon, in: Circle()).accessibilityHidden(true)
            }
            if (row.canOpen && open != nil) || (!strength && openEffort != nil && row.destination != nil) {
                DirectionIconView(.right).foregroundStyle(DirectionColor.chevron).accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("activity_completed", tableName: "Direction"), isEnabled: strength && row.completed)
    }
}
