import Foundation
import SwiftUI

enum NutritionServingAddition {
    @MainActor static func submit(_ item: NutritionDraftItem, online: Bool, choice: NutritionMealType?,
                                  mealType: Binding<NutritionMealType>?,
                                  selected: (NutritionDraftItem) -> Bool, onAdded: () -> Void) -> String? {
        guard selected(item) else {
            return online ? String(localized: "Couldn't add this food. Try again.")
                : String(localized: "No connection. Check your internet and try again.")
        }
        if let choice { mealType?.wrappedValue = choice }
        onAdded()
        return nil
    }
}
