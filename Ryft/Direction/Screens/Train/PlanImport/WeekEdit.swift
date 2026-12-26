import SwiftUI

struct WeekEdit: View {
    private typealias C = DirectionColor
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var size
    let initial: WeekRow
    let moves: [WeekMove]
    let inputs: WeekInputs
    let checkpoint: (WeekRow) -> Bool
    let apply: (WeekRow) -> Void
    @State private var row: WeekRow
    @State private var mode = 0
    @State private var query = ""
    @State private var muscle = ""
    @State private var kind = ""
    @State private var custom: WeekMove
    @State private var offer: WeekIntent?

    init(initial: WeekRow, moves: [WeekMove], inputs: WeekInputs, checkpoint: @escaping (WeekRow) -> Bool = { _ in true }, apply: @escaping (WeekRow) -> Void) {
        self.initial = initial
        self.moves = moves
        self.inputs = inputs
        self.checkpoint = checkpoint
        self.apply = apply
        _row = State(initialValue: initial)
        _custom = State(initialValue: WeekMove(name: initial.original, kind: "", muscle: "", load: "", custom: true))
    }

    private func t(_ key: String) -> String { DirectionUnwiredNotice.localized("week_" + key, locale: locale) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(String(t("edit"))).font(.largeTitle.bold())
                    if !initial.original.isEmpty { Text(String(initial.original + " " + initial.equipment)) }
                    prescription
                    let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                    layout {
                        ForEach(["match", "alt", "new"].indices, id: \.self) { i in
                            Button(t(["match", "alt", "new"][i])) { mode = i }
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(mode == i ? C.pure : C.hairline, in: RoundedRectangle(cornerRadius: 13))
                                .accessibilityIdentifier("week.mode." + String(i))
                                .accessibilityAddTraits(mode == i ? .isSelected : [])
                        }
                    }.animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: mode)
                    if mode == 2 { create } else { search }
                }.padding()
            }
            .background(C.cloud)
            .scrollDismissesKeyboard(.interactively)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(t("cancel")) { dismiss() } } }
            .safeAreaInset(edge: .bottom) {
                Button {
                    row.day = PlanWeek.day(row.day.trimmingCharacters(in: .whitespacesAndNewlines), locale: locale)
                    apply(row)
                } label: {
                    Text(String(t("apply"))).bold().frame(maxWidth: .infinity, minHeight: 50)
                        .background(row.problem == nil ? C.volt : C.hairline, in: RoundedRectangle(cornerRadius: 16))
                }.disabled(row.problem != nil).padding().background(C.cloud).accessibilityIdentifier("week.apply")
            }
        }.tint(C.carbon)
            .sheet(item: $offer) { intent in
                if let checkout = inputs.checkout, let original = row.move {
                    WeekPaywall(intent: intent, checkout: checkout,
                                context: [original.name, row.sets + " × " + row.reps, kind.isEmpty ? t("dumbbell") : t(kind)].joined(separator: " · "),
                                current: { inputs.current() && row.id == intent.draft && inputs.session == intent.session },
                                free: { offer = nil }) {
                        if inputs.preview { replacement(original) }
                    }.directionPresented()
                }
            }
    }

    private func field(_ key: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading) {
            Text(String(t(key))).font(.caption.bold())
            TextField(t(key), text: text).accessibilityLabel(t(key)).padding(.horizontal, 9)
                .frame(minHeight: 44).foregroundStyle(C.carbon).background(C.cloud, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityIdentifier("week." + key)
        }
    }

    private var prescription: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(row.move?.name ?? t("missing"))).font(.headline)
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
            layout {
                field("sets", $row.sets)
                field("reps", $row.reps)
                field("rest", $row.rest)
            }
            field("day", $row.day)
            if let move = row.move {
                Text(String(detail(move))).font(.footnote)
                let choices = move.load == "bodyweight" ? ["bodyweight", "rpe"] : ["kg", "pct_1rm", "rpe"]
                Picker(t("target"), selection: $row.target) {
                    ForEach(choices, id: \.self) { key in Text(String(t(key))).tag(key) }
                }.tint(C.volt).frame(minHeight: 44).onChange(of: row.target) { row.value = "" }
                field(row.target, $row.value).keyboardType(.decimalPad)
                if !row.targetValid { Text(String(t("target_missing"))) }
                if let before = initial.move, before.id != move.id { Text(String(t("recheck"))) }
            }
            if let problem = row.problem { Text(String(t(problem))).bold() }
        }.foregroundStyle(C.pure).weekCard(C.carbon)
    }

    private func detail(_ move: WeekMove) -> String {
        [t(move.muscle), t(move.kind), move.equipment, move.unilateral ? t("one_side") : ""]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private var results: [WeekMove] {
        let term = PlanCSV.key(query)
        let raw = PlanCSV.key(row.original)
        let filtered = moves.filter { move in
            if mode == 1 && (move.id == initial.move?.id || (!muscle.isEmpty && move.muscle != muscle)
                || (!kind.isEmpty && move.kind != kind)) { return false }
            return term.isEmpty || ([move.name, move.equipment] + move.aliases).contains { PlanCSV.key($0).contains(term) }
        }
        let preferred = filtered.filter {
            $0.id == row.suggestion || (!raw.isEmpty && (PlanCSV.key($0.name).contains(raw) || Self.near(raw, PlanCSV.key($0.name))))
        }
        let ids = Set(preferred.map(\.id))
        return preferred + filtered.filter { !ids.contains($0.id) }
    }

    static func near(_ a: String, _ b: String) -> Bool {
        guard a.count >= 4, abs(a.count - b.count) <= 1 else { return false }
        let left = Array(a), right = Array(b)
        let prefix = zip(left, right).prefix(while: ==).count
        let suffix = zip(left.reversed(), right.reversed()).prefix(while: ==).count
        return prefix + suffix >= max(left.count, right.count) - 1
    }

    @ViewBuilder private var search: some View {
        if mode == 1 {
            filter("muscle", $muscle, Array(Set(moves.map(\.muscle))).sorted())
            filter("gear", $kind, Array(Set(moves.map(\.kind))).sorted())
            if inputs.checkout?.canEnter(.alternative(row.id)) == true && row.move != nil {
                Button(t("recommend")) {
                    guard checkpoint(row) else { return }
                    offer = WeekIntent(session: inputs.session, draft: row.id, revision: 0, action: .alternative(row.id))
                }.frame(minHeight: 44).accessibilityIdentifier("week.recommend")
            }
        }
        field("search", $query)
        if results.isEmpty { Text(String(t("no_results"))) }
        LazyVStack {
            ForEach(results) { move in
                Button {
                    row.select(move, rememberChoice: mode == 0 && row.line > 0)
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(String(move.name)).bold()
                            Text(String(detail(move))).font(.caption)
                        }
                        Spacer()
                        DirectionIconView(row.move?.id == move.id ? .check : .plus)
                    }.multilineTextAlignment(.leading).weekCard()
                }
            }
        }
    }

    @ViewBuilder private func replacement(_ original: WeekMove) -> some View {
        let options = moves.filter { $0.id != original.id && $0.muscle == original.muscle && $0.kind == (kind.isEmpty ? "dumbbell" : kind) }
        Text(String(t("before") + " · " + original.name)).font(.headline)
        Text(String("\(row.sets) × \(row.reps) · \(row.rest) s")).weekCard()
        if let next = options.first {
            Text(String(t("after") + " · " + next.name)).font(.title2.bold())
            Text(String(detail(next))).weekCard()
            Text(String(t("reason_replace")))
            Button(t("accept")) {
                guard inputs.current() else { return }
                row.select(next)
                offer = nil
            }.weekCard(C.volt).accessibilityIdentifier("offer.accept")
        } else { Text(String(t("no_results"))) }
    }

    private func filter(_ label: String, _ selection: Binding<String>, _ options: [String]) -> some View {
        Picker(t(label), selection: selection) {
            Text(String(t(label))).tag("")
            ForEach(options.filter { !$0.isEmpty }, id: \.self) { Text(String(t($0))).tag($0) }
        }.frame(minHeight: 44).weekCard()
    }

    @ViewBuilder private var create: some View {
        field("exercise", $custom.name)
        filter("kind", $custom.kind, ["barbell", "dumbbell", "kettlebell", "machine", "cable", "bodyweight"])
        filter("muscle", $custom.muscle, ["chest", "lats", "quads", "biceps", "triceps", "abs", "hamstrings",
                                           "glutes", "calves", "upper_back", "front_delts", "side_delts", "rear_delts"])
        filter("load", $custom.load, ["weight", "bodyweight"])
        field("gear", $custom.equipment)
        Toggle(t("one_side"), isOn: $custom.unilateral)
        Text(String(t("save_info"))).font(.footnote)
        let name = custom.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let duplicates = moves.filter { PlanCSV.key($0.name) == PlanCSV.key(name) }
        if duplicates.isEmpty {
            Button(t("use_new")) {
                custom.name = name
                row.select(custom)
                mode = 0
            }.frame(minHeight: 44).disabled(name.isEmpty || name.unicodeScalars.count > 80 || custom.muscle.isEmpty
                || custom.kind.isEmpty || custom.load.isEmpty)
        } else {
            ForEach(duplicates) { move in
                Button(t("reuse") + " · " + move.name) { row.select(move); mode = 0 }.frame(minHeight: 44)
            }
        }
    }
}

#if DEBUG
#Preview("Plan · Edit") {
    WeekEdit(initial: WeekRow(original: "Rudern", day: "Mo"), moves: WeekInputs.fixture(plus: false).moves,
             inputs: .fixture(plus: false)) { _ in }
}
#endif
