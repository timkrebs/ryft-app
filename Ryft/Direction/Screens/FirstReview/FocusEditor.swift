#if DEBUG
import SwiftUI

extension ReviewMetric {
    var focusGoal: Int { self == .workouts ? 2 : 3 }

    var focusIcon: DirectionIcon {
        switch self {
        case .sleep: .moon
        case .workouts: .dumbbell
        case .steps: .walk
        }
    }

    func focusTask(locale: Locale) -> String {
        DirectionDetailFormat.text("week_intro_task" + suffix, locale: locale)
    }
}

/// A change of task always proposes a fresh count. Nothing leaves the editor until Save.
struct FocusDraft: Equatable {
    private(set) var metric: ReviewMetric
    private(set) var goal: Int

    init(metric: ReviewMetric, goal: Int) {
        self.metric = metric
        self.goal = min(7, max(1, goal))
    }

    mutating func select(_ choice: ReviewMetric) {
        guard choice != metric else { return }
        self = Self(metric: choice, goal: choice.focusGoal)
    }

    mutating func adjust(_ amount: Int) {
        goal = min(7, max(1, goal + amount))
    }

    func count(locale: Locale) -> String {
        let unit = metric == .sleep ? "night" : "day"
        let key = "week_intro_" + unit
        return goal == 1 ? DirectionDetailFormat.text(key, locale: locale) : DirectionDetailFormat.text(key + "s", locale: locale, goal)
    }
}

struct FocusEditor: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draft: FocusDraft
    @Environment(\.locale) private var locale
    private let onSave: (ReviewMetric, Int) -> Void
    private let onClose: () -> Void
    private let trail: TrailSnapshot

    init(metric: ReviewMetric, goal: Int, trail: TrailSnapshot = ReviewData.fixture().trail,
         onSave: @escaping (ReviewMetric, Int) -> Void, onClose: @escaping () -> Void) {
        _draft = State(initialValue: FocusDraft(metric: metric, goal: goal))
        self.onSave = onSave
        self.onClose = onClose
        self.trail = trail
    }

    private func text(_ key: String) -> String { DirectionDetailFormat.text("week_intro_" + key, locale: locale) }

    var body: some View {
        FocusIntroLayout(trail: trail, metric: draft.metric, editing: true, select: { draft.select($0) },
                         close: onClose, action: { onSave(draft.metric, draft.goal) }) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    DirectionIconView(draft.metric.focusIcon, size: 18)
                    Text(String(text("task"))).directionText(.label).foregroundStyle(DirectionColor.muted)
                }
                Text(String(DirectionDetailFormat.text("recap_goal" + draft.metric.suffix, locale: locale))).directionText(.titleSheet)
                Text(String(draft.metric.focusTask(locale: locale))).directionText(.bodyLParagraph)
                Divider()
                HStack {
                    step(-1)
                    Text(String(draft.count(locale: locale))).directionText(.cardTitle).frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center).contentTransition(reduceMotion ? .identity : .numericText(value: Double(draft.goal)))
                        .accessibilityIdentifier("focus.editor.count")
                    step(1)
                }
                Divider()
                if draft.metric == .workouts { Text(String(text("plan"))).directionText(.labelParagraph) }
                Text(String(text("pause"))).directionText(.labelParagraph).foregroundStyle(DirectionColor.muted)
            }
        }
    }

    private func step(_ amount: Int) -> some View {
        let atLimit = amount < 0 ? draft.goal == 1 : draft.goal == 7
        return Button {
            draft.adjust(amount)
        } label: {
            Group {
                if amount < 0 {
                    Capsule().frame(width: 14, height: 2)
                } else {
                    DirectionIconView(.plus, size: 18)
                }
            }.frame(width: 46, height: 46).background(DirectionColor.cloud, in: Circle())
        }
        .disabled(atLimit).opacity(atLimit ? 0.45 : 1)
        .accessibilityLabel(text(amount < 0 ? "less" : "more"))
        .accessibilityValue(draft.count(locale: locale))
        .accessibilityIdentifier(amount < 0 ? "focus.editor.less" : "focus.editor.more")
    }
}

#Preview("Focus editor") {
    FocusEditor(metric: .sleep, goal: 3, onSave: { _, _ in }, onClose: {})
        .environment(\.locale, Locale(identifier: "de")).directionPresented()
}
#endif
