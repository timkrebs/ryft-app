import SwiftUI

extension WeekIntent: Identifiable {
    var id: UUID { operation }
}

extension WeekStudio {
    var summary: String {
        [t(WeekExamples.goals[goal]), t(WeekExamples.gear[gear]), chosen.sorted().map { PlanWeek.weekday($0, locale: locale) }.joined(separator: ", ")].joined(separator: " · ")
    }

    func present(_ action: WeekIntent.Action) {
        guard inputs.checkout?.canEnter(action) == true else { return }
        guard checkpoint() else { return }
        selectedSuggestions = []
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
            if inputs.preview { CompanionFigure(kind: .pli, pose: .training).frame(width: 58) }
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
        if inputs.checkout?.canEnter(.generate) == true {
            action("generate", disabled: !valid) { present(.generate) }
        } else if inputs.preview {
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

extension WeekStudio {
    func checkpoint(_ editingRow: WeekRow? = nil) -> Bool {
        guard inputs.current() else { return false }
        if inputs.preview { return true }
        var value = WeekCheckpoint(week: week, goal: goal, gear: gear, chosen: chosen,
                                   selected: selected, missed: missed, page: path.last?.rawValue ?? "", editing: editingRow)
        if let table, path.last == .columns || (path.isEmpty && week.rows.isEmpty) {
            do {
                value = try value.reviewing(table, previous: mapped, locale: locale, fallback: t("fallback"),
                                            title: t("title"), match: inputs.match)
            } catch {
                if path.isEmpty { path.append(.columns) }
                self.error = table.valid ? "remap" : "mapping"
                return false
            }
        }
        guard inputs.checkpoint?(value) == true else { error = "checkpoint"; return false }
        return true
    }

    func restore(_ stored: WeekCheckpoint) {
        guard inputs.current(), WeekExamples.goals.indices.contains(stored.goal), WeekExamples.gear.indices.contains(stored.gear),
              stored.chosen.allSatisfy({ (0..<7).contains($0) }) else { return }
        resumed = true
        week = stored.week
        selected = stored.selected
        missed = stored.missed
        goal = stored.goal
        gear = stored.gear
        chosen = stored.chosen
        revision += 1
        switch Page(rawValue: stored.page) {
        case .coach: path = [.coach]
        case .review: path = [.review]
        default: path = [.week]
        }
        editing = stored.editing
    }
}
