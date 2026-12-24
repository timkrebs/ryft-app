#if DEBUG
import Foundation

extension PantryDraft {
    /// IDs follow Rezepte.csv. Ingredients retain their own identities across translations and weeks.
    private static let dishes: [(minutes: Int, ingredients: [Int])] = [
        (10, [0, 1, 2, 3]),
        (5, [4, 5, 6, 7]),
        (5, [3, 2]),
        (25, [8, 9, 10, 6, 7]),
        (15, [11, 12, 10, 6]),
        (15, [13, 6, 14, 15]),
        (5, [0, 1, 3, 2]),
        (5, [4, 16, 10, 6]),
        (10, [12, 17, 6, 10]),
        (5, [18, 3, 2]),
        (25, [13, 19, 6, 14]),
        (5, [20, 2]),
        (5, [21, 2, 3]),
        (10, [22, 12, 10, 6]),
        (10, [4, 23, 6, 15])
    ]

    static func name(_ recipe: Int) -> String { name(recipe, locale: .current) }

    static func name(_ recipe: Int, locale: Locale) -> String {
        guard dishes.indices.contains(recipe) else { return "" }
        return DirectionDetailFormat.text("pantry_data_recipe_\(recipe)", locale: locale)
    }

    static func minutes(_ recipe: Int) -> Int {
        dishes.indices.contains(recipe) ? dishes[recipe].minutes : 0
    }

    static func ingredients(_ recipe: Int) -> [Int] {
        dishes.indices.contains(recipe) ? dishes[recipe].ingredients : []
    }

    static func ingredient(_ id: Int) -> String { ingredient(id, locale: .current) }

    static func ingredient(_ id: Int, locale: Locale) -> String {
        guard (0 ..< 24).contains(id) else { return "" }
        return DirectionDetailFormat.text("pantry_data_ingredient_\(id)", locale: locale)
    }

    static func instructions(_ recipe: Int) -> String { instructions(recipe, locale: .current) }

    static func instructions(_ recipe: Int, locale: Locale) -> String {
        guard dishes.indices.contains(recipe) else { return "" }
        return DirectionDetailFormat.text("pantry_data_method_\(recipe)", locale: locale)
    }
}
#endif
