import SwiftUI

/// View inputs only. The future API adapter supplies an identity scoped to the current
/// account, grant, catalog revision and locale. No credentials or response schema here.
struct FuelListSource {
    typealias Section = FuelShelfView.Section
    struct Page {
        let foods: [NutritionFoodMatch]
        let next: String?
    }

    let identity: UUID
    let fetch: @MainActor (Section, String?) async throws -> Page?
}

struct FuelListPages {
    struct Key: Equatable {
        let identity: UUID?
        let section: FuelShelfView.Section
    }

    enum Phase { case fallback, loading, loaded, failed }

    private(set) var key: Key?
    private(set) var phase: Phase = .fallback
    private(set) var rows: [NutritionFoodMatch] = []
    private(set) var next: String?
    private var seen: Set<String> = []
    private var request: UUID?

    mutating func begin(_ key: Key, reset: Bool) -> UUID {
        if self.key != key || reset {
            self = Self()
            self.key = key
        }
        let id = UUID()
        request = id
        phase = .loading
        return id
    }

    mutating func receive(_ page: FuelListSource.Page?, request id: UUID) {
        guard id == request, let key else { return }
        request = nil
        guard let page else {
            self = Self()
            self.key = key
            return
        }
        var ids = Set(rows.map(\.id))
        for food in page.foods {
            guard ids.insert(food.id).inserted else { continue }
            if key.section == .own && food.type != "custom" { continue }
            if key.section == .favorites && food.favorited != true { continue }
            rows.append(food)
        }
        if let cursor = page.next, !cursor.isEmpty, seen.insert(cursor).inserted {
            next = cursor
        } else {
            next = nil
        }
        phase = .loaded
    }

    mutating func fail(_ id: UUID) {
        guard id == request else { return }
        request = nil
        phase = .failed
    }
}

#if DEBUG
extension FuelListSource {
    static func sample() -> Self {
        let foods = FuelShelfView.sample.recent
        return Self(identity: UUID()) { section, cursor in
            guard section == .recent else { return Page(foods: [], next: nil) }
            return cursor == nil ? Page(foods: Array(foods.prefix(2)), next: "more")
                : Page(foods: Array(foods.suffix(1)), next: nil)
        }
    }
}

#Preview("Paged food lists") {
    FuelEditorPage(title: Text("Search foods"), back: {}) {
        FuelShelfView(recent: [], known: [], open: { _ in }, add: { _ in }, source: .sample())
    }.directionPresented()
}
#endif
