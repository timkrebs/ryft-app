#if DEBUG
import SwiftUI

struct SummitReview: View {
    let model: SummitModel
    private var plan: SummitPlan { model.plan }
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @State private var forward = true
    private var motion = DirectionInteractionMotion()
    private var chapter: Int { plan.chapter }
    private var pose: CompanionPose { [.movement, .review, .water][chapter] }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule().fill(i <= chapter ? DirectionColor.scoreSurface : DirectionColor.inactive).frame(height: 4)
                }
            }.accessibilityHidden(true)
            VStack(spacing: 10) {
                SummitHero(model: model, pose: pose, eyebrow: summit("summit_plan_overview", chapter + 1),
                           title: summit("summit_plan_title_\(chapter)"))
                story
                chart
            }
            .id(chapter)
            .transition(motion.reduceMotion ? .identity : .asymmetric(
                insertion: .offset(x: forward ? 18 : -18).combined(with: .opacity),
                removal: .opacity))
            metrics
            history
        }
    }

    private func move(_ step: Int) {
        forward = step > 0
        let reduceMotion = motion.reduceMotion
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.28)) { plan.moveChapter(step) }
    }

    private var message: String {
        if chapter == 2, let active = model.race.active { return active.weekSummary(5) }
        switch chapter {
        case 0: return summit("summit_plan_body_0", plan.distances[6], plan.total(.distance))
        case 1: return summit("summit_plan_body_1")
        default: return plan.shortened ? summit("summit_plan_updated") : summit("summit_plan_body_2", plan.easy + 5)
        }
    }

    private var story: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: summit("summit_plan_review", model.name)).font(.headline)
            Text(verbatim: message).font(.subheadline).foregroundStyle(DirectionColor.muted).fixedSize(horizontal: false, vertical: true)
            HStack {
                if chapter > 0 {
                    Button { move(-1) } label: {
                        DirectionIconView(.left).frame(width: 44, height: 44).background(DirectionColor.cloud, in: Circle())
                    }
                    .buttonStyle(SummitPress())
                    .accessibilityLabel(Text(verbatim: summit("summit_plan_previous")))
                    .accessibilityIdentifier("summit.review.previous")
                }
                let showFifth = chapter == 2 && (plan.shortened || model.race.active != nil)
                SummitButton(title: showFifth ? summit("summit_plan_show_fifth") : summit("summit_plan_next_\(chapter)")) {
                    if chapter == 2 && model.race.active != nil {
                        model.race.week = 5
                        model.race.begin()
                    } else if chapter < 2 { move(1) } else if plan.shortened {
                        plan.week = 5
                        plan.day = 1
                        model.present(.weeks)
                    } else { model.present(.proposal(4)) }
                }
                .accessibilityIdentifier("summit.review.next")
            }
            if chapter == 2 && plan.shortened && model.race.active == nil {
                Button { model.present(.proposal(5)) } label: {
                    Text(verbatim: summit("summit_plan_restore")).font(.subheadline.bold()).frame(maxWidth: .infinity, minHeight: 44)
                }.buttonStyle(SummitPress())
            }
        }.summitCard()
    }

    private var chart: some View {
        VStack(spacing: 10) {
            SummitPlanBars(plan: plan).id(plan.metric)
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                ForEach(SummitPlan.Metric.allCases, id: \.rawValue) { option in
                    Button { plan.metric = option } label: {
                        Text(verbatim: summit("summit_plan_" + option.key)).font(.subheadline.bold())
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background { if plan.metric == option { Capsule().fill(DirectionColor.pure) } }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SummitPress())
                    .accessibilityAddTraits(plan.metric == option ? .isSelected : [])
                    .accessibilityIdentifier("summit.review." + option.key)
                }
            }
            .padding(4).background(DirectionColor.hairline, in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var metrics: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            stat(summit("summit_plan_count"), summit("summit_plan_runs"))
            stat(SummitPlan.Metric.distance.value(plan.total(.distance), locale: locale), summit("summit_plan_distance"))
            stat(SummitPlan.Metric.recovery.value(plan.total(.recovery), locale: locale), summit("summit_plan_average", summit("summit_plan_recovery")))
        }
    }

    private func stat(_ value: String, _ title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: value).font(.headline)
            Text(verbatim: title).font(.caption).foregroundStyle(DirectionColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: summit("summit_plan_history")).font(.headline).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 12) {
                ForEach([1, 3, 6], id: \.self) { day in
                    if day != 1 { Divider() }
                    let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                    layout {
                        Text(verbatim: summit("summit_plan_day_\(day)")).font(.subheadline.bold())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: plan.session(3, day, locale)).font(.subheadline)
                            Text(verbatim: summit("summit_plan_planned", plan.distances[day])).font(.caption).foregroundStyle(DirectionColor.muted)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        Text(verbatim: summit("summit_plan_km", plan.distances[day])).font(.subheadline.bold())
                            .accessibilityLabel(Text(verbatim: summit("summit_plan_actual", plan.distances[day])))
                        DirectionIconView(.check, size: 16).accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                }
                Divider()
                Text(verbatim: summit("summit_plan_average", summit("summit_plan_sleep")) + " · " +
                     SummitPlan.Metric.sleep.value(plan.total(.sleep), locale: locale)).font(.subheadline.bold())
            }.summitCard()
        }
    }
}

