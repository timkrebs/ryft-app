import SwiftUI

extension WeekStudio {
    func isCurrent(_ intent: WeekIntent) -> Bool {
        inputs.current() && inputs.session == intent.session && $revision.wrappedValue == intent.revision
            && $week.wrappedValue.id == intent.draft
    }

    func offerContext(_ action: WeekIntent.Action) -> String {
        switch action {
        case .generate: summary
        case .review: "\(week.rows.filter { $0.move == nil }.count) / \(week.rows.count) " + t("open") + " · " + filename
        case .alternative: ""
        case .adapt: [week.name, t("miss") + " " + missed, week.days.filter { $0 != missed }.joined(separator: ", ")].joined(separator: " · ")
        }
    }

    var missedPicker: some View {
        VStack(alignment: .leading) {
            Picker(t("miss"), selection: $missed) {
                Text(String(t("miss"))).tag("")
                ForEach(week.days, id: \.self) { Text(String($0)).tag($0) }
            }.frame(minHeight: 44)
            action("adapt", lime: false, disabled: !week.days.contains(missed)) { present(.adapt) }
        }.weekCard()
    }

    func manualPath(_ intent: WeekIntent) {
        guard isCurrent(intent) else { return }
        offer = nil
        switch intent.action {
        case .generate: manual()
        case .review: editing = unresolved.first
        case .adapt: openCopyIfSaved()
        case .alternative: break
        }
    }

    private func openCopyIfSaved() {
        guard path.last == .saved else { return }
        var copy = PlanWeek(name: week.name, goal: week.goal)
        for day in week.days { copy.addDay(day) }
        for var row in week.rows {
            row.id = UUID()
            copy.put(row)
        }
        week = copy
        active = false
        selected = copy.days.first ?? ""
        path = [.week]
    }

    @ViewBuilder func proposal(_ intent: WeekIntent) -> some View {
        Text(String(t("proposal"))).font(.title.bold()).accessibilityIdentifier("offer.proposal")
        switch intent.action {
        case .generate: generation(intent)
        case .review: reviewChanges(intent)
        case .adapt: adjustment(intent)
        case .alternative: EmptyView()
        }
    }

    @ViewBuilder private func generation(_ intent: WeekIntent) -> some View {
        Text(String(summary)).font(.headline)
        let names = inputs.moves.map(\.name)
        if names.count == 26 {
            let proposed = WeekExamples.sample(goal: goal, gear: gear, days: chosen.sorted(), locale: locale, names: names)
            ForEach(proposed.days, id: \.self) { day in
                VStack(alignment: .leading, spacing: 8) {
                    Text(String(day)).font(.headline)
                    ForEach(proposed.rows.filter { $0.day == day }, id: \.original) { row in
                        Text(String("\(row.original) · \(row.sets) × \(row.reps) · \(row.rest) s"))
                    }
                }.weekCard()
            }
            action("accept") {
                guard isCurrent(intent), proposed.days.count == chosen.count else { return }
                var next = proposed
                for index in next.rows.indices {
                    guard let move = inputs.moves.first(where: { $0.name == next.rows[index].original }) else { return }
                    next.rows[index].select(move)
                }
                next.name = t(next.goal)
                week = next
                revision += 1
                offer = nil
                selected = next.days.first ?? ""
                path.append(.week)
            }
        }
    }

    private func suggested(_ row: WeekRow) -> WeekMove? {
        guard row.move == nil else { return nil }
        if let id = row.suggestion { return inputs.moves.first { $0.id == id } }
        if PlanCSV.key(row.original) == "rudern" { return inputs.moves.first { $0.kind == "cable" && $0.muscle == "lats" } }
        return nil
    }

    @ViewBuilder private func reviewChanges(_ intent: WeekIntent) -> some View {
        ForEach(week.rows.filter { $0.move == nil }) { row in
            VStack(alignment: .leading, spacing: 8) {
                Text(String(row.original)).bold()
                if let move = suggested(row) {
                    Toggle(move.name, isOn: Binding(get: { selectedSuggestions.contains(row.id) }, set: { on in
                        if on { selectedSuggestions.insert(row.id) } else { selectedSuggestions.remove(row.id) }
                    })).accessibilityIdentifier("offer.toggle." + String(row.line))
                    Text(String(t(row.suggestion == nil ? "reason_row" : "reason_typo"))).font(.caption)
                } else { Text(String(t("no_results"))) }
            }.weekCard()
        }
        action("accept", disabled: selectedSuggestions.isEmpty) {
            guard isCurrent(intent) else { return }
            for index in week.rows.indices where selectedSuggestions.contains(week.rows[index].id) {
                guard let move = suggested(week.rows[index]) else { continue }
                week.rows[index].select(move)
            }
            revision += 1
            offer = nil
        }
    }

    @ViewBuilder private func adjustment(_ intent: WeekIntent) -> some View {
        let remaining = week.days.filter { $0 != missed }
        Text(String(t("before") + " · " + week.days.joined(separator: ", "))).weekCard()
        Text(String(t("after") + " · " + remaining.joined(separator: ", "))).weekCard(C.volt.opacity(0.35))
        Text(String(t("shift_info")))
        let moving = week.rows.filter { $0.day == missed }
        if !remaining.isEmpty {
            ForEach(Array(moving.enumerated()), id: \.element.id) { index, row in
                Text(String((row.move?.name ?? row.original) + " → " + remaining[index % remaining.count])).weekCard()
            }
            action("accept", disabled: moving.isEmpty) {
                guard isCurrent(intent), week.days.contains(missed) else { return }
                openCopyIfSaved()
                undo = week
                var count = 0
                for index in week.rows.indices where week.rows[index].day == missed {
                    week.rows[index].day = remaining[count % remaining.count]
                    count += 1
                }
                week.days = remaining
                selected = remaining[0]
                missed = ""
                revision += 1
                offer = nil
            }
        }
    }
}
