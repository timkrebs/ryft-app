import SwiftUI

struct DirectionLiveFuelEditor: View {
    let diary: NutritionDiaryModel
    let api: APIClient
    let slot: FuelSlot
    let meal: NutritionMeal?
    var manual = false
    let scan: Bool
    let barcode: Bool
    let saved: () -> Void
    let close: () -> Void

    var body: some View {
        NavigationStack {
            NutritionMealEditor(model: diary, api: api, meal: meal, startsWithBarcode: barcode,
                                mealType: NutritionMealType(rawValue: slot.rawValue), startsWithScan: scan || barcode,
                                startsWithManual: manual,
                                onBack: close, finished: saved)
                .toolbar(.hidden, for: .navigationBar)
        }
        .environment(\.directionDiary, true)
        .interactiveDismissDisabled()
        .directionPresented()
    }
}

extension EnvironmentValues {
    @Entry var directionDiary = false
}

struct FuelEditorPage<Content: View>: View {
    let title: Text
    let back: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        VStack(spacing: 0) {
            title.directionText(.bodyLMedium).multilineTextAlignment(.center)
                .padding(.horizontal, 54).frame(maxWidth: .infinity, minHeight: 56)
                .overlay(alignment: .leading) {
                    DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud, action: back)
                        .accessibilityIdentifier("subpage.back")
                }
                .padding(.horizontal, 14)
            ScrollView {
                VStack(alignment: .leading, spacing: 12, content: content)
                    .padding(.horizontal, 14).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .directionEscape(back)
    }
}

/// A change of measurement never silently substitutes 100 g or one package.
enum FuelMeasure {
    static func convert(_ preview: NutritionServingPreview?, to measure: String, portion: NutritionFoodPortion?) -> Double? {
        guard let preview else { return nil }
        let count: Double?
        if let portion {
            if let grams = portion.weightG, grams > 0, let weight = preview.weightG {
                count = weight * portion.quantity / grams
            } else if let ml = portion.volumeMl, ml > 0, let volume = preview.volumeMl {
                count = volume * portion.quantity / ml
            } else { return nil }
        } else {
            count = measure == "g" ? preview.weightG : measure == "ml" ? preview.volumeMl : nil
        }
        guard let count, NutritionServingPreview.isValidQuantity(count) else { return nil }
        return count
    }

    static func isCode(_ code: String) -> Bool {
        [8, 12, 13, 14].contains(code.utf8.count) && code.utf8.allSatisfy { (48...57).contains($0) }
    }
}

struct FuelServingTotals: View {
    let values: [NutritionNutrient: Double]
    var showsServing = false
    var measure: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showsServing {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Text("For this amount").fixedSize()
                        Spacer()
                        if let measure { Text(verbatim: measure).fixedSize() }
                    }
                    VStack(alignment: .leading) {
                        Text("For this amount")
                        if let measure { Text(verbatim: measure) }
                    }
                }
                .directionText(.bodyMStrong).foregroundStyle(DirectionColor.scoreSecondary)
            }
            Text(amount(.energy)).directionText(.scoreM)
                .accessibilityValue(values[.energy] == nil ? Text("Unknown") : Text(""))
                .minimumScaleFactor(0.75)
            let layout = size >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top))
            layout {
                macro(.protein, tint: DirectionColor.volt)
                macro(.carbs, tint: DirectionColor.nightLit)
                macro(.fat, tint: DirectionColor.scoreYellow)
            }
        }
        .monospacedDigit().foregroundStyle(DirectionColor.pure)
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(DirectionColor.scoreSurface, in: RoundedRectangle(cornerRadius: 23))
    }

    private func macro(_ nutrient: NutritionNutrient, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            let title: LocalizedStringKey = nutrient == .protein ? "fuel_home_protein" : nutrient == .carbs ? "fuel_home_carbs" : "fuel_home_fat"
            Text(title, tableName: "Direction").directionText(.caption)
            Text(amount(nutrient)).directionText(.bodyMStrong).foregroundStyle(tint)
                .accessibilityValue(values[nutrient] == nil ? Text("Unknown") : Text(""))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func amount(_ key: NutritionNutrient) -> String {
        guard let value = values[key], value.isFinite else { return "—" }
        return NutritionDisplay.number(value, locale: locale) + " " + key.unit
    }
}

#if DEBUG
#Preview {
    FuelEditorPage(title: Text("fuel_product", tableName: "Direction"), back: {}) {
        FuelServingTotals(values: [.energy: 140, .protein: 9, .carbs: 12, .fat: 6])
    }.directionPresented()
}
#endif
