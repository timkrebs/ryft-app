import SwiftUI

/// A previously recorded metric amount. No saved item IDs, notes, scores or past calories are copied.
struct FuelOfflineFood: Identifiable, Equatable {
    let id: UUID
    let name: String
    let brand: String
    let amount: Double
    let unit: String

    init?(_ food: NutritionMealItem) {
        guard let id = food.foodId else { return nil }
        let value: Double
        let measure: String
        switch food.unit {
        case "g", "ml":
            value = food.quantity
            measure = food.unit
        case "portion", "serving":
            if let volume = food.volumeMl {
                value = volume
                measure = "ml"
            } else if let grams = food.weightG {
                value = grams
                measure = "g"
            } else { return nil }
        default: return nil
        }
        guard NutritionServingPreview.isValidQuantity(value) else { return nil }
        self.id = id
        name = food.foodName
        brand = food.brand
        amount = value
        unit = measure
    }

    init?(_ match: NutritionFoodMatch) {
        guard let selection = match.describedSelection,
              selection.unit == "g" || selection.unit == "ml" else { return nil }
        id = match.id
        name = match.name
        brand = match.brand
        amount = selection.quantity
        unit = selection.unit
    }

    func draft(barcode: Bool) -> NutritionDraftItem {
        NutritionDraftItem(name: name, inputMethod: barcode ? "barcode" : "manual_search",
                           selection: .init(foodId: id, quantity: amount, unit: unit))
    }

    static func filtered(_ entries: [Self], query: String, locale: Locale) -> [Self] {
        let terms = query.prefix(100).split(whereSeparator: \.isWhitespace)
        var seen = Set<UUID>()
        return Array(entries.filter { entry in
            let label = entry.name + " " + entry.brand
            return seen.insert(entry.id).inserted && terms.allSatisfy {
                label.range(of: String($0), options: [.caseInsensitive, .diacriticInsensitive], locale: locale) != nil
            }
        }.prefix(24))
    }
}

struct FuelOfflineFoods: View {
    let foods: [FuelOfflineFood]
    let add: (FuelOfflineFood) -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("Available offline", systemImage: "icloud.slash").directionText(.cardTitle)
                if foods.isEmpty {
                    Text("No saved match. Reconnect to search all foods.").directionText(.bodyM)
                } else {
                    Text("Saved amounts from this device. Review before saving. Totals update after syncing.").directionText(.bodyM)
                    ForEach(foods) { food in
                        Divider()
                        Button { add(food) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: food.name).directionText(.bodyMStrong)
                                    let amount = NutritionDisplay.number(food.amount, locale: locale) + " " + food.unit
                                    Text(verbatim: [food.brand, amount].filter { !$0.isEmpty }.joined(separator: " · "))
                                        .directionText(.captionMedium)
                                }
                                Spacer(minLength: 0)
                                DirectionIconView(.plus).frame(width: 44, height: 44)
                                    .background(DirectionColor.cloud, in: Circle())
                            }
                            .frame(minHeight: 48).contentShape(Rectangle()).multilineTextAlignment(.leading)
                        }
                        .buttonStyle(DirectionPressStyle())
                        .accessibilityHint(Text("Add saved amount"))
                        .accessibilityIdentifier("fuel.offline.add")
                    }
                }
            }
            .foregroundStyle(DirectionColor.carbon)
            .padding(DirectionSpacing.cardPadding)
        }
    }
}

#if DEBUG
#Preview("Offline foods") {
    let item = NutritionMealItem(id: UUID(), foodId: UUID(), foodName: "Haferflocken", brand: "Kölln",
                                 quantity: 75, unit: "g", portionId: nil, weightG: nil, nutrients: [:], qualityProfile: nil)
    FuelEditorPage(title: Text("Search foods"), back: {}) {
        FuelOfflineFoods(foods: [item].compactMap(FuelOfflineFood.init), add: { _ in })
    }.directionPresented()
}
#endif
