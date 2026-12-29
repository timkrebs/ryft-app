import SwiftUI

enum FuelBarcodeCheck {
    static func valid(_ code: String) -> Bool {
        guard FuelMeasure.isCode(code), code.contains(where: { $0 != "0" }) else { return false }
        let sum = code.utf8.reversed().enumerated().reduce(0) { total, pair in
            total + Int(pair.element - 48) * (pair.offset.isMultiple(of: 2) ? 1 : 3)
        }
        return sum.isMultiple(of: 10)
    }
}

enum FuelMealCopy {
    /// A create must reference the food, never PATCH a previous meal item or replay its stored nutrients.
    static func draft(_ source: [NutritionMealItem], room: Int) -> [NutritionDraftItem]? {
        guard !source.isEmpty, source.count <= room else { return nil }
        var result: [NutritionDraftItem] = []
        for saved in source {
            guard let food = saved.foodId else { return nil }
            let choice = NutritionCatalogSelection(portionId: saved.portionId, quantity: saved.quantity, unit: saved.unit)
            guard choice.isSupported else { return nil }
            let selection = NutritionMealSelection(foodId: food, quantity: saved.quantity, unit: saved.unit, portionId: saved.portionId)
            result.append(NutritionDraftItem(name: saved.foodName, inputMethod: "manual_search", selection: selection,
                                             portionLabel: saved.portionLabel ?? saved.portionShortLabel,
                                             weightG: saved.weightG, volumeMl: saved.volumeMl))
        }
        return result
    }
}

struct FuelCopyMeal: View {
    let model: NutritionDiaryModel
    let api: APIClient
    let room: Int
    let close: () -> Void
    let selected: ([NutritionDraftItem]) -> Void
    @State private var date: Date
    @State private var meals: [NutritionMeal] = []
    @State private var next: Int?
    @State private var offset = 0
    @State private var retry = 0
    @State private var busy = true
    @State private var failure: String?
    @State private var loadedDay: String?
    @State private var submitted = false

    init(model: NutritionDiaryModel, api: APIClient, room: Int, close: @escaping () -> Void,
         selected: @escaping ([NutritionDraftItem]) -> Void) {
        self.model = model
        self.api = api
        self.room = room
        self.close = close
        self.selected = selected
        let yesterday = NutritionDay.calendar(model.timezone).date(byAdding: .day, value: -1, to: model.date)
        _date = State(initialValue: yesterday ?? model.date)
    }

    private var day: String { NutritionDay.key(date, timezone: model.timezone) }

    private struct Request: Hashable {
        let day: String
        let offset: Int
        let retry: Int
        let online: Bool
    }

    var body: some View {
        let request = Request(day: day, offset: offset, retry: retry, online: model.online)
        FuelEditorPage(title: Text("Copy from diary"), back: close) {
            DatePicker("Choose a day", selection: Binding(get: { date }, set: {
                date = $0
                offset = 0
                retry += 1
            }), in: ...model.currentDate, displayedComponents: .date)
            .environment(\.timeZone, NutritionDay.calendar(model.timezone).timeZone)
            .tint(DirectionColor.carbon)
            .frame(minHeight: 48)
            if !model.online {
                Text("Connect to the internet to search the food catalog.").directionText(.bodyM)
            } else if model.hasCurrentAccount {
                if loadedDay == day {
                    if meals.isEmpty, !busy, failure == nil {
                        Text("No meals on this day.").directionText(.bodyM)
                    } else if !meals.isEmpty {
                        Text("Choose individual foods or copy the whole meal. Check amounts before saving.").directionText(.bodyM)
                        ForEach(meals) { meal in
                            FuelCopyCard(meal: meal, room: room) { items in
                                guard model.hasCurrentAccount, model.online, !submitted, loadedDay == day else { return }
                                submitted = true
                                selected(items)
                            }
                        }
                    }
                }
                if busy { ProgressView() }
                if let failure {
                    FuelMealProblem(message: failure)
                    Button("Try again") { retry += 1 }.frame(minHeight: 44)
                } else if let next, !busy {
                    Button("Show more meals") { offset = next }.frame(minHeight: 44)
                }
            }
        }
        .task(id: request) { await load(request) }
    }

