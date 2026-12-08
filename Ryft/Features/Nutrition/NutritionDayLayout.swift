import SwiftUI

enum NutritionDayLayout {
    static let intakeNutrients: [NutritionNutrient] = [.energy, .protein, .carbs, .fat]

    /// Known energy and whether it covers everything it adds up: every item of a meal, every meal of a section (all
    /// pages loaded). An incomplete subtotal is shown and spoken as "Partial", as the day's totals are.
    struct Energy: Equatable {
        let kcal: Double
        let complete: Bool
    }

    struct Section: Identifiable {
        let type: NutritionMealType
        let meals: [NutritionMeal]
        /// False while the diary has more meal pages (`nextOffset`): this section may have meals not loaded yet.
        var allLoaded = true

        var id: NutritionMealType { type }

        var energy: Energy? {
            let values = meals.map(NutritionDayLayout.energy)
            let known = values.compactMap { $0 }
            guard !known.isEmpty else { return nil }
            return Energy(kcal: known.reduce(0) { $0 + $1.kcal },
                          complete: allLoaded && known.count == values.count && known.allSatisfy(\.complete))
        }

        /// "Nothing logged" only when no page can still hold a meal of this type.
        var isEmpty: Bool { meals.isEmpty && allLoaded }
    }

    struct WeekWindow {
        let dates: [Date]
        let start: String
        let end: String
    }

    static func sections(meals: [NutritionMeal], allLoaded: Bool = true) -> [Section] {
        let grouped = Dictionary(grouping: meals) { NutritionMealType(rawValue: $0.mealType) ?? .other }
        return NutritionMealType.allCases.compactMap { type in
            let meals = grouped[type, default: []]
            return type == .other && meals.isEmpty ? nil : Section(type: type, meals: meals, allLoaded: allLoaded)
        }
    }

    static func energy(_ meal: NutritionMeal) -> Energy? {
        let known = meal.items.compactMap { $0.nutrients[NutritionNutrient.energy.rawValue]?.amount }
        guard !known.isEmpty else { return nil }
        return Energy(kcal: known.reduce(0, +), complete: known.count == meal.items.count)
    }

    static func energyText(_ energy: Energy) -> Text {
        let amount = NutritionDisplay.amount(energy.kcal, unit: NutritionNutrient.energy.unit)
        return energy.complete ? amount : Text("\(amount) · Partial")
    }

    static func weekWindow(selected: Date, today: Date, timezone: String) -> WeekWindow {
        let calendar = NutritionDay.calendar(timezone)
        let today = calendar.startOfDay(for: today)
        let selected = calendar.startOfDay(for: selected)
        // Fixed blocks of seven days ending today, today − 7, today − 14, …: stepping back a day costs a summary
        // read only when it crosses into the previous block, and the selected cell stays where it was tapped.
        let back = max(0, calendar.dateComponents([.day], from: selected, to: today).day ?? 0)
        let end = calendar.date(byAdding: .day, value: -7 * (back / 7), to: today) ?? today
        let dates = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: end) }
        return WeekWindow(dates: dates, start: NutritionDay.key(dates.first ?? end, timezone: timezone),
                          end: NutritionDay.key(end, timezone: timezone))
    }

    /// The selected day's cell uses the diary's totals (an edit shows before the next summary read), unless they
    /// predate the last write (`dailyIsStale`: its reload is pending or failed); then the summary wins.
    static func weekDay(_ date: String, selectedDay: String, daily: NutritionDaily?, dailyIsStale: Bool = false,
                        summary: [NutritionDaily]) -> NutritionDaily? {
        if date == selectedDay, !dailyIsStale, let daily, daily.localDate == date { return daily }
        return summary.first { $0.localDate == date }
    }

    /// What the intake, score and nutrient details show: the diary's totals, or while they predate the last write
    /// (`dailyIsStale`) the same day's summary read since (`fresh`); without one, the old totals, marked `stale`.
    static func shownDay(daily: NutritionDaily?, dailyIsStale: Bool,
                         fresh: NutritionDaily?) -> (daily: NutritionDaily?, stale: Bool) {
        guard dailyIsStale, let daily else { return (daily, false) }
        if let fresh, fresh.localDate == daily.localDate { return (fresh, false) }
        return (daily, true)
    }

    /// A week cell draws a bar against the target only for a complete total: a partial one shows its labelled
    /// subtotal ("600 kcal · Partial") instead, as at accessibility sizes or without a target.
    static func weekCellShowsBar(_ total: NutritionTotal?, target: Double?, accessibilitySize: Bool) -> Bool {
        guard let total, target != nil else { return false }
        return total.completeForLoggedItems || accessibilitySize
    }

    static func weekCellShowsAmount(_ total: NutritionTotal?, target: Double?, accessibilitySize: Bool) -> Bool {
        accessibilitySize || target == nil || total == nil || total?.completeForLoggedItems == false
    }

    static func total(_ nutrient: NutritionNutrient, in day: NutritionDaily?) -> NutritionTotal? {
        guard let day else { return nil }
        if let total = nutrient.total(in: day.nutrients) { return total }
        guard day.itemCount == 0 else { return nil }
        return NutritionTotal(knownSubtotal: 0, unit: nutrient.unit, knownItems: 0, completeForLoggedItems: true)
    }
}

