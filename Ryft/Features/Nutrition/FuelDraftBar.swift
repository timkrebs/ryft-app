import SwiftUI

/// Owned only by the open meal editor. Never persist search text or barcode input.
final class FuelSearchMemory {
    private(set) var query = ""
    var anchor: UUID?

    func update(_ value: String) {
        if query != value { anchor = nil }
        query = value
    }
}

struct FuelDraftBar: View {
    let items: [NutritionDraftItem]
    let review: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text("Foods in meal: \(items.count)").directionText(.captionStrong)
                    .accessibilityIdentifier("nutrition.selectionCount")
                if let total = NutritionDraftItem.estimatedTotal(items) {
                    Text(verbatim: "≈ \(NutritionDisplay.number(total.rounded(), locale: locale)) kcal")
                        .directionText(.bodyLMedium).monospacedDigit()
                        .accessibilityIdentifier("fuel.selection.energy")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .layoutPriority(1)
            DirectionPrimaryButton("fuel_review", action: review)
                .accessibilityIdentifier("nutrition.reviewMeal")
        }
        .foregroundStyle(DirectionColor.carbon)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(DirectionColor.pure)
        .overlay(alignment: .top) { Divider() }
    }
}

struct FuelProductLabel: View {
    let food: NutritionFoodMatch
    let selected: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        let detail = food.productDescription()
        let portion = food.describedSelection?.summary(locale: locale) ?? ""
        VStack(alignment: .leading, spacing: 3) {
            if selected {
                Label("In this meal", systemImage: "checkmark.circle.fill")
                    .directionText(.captionStrong)
            }
            Text(verbatim: food.name).directionText(.bodyMStrong)
            if !detail.isEmpty { Text(verbatim: detail).directionText(.captionMedium) }
            if !portion.isEmpty { Text(verbatim: portion).directionText(.captionStrong).monospacedDigit() }
        }
        .foregroundStyle(DirectionColor.carbon)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
extension FuelDraftBar {
    static var sample: some View {
        var shelf = FuelShelfView.sample
        let foods = Array(shelf.recent.prefix(2))
        shelf.selectedIDs = Set(foods.map(\.id))
        let items = foods.compactMap { $0.quickSelection?.draft(food: $0, inputMethod: "manual_search", language: "de") }
        return FuelEditorPage(title: Text("Search foods"), back: {}) { shelf }
            .safeAreaInset(edge: .bottom, spacing: 0) { FuelDraftBar(items: items, review: {}) }
    }
}

#Preview("Meal selection") { FuelDraftBar.sample.directionPresented() }
#Preview("Selected product") {
    if let food = FuelShelfView.sample.recent.first {
        FuelProductLabel(food: food, selected: true).padding().directionPresented()
    }
}
#endif
