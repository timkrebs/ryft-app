import SwiftUI

struct DirectionTrain: View {
    @Environment(\.locale) private var locale
    private let train: DirectionTrainData
    @Environment(\.dynamicTypeSize) private var typeSize

    init(data: DirectionTrainData) { train = data }

    var body: some View {
        VStack(spacing: DirectionSpacing.cardGap) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: DirectionSpacing.cardGap))
                : AnyLayout(HStackLayout(alignment: .top, spacing: DirectionSpacing.cardGap))
            layout {
                summary(active: false)
                summary(active: true)
            }
            activities
                .directionRoute(.effort, id: "direction.train.activity")
            performance
                .directionRoute(.trainLoad, id: "direction.train.strain")
        }
    }

    private func summary(active: Bool) -> some View {
        let title: LocalizedStringKey = active ? "active_time" : "steps"
        let percent = DirectionDetailFormat.percent(active ? train.activePercent : train.stepPercent, locale: locale)
        let stepGoal = DirectionDetailFormat.integer(train.stepGoal, locale: locale)
        let goal = active ? String.localizedStringWithFormat(String(localized: "active_minutes_target", table: "Direction"), train.minuteGoal.formatted())
            : String.localizedStringWithFormat(String(localized: "step_goal", table: "Direction"), stepGoal)
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: DirectionSurfaceMetrics.unitGap) {
                    Text(title, tableName: "Direction").directionText(.bodyMStrong)
                    Spacer(minLength: 0)
                    DirectionJournalBadge(percent, dot: active ? DirectionColor.strain : nil)
                        .padding(.trailing, -DirectionTodayMetrics.scoreOutset)
                }
                .frame(minHeight: DirectionTrainMetrics.titleSlot, alignment: .top)
                HStack(alignment: .firstTextBaseline, spacing: DirectionTrainMetrics.minuteUnitGap) {
                    Text(String(DirectionDetailFormat.integer(active ? train.activeMinutes : train.steps, locale: locale))).directionText(.scoreM)
                    if active { Text(String(UnitDuration.minutes.symbol)).directionText(.label).foregroundStyle(DirectionColor.muted) }
                }
                .padding(.leading, -DirectionStroke.hairline)
                .frame(minHeight: DirectionTrainMetrics.scoreSlot, alignment: .topLeading)
                Group {
                    if active {
                        minuteBars(title, value: percent)
                    } else {
                        GeometryReader { proxy in
                            Capsule().fill(DirectionColor.cloud).overlay(alignment: .leading) {
                                Capsule().fill(DirectionColor.carbon).frame(width: proxy.size.width * DirectionTrainMetrics.stepFill)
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

    private func minuteBars(_ title: LocalizedStringKey, value: String) -> some View {
        let paints = DirectionTrainMetrics.minuteOpacities
        let plot = DirectionTrainMetrics.minutePlot
        return GeometryReader { proxy in
            // Distribute the extra width between bars, keeping the read's bar width and end inset.
            let pitch = DirectionTrainMetrics.minutePitch + (proxy.size.width - plot.width) / CGFloat(paints.count - 1)
            DirectionBars(title, fractions: Array(repeating: 1, count: paints.count), activeCount: paints.count, value: value,
                          tint: DirectionColor.strain, size: proxy.size, barWidth: DirectionTrainMetrics.minuteWidth, pitch: pitch, opacities: paints)
        }
        .frame(height: plot.height)
        .frame(minWidth: typeSize.isAccessibilitySize ? nil : plot.width)
    }

    private var activities: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("today", tableName: "Direction").directionText(.cardTitle)
                    Spacer()
                    Text(String(String.localizedStringWithFormat(String(localized: "activity_count", table: "Direction"), train.activityCount)))
                        .directionText(.caption).foregroundStyle(DirectionColor.muted)
                }
                .padding(.leading, DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTrainMetrics.activityTitleSlot, alignment: .top)
                activityRow(strength: true)
                DirectionColor.hairline.frame(height: DirectionStroke.hairline)
                    .padding(.leading, DirectionHeight.hitArea + DirectionSpacing.cardPadding)
                    .padding(.top, DirectionTrainMetrics.activityRuleTop)
                    .padding(.bottom, DirectionTrainMetrics.activityRuleBottom)
                activityRow(strength: false)
            }
            .padding(.leading, DirectionSpacing.controlPadding)
            .padding(.trailing, DirectionTodayMetrics.cardInset)
            .padding(.top, DirectionSpacing.cardPadding)
            .frame(minHeight: DirectionTrainMetrics.activitiesHeight, alignment: .top)
        }
        .contentShape(Rectangle())
    }

    private func activityRow(strength: Bool) -> some View {
        let distance = train.runDistance.formatted(.number.served(digits: 1).locale(locale))
        let title = strength ? train.strengthTitle
            : String.localizedStringWithFormat(String(localized: "run_distance", table: "Direction"), distance)
        let detail = strength ? String.localizedStringWithFormat(String(localized: "strength_session_detail", table: "Direction"),
                                                                 DirectionDetailFormat.clock(train.strengthTime), train.workoutMinutes.formatted(),
                                                                 train.exertion.formatted())
            : String.localizedStringWithFormat(String(localized: "run_session_detail", table: "Direction"),
                                               DirectionDetailFormat.clock(train.runTime), train.runMinutes.formatted(),
                                               train.pace.formatted(.time(pattern: .minuteSecond)))
        return HStack(spacing: DirectionSpacing.cardPadding) {
            Group {
                if strength { DirectionIconView(.dumbbell) } else {
                    DirectionGlyph.trainTab.frame(width: DirectionControlMetrics.circleIcon, height: DirectionControlMetrics.circleIcon)
                }
            }
            .frame(width: DirectionHeight.hitArea, height: DirectionHeight.hitArea)
            .background(strength ? DirectionQuickAddMetrics.warmTile : DirectionTrainMetrics.runTile,
                        in: RoundedRectangle(cornerRadius: DirectionSpacing.cardPadding, style: .circular))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionTrainMetrics.activityTextGap) {
                Text(String(title)).directionText(.bodyMStrong)
                Text(String(detail)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .offset(y: -DirectionTodayMetrics.scoreOutset)
            Spacer(minLength: 0)
            if strength {
                DirectionIconView(.check).foregroundStyle(DirectionColor.pure)
                    .frame(width: DirectionTrainMetrics.checkSize, height: DirectionTrainMetrics.checkSize)
                    .background(DirectionColor.carbon, in: Circle()).accessibilityHidden(true)
            } else { DirectionIconView(.right).accessibilityHidden(true) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("activity_completed", tableName: "Direction"), isEnabled: strength)
    }

    private var performance: some View {
        let value = train.performance.formatted(.number.served(digits: 1).locale(locale))
        let period = String.localizedStringWithFormat(String(localized: "last_days", table: "Direction"), train.comparisonDays)
        return DirectionCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: DirectionSurfaceMetrics.unitGap) {
                    Text("strain_performance", tableName: "Direction").directionText(.cardTitle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DirectionJournalBadge(period)
                        .frame(minWidth: DirectionTrainMetrics.periodSlot, alignment: .leading)
                }
                .padding(.leading, DirectionTodayMetrics.scoreOutset)
                .frame(minHeight: DirectionTrainMetrics.titleSlot, alignment: .top)
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) :
                    AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: DirectionSpacing.controlPadding))
                layout {
                    Text(String(value)).directionText(.scoreL)
                    HStack(alignment: typeSize.isAccessibilitySize ? .firstTextBaseline : .center, spacing: DirectionControlMetrics.tickGap) {
                        DirectionStateDot(DirectionColor.recovery, alignedTo: .captionMedium)
                        Text(String(performanceCaption))
                            .directionText(.captionMedium)
                    }
                }
                .frame(minHeight: DirectionTrainMetrics.performanceScoreSlot, alignment: .topLeading)
                DirectionTrend("strain_performance", areaPoints: train.trend, value: value, tint: DirectionColor.recovery)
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

    private var performanceCaption: String {
        Self.performanceCaption(train.performanceDelta, days: train.comparisonDays, locale: locale)
    }

    /// "+12% vs. prior 7d", in the frame's language.
    static func performanceCaption(_ delta: Int, days: Int, locale: Locale) -> String {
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
