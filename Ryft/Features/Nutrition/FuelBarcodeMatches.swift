import SwiftUI

struct FuelBarcodeChoice {
    let result: NutritionBarcodeResult
    let selected: Set<UUID>

    var single: NutritionFoodMatch? {
        guard !result.truncated, !result.conflicted, result.matches.count == 1,
              let food = result.matches.first, !selected.contains(food.id) else { return nil }
        return food
    }

    var needsChoice: Bool { result.conflicted || result.truncated || result.matches.count > 1 }
}

struct FuelCachedBarcode: View {
    let match: NutritionFoodMatch

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 10) {
                Label("Available offline", systemImage: "icloud.slash").directionText(.labelStrong)
                Text(verbatim: match.name).directionText(.cardTitle)
                if !match.brand.isEmpty { Text(verbatim: match.brand).directionText(.bodyM) }
            }
            .foregroundStyle(DirectionColor.carbon)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DirectionSpacing.cardPadding)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("fuel.barcode.cached")
    }
}

struct FuelBarcodeMatches: View {
    let choice: FuelBarcodeChoice
    let open: (NutritionFoodMatch) -> Void
    let search: () -> Void
    let rescan: () -> Void
    var canAdd = true

    var body: some View {
        DirectionCard {
            VStack(alignment: .leading, spacing: 10) {
                if choice.result.matches.isEmpty {
                    Text("No product found for this barcode").directionText(.cardTitle)
                        .accessibilityIdentifier("fuel.barcode.noMatch")
                    Text("Check the digits or search by product name or brand.").directionText(.bodyM)
                } else {
                    if choice.needsChoice {
                        Text("Choose your product").directionText(.cardTitle)
                        if choice.result.truncated {
                            Text("Showing up to 20 matches. Check the brand and name before selecting.").directionText(.bodyM)
                        } else {
                            Text("Several foods share this barcode. Check the brand and name before selecting.").directionText(.bodyM)
                        }
                    }
                    ForEach(choice.result.matches) { food in
                        if choice.needsChoice { Divider() }
                        Button { open(food) } label: { row(food) }
                            .accessibilityIdentifier("nutrition.food.\(food.id.uuidString.lowercased())")
                            .disabled(!canAdd)
                    }
                }
                Divider()
                ViewThatFits(in: .horizontal) {
                    HStack { actions }.fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading) { actions }
                }
            }.padding(DirectionSpacing.cardPadding)
        }
        .buttonStyle(DirectionPressStyle())
        .foregroundStyle(DirectionColor.carbon)
    }

    @ViewBuilder private var actions: some View {
        Button(action: search) { Text("Search by name").directionText(.bodyMStrong).frame(minHeight: 44) }
            .accessibilityIdentifier("fuel.barcode.name")
        Button(action: rescan) { Label("Scan again", systemImage: "viewfinder").directionText(.bodyMStrong).frame(minHeight: 44) }
            .accessibilityIdentifier("fuel.barcode.rescan")
    }

    private func row(_ food: NutritionFoodMatch) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                if food.type == "custom" {
                    Label("Your own food", systemImage: "lock").directionText(.captionStrong)
                }
                Text(verbatim: food.name).directionText(.bodyMStrong)
                if !food.productDescription().isEmpty {
                    Text(verbatim: food.productDescription()).directionText(.bodyM)
                }
                if choice.selected.contains(food.id) {
                    Label("Already in this meal", systemImage: "checkmark.circle.fill").directionText(.captionStrong)
                    Text("Check the amount before adding another serving.").directionText(.captionMedium)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            DirectionIconView(.right, size: 16).accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading).frame(minHeight: 44).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
extension FuelBarcodeMatches {
    static func sample(truncated: Bool = false) -> Self {
        let own = NutritionFoodMatch(id: UUID(), name: "Haferdrink", brand: "Meine Marke", type: "custom", quality: "user_reported")
        let other = NutritionFoodMatch(id: UUID(), name: "Haferdrink", brand: "Natur", type: "branded", quality: "source_reported",
                                       subtitle: "Ungesüßt")
        let result = NutritionBarcodeResult(gtin: "04000000001010", matches: [own, other], conflicted: true, truncated: truncated)
        return Self(choice: .init(result: result, selected: [own.id]), open: { _ in }, search: {}, rescan: {})
    }
}

#Preview("Cached barcode") {
    FuelCachedBarcode(match: .init(id: UUID(), name: "Haferdrink", brand: "Natur", type: "branded", quality: "source_reported"))
        .directionPresented()
}

#Preview("Barcode without a match") {
    let empty = NutritionBarcodeResult(gtin: "00012345678905", matches: [], conflicted: false, truncated: false)
    FuelEditorPage(title: Text("Barcode"), back: {}) {
        FuelBarcodeMatches(choice: .init(result: empty, selected: []), open: { _ in }, search: {}, rescan: {}, canAdd: false)
    }.directionPresented()
}

#Preview("Barcode choices") {
    FuelEditorPage(title: Text("Barcode"), back: {}) { FuelBarcodeMatches.sample() }.directionPresented()
}
#endif
