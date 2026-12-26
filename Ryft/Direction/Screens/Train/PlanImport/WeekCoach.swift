import SwiftUI

extension WeekIntent: Identifiable {
    var id: UUID { draft }
}

extension WeekStudio {
    var summary: String {
        [t(WeekExamples.goals[goal]), t(WeekExamples.gear[gear]), "\(chosen.count) " + t("days")].joined(separator: " · ")
    }

    func present(_ action: WeekIntent.Action) {
        guard inputs.preview else { return }
        offer = WeekIntent(session: inputs.session, draft: week.id, revision: revision, action: action)
    }

    func manual() {
        for index in chosen.sorted() { week.addDay(PlanWeek.weekday(index, locale: locale)) }
        week.goal = WeekExamples.goals[goal]
        if week.name.isEmpty { week.name = t(week.goal) }
        selected = week.days.first ?? ""
        path.append(.week)
    }

    @ViewBuilder var coach: some View {
        Text(String(t("suits"))).font(.largeTitle.bold())
        HStack {
            CompanionFigure(kind: .pli, pose: .training).frame(width: 58)
            Text(String(t("guide")))
        }.weekCard()
        VStack(alignment: .leading, spacing: 12) {
            options("goal", WeekExamples.goals, $goal)
            options("gear", WeekExamples.gear, $gear)
        }.weekCard()
        VStack(alignment: .leading) {
            Text(String(t("days"))).font(.title3.bold()).foregroundStyle(C.pure)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 100 : 44), spacing: 4)], spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    let name = PlanWeek.weekday(index, locale: locale)
                    let on = chosen.contains(index)
                    Button {
                        if on { chosen.remove(index) } else if chosen.count < 4 { chosen.insert(index) }
                    } label: {
                        Text(String(name.prefix(2)) + (on ? "✓" : "")).font(.footnote.bold())
                            .frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(on ? C.carbon : C.pure)
                            .background(on ? C.volt : C.pure.opacity(0.13), in: Capsule())
                    }.accessibilityLabel(name).accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            Text(String(t("choose"))).foregroundStyle(C.pure)
        }.weekCard(C.carbon)
        Text(String(summary)).font(.headline)
        let valid = (2...4).contains(chosen.count)
        if inputs.preview {
            action("generate", disabled: !valid) { present(.generate) }
        } else {
            Text(String(t("unavailable"))).font(.subheadline)
        }
        action("sample", lime: false, disabled: !valid) { sample.toggle() }
        if sample {
            let names = (0..<26).map { t("move_\($0)") }
            let example = WeekExamples.sample(goal: goal, gear: gear, days: chosen.sorted(), locale: locale, names: names)
            Text(String(t("template"))).font(.headline)
            ForEach(example.rows) { row in
                Text(String("\(row.day) · \(row.original) · \(row.sets) × \(row.reps)")).weekCard()
            }
        }
        action("manual") { manual() }
    }

    func options(_ label: String, _ choices: [String], _ selection: Binding<Int>) -> some View {
        VStack(alignment: .leading) {
            Text(String(t(label))).font(.headline)
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 5))
            layout {
                ForEach(choices.indices, id: \.self) { index in
                    let on = selection.wrappedValue == index
                    Button { selection.wrappedValue = index } label: {
                        Text(String(t(choices[index]))).font(.footnote.bold()).padding(5)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(on ? C.volt : C.cloud, in: RoundedRectangle(cornerRadius: 16))
                    }.accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }
}

/// No product, StoreKit transaction, or personal recommendation in the design preview.
struct WeekExampleOffer: View {
    let intent: WeekIntent
    let plus: Bool
    let summary: String
    let free: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    private func t(_ key: String) -> String { DirectionUnwiredNotice.localized("week_" + key, locale: locale) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(String(t(plus ? "preview_plus" : "preview"))).bold()
                Text(String(t(context))).font(.largeTitle.bold())
                if intent.action == .generate { Text(String(summary)) }
                Text(String(t("included"))).weekCard()
                Text(String(t("unavailable"))).weekCard()
                Button(t(intent.action == .generate ? "manual" : "continue")) { free() }
                    .frame(maxWidth: .infinity, minHeight: 52).background(DirectionColor.volt, in: Capsule())
                Button(t("close")) { dismiss() }.frame(minHeight: 44)
            }.padding()
        }.background(DirectionColor.cloud).tint(DirectionColor.carbon)
    }

    private var context: String {
        switch intent.action {
        case .generate: "generate"
        case .alternative: "recommend"
        case .review: "ask"
        case .adapt: "adapt"
        }
    }
}

#if DEBUG
#Preview("Plan · Offer") {
    WeekExampleOffer(intent: WeekIntent(session: UUID(), draft: UUID(), revision: 0, action: .review), plus: false, summary: "") {}
}
#endif
