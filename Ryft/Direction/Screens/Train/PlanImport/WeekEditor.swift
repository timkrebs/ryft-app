import SwiftUI

extension WeekStudio {
    @ViewBuilder var editor: some View {
        Text(String(t("name"))).font(.headline)
        TextField(t("name"), text: $week.name).weekCard()
        Picker(t("goal"), selection: $week.goal) {
            ForEach(WeekExamples.goals, id: \.self) { Text(String(t($0))).tag($0) }
        }.frame(minHeight: 44)
        dayStrip
        if inputs.checkout?.canEnter(.adapt) == true && week.days.count >= 2 && !week.rows.isEmpty { missedPicker }
        let rows = week.rows.filter { $0.day == selected }
        if rows.isEmpty && week.days.contains(selected) {
            Text(String(t("empty")))
            Button(t("remove_day")) {
                undo = week
                week.days.removeAll { $0 == selected }
                selected = week.days.first ?? ""
            }.frame(minHeight: 44)
        }
        ForEach(rows) { row in
            VStack {
                editLink(row)
                HStack {
                    moveButton(row, offset: -1).disabled(rows.first?.id == row.id)
                    moveButton(row, offset: 1).disabled(rows.last?.id == row.id)
                    Spacer()
                    Button(t("remove")) {
                        undo = week
                        week.rows.removeAll { $0.id == row.id }
                    }.frame(minHeight: 44)
                }.padding(.horizontal)
            }.background(C.pure, in: RoundedRectangle(cornerRadius: 22))
        }
        if undo != nil {
            action("undo", lime: false) {
                if let undo { week = undo; selected = week.days.first ?? "" }
                undo = nil
            }
        }
        action("add", lime: false) { editing = WeekRow(day: selected) }
        if !week.ready { Text(String(t("invalid"))).font(.footnote) }
        Text(String(t("save_info"))).font(.footnote)
        action(inputs.preview ? "preview_save" : "save", disabled: !week.ready) {
            if inputs.names.contains(where: { PlanCSV.key($0) == PlanCSV.key(week.name) }) {
                showDuplicate = true
            } else { save() }
        }
    }

    var dayStrip: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(String("\(week.days.count) " + t("days"))).font(.title3.bold())
                Spacer()
                Text(String("\(week.rows.count) " + t("rows")))
            }.foregroundStyle(C.pure)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(week.days, id: \.self) { day in
                        Button { selected = day } label: {
                            Text(String(day)).font(.subheadline.bold()).padding(.horizontal).frame(minHeight: 46)
                                .foregroundStyle(selected == day ? C.carbon : C.pure)
                                .background(selected == day ? C.volt : C.pure.opacity(0.13), in: Capsule())
                        }.accessibilityAddTraits(selected == day ? .isSelected : [])
                    }
                    if week.days.count < 7 {
                        Menu {
                            ForEach(0..<7, id: \.self) { index in
                                let day = PlanWeek.weekday(index, locale: locale)
                                if !week.days.contains(day) {
                                    Button(day) { week.addDay(day); selected = day; undo = nil }
                                }
                            }
                        } label: { HStack { DirectionIconView(.plus); Text(String(t("add_day"))) }.foregroundStyle(C.pure).frame(minHeight: 44) }
                    }
                }
            }
        }.weekCard(C.carbon)
    }

    func moveButton(_ row: WeekRow, offset: Int) -> some View {
        Button {
            undo = week
            week.shift(row, by: offset)
        } label: {
            DirectionIconView(offset > 0 ? .down : .up).frame(width: 44, height: 44)
        }.accessibilityLabel(t(offset > 0 ? "down" : "up"))
    }

    func save() {
        guard week.ready, inputs.current(), !busy else { return }
        busy = true
        error = nil
        task = Task {
            defer { busy = false }
            let message = await inputs.save(week)
            guard inputs.current(), !Task.isCancelled else { return }
            if let message { error = message } else { inputs.discard?(); path = [.saved] }
        }
    }

    func activate() {
        guard inputs.current(), !busy, !active else { return }
        busy = true
        task = Task {
            defer { busy = false }
            let ok = await inputs.activate(week.id)
            guard inputs.current(), !Task.isCancelled else { return }
            active = ok
            error = ok ? nil : "activation_error"
        }
    }

    @ViewBuilder var saved: some View {
        Text(String(t(inputs.preview ? "preview_saved" : "saved"))).font(.largeTitle.bold())
        Text(String(week.name + " · \(week.days.count) " + t("days"))).font(.title2)
        action("view", lime: false) { details.toggle() }
        if details {
            ForEach(week.days, id: \.self) { day in
                Text(String(day)).font(.headline)
                ForEach(week.rows.filter { $0.day == day }) { row in
                    Text(String("\(row.move?.name ?? row.original) · \(row.sets) × \(row.reps)")).weekCard()
                }
                if let id = week.dayIDs[day], let start = inputs.start {
                    action("train", lime: false) { if start(week.id, id) { dismiss() } else { error = "running" } }
                }
            }
        }
        if active { Text(String(t("active"))).bold() }
        else { action("activate") { showActivation = true } }
        if inputs.checkout?.canEnter(.adapt) == true && week.days.count >= 2 {
            missedPicker
        }
    }
}
