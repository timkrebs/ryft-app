#if DEBUG
import SwiftUI

struct RaceWeekReport: View {
    let model: SummitModel
    let week: Int
    private var draft: RaceDraft { model.race.draft }
    private var motion = DirectionInteractionMotion()
    @State private var entered = false

    var body: some View {
        let days = (0 ... 6).filter { draft.run(week, $0) != nil }
        VStack(alignment: .leading, spacing: 4) {
            RaceWeekPair {
                Text(verbatim: summit("race_week_phase", week, draft.stage(week))).font(.headline)
                    .accessibilityAddTraits(.isHeader)
            } trailing: {
                Text(verbatim: draft.date(week, 0) + " – " + draft.date(week, 6)).font(.caption).foregroundStyle(DirectionColor.muted)
            }
            .padding(.bottom, 6)
            ForEach(days, id: \.self) { day in
                if let item = draft.run(week, day) {
                    Divider()
                    row(day, item: item, index: days.firstIndex(of: day) ?? 0)
                }
            }
            Text(verbatim: summit("race_week_free")).font(.caption).foregroundStyle(DirectionColor.muted)
        }.summitCard()
        .onAppear { entered = true }
    }

    private func row(_ day: Int, item: RaceWeekRun, index: Int) -> some View {
        let reduceMotion = motion.reduceMotion
        let visible = entered || reduceMotion
        return Button {
            model.race.showDetail(day)
        } label: {
            HStack(spacing: 4) {
                RaceWeekPair {
                    Text(verbatim: draft.weekdayName(day) + " · " + item.name()).font(.subheadline.bold())
                } trailing: {
                    Text(verbatim: item.amount(draft)).font(.subheadline.weight(.heavy))
                }
                DirectionIconView(.right, size: 15).accessibilityHidden(true)
            }
            .multilineTextAlignment(.leading).frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(SummitPress())
        .accessibilityLabel(draft.weekdayName(day, full: true) + " · " + item.name() + " · " + item.amount(draft))
        .accessibilityIdentifier("race.unit.\(day)")
        .opacity(visible ? 1 : 0.2)
        .offset(y: visible ? 0 : 7)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.35).delay(Double(min(index, 2)) * 0.06), value: entered)
    }
}

struct RaceWeekChart: View {
    let flow: RaceFlow
    private var draft: RaceDraft { flow.draft }
    private var motion = DirectionInteractionMotion()
    @ScaledMetric(relativeTo: .caption) private var barWidth: CGFloat = 44
    @State private var entered = false

    var body: some View {
        let reduceMotion = motion.reduceMotion
        let totals = (1 ... draft.weeks).map { draft.total($0) }
        let peak = max(totals.max() ?? 0, 1)
        VStack(alignment: .leading, spacing: 10) {
            RaceWeekPair {
                Text(verbatim: summit("race_week_chart")).font(.subheadline.bold())
            } trailing: {
                Text(verbatim: summit("race_week_min", draft.total(flow.week))).raceWeekBadge()
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: flow.week)
                    .accessibilityIdentifier("race.total")
            }
            ScrollViewReader { reader in
                ScrollView(.horizontal) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(totals.indices, id: \.self) { index in
                            bar(index + 1, total: totals[index], peak: peak).id(index + 1)
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                .scrollIndicators(.hidden)
                .padding(.horizontal, -10)
                .onChange(of: flow.week, initial: true) { _, value in
                    reader.scrollTo(value, anchor: .center)
                }
            }
            Text(verbatim: summit("race_week_chart_info", summit("race_week_phase", flow.week, draft.stage(flow.week))))
                .font(.caption)
                .accessibilityLabel(summary(flow.week, draft.total(flow.week)))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: select(flow.week + 1)
                    case .decrement: select(flow.week - 1)
                    @unknown default: break
                    }
                }
        }
        .summitCard(dark: true)
        .onAppear { entered = true }
    }

    private func select(_ week: Int) {
        guard !flow.busy, (1 ... draft.weeks).contains(week) else { return }
        flow.week = week
    }

    private func summary(_ week: Int, _ total: Int) -> String {
        summit("race_week_chart_label", week, draft.weeks, draft.stage(week), total)
    }

    private func bar(_ week: Int, total: Int, peak: Int) -> some View {
        let selected = week == flow.week
        let reduceMotion = motion.reduceMotion
        let visible = entered || reduceMotion
        return Button { select(week) } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(selected ? DirectionColor.volt : DirectionColor.nightLit.opacity(0.68))
                    .frame(height: 61 * CGFloat(total) / CGFloat(peak))
                    .scaleEffect(x: 1, y: visible ? 1 : 0, anchor: .bottom)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.55).delay(Double(week - 1) * 0.03), value: entered)
                    .frame(height: 61, alignment: .bottom)
                    .padding(.horizontal, 6)
                Text(verbatim: String(week)).font(.caption.bold()).underline(selected)
                    .foregroundStyle(selected ? DirectionColor.volt : DirectionColor.pure)
            }
            .frame(width: max(44, barWidth)).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(summary(week, total))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("race.week.\(week)")
    }
}

#Preview {
    let model = SummitModel()
    ScrollView {
        RaceWeekChart(flow: model.race)
        RaceWeekReport(model: model, week: 1)
    }.padding(14).background(DirectionColor.cloud).directionPresented()
}
#endif
