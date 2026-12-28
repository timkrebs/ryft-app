import SwiftUI

/// A private label entry has one reference basis. Never infer a density or zero-fill unknown nutrients.
struct FuelLabelEntry {
    var name = ""
    var brand = ""
    var volume = false
    var energy = ""
    var amount = "100"

    var unit: String { volume ? "ml" : "g" }

    func values(locale: Locale) -> (kcal: Double, quantity: Double)? {
        guard let kcal = try? NutritionNumbers.parse(energy, in: 0...100_000, locale: locale),
              let quantity = try? NutritionServingPreview.parseQuantity(amount, locale: locale) else { return nil }
        return (kcal, quantity)
    }

    func request(id: UUID, locale: Locale) -> NutritionCustomFood? {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty, let values = values(locale: locale) else { return nil }
        let energy = NutritionNutrient.energy
        let nutrient = NutritionNutrientWrite(code: energy.rawValue, amount: values.kcal, unit: energy.unit,
                                              referenceAmount: 100, referenceUnit: unit)
        return NutritionCustomFood(clientRequestId: id, name: title, brand: brand.trimmingCharacters(in: .whitespacesAndNewlines),
                                   nutrients: [nutrient], qualityProfile: nil)
    }
}

struct FuelManualFood: View {
    let model: NutritionDiaryModel
    let api: APIClient
    let close: () -> Void
    let selected: (NutritionDraftItem) -> Void
    @Environment(\.locale) private var locale
    @State private var entry = FuelLabelEntry()
    @State private var requestID = UUID()
    @State private var busy = false
    @State private var failure: String?

    var body: some View {
        FuelLabelForm(entry: $entry, busy: busy, failure: failure, close: close) {
            Task { await save() }
        }
    }

    private func save() async {
        guard !busy, let request = entry.request(id: requestID, locale: locale),
              let values = entry.values(locale: locale) else { return }
        busy = true
        failure = nil
        defer { busy = false }
        do {
            try model.needsCurrentAccount()
            guard model.online else { throw NutritionInputError.offline }
            let food = try await api.createNutritionFood(request)
            try model.needsCurrentAccount()
            model.addedFood(food)
            guard model.online else { throw NutritionInputError.offline }
            var item = NutritionDraftItem(name: food.name, inputMethod: "manual_entry",
                                          selection: .init(foodId: food.id, quantity: values.quantity, unit: entry.unit))
            item.logContext = NutritionLogContext(.privateFood)
            selected(item)
        } catch {
            if (error as? APIError)?.status == 409 { requestID = UUID() }
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }
}

struct FuelLabelForm: View {
    @Binding var entry: FuelLabelEntry
    let busy: Bool
    let failure: String?
    let close: () -> Void
    let save: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        FuelEditorPage(title: Text("fuel_diary_private", tableName: "Direction"), back: { if !busy { close() } }) {
            DirectionCard {
                VStack(spacing: 8) {
                    TextField("Food name", text: $entry.name, prompt: Text("Food name").foregroundColor(DirectionColor.muted))
                        .frame(minHeight: 44).accessibilityIdentifier("fuel.label.name")
                    Divider()
                    TextField("Brand", text: $entry.brand, prompt: Text("Brand").foregroundColor(DirectionColor.muted))
                        .frame(minHeight: 44)
                }.padding(.horizontal, DirectionSpacing.cardPadding)
            }
            DirectionCard {
                VStack(alignment: .leading, spacing: 12) {
                    Picker(selection: $entry.volume) {
                        Text(verbatim: "100 g").tag(false)
                        Text(verbatim: "100 ml").tag(true)
                    } label: { Text("fuel_diary_measure", tableName: "Direction") }
                    .pickerStyle(.segmented)
                    field(entry.volume ? "fuel_diary_volume" : "fuel_diary_calories", $entry.energy, "kcal")
                    field("fuel_diary_amount", $entry.amount, entry.unit)
                }.padding(DirectionSpacing.cardPadding)
            }
            if let values = entry.values(locale: locale) {
                let total = NutritionDisplay.number(values.kcal * values.quantity / 100, locale: locale)
                Text(String(DirectionDetailFormat.text("energy_kcal", locale: locale, total)))
                    .directionText(.scoreS).monospacedDigit().fuelDarkCard()
            } else if !entry.energy.isEmpty && !entry.amount.isEmpty {
                Text("fuel_diary_invalid", tableName: "Direction").directionText(.bodyM)
            }
            if let failure { Text(String(failure)).directionText(.bodyM) }
            if busy { ProgressView() }
            DirectionPrimaryButton("fuel_diary_save", action: save)
                .disabled(entry.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || entry.values(locale: locale) == nil)
                .accessibilityIdentifier("fuel.label.save")
        }
        .disabled(busy)
        .navigationBarBackButtonHidden()
    }

    private func field(_ key: LocalizedStringKey, _ value: Binding<String>, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(key, tableName: "Direction").directionText(.bodyMStrong)
            HStack {
                TextField("", text: value).keyboardType(.decimalPad)
                    .accessibilityLabel(Text(key, tableName: "Direction"))
                    .accessibilityValue(Text(verbatim: value.wrappedValue + " " + unit))
                Text(verbatim: unit).directionText(.captionStrong)
            }
            .padding(.horizontal, 12).frame(minHeight: 48)
            .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: DirectionRadius.banner))
        }
    }
}

#if DEBUG
#Preview("Label entry") {
    FuelLabelForm(entry: .constant(.init(name: "Skyr", energy: "63", amount: "150")),
                  busy: false, failure: nil, close: {}, save: {}).directionPresented()
}
#endif
