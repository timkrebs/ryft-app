import SwiftUI

@MainActor
struct NutritionPhotoSearchSource {
    let lookup: (NutritionFoodSearch) async throws -> NutritionFoodSearchPage
    var diary: NutritionDiaryModel?
    var api: APIClient?
    var isOnline: () -> Bool = { true }

    init(diary: NutritionDiaryModel, api: APIClient) {
        lookup = { try await diary.searchFoods($0) }
        isOnline = { diary.online }
        self.diary = diary
        self.api = api
    }

    init(lookup: @escaping (NutritionFoodSearch) async throws -> NutritionFoodSearchPage) {
        self.lookup = lookup
    }
}

struct NutritionPhotoFoodSearch: View {
    private struct Search: Hashable {
        let query: String
        let language: String
        let market: String?
        let online: Bool
        let retry: Int
    }

    let source: NutritionPhotoSearchSource
    let selected: (NutritionFoodMatch, NutritionMealSelection?) -> Void

    @Environment(\.locale) private var locale
    @State private var query = ""
    @State private var matches: [NutritionFoodMatch] = []
    @State private var result: Search?
    @State private var error: String?
    @State private var details: String?
    @State private var retry = 0
    @State private var createsFood = false
    @FocusState private var focused: Bool

    var body: some View {
        let catalog = NutritionCatalogLocale(locale: locale)
        let search = Search(query: query.trimmingCharacters(in: .whitespacesAndNewlines),
                            language: catalog.language, market: catalog.market, online: source.isOnline(), retry: retry)
        SubpageScaffold(Text("Search")) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                SearchField(text: $query, prompt: Text("Search foods"), identifier: "nutrition.photoFoodQuery", focus: $focused)
                    .onSubmit { focused = false }
                results(for: search)
                if search.online && source.api != nil {
                    GroupedCard {
                        GroupedRow.push(Text("Create private food"), icon: "plus") {
                            focused = false
                            createsFood = true
                        }
                    }
                }
            }
        }
        .task(id: search) { await lookup(search) }
        .navigationDestination(isPresented: $createsFood) {
            if let diary = source.diary, let api = source.api {
                NutritionCustomFoodView(model: diary, api: api, selected: create)
            }
        }
    }

    @ViewBuilder private func results(for search: Search) -> some View {
        if !search.online {
            GroupFooter(Text("Connect to the internet to search the food catalog."))
        } else if search.query.unicodeScalars.count > 100 {
            GroupFooter(Text("Use up to \(100) characters to search."))
        } else if search.query.unicodeScalars.count >= 2 {
            if result != search {
                PlaceholderRow(height: Theme.Metrics.listRowHeight) {
                    Text("Searching foods").font(.ryft(.callout)).foregroundStyle(Theme.textSecondary)
                }
            } else if let error {
                InlineMessage(message: error, systemImage: "exclamationmark.circle", details: details, retry: { retry += 1 })
            } else if matches.isEmpty {
                GroupFooter(Text("No matches"))
            } else {
                GroupedCard {
                    ForEach(matches) { food in
                        let parts = [food.subtitle ?? food.brand, food.describedSelection?.summary(locale: locale) ?? ""]
                            .filter { !$0.isEmpty }
                        GroupedRow.action(Text(verbatim: food.name),
                                          detail: parts.isEmpty ? nil : Text(verbatim: parts.joined(separator: " · "))) {
                            focused = false
                            selected(food, nil)
                        }
                        .detailParts(parts)
                    }
                }
            }
        }
    }

    private func lookup(_ search: Search) async {
        guard search.online, (2...100).contains(search.query.unicodeScalars.count), result != search else { return }
        do {
            try await Task.sleep(for: .milliseconds(300))
            let page = try await source.lookup(.init(query: search.query, language: search.language,
                                                     market: search.market, limit: 20))
            try Task.checkCancellation()
            matches = page.foods
            error = nil
            details = nil
            result = search
        } catch {
            guard !Task.isCancelled, !error.isCancellation else { return }
            self.error = error.localizedDescription
            details = error.diagnosticDetails
            result = search
        }
    }

    private func create(_ item: NutritionDraftItem) {
        guard let id = item.selection.foodId else { return }
        let food = NutritionFoodMatch(id: id, name: item.name, brand: "", type: "private", quality: "private")
        selected(food, item.selection)
    }
}