#if DEBUG
#Preview("Nutrition day · Targets") {
    nutritionDayPreview(hasEntries: true, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70])
}

#Preview("Nutrition day · No targets") {
    nutritionDayPreview(hasEntries: true, targets: [:])
}

#Preview("Nutrition day · No entries") {
    nutritionDayPreview(hasEntries: false, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70])
}

#Preview("Nutrition day · coach row") {
    nutritionDayPreview(hasEntries: true, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70],
                        coach: MockCoach.presentation(.jonas).coachRow(.nutrition))
}

#Preview("Nutrition day · coach row, rest day · AX3") {
    nutritionDayPreview(hasEntries: true, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70],
                        coach: MockCoach.presentation(MockCoach.restDayBrief, strainSoFar: nil).coachRow(.nutrition))
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Nutrition day · coach row · German") {
    nutritionDayPreview(hasEntries: true, targets: ["energy_kcal": 2_200, "protein": 120, "carbohydrates": 250, "fat": 70],
                        coach: MockCoach.presentation(.jonas, locale: Locale(identifier: "de_DE")).coachRow(.nutrition))
        .environment(\.locale, Locale(identifier: "de_DE"))
}

@MainActor
func nutritionDayPreview(hasEntries: Bool, targets: [String: Double], coach: CoachRowContent? = nil) -> some View {
    let now = Date.now
    let timezone = TimeZone.current.identifier
    let window = NutritionDayLayout.weekWindow(selected: now, today: now, timezone: timezone)
    let nutrients = hasEntries ? """
    {"energy_kcal":{"known_subtotal":540,"unit":"kcal","known_items":1,"complete_for_logged_items":false},
     "protein":{"known_subtotal":28,"unit":"g","known_items":2,"complete_for_logged_items":true},
     "carbohydrates":{"known_subtotal":72,"unit":"g","known_items":2,"complete_for_logged_items":true},
     "fat":{"known_subtotal":16,"unit":"g","known_items":2,"complete_for_logged_items":true}}
    """ : "{}"
    let days = window.dates.compactMap { date -> NutritionDaily? in
        let day = NutritionDay.key(date, timezone: timezone)
        let json = """
        {"local_date":"\(day)","meal_count":\(hasEntries ? 1 : 0),"item_count":\(hasEntries ? 2 : 0),
         "nutrients":\(nutrients),"score_version":"1.0.0","breakdown":{},"meal_glucose_scores":[],"chrononutrition_penalty":0}
        """
        return try? APIClient.jsonDecoder.decode(NutritionDaily.self, from: Data(json.utf8))
    }
    let oats = NutritionMealItem(id: UUID(), foodId: nil, foodName: "Oats", brand: "", quantity: 140, unit: "g",
                                 portionId: nil, weightG: 140,
                                 nutrients: ["energy_kcal": NutritionSnapshot(amount: 540, unit: "kcal", sourceId: UUID())],
                                 qualityProfile: nil)
    let berries = NutritionMealItem(id: UUID(), foodId: nil, foodName: "Blueberries", brand: "", quantity: 50, unit: "g",
                                    portionId: nil, weightG: 50, nutrients: [:], qualityProfile: nil)
    let meal = NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: now, timezone: timezone,
                             localDate: window.end, mealType: "breakfast", inputMethod: "manual_search", name: "", notes: "",
                             revision: 1, items: [oats, berries])
    let model = NutritionDiaryModel(preview: days.last, meals: hasEntries ? [meal] : [])
    let overview = NutritionOverviewModel(preview: model, targets: targets, week: days)
    return NavigationStack {
        ScreenScaffold(showsHeader: false, refresh: {}, lightArea: .nutrition) {
            NutritionTab.header
            NutritionDayLayoutView(model: model, overview: overview, coachRow: coach.map { CoachRowSlot(content: $0) {} },
                                   retry: {}, openEditor: { _ in }, pending: { EmptyView() }, details: { EmptyView() })
        }
    }
    .previewEnvironment(.preview(flags: [.structureV2: true]))
    .preferredColorScheme(.dark)
}
#endif

