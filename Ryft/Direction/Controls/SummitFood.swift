#if DEBUG
import Foundation
import Observation

/// An example plate scoped to one Plus preview. There is deliberately no account, camera or diary client.
@Observable final class SummitFood {
    enum Window: String, CaseIterable {
        case before, after, eve
    }

    enum Meal: String, CaseIterable {
        case breakfast, lunch, dinner, snack
    }

    struct Totals: Equatable {
        var kcal = 0
        var protein = 0
        var carbs = 0
        var fat = 0
    }

    enum Item: String, CaseIterable {
        case salmon, rice, broccoli

        var portion: Int {
            switch self {
            case .salmon: 150
            case .rice: 160
            case .broccoli: 100
            }
        }

        func estimate(_ grams: Int) -> Totals {
            // Round each ingredient first, matching the example's portion controls.
            func scale(_ amount: Int) -> Int { Int((Double(amount * grams) / Double(portion)).rounded()) }
            switch self {
            case .salmon: return Totals(kcal: scale(300), protein: scale(32), carbs: 0, fat: scale(19))
            case .rice: return Totals(kcal: scale(208), protein: scale(4), carbs: scale(45), fat: scale(1))
            case .broccoli: return Totals(kcal: scale(34), protein: scale(3), carbs: scale(7), fat: 0)
            }
        }
    }

    struct Plate: Equatable {
        var grams = Dictionary(uniqueKeysWithValues: Item.allCases.map { ($0, $0.portion) })
        var meal = Meal.lunch
        var time: Date

        var totals: Totals {
            grams.reduce(into: Totals()) { total, part in
                let estimate = part.key.estimate(part.value)
                total.kcal += estimate.kcal
                total.protein += estimate.protein
                total.carbs += estimate.carbs
                total.fat += estimate.fat
            }
        }

        var valid: Bool { !grams.isEmpty && grams.values.allSatisfy { (1...800).contains($0) } }
    }

    var window = Window.after
    var plant = false
    var ideaKey: String { "summit_food_\(window.rawValue)_" + (plant ? "plant" : "regular") }
    private(set) var scan: UUID?
    private(set) var saved: Plate?
    private(set) var draft: Plate?
    private var original: Plate?

    var calories: Int? { saved?.totals.kcal }
    var savedContext: String? {
        guard let estimate = saved?.totals else { return nil }
        return summit("summit_food_context", estimate.kcal, estimate.protein, estimate.carbs)
    }

    var dirty: Bool { draft != nil && draft != original }
    var canSave: Bool { draft?.valid == true && scan == nil }

    func beginScan() -> UUID? {
        guard scan == nil, !dirty else { return nil }
        let id = UUID()
        scan = id
        return id
    }

    func cancel(_ id: UUID) {
        if scan == id { scan = nil }
    }

    func finish(_ id: UUID, at date: Date = .now) -> Bool {
        guard scan == id else { return false }
        scan = nil
        draft = Plate(time: date)
        original = draft
        return true
    }

    func edit() {
        guard !dirty, scan == nil else { return }
        draft = saved
        original = saved
    }

    func setMeal(_ meal: Meal) { draft?.meal = meal }
    func setTime(_ time: Date) { draft?.time = time }

    func adjust(_ item: Item, by delta: Int) {
        guard let grams = draft?.grams[item], delta == 10 || delta == -10 else { return }
        let next = min(800, grams + delta)
        if next <= 0 { remove(item) } else { draft?.grams[item] = next }
    }

    func remove(_ item: Item) { draft?.grams[item] = nil }

    func add(_ item: Item) {
        guard draft?.grams[item] == nil else { return }
        draft?.grams[item] = item.portion
    }

    @discardableResult
    func save() -> Bool {
        guard canSave, let draft else { return false }
        saved = draft
        discard()
        return true
    }

    func discard() {
        scan = nil
        original = nil
        draft = nil
    }
}
#endif