    private func load(_ request: Request) async {
        guard model.hasCurrentAccount, request.online else { return }
        busy = true
        failure = nil
        if request.offset == 0 {
            meals = []
            next = nil
            loadedDay = nil
        }
        do {
            try model.needsCurrentAccount()
            let page = try await api.nutritionMeals(day: request.day, offset: request.offset)
            try model.needsCurrentAccount()
            guard request.day == day, request.offset == offset, model.online else { return }
            var seen = Set(meals.map(\.id))
            meals += page.meals.filter { $0.localDate == day && seen.insert($0.id).inserted }
            next = page.nextOffset.flatMap { $0 > request.offset ? $0 : nil }
            loadedDay = day
        } catch {
            guard !Task.isCancelled, request.day == day else { return }
            failure = error.localizedDescription
        }
        busy = false
    }
}

struct FuelCopyCard: View {
    let meal: NutritionMeal
    let room: Int
    let selected: ([NutritionDraftItem]) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 8) {
                let slot = FuelSlot(rawValue: meal.mealType) ?? .other
                let style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale,
                                             timeZone: NutritionDay.calendar(meal.timezone).timeZone)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(slot.title, tableName: "Direction").directionText(.cardTitle)
                    Spacer(minLength: 0)
                    Text(meal.consumedAt, format: style).directionText(.captionStrong).monospacedDigit()
                }
                let title = meal.name.trimmingCharacters(in: .whitespacesAndNewlines)
                if !title.isEmpty, title.caseInsensitiveCompare(meal.mealType) != .orderedSame,
                   title.caseInsensitiveCompare(NutritionMealType(rawValue: meal.mealType)?.title ?? "") != .orderedSame {
                    Text(verbatim: title).directionText(.bodyM)
                }
                ForEach(meal.items) { item in
                    Divider()
                    let single = FuelMealCopy.draft([item], room: room)
                    Button { if let single { selected(single) } } label: {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: item.foodName).directionText(.bodyMStrong)
                                let quantity = NutritionDisplay.number(item.quantity, locale: locale)
                                let unit = NutritionDraftItem(item).displayUnit
                                Text(verbatim: [item.brand, quantity + " " + unit].filter { !$0.isEmpty }.joined(separator: " · "))
                                    .directionText(.captionMedium)
                            }
                            Spacer(minLength: 0)
                            if single != nil {
                                DirectionIconView(.plus).frame(width: 44, height: 44).background(DirectionColor.cloud, in: Circle())
                            }
                        }.frame(minHeight: 48).contentShape(Rectangle())
                    }
                    .multilineTextAlignment(.leading).disabled(single == nil)
                }
                if let all = FuelMealCopy.draft(meal.items, room: room) {
                    Button { selected(all) } label: {
                        Text("Add all foods").directionText(.bodyMStrong)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(DirectionColor.volt, in: Capsule())
                    }.accessibilityIdentifier("fuel.copy.all")
                } else if meal.items.count > room {
                    Text("Too many foods for this meal.").directionText(.bodyM)
                } else {
                    Text("Only foods still linked to the catalog can be copied.").directionText(.bodyM)
                }
            }.padding(DirectionSpacing.cardPadding)
        }
        .buttonStyle(DirectionPressStyle())
        .foregroundStyle(DirectionColor.carbon)
    }
}

#if DEBUG
#Preview("Copy foods") {
    let apple = NutritionMealItem(id: UUID(), foodId: UUID(), foodName: "Apfel", brand: "", quantity: 150,
                                  unit: "g", portionId: nil, weightG: 150, nutrients: [:], qualityProfile: nil)
    let meal = NutritionMeal(id: UUID(), clientRequestId: UUID(), consumedAt: .now, timezone: "Europe/Berlin",
                             localDate: "2026-12-28", mealType: "snack", inputMethod: "manual_search",
                             name: "", notes: "", revision: 1, items: [apple])
    FuelEditorPage(title: Text("Copy from diary"), back: {}) {
        FuelCopyCard(meal: meal, room: 50, selected: { _ in })
    }.directionPresented()
}
#endif