struct NutritionDayLayoutView<Pending: View, Details: View>: View {
    let model: NutritionDiaryModel
    let overview: NutritionOverviewModel?
    /// The tab's coach row (the brief's Fuel slice), shown while the day is today.
    var coachRow: CoachRowSlot? = nil
    let retry: () async -> Void
    let openEditor: (NutritionMealEditorRoute) -> Void
    @ViewBuilder let pending: () -> Pending
    @ViewBuilder let details: () -> Details

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsNutrients = false

    /// The coach row on today only: another day's diary has no brief beside it.
    private var shownCoachRow: CoachRowSlot? {
        model.daysTo(model.currentDate) == 0 ? coachRow : nil
    }

    private var canLog: Bool { model.api != nil && model.pending == nil }
    private var dayFormat: Date.FormatStyle {
        let calendar = NutritionDay.calendar(model.timezone)
        return Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            dayHeader
            if let error = model.error {
                InlineMessage(message: error, systemImage: "exclamationmark.circle")
                PillButton(Text("Try again"), style: .secondary, busy: model.loading, action: retry)
            }
            // Today's brief, the Fuel slice: the first block under the day header and any error, above Intake summary.
            if let coach = shownCoachRow {
                CoachRow(coach.content, action: coach.open)
                    .transition(.opacity)
            }
            if model.loading && model.daily == nil {
                ProgressView().accessibilityLabel(Text("Loading nutrition"))
            }
            if let daily = shown.daily {
                intakeSummary(daily, stale: shown.stale)
                if model.hasFullAccess { score(daily, stale: shown.stale) }
            }
            if model.pending != nil { pending() }
            ForEach(NutritionDayLayout.sections(meals: model.meals, allLoaded: model.nextOffset == nil), content: mealSection)
            if model.nextOffset != nil {
                GroupedCard {
                    GroupedRow.action(Text("Load more meals"), systemImage: "chevron.down", busy: model.loading) {
                        Task { await model.load(more: true) }
                    }
                }
            }
            if canLog { quickActions }
            if let overview, let week = overview.week { weekStrip(overview.window, days: week) }
            details()
        }
        // The coach row comes and goes with 250 ms opacity; a cut under Reduce Motion.
        .animation(Theme.Motion.respecting(reduceMotion), value: shownCoachRow != nil)
        .navigationDestination(isPresented: $showsNutrients) {
            if let daily = shown.daily, !shown.stale { NutritionNutrientDetailView(day: daily) }
        }
    }

    private var shown: (daily: NutritionDaily?, stale: Bool) {
        NutritionDayLayout.shownDay(daily: model.daily, dailyIsStale: model.dailyIsStale,
                                    fresh: overview?.freshDay(model.day))
    }

    /// Shown in place of totals that predate the last write while its reload is pending or after it failed.
    private var staleLabel: Text {
        model.loading ? Text("Updating…") : Text("Not updated yet")
    }

    private var dayHeader: some View {
        let daysToToday = model.daysTo(model.currentDate)
        return VStack(spacing: GroupedListSpec.detailGap) {
            HStack(spacing: GroupedListSpec.rowSpacing) {
                Button { model.move(-1) } label: {
                    Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Previous day"))
                Text(model.date, format: dayFormat.weekday(.wide).month(.abbreviated).day())
                    .font(.ryft(.label))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("nutrition.date")
                Button { model.move(1) } label: {
                    Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Next day"))
                .disabled(!model.canAdvance)
            }
            .buttonStyle(.plain)
            if daysToToday != 0 {
                Button { selectDay(model.currentDate) } label: {
                    Text("Today").font(.ryft(.callout)).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("nutrition.today")
            }
        }
        .foregroundStyle(Theme.textPrimary)
    }

    private func selectDay(_ date: Date) {
        let offset = model.daysTo(date)
        if offset != 0 { model.move(offset) }
    }

    private func intakeSummary(_ daily: NutritionDaily, stale: Bool) -> some View {
        GroupedCard {
            // Totals from before the last write are labelled, and their details page stays closed until they're current.
            NavigationLink {
                NutritionNutrientDetailView(day: daily)
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    GroupedRowLabel(Text("Intake summary", comment: "Title of the day's nutrition totals card."),
                                    value: stale ? staleLabel : nil, accessory: stale ? .none : .chevron)
                    ForEach(NutritionDayLayout.intakeNutrients) { nutrient in
                        intakeRow(nutrient, daily: daily)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!stale)
            // The card is a single touch target. VoiceOver can focus each nutrient and open the same details page.
            .accessibilityRepresentation {
                VStack {
                    Text("Intake summary", comment: "Title of the day's nutrition totals card.")
                        .accessibilityAddTraits(.isHeader)
                    if stale { staleLabel }
                    ForEach(NutritionDayLayout.intakeNutrients) { nutrient in
                        Button { if !stale { showsNutrients = true } } label: { Text(verbatim: nutrient.title) }
                            .accessibilityValue(spokenIntake(NutritionDayLayout.total(nutrient, in: daily),
                                                             target: overview?.target(for: nutrient), nutrient: nutrient))
                    }
                }
            }
            if let api = model.api, let overview, overview.targets != nil, !overview.hasIntakeTargets {
                NutritionRouteRow(Text("Set targets", comment: "Opens the daily nutrient targets editor."), icon: "target") {
                    NutritionTargetsEditor(model: model, api: api)
                }
            }
        }
        .accessibilityIdentifier("nutrition.summary")
    }

    private func intakeRow(_ nutrient: NutritionNutrient, daily: NutritionDaily) -> some View {
        let total = NutritionDayLayout.total(nutrient, in: daily)
        let target = overview?.target(for: nutrient)
        return VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: GroupedListSpec.rowSpacing))
            layout {
                Text(verbatim: nutrient.title)
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                intakeValue(total, target: target)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                    .layoutPriority(1)
            }
            .font(.ryft(.callout))
            .fixedSize(horizontal: false, vertical: true)
            if let total, let target {
                ProgressView(value: min(total.knownSubtotal / target, 1))
                    .tint(Theme.textPrimary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .padding(.vertical, GroupedListSpec.textPadding)
        .groupedRowHairline()
    }

    private func intakeValue(_ total: NutritionTotal?, target: Double?) -> Text {
        guard let total, let target else { return NutritionDisplay.total(total) }
        let known = NutritionDisplay.number(total.knownSubtotal, locale: locale)
        let goal = NutritionDisplay.number(target, locale: locale)
        let value = Text("\(known) / \(goal) \(total.unit)", comment: "Known nutrient intake, target and abbreviated unit.")
        return total.completeForLoggedItems ? value : Text("\(value) · Partial")
    }

    private func spokenIntake(_ total: NutritionTotal?, target: Double?, nutrient: NutritionNutrient) -> Text {
        guard let total else { return Text("Unknown") }
        let known = NutritionDisplay.number(total.knownSubtotal, locale: locale)
        let value: Text
        if let target {
            let goal = NutritionDisplay.number(target, locale: locale)
            value = nutrient == .energy
                ? Text("\(known) of \(goal) kilocalories", comment: "VoiceOver: known energy intake and daily target.")
                : Text("\(known) of \(goal) grams", comment: "VoiceOver: known macronutrient intake and daily target.")
        } else {
            value = nutrient == .energy
                ? Text("\(known) kilocalories, no target", comment: "VoiceOver: known energy intake without a target.")
                : Text("\(known) grams, no target", comment: "VoiceOver: known macronutrient intake without a target.")
        }
        return total.completeForLoggedItems ? value : Text("\(value) · Partial")
    }

    private func score(_ daily: NutritionDaily, stale: Bool) -> some View {
        GroupedCard {
            NavigationLink {
                NutritionScoreView(daily: daily, meals: model.meals)
            } label: {
                GroupedRowLabel(Text("Nutrition score"), value: stale ? staleLabel : NutritionDisplay.score(daily.nutritionScore),
                                accessory: stale ? .none : .chevron)
            }
            .buttonStyle(.plain)
            .disabled(stale)
            .accessibilityIdentifier("nutrition.score")
        }
    }

    private func mealSection(_ section: NutritionDayLayout.Section) -> some View {
        let title = section.type == .snack ? Text("Snacks", comment: "Nutrition diary section for snacks.")
            : Text(verbatim: section.type.title)
        // Meal and section energy from before the last write is hidden until the diary reload lands.
        let current = !model.dailyIsStale
        let header = (current ? section.energy : nil).map { energy in
            Text("\(title) · \(NutritionDayLayout.energyText(energy))")
        } ?? title
        return GroupedCard(header) {
            if section.isEmpty {
                GroupedRowLabel(Text("Nothing logged", comment: "Empty meal section in the Nutrition tab."))
            }
            ForEach(section.meals) { meal in
                let foods = meal.items.map(\.foodName).joined(separator: ", ")
                let time = NutritionDisplay.mealTime(meal)
                let kcal = current ? NutritionDayLayout.energy(meal).map(NutritionDayLayout.energyText) : nil
                GroupedRow.push(NutritionDisplay.mealTitle(meal), value: kcal,
                                detail: foods.isEmpty ? time : Text("\(foods) · \(time)"), icon: "fork.knife",
                                identifier: "nutrition.meal.\(meal.id.uuidString.lowercased())") {
                    openEditor(NutritionMealEditorRoute(meal: meal))
                }
            }
            if canLog {
                GroupedRow.action(addLabel(section.type), systemImage: "plus", identifier: "nutrition.add.\(section.type.rawValue)") {
                    openEditor(NutritionMealEditorRoute(mealType: section.type))
                }
            }
        }
        .accessibilityIdentifier("nutrition.section.\(section.type.rawValue)")
    }

    private func addLabel(_ type: NutritionMealType) -> Text {
        switch type {
        case .breakfast: Text("Add to Breakfast", comment: "Adds a meal to the Breakfast section.")
        case .lunch: Text("Add to Lunch", comment: "Adds a meal to the Lunch section.")
        case .dinner: Text("Add to Dinner", comment: "Adds a meal to the Dinner section.")
        case .snack: Text("Add to Snacks", comment: "Adds a meal to the Snacks section.")
        case .other: Text("Add to Other", comment: "Adds a meal to the Other section.")
        }
    }

    private var quickActions: some View {
        VStack(spacing: GroupedListSpec.titleGap) {
            PillButton(Text("Log meal"), systemImage: "plus") { openEditor(NutritionMealEditorRoute()) }
                .accessibilityIdentifier("nutrition.logMeal")
            PillButton(Text("Scan barcode"), style: .secondary) { openEditor(NutritionMealEditorRoute(startsWithBarcode: true)) }
                .accessibilityIdentifier("nutrition.scanBarcode")
        }
    }

    private func weekStrip(_ window: NutritionDayLayout.WeekWindow, days: [NutritionDaily]) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: GroupedListSpec.detailGap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        return GroupedCard(Text("7-day intake", comment: "Title of the week strip showing daily energy intake.")) {
            layout {
                ForEach(window.dates, id: \.self) { date in
                    weekCell(date, days: days)
                }
            }
            .padding(.vertical, GroupedListSpec.titleGap)
        }
        .accessibilityIdentifier("nutrition.week")
    }

    private func weekCell(_ date: Date, days: [NutritionDaily]) -> some View {
        let key = NutritionDay.key(date, timezone: model.timezone)
        let isSelected = key == model.day
        let isToday = key == NutritionDay.key(model.currentDate, timezone: model.timezone)
        let day = NutritionDayLayout.weekDay(key, selectedDay: model.day, daily: model.daily,
                                             dailyIsStale: model.dailyIsStale, summary: days)
        let total = NutritionDayLayout.total(.energy, in: day)
        let target = overview?.target(for: .energy)
        let spokenDate = Text(date, format: dayFormat.weekday(.wide).month(.wide).day())
        return Button { selectDay(date) } label: {
            VStack(spacing: GroupedListSpec.detailGap) {
                if typeSize.isAccessibilitySize {
                    spokenDate
                } else {
                    Text(date, format: dayFormat.weekday(.narrow).day())
                }
                // A partial total isn't drawn as a bar alone: its subtotal shows, labelled "Partial".
                if let total, let target,
                   NutritionDayLayout.weekCellShowsBar(total, target: target, accessibilitySize: typeSize.isAccessibilitySize) {
                    weekBar(min(total.knownSubtotal / target, 1))
                }
                if NutritionDayLayout.weekCellShowsAmount(total, target: target, accessibilitySize: typeSize.isAccessibilitySize) {
                    NutritionDisplay.total(total)
                        .foregroundStyle(Theme.textSecondary)
                }
                Image(systemName: "circle.fill")
                    .font(.system(size: 5))
                    .opacity(isToday ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .font(.ryft(.caption))
            .foregroundStyle(Theme.textPrimary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, GroupedListSpec.detailGap)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Theme.textPrimary.opacity(isSelected ? GroupedListSpec.pressedFillOpacity : 0), in: Capsule())
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isToday ? Text("Today · \(spokenDate)") : spokenDate)
        .accessibilityValue(spokenIntake(total, target: target, nutrient: .energy))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func weekBar(_ fraction: Double) -> some View {
        let height: CGFloat = 24
        return Capsule()
            .fill(Theme.separator)
            .frame(width: 6, height: height)
            .overlay(alignment: .bottom) {
                Capsule().fill(Theme.textPrimary).frame(height: height * CGFloat(max(0, fraction)))
            }
            .accessibilityHidden(true)
    }
}
