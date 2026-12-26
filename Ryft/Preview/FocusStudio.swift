#if DEBUG
import SwiftUI

/// A disconnected fixture account. No AppState, defaults, live sync or analytics.
struct FocusStudio: View {
    enum Page { case intro, editor, today, reflection, reward, follow, companion, cards }

    @State var store: FocusWeekStore
    @State var page: Page
    @State var selection: Date
    @State var answer: FocusAnswer?
    @State var confirmation: FocusDraft?
    @State var creditedDays: Set<Date> = []
    @Environment(\.locale) var locale
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let scene: Int
    let manual: Bool
    let neutral: Bool

    init(scene: Int = UserDefaults.standard.integer(forKey: "WeekScene")) {
        self.scene = scene
        let calendar = DirectionDetailFormat.utcCalendar
        let first = calendar.date(from: DateComponents(year: 2027, month: 2, day: 1)) ?? .now
        let model = FocusWeekStore(today: first, calendar: calendar)
        manual = ProcessInfo.processInfo.arguments.contains("-WeekManual")
        neutral = ProcessInfo.processInfo.arguments.contains("-WeekNeutral")
        var examples = Set<Date>()
        if (3...8).contains(scene) {
            model.start(.sleep, goal: 3)
            if scene >= 4 {
                for (offset, state) in [FocusMark.done, .paused, .done].enumerated() {
                    model.advance(to: first.addingTimeInterval(Double(offset) * 86400))
                    model.mark(model.today, as: state)
                    if state == .done { examples.insert(model.today) }
                }
            }
            if scene >= 6 {
                model.advance(to: first.addingTimeInterval(6 * 86400))
                model.mark(model.today, as: .done)
                examples.insert(model.today)
            }
            if scene >= 7 { model.finish(.keep) }
            if scene == 8 {
                model.follow(.sleep, goal: 3, paused: false)
                model.advance(to: first.addingTimeInterval(7 * 86400))
            }
        }
        let targets: [Int: Page] = [1: .intro, 2: .editor, 5: .companion, 6: .reflection, 7: .reward, 9: .cards]
        _page = State(initialValue: scene >= 9 ? .cards : targets[scene] ?? (manual || scene >= 3 ? .today : .intro))
        _selection = State(initialValue: model.today)
        _store = State(initialValue: model)
        _creditedDays = State(initialValue: examples)
        _answer = State(initialValue: scene == 6 ? .keep : nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(label("example")).directionText(.captionMedium)
            if let error = store.error {
                Text(label(error == .conflict ? "conflict" : "error"))
                Button(label("retry")) {
                    if store.retry() { page = store.review?.answer == nil ? .today : .follow }
                }.frame(minHeight: 44)
            }
            content.disabled(store.pending)
        }
        .background(DirectionColor.cloud.ignoresSafeArea())
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: page)
        .directionPresented()
        .confirmationDialog(label("switch"), isPresented: Binding(get: { confirmation != nil },
            set: { if !$0 { confirmation = nil } }), titleVisibility: .visible) {
                if let draft = confirmation {
                    Button(label("change")) { save(draft.metric, draft.goal) }
                }
            }
    }

    func label(_ name: String) -> String { DirectionDetailFormat.text("wf_" + name, locale: locale) }

    private func save(_ metric: ReviewMetric, _ goal: Int) {
        if store.start(metric, goal: goal) {
            selection = store.today
            page = .today
        }
    }

    @ViewBuilder private var content: some View {
        switch page {
        case .intro:
            FocusReviewStudio(data: .fixture(kind: neutral ? nil : .pli), onSave: save, onClose: { page = .today })
        case .editor:
            FocusEditor(metric: store.week?.metric ?? .sleep, goal: store.week?.goal ?? 3,
                        trail: ReviewData.fixture(kind: neutral ? nil : .pli).trail, onSave: { metric, goal in
                if let week = store.week, week.metric != metric {
                    confirmation = FocusDraft(metric: metric, goal: goal)
                } else { save(metric, goal) }
            }, onClose: { store.cancelDraft(); page = .today })
        case .today: today
        case .reflection: reflection
        case .follow: follow
        case .companion:
            FocusCompanionStudio(total: sampleXP, days: store.week?.count ?? 0, goal: store.week?.goal ?? 3,
                                 task: store.week.map { label("name" + $0.metric.suffix) }, close: { page = .today })
        case .reward:
            FocusRewardStudio(total: sampleXP, credited: 20, days: store.review?.count ?? 0,
                              goal: store.review?.goal ?? 3, task: store.review.map { label("name" + $0.metric.suffix) },
                              review: { page = .intro }, proceed: { page = .follow })
        case .cards: FocusCollectionStudio(scene: scene)
        }
    }
}

#Preview("Week") { FocusStudio(scene: 3) }
#Preview("Reflection") { FocusStudio(scene: 6) }
#Preview("Follow") { FocusStudio(scene: 8) }
#endif
