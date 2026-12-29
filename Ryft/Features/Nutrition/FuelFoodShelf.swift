import SwiftUI

/// A bounded index of foods already seen by this diary. Never infer a favorite from a meal.
struct FuelFoodShelf {
    private(set) var known: [NutritionFoodMatch] = []

    mutating func record(_ food: NutritionFoodMatch) {
        let old = known.first { $0.id == food.id }
        var entry = food
        if entry.favorited == nil { entry.favorited = old?.favorited }
        known.removeAll { $0.id == food.id }
        guard entry.favorited == true || entry.type == "custom" else { return }
        known.insert(entry, at: 0)
        if known.count > 60 { known.removeLast() }
    }

    mutating func record(_ detail: NutritionFoodDetail, favorite: Bool? = nil) {
        record(NutritionFoodMatch(id: detail.id, name: detail.name, brand: detail.brand, type: detail.type,
                                  quality: detail.quality, subtitle: detail.subtitle, defaultPortion: detail.defaultPortion,
                                  lastUsedPortion: detail.lastUsedSelection, referencePortion: detail.referencePortion,
                                  favorited: favorite ?? detail.favorited))
    }

    static func recent(_ meals: [NutritionMeal]) -> [NutritionFoodMatch] {
        var seen = Set<UUID>()
        var foods: [NutritionFoodMatch] = []
        for meal in meals.sorted(by: { $0.consumedAt > $1.consumedAt }) {
            for item in meal.items {
                guard let id = item.foodId, seen.insert(id).inserted else { continue }
                let energy = item.nutrients[NutritionNutrient.energy.rawValue]
                let amount = NutritionCatalogSelection(portionId: item.portionId, quantity: item.quantity, unit: item.unit,
                                                       label: item.portionLabel, shortLabel: item.portionShortLabel,
                                                       gramWeight: item.weightG, volumeMl: item.volumeMl,
                                                       kcal: energy?.unit == "kcal" ? energy?.amount : nil)
                // Never reuse a previous item's ID or claim a source/quality the snapshot doesn't supply.
                foods.append(NutritionFoodMatch(id: id, name: item.foodName, brand: item.brand, type: "", quality: "",
                                                lastUsedPortion: amount.isSupported ? amount : nil))
                if foods.count == 12 { return foods }
            }
        }
        return foods
    }
}

struct FuelShelfView: View {
    enum Section: String, CaseIterable {
        case recent, favorites, own

        var title: LocalizedStringKey {
            switch self {
            case .recent: "Recent"
            case .favorites: "Favorites"
            case .own: "My foods"
            }
        }

        var empty: LocalizedStringKey {
            switch self {
            case .recent: "Foods from recently opened diary days appear here."
            case .favorites: "Favorites seen in this diary session appear here."
            case .own: "Private foods seen in this diary session appear here."
            }
        }
    }

    let recent: [NutritionFoodMatch]
    let known: [NutritionFoodMatch]
    let open: (NutritionFoodMatch) -> Void
    let add: (NutritionFoodMatch) -> Void

    @State private var section = Section.recent
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    private var rows: [NutritionFoodMatch] {
        switch section {
        case .recent: recent
        case .favorites: known.filter { $0.favorited == true }
        case .own: known.filter { $0.type == "custom" }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout(spacing: 4))
            layout {
                ForEach(Section.allCases, id: \.self) { tab in
                    Button { section = tab } label: {
                        Text(tab.title).directionText(.bodyMStrong)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(section == tab ? DirectionColor.volt : .clear, in: Capsule())
                    }
                    .accessibilityAddTraits(section == tab ? .isSelected : [])
                    .accessibilityIdentifier("fuel.shelf.\(tab.rawValue)")
                }
            }
            .padding(4).background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 26))
            if rows.isEmpty {
                Text(section.empty).directionText(.bodyM).padding(.horizontal, 10)
            } else {
                if section != .recent {
                    Text("From this session").directionText(.captionStrong).padding(.horizontal, 10)
                }
                DirectionCard {
                    VStack(spacing: 0) {
                        ForEach(rows) { food in
                            if food.id != rows.first?.id { Divider() }
                            row(food)
                        }
                    }.padding(.horizontal, DirectionSpacing.cardPadding)
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(DirectionColor.carbon)
    }

    private func row(_ food: NutritionFoodMatch) -> some View {
        let portion = food.describedSelection?.summary(locale: locale) ?? ""
        let summary = [food.productDescription(), portion].filter { !$0.isEmpty }.joined(separator: " · ")
        let fast = section == .recent && food.lastUsedPortion != nil
        return HStack(spacing: 8) {
            Button { open(food) } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: food.name).directionText(.bodyMStrong)
                    if !summary.isEmpty { Text(verbatim: summary).directionText(.captionMedium) }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .contentShape(Rectangle())
            }
            Button { fast ? add(food) : open(food) } label: {
                Image(systemName: fast ? "plus" : "chevron.right").font(.body.weight(.semibold))
                    .frame(width: 44, height: 44).background(DirectionColor.cloud, in: Circle())
            }
            .accessibilityLabel(fast ? Text("Add last amount") : Text("Check amount"))
            .accessibilityValue(Text(verbatim: [food.name, summary].joined(separator: " ")))
            .accessibilityIdentifier("fuel.shelf.add.\(food.id)")
        }.padding(.vertical, 8)
    }
}

struct FuelAmountChoices: View {
    let unit: String
    let quantity: Double?
    let choose: (Double) -> Void
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let values = unit == "ml" ? [100, 200, 250, 500] : [50, 100, 150, 250]
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 125 : 66), spacing: 6)], spacing: 6) {
            ForEach(values, id: \.self) { value in
                let selected = quantity == Double(value)
                Button { choose(Double(value)) } label: {
                    Text(verbatim: "\(value) \(unit)").directionText(.captionStrong).monospacedDigit()
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(DirectionColor.carbon)
                        .background(selected ? DirectionColor.volt : DirectionColor.cloud, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("fuel.amount.\(value)")
            }
        }
    }
}

#if DEBUG
extension FuelShelfView {
    static var sample: Self {
        let foods = [("Skyr Natur", "Milbona", 250, 158), ("Haferflocken", "Kölln", 80, 296), ("Banane", "", 120, 107)]
        return Self(recent: foods.map { name, brand, grams, kcal in
            NutritionFoodMatch(id: UUID(), name: name, brand: brand, type: "branded", quality: "verified",
                               lastUsedPortion: .init(quantity: Double(grams), unit: "g", kcal: Double(kcal)))
        }, known: [], open: { _ in }, add: { _ in })
    }
}

#Preview("Food shortcuts") {
    FuelEditorPage(title: Text("Search foods"), back: {}) { FuelShelfView.sample }.directionPresented()
}

#Preview("Metric portions") {
    VStack {
        FuelServingTotals(values: [.energy: 150])
        FuelAmountChoices(unit: "ml", quantity: 250, choose: { _ in })
    }.padding().directionPresented()
}
#endif
