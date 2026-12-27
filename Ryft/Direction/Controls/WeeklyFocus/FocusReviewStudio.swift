#if DEBUG
import SwiftUI

/// The review reads the same dated, display-only inputs as ReviewScreen. It never initiates an import.
struct FocusReviewStudio: View {
    var data = ReviewData.fixture()
    var retry: ((ReviewMetric) -> Void)?
    let onSave: (ReviewMetric, Int) -> Void
    let onClose: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var session = ReviewSession()
    @State private var details = false
    private typealias Ink = DirectionColor

    private var metric: ReviewMetric { session.metric }
    private var copy: ReviewCopy { ReviewCopy(data: data, session: session, locale: locale) }

    private func text(_ key: String) -> String { DirectionDetailFormat.text("week_intro_" + key + metric.suffix, locale: locale) }

    var body: some View {
        Group {
            if session.page == .focus {
                FocusEditor(metric: session.draft, goal: session.draft.focusGoal, trail: data.trail,
                            onSave: onSave, onClose: { session.page = session.origin })
                    .transition(reduceMotion ? .identity : .move(edge: .trailing).combined(with: .opacity))
            } else {
                FocusIntroLayout(trail: data.trail, metric: metric, editing: false, select: { choice in
                    session.select(choice)
                    details = false
                }, close: onClose, action: { session.choose() }) {
                    analysis
                }
            }
        }.animation(reduceMotion ? nil : .easeInOut(duration: 0.23), value: session.page)
    }

    private var analysis: some View {
        VStack(alignment: .leading, spacing: 10) {
            let comparison = data.difference(metric, 2)
            let sparse = [0, 2].contains { data.sample(metric, $0).count == 1 }
            let layout = type >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text(String(text("chart"))).directionText(.headline)
                if let comparison {
                    if type < .xxLarge { Spacer() }
                    Text(String(delta(comparison))).directionText(.captionStrong).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Ink.volt.opacity(0.35), in: Capsule())
                }
            }
            chart
            Divider()
            if let comparison, comparison >= 1.5, !sparse {
                Text(String(text("more"))).directionText(.titleSection)
                Text(String(explanation(comparison))).directionText(.bodyM).foregroundStyle(Ink.muted)
            } else {
                Text(String(DirectionDetailFormat.text("week_intro_comparison", locale: locale))).directionText(.titleSection)
                Text(String(copy.explanation)).directionText(.bodyM)
            }
            if data.refreshing.contains(metric) {
                ProgressView()
            } else if data.failures.contains(metric), let retry {
                Button { retry(metric) } label: {
                    Text(String(data.trail.text("trail_retry", locale))).directionText(.bodyMStrong).frame(minHeight: 44)
                }.accessibilityIdentifier("focus.review.retry")
            }
            DisclosureGroup(isExpanded: $details) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(String(text("info"))).directionText(.bodyM)
                    ForEach(0..<3, id: \.self) { part in
                        Text(String(copy.period(part) + " · " + (metric == .workouts ? copy.value(part) : copy.sample(part))))
                            .directionText(.label)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text(String(text("why"))).directionText(.labelStrong).frame(minHeight: 44)
            }.tint(Ink.carbon).accessibilityIdentifier("focus.review.details")
        }
    }

    private var chart: some View {
        let values = (0..<3).map { data.sample(metric, $0).value }
        let peak = max(1, values.compactMap { $0 }.max() ?? 1)
        let layout = type >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(alignment: .bottom))
        return layout {
            ForEach(0..<3, id: \.self) { part in
                VStack(spacing: 5) {
                    Text(String(copy.value(part, compact: true))).directionText(.labelStrong)
                    if type < .xxLarge {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(part == 2 ? Ink.volt : Ink.sleep.opacity(0.2))
                            .frame(height: 60 * CGFloat((values[part] ?? 0) / peak))
                            .frame(height: 60, alignment: .bottom)
                    }
                    Text(String(copy.period(part))).directionText(.caption).foregroundStyle(Ink.muted)
                }.frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(copy.period(part) + ", " + copy.value(part))
            }
        }
    }

    private func delta(_ value: Double) -> String {
        let signed = DirectionDetailFormat.signed(Int(value.rounded()), locale: locale)
        if abs(value) < 0.5 { return copy.change(metric, 2) }
        return metric == .sleep ? DirectionDetailFormat.text("week_intro_min", locale: locale, signed) : signed
    }

    private func explanation(_ value: Double) -> String {
        let key = "week_intro_diff" + metric.suffix
        switch metric {
        case .sleep: return DirectionDetailFormat.text(key, locale: locale, copy.number(value))
        case .workouts: return DirectionDetailFormat.text(key, locale: locale, copy.value(2), copy.value(0))
        case .steps: return DirectionDetailFormat.text(key, locale: locale, copy.value(2), copy.number(value))
        }
    }
}

#Preview("Focus review") {
    FocusReviewStudio(onSave: { _, _ in }, onClose: {}).environment(\.locale, Locale(identifier: "de")).directionPresented()
}

#Preview("Focus without a tracker") {
    FocusReviewStudio(data: .fixture(kind: nil, partial: true), retry: { _ in }, onSave: { _, _ in }, onClose: {})
        .environment(\.dynamicTypeSize, .accessibility2).directionPresented()
}
#endif
