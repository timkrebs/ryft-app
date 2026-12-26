import SwiftUI

struct DirectionTrain: View {
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.directionPageVisible) private var visible
    @State private var entered = false
    @State private var plans = false
    private let train: DirectionTrainData
    private let includesHero: Bool
    private let openEffort: ((String) -> Void)?

    init(data: DirectionTrainData, includesHero: Bool = true, openEffort: ((String) -> Void)? = nil) {
        train = data
        self.includesHero = includesHero
        self.openEffort = openEffort
    }

    var body: some View {
        VStack(spacing: 10) {
            if includesHero { TrainingHero(data: train, running: false) }
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                TrainingRing(data: train, kind: .steps, entered: entered)
                TrainingRing(data: train, kind: .minutes, entered: entered)
            }
            if let inputs = train.planInputs {
                Button { plans = true } label: {
                    HStack {
                        Text("week_plans", tableName: "Direction").font(.headline)
                        Spacer()
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }.weekCard()
                }.buttonStyle(.plain).accessibilityIdentifier("week.open")
                    .fullScreenCover(isPresented: $plans) { WeekHost(load: inputs) }
            }
            if let section = train.activitySection {
                section()
            } else {
                DirectionTrainActivityList(rows: train.activities, unavailable: train.activitiesUnavailable, openEffort: openEffort)
            }
            TrainingCurve(data: train, entered: entered)
        }
        .onChange(of: visible, initial: true) { _, shown in
            if shown { entered = true }
        }
    }

    /// "+12% vs. prior 7d", in the frame's language.
    static func performanceCaption(_ delta: Int?, days: Int, locale: Locale) -> String {
        guard let delta else { return "" }
        let format = Bundle.main.localizedString(forKey: "percent_vs_prior_days", value: nil, table: "Direction", localizations: [locale.language])
        return String(format: format, locale: locale, DirectionDetailFormat.percentChange(delta, locale: locale),
                      DirectionDetailFormat.integer(days, locale: locale))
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
            .padding(.bottom, 14)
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
            .background(strength ? DirectionColor.nightDuration : DirectionColor.trainingGreen,
                        in: Circle())
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DirectionTrainMetrics.activityTextGap) {
                Text(String(row.title)).directionText(.bodyMStrong)
                Text(String(row.detail)).directionText(.small).foregroundStyle(DirectionColor.muted)
            }
            .offset(y: -DirectionTodayMetrics.scoreOutset)
            Spacer(minLength: 0)
            if let measurement = row.measurement {
                Text(String(measurement)).directionText(.labelStrong)
            } else if strength && row.completed && (!row.canOpen || !typeSize.isAccessibilitySize) {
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
