import SwiftUI

/// A private label entry has one reference basis. Never infer a density or zero-fill unknown nutrients.
struct FuelLabelEntry: Equatable {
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
        FuelLabelForm(entry: $entry, busy: busy, readOnly: model.isReadOnly,
                      failure: model.isReadOnly ? NutritionInputError.diaryReadOnly.localizedDescription : failure, close: close) {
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
            try model.requireMealWrite()
            guard model.online else { throw NutritionInputError.offline }
            let food = try await api.createNutritionFood(request)
            try model.needsCurrentAccount()
            model.addedFood(food)
            guard model.online else { throw NutritionInputError.offline }
            var item = NutritionDraftItem(name: food.name, inputMethod: "manual_entry",
                                          selection: .init(foodId: food.id, quantity: values.quantity, unit: entry.unit))
            item.previewEnergy(values.kcal * values.quantity / 100)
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
    var readOnly = false
    let failure: String?
    let close: () -> Void
    let save: () -> Void
    @Environment(\.locale) private var locale

    @State private var discardPrompt = false
    private enum Field { case name, brand, energy, amount }
    @FocusState private var focus: Field?
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var height

    // Keep the scroll view usable even with a large keyboard and accessibility text.
    private var inline: Bool { typeSize.isAccessibilitySize || height == .compact }

    private func leave() {
        guard !busy else { return }
        focus = nil
        if entry == FuelLabelEntry() { close() } else { discardPrompt = true }
    }

    var body: some View {
        FuelEditorPage(title: Text("fuel_diary_private", tableName: "Direction"), back: leave) {
            DirectionCard {
                VStack(spacing: 0) {
                    TextField("Food name", text: $entry.name, prompt: Text("Food name").foregroundColor(DirectionColor.muted))
                        .directionText(.bodyLMedium)
                        .focused($focus, equals: .name).submitLabel(.next).onSubmit { focus = .brand }
                        .frame(minHeight: 48).accessibilityIdentifier("fuel.label.name")
                    Divider()
                    TextField("Brand", text: $entry.brand, prompt: Text("Brand").foregroundColor(DirectionColor.muted))
                        .focused($focus, equals: .brand).submitLabel(.next).onSubmit { focus = .energy }
                        .frame(minHeight: 48)
                }.padding(.horizontal, DirectionSpacing.cardPadding)
            }
            DirectionCard {
                VStack(alignment: .leading, spacing: 12) {
                    Picker(selection: $entry.volume) {
                        Text(verbatim: "100 g").tag(false)
                        Text(verbatim: "100 ml").tag(true)
                    } label: { Text("fuel_diary_measure", tableName: "Direction") }
                    .pickerStyle(.segmented)
                    field(entry.volume ? "fuel_diary_volume" : "fuel_diary_calories", $entry.energy, "kcal", .energy)
                    field("fuel_diary_amount", $entry.amount, entry.unit, .amount)
                }.padding(DirectionSpacing.cardPadding)
            }
            if inline { confirmation }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !inline {
                confirmation.padding(.horizontal, 14).padding(.vertical, 8).background(DirectionColor.cloud)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if focus == .energy {
                    Button("Next") { focus = .amount }
                }
                Button("Done") { focus = nil }
            }
        }
        .disabled(busy)
        .directionRevealIssue(failure)
        .directionDiscardChanges($discardPrompt) { if !busy { close() } }
        .navigationBarBackButtonHidden()
    }

    private var confirmation: some View {
        VStack(spacing: 10) {
            if let values = entry.values(locale: locale) {
                let total = NutritionDisplay.number(values.kcal * values.quantity / 100, locale: locale)
                let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    Text(verbatim: NutritionDisplay.number(values.quantity, locale: locale) + " " + entry.unit)
                        .directionText(.bodyMStrong).foregroundStyle(DirectionColor.scoreSecondary)
                    if typeSize < .xxLarge { Spacer() }
                    Text(String(DirectionDetailFormat.text("energy_kcal", locale: locale, total)))
                        .directionText(.scoreS).monospacedDigit()
                }
                .fuelDarkCard()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("fuel.label.total")
            } else if !entry.energy.isEmpty && !entry.amount.isEmpty {
                Text("fuel_diary_invalid", tableName: "Direction").directionText(.bodyM)
            }
            if let failure { Text(String(failure)).directionText(.bodyM).directionIssueAnchor() }
            if busy { ProgressView().accessibilityLabel(Text("live_saving", tableName: "Direction")) }
            DirectionPrimaryButton("fuel_diary_save") {
                focus = nil
                save()
            }
            .disabled(readOnly || entry.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || entry.values(locale: locale) == nil)
            .accessibilityIdentifier("fuel.label.save")
        }
    }

    private func field(_ key: LocalizedStringKey, _ value: Binding<String>, _ unit: String, _ field: Field) -> some View {
        let stacked = typeSize >= .xxLarge
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
        return layout {
            Text(key, tableName: "Direction").directionText(.bodyMStrong).fixedSize(horizontal: false, vertical: true)
            if !stacked { Spacer(minLength: 0) }
            HStack {
                TextField("", text: value).keyboardType(.decimalPad)
                    .focused($focus, equals: field)
                    .multilineTextAlignment(.trailing)
                    .accessibilityLabel(Text(key, tableName: "Direction"))
                    .accessibilityValue(Text(verbatim: value.wrappedValue + " " + unit))
                    .accessibilityIdentifier(field == .energy ? "fuel.label.kcal" : "fuel.label.amount")
                Text(verbatim: unit).directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
            }
            .padding(.horizontal, 12).frame(maxWidth: stacked ? .infinity : 145, minHeight: 48)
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