private struct SummitPlanBars: View {
    let plan: SummitPlan
    @State private var raised = false
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .caption) private var dayWidth: CGFloat = 40
    private var motion = DirectionInteractionMotion()

    var body: some View {
        let series = plan.values(plan.metric)
        let metric = plan.metric
        let name = summit("summit_plan_" + metric.key)
        return VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: name + " · " + summit("summit_plan_week", 3)).font(.caption.bold()).textCase(.uppercase).foregroundStyle(DirectionColor.volt)
            HStack {
                Text(verbatim: metric.value(series[plan.reviewDay], locale: locale)).font(.title.bold()).monospacedDigit()
                Spacer()
                Text(verbatim: summit("summit_plan_day_\(plan.reviewDay)")).font(.caption.bold())
                    .padding(8).background(DirectionColor.scoreTrack, in: Capsule())
            }
            ViewThatFits(in: .horizontal) {
                bars(series)
                ScrollView(.horizontal) { bars(series) }.defaultScrollAnchor(.trailing)
            }
        }
        .summitCard(dark: true)
        .onAppear { raised = true }
    }

    private func bars(_ series: [Int]) -> some View {
        let reduceMotion = motion.reduceMotion
        let maximum = max(1, series.max() ?? 1)
        return HStack(alignment: .bottom, spacing: 0) {
            ForEach(series.indices, id: \.self) { day in
                let selected = plan.reviewDay == day
                let value = series[day]
                Button { plan.reviewDay = day } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(selected ? DirectionColor.volt : DirectionColor.nightLit.opacity(0.65))
                            .frame(height: 83 * CGFloat(value) / CGFloat(maximum))
                            .scaleEffect(y: raised || reduceMotion ? 1 : 0, anchor: .bottom)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.6).delay(0.045 * Double(day)), value: raised)
                            .padding(.horizontal, 6)
                            .frame(height: 83, alignment: .bottom)
                        Text(verbatim: summit("summit_plan_day_\(day)")).font(.caption.bold())
                            .foregroundStyle(selected ? DirectionColor.volt : DirectionColor.pure)
                        Capsule().fill(DirectionColor.volt).frame(width: 12, height: 3).opacity(selected ? 1 : 0)
                    }
                    .frame(minWidth: max(44, dayWidth), maxWidth: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: summit("summit_plan_day_\(day)")))
                .accessibilityValue(Text(verbatim: plan.metric.value(value, locale: locale)))
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("summit.review.day.\(day)")
            }
        }
    }
}

#Preview("Review") {
    ScrollView { SummitReview(model: SummitModel()).padding() }.background(DirectionColor.cloud).directionPresented()
}
#endif
