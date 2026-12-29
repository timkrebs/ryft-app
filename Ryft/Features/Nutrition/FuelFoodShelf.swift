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

    var source: FuelListSource?
    @State private var pages = FuelListPages()
    @State private var request: UUID?
    @State private var section = Section.recent
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    private var key: FuelListPages.Key { .init(identity: source?.identity, section: section) }

    private var fallback: Bool { source == nil || (pages.key == key && pages.phase == .fallback) }

    private var rows: [NutritionFoodMatch] {
        if !fallback { return pages.key == key ? pages.rows : [] }
        return switch section {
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
                if fallback {
                    Text(section.empty).directionText(.bodyM).padding(.horizontal, 10)
                } else if pages.key == key && pages.phase == .loaded && pages.next == nil {
                    Text("No foods yet.").directionText(.bodyM).padding(.horizontal, 10)
                }
            } else {
                if fallback && section != .recent {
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
            if !fallback { footer }
        }
        .buttonStyle(.plain)
        .foregroundStyle(DirectionColor.carbon)
        .task(id: key) { await load(reset: true) }
        .task(id: request) {
            guard request != nil, pages.key == key, pages.phase != .loading, pages.phase != .fallback,
                  pages.phase == .failed || pages.next != nil else { return }
            await load(reset: false)
        }
    }

    @ViewBuilder private var footer: some View {
        if pages.key != key || pages.phase == .loading {
            ProgressView { Text("Loading foods") }.frame(maxWidth: .infinity, minHeight: 44)
        } else if pages.phase == .failed {
            Text("Couldn’t load the list.").directionText(.bodyM)
            Button { request = UUID() } label: { Text("Try again").directionText(.bodyMStrong).frame(minHeight: 44) }
                .accessibilityIdentifier("fuel.shelf.retry")
        } else if let cursor = pages.next {
            Button { request = UUID() } label: { Text("Load more foods").directionText(.bodyMStrong).frame(minHeight: 44) }
                .id(cursor)
                .onScrollVisibilityChange { visible in
                    if visible && pages.phase == .loaded && pages.next == cursor { request = UUID() }
                }
        }
    }

    private func load(reset: Bool) async {
        guard let source else { pages = FuelListPages(); return }
        let selection = key
        let token = pages.begin(selection, reset: reset)
        do {
            let page = try await source.fetch(selection.section, pages.next)
            guard !Task.isCancelled else { return }
            pages.receive(page, request: token)
        } catch {
            if !Task.isCancelled { pages.fail(token) }
        }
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
