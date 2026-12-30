import SwiftUI

struct NutritionFoodDetailView: View {
    let model: NutritionDiaryModel
    let food: NutritionFoodMatch
    let inputMethod: String
    /// Where Add to meal counts as added, for `nutrition_food_logged` (the item's local `logContext`).
    var entryPoint: AnalyticsNutritionEntryPoint?
    var startingSelection: NutritionMealSelection?
    var mealType: Binding<NutritionMealType>?
    var mealTypeDisabled = false
    let onBack: () -> Void
    let onAdded: () -> Void
    let selected: (NutritionDraftItem) -> Bool

    @Environment(\.directionDiary) private var direction
    @State private var chosenMealType: NutritionMealType?
    @State private var addFailure: String?
    @State private var submitted = false
    @State private var detail: NutritionFoodDetail?
    @State private var loading = false
    @State private var failure: String?
    @State private var servingAmount = NutritionServingPreview.Amount()
    @State private var confirmsReport = false
    @State private var reporting = false
    @State private var reported = false
    @State private var favorite: Bool?
    @State private var updatingFavorite = false
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    private var language: String { NutritionCatalogLocale(locale: locale).language }
    private var displayName: String { detail?.displayName(language: language, fallback: food.name) ?? food.name }

    nonisolated static func mealChoice(_ mealType: Binding<NutritionMealType>?,
                                       startingSelection: NutritionMealSelection?) -> Binding<NutritionMealType>? {
        startingSelection == nil ? mealType : nil
    }

    private var mealChoice: Binding<NutritionMealType>? { Self.mealChoice(mealType, startingSelection: startingSelection) }

    @FocusState private var editingQuantity: Bool
    @State private var showNutrients = false

    #if DEBUG
    var sample: NutritionFoodDetail?
    #endif

    var body: some View {
        FuelEditorPage(title: Text(inputMethod == "barcode" ? "fuel_product" : "fuel_portion", tableName: "Direction"), back: onBack) {
            header
            if loading { ProgressView().frame(maxWidth: .infinity) }
            if let failure {
                Text(verbatim: failure).directionText(.bodyM).directionIssueAnchor()
                if detail == nil {
                    Button("Try again") { Task { await load() } }
                        .directionText(.bodyMStrong).frame(minHeight: 44).disabled(loading)
                }
            }
            if let detail {
                let portion = chosenPortion(detail)
                let preview = servingPreview(detail, portion: portion)
                FuelServingTotals(values: preview?.amounts ?? [:], showsServing: true,
                                  measure: displayedMeasure(preview, portion: portion))
                if inputMethod == "barcode" {
                    Text("fuel_check_pack", tableName: "Direction").directionText(.captionMedium)
                }
                amounts(detail, portion: portion)
                if preview == nil {
                    Text("Enter a quantity with an available measure.").directionText(.bodyM)
                }
                if model.isReadOnly, typeSize.isAccessibilitySize {
                    readOnlyNotice
                } else if let choice = Binding($chosenMealType), !model.isReadOnly {
                    mealRow(choice).disabled(mealTypeDisabled)
                }
                if let addFailure {
                    Text(verbatim: addFailure).directionText(.bodyM).directionIssueAnchor()
                }
                catalog(detail)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let detail { confirmation(detail) }
        }
        .onAppear {
            if chosenMealType == nil { chosenMealType = mealChoice?.wrappedValue }
        }
        .task {
            #if DEBUG
            if let sample {
                apply(sample)
                return
            }
            #endif
            await load()
        }
        .confirmationDialog("Report a catalog issue?", isPresented: $confirmsReport, titleVisibility: .visible) {
            Button("Send report") { Task { await reportIssue() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The report includes only the catalog item's identifier with your account. Your meal and search stay private.")
        }
        .directionPresented()
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: displayName).directionText(.titleLarge)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                let subtitle = food.productDescription(detail: detail)
                if !subtitle.isEmpty {
                    Text(verbatim: subtitle).directionText(.bodyM).foregroundStyle(DirectionColor.muted)
                }
            }
            Spacer(minLength: 0)
            if let favorite {
                Button { Task { await changeFavorite(!favorite) } } label: {
                    DirectionIconView(.star, size: 21)
                        .frame(width: 44, height: 44)
                        .background(favorite ? DirectionColor.volt : DirectionColor.pure, in: Circle())
                }
                .buttonStyle(DirectionPressStyle())
                .disabled(updatingFavorite || (!favorite && model.isReadOnly))
                .accessibilityLabel(favorite ? Text("Remove from favorites") : Text("Add to favorites"))
                .accessibilityAddTraits(favorite ? .isSelected : [])
                .accessibilityIdentifier("nutrition.food.favorite")
            }
        }
    }

    private func displayedMeasure(_ preview: NutritionServingPreview?, portion: NutritionFoodPortion?) -> String? {
        guard let preview else { return nil }
        if portion?.volumeMl != nil || servingAmount.measure == "ml", let volume = preview.volumeMl {
            return NutritionDisplay.number(volume, locale: locale) + " mL"
        }
        return preview.weightG.map { NutritionDisplay.number($0, locale: locale) + " g" }
    }

    private var readOnlyNotice: some View {
        Text("fuel_read_only_meals", tableName: "Direction")
            .directionText(.bodyM).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("direction.food.readOnly")
    }

    private func confirmation(_ food: NutritionFoodDetail) -> some View {
        let portion = chosenPortion(food)
        let preview = servingPreview(food, portion: portion)
        return VStack(spacing: 8) {
            if model.isReadOnly {
                if !typeSize.isAccessibilitySize { readOnlyNotice }
            } else {
                DirectionPrimaryButton(startingSelection == nil ? "fuel_add_food" : "fuel_apply_food") {
                    guard let preview, !model.isReadOnly, model.hasCurrentAccount else { return }
                    editingQuantity = false
                    add(food, portion: portion, preview: preview)
                }
                .disabled(preview == nil || !model.online || submitted)
                .accessibilityIdentifier("direction.food.confirm")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(DirectionColor.cloud)
    }

    private func mealRow(_ choice: Binding<NutritionMealType>) -> some View {
        let selected = FuelSlot(rawValue: choice.wrappedValue.rawValue) ?? .other
        return DirectionCard {
            Menu {
                Picker("Meal type", selection: choice) {
                    ForEach(NutritionMealType.allCases) { entry in
                        Text((FuelSlot(rawValue: entry.rawValue) ?? .other).title, tableName: "Direction").tag(entry)
                    }
                }
            } label: {
                let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                layout {
                    Text("Meal type").directionText(.cardTitle)
                    HStack {
                        if typeSize < .xxLarge { Spacer() }
                        Text(selected.title, tableName: "Direction").directionText(.bodyMMedium)
                        DirectionIconView(.down, size: 16).accessibilityHidden(true)
                    }
                }
                .foregroundStyle(DirectionColor.carbon)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(DirectionSpacing.cardPadding).contentShape(Rectangle())
            }
            .accessibilityLabel(Text("Meal type"))
            .accessibilityValue(Text(selected.title, tableName: "Direction"))
            .accessibilityIdentifier("nutrition.mealType")
        }
    }

    @ViewBuilder private func catalog(_ foodDetail: NutritionFoodDetail) -> some View {
        Text("Estimated from the food catalog.").directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
        if !foodDetail.nutrients.isEmpty {
            DirectionCard {
                DisclosureGroup(isExpanded: $showNutrients) {
                    ForEach(Array(foodDetail.nutrients.enumerated()), id: \.offset) { _, value in
                        Divider()
                        let name = NutritionNutrient(catalogCode: value.code)?.title ?? value.code.replacingOccurrences(of: "_", with: " ").capitalized
                        let number = NutritionDisplay.number(value.amount, locale: locale)
                        let reference = NutritionDisplay.number(value.referenceAmount, locale: locale)
                        catalogRow(name, "\(number) \(value.unit) / \(reference) \(value.referenceUnit)")
                    }
                } label: {
                    Text("Catalog nutrients").directionText(.cardTitle).frame(minHeight: 44)
                }
                .tint(DirectionColor.carbon).padding(.horizontal, DirectionSpacing.cardPadding).padding(.vertical, 5)
                .accessibilityIdentifier("fuel.catalog.nutrients")
            }
        }
        if !foodDetail.sources.isEmpty {
            DirectionCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Food data sources").directionText(.cardTitle)
                    ForEach(foodDetail.sources) { source in
                        Divider()
                        catalogRow(source.provider, source.licenseIdentifier)
                        if let attribution = source.attribution {
                            Text(verbatim: attribution).directionText(.caption).foregroundStyle(DirectionColor.muted)
                        }
                    }
                }.padding(DirectionSpacing.cardPadding)
            }
        }
        if food.catalogIssueReport != nil {
            Button { confirmsReport = true } label: {
                HStack {
                    if reporting { ProgressView() }
                    Text(reported ? "Food issue reported" : "Report food issue").directionText(.bodyMStrong)
                }.frame(maxWidth: .infinity, minHeight: 44)
            }.buttonStyle(DirectionPressStyle()).disabled(reported || reporting)
        }
    }

    private func catalogRow(_ title: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(verbatim: title).fixedSize()
                Spacer()
                Text(verbatim: value).fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                Text(verbatim: value).foregroundStyle(DirectionColor.muted)
            }
        }
        .directionText(.bodyM).monospacedDigit().padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func amounts(_ detail: NutritionFoodDetail, portion: NutritionFoodPortion?) -> some View {
        let options = detail.sortedPortions
        let grams = detail.nutrients.isEmpty || detail.densityGMl != nil || detail.nutrients.contains { $0.referenceUnit == "g" }
        let count = options.count + (grams ? 1 : 0) + (detail.supportsVolume ? 1 : 0)
        let columns = min(max(count, 1), typeSize >= .xxLarge ? 1 : count == 4 ? 2 : 3)
        return DirectionCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Portion").directionText(.cardTitle)
                if count > 0 {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                        ForEach(options) { option in
                            let id = option.id.uuidString
                            let label = option.detailLabel(language: language, locale: locale)
                            chip(Text(verbatim: label.title), active: servingAmount.measure == id, subtitle: label.measure, tall: true) {
                                choose(id, from: detail)
                            }
                            .accessibilityIdentifier("nutrition.portion.\(option.portionKey ?? id.lowercased())")
                        }
                        if grams {
                            chip(Text("Grams"), active: servingAmount.measure == "g", tall: !options.isEmpty) { choose("g", from: detail) }
                                .accessibilityIdentifier("nutrition.measure.grams")
                        }
                        if detail.supportsVolume {
                            chip(Text("Milliliters"), active: servingAmount.measure == "ml", tall: !options.isEmpty) { choose("ml", from: detail) }
                                .accessibilityIdentifier("nutrition.measure.milliliters")
                        }
                    }
                }
                Divider()
                quantityControl(household: portion != nil)
                if let portion {
                    let columns = typeSize.isAccessibilitySize ? 2 : 4
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
                        ForEach(NutritionServingPreview.householdMultipliers, id: \.self) { multiplier in
                            let count = portion.quantity * multiplier
                            let label = NutritionDisplay.number(multiplier, locale: locale)
                            chip(Text(verbatim: "\(label)×"), active: parsedQuantity == count) { setQuantity(count) }
                                .disabled(!NutritionServingPreview.isValidQuantity(count))
                                .accessibilityIdentifier("nutrition.quantity.multiplier.\(multiplier)")
                        }
                    }
                } else {
                    FuelAmountChoices(unit: servingAmount.measure, quantity: parsedQuantity, choose: setQuantity)
                    FuelAmountScale(current: parsedQuantity, original: originalMetricAmount(detail), choose: setQuantity)
                }
            }.padding(DirectionSpacing.cardPadding)
        }
    }

    private func chip(_ title: Text, active: Bool, subtitle: String? = nil, tall: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                title.directionText(.labelStrong)
                if let subtitle { Text(verbatim: subtitle).directionText(.captionMedium) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center).monospacedDigit()
            .padding(.horizontal, 4).padding(.vertical, 5)
            .frame(maxWidth: .infinity, minHeight: tall ? 52 : 44)
            .foregroundStyle(DirectionColor.carbon)
            .background(active ? DirectionColor.volt : DirectionColor.cloud,
                        in: RoundedRectangle(cornerRadius: tall ? DirectionRadius.field : DirectionRadius.pill(height: 44)))
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func quantityControl(household: Bool) -> some View {
        let step = household ? NutritionServingPreview.householdStep
            : direction && inputMethod == "barcode" ? 25 : NutritionServingPreview.metricStep
        let current = parsedQuantity
        return HStack(spacing: 8) {
            stepButton(increase: false) { adjustQuantity(-step) }
                .disabled(current.map { $0 <= step } ?? true)
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Text("Quantity")
                    if !household { Text(verbatim: "· " + servingAmount.measure) }
                }
                .directionText(.captionMedium).foregroundStyle(DirectionColor.muted)
                TextField("", text: $servingAmount.quantity)
                    .focused($editingQuantity)
                    .directionText(.titleSheet).monospacedDigit()
                    .multilineTextAlignment(.center)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel(Text("Quantity"))
                    .accessibilityIdentifier("nutrition.quantity")
                    .frame(minHeight: 44)
            }
            stepButton(increase: true) { adjustQuantity(step) }
                .disabled(current.map { $0 > NutritionServingPreview.quantityLimits.upperBound - step } ?? true)
        }
    }

    private func stepButton(increase: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if increase { DirectionIconView(.plus, size: 18) } else { Capsule().frame(width: 14, height: 2) }
            }
            .frame(width: 44, height: 44)
            .background(DirectionColor.cloud, in: Circle())
        }
        .buttonStyle(DirectionPressStyle())
        .accessibilityLabel(increase ? Text("Increase quantity") : Text("Decrease quantity"))
        .accessibilityIdentifier(increase ? "nutrition.quantity.increase" : "nutrition.quantity.decrease")
    }

    private func setQuantity(_ value: Double) {
        servingAmount.quantity = NutritionDisplay.editableQuantity(value, locale: locale)
        failure = nil
    }

    private func originalMetricAmount(_ detail: NutritionFoodDetail) -> Double {
        if let startingSelection, startingSelection.unit == servingAmount.measure, let amount = startingSelection.quantity {
            return amount
        }
        if let previous = detail.lastUsedSelection, previous.unit == servingAmount.measure, previous.isSupported {
            return previous.quantity
        }
        return 100
    }

    private func apply(_ result: NutritionFoodDetail) {
        servingAmount.load(result, editing: startingSelection, locale: locale)
        detail = result
        favorite = result.favorited ?? food.favorited
    }

    private var parsedQuantity: Double? {
        try? NutritionServingPreview.parseQuantity(servingAmount.quantity, locale: locale)
    }

    private func adjustQuantity(_ step: Double) {
        guard let current = parsedQuantity, NutritionServingPreview.isValidQuantity(current + step) else { return }
        servingAmount.quantity = NutritionDisplay.editableQuantity(current + step, locale: locale)
    }

    private func changeFavorite(_ enabled: Bool) async {
        guard !updatingFavorite else { return }
        let before = favorite
        updatingFavorite = true
        favorite = enabled
        failure = nil
        defer { updatingFavorite = false }
        do {
            try await model.setFavorite(enabled, foodID: food.id)
            if let detail { model.recordFavorite(enabled, for: detail) }
        } catch {
            favorite = before
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func chosenPortion(_ food: NutritionFoodDetail) -> NutritionFoodPortion? {
        food.sortedPortions.first { $0.id.uuidString == servingAmount.measure }
    }

    private func choose(_ choice: String, from food: NutritionFoodDetail) {
        guard choice != servingAmount.measure else { return }
        let previous = chosenPortion(food)
        let before = servingPreview(food, portion: previous)
        servingAmount.measure = choice
        let portion = chosenPortion(food)
        if let previous, let portion, let current = parsedQuantity,
           let count = portion.replacing(previous, quantity: current) {
            // Choosing a different package size keeps the selected multiplier, e.g. half a cup.
            setQuantity(count)
        } else if direction {
            let count = FuelMeasure.convert(before, to: choice, portion: portion)
            servingAmount.quantity = count.map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? ""
        } else {
            servingAmount.quantity = portion.map { NutritionDisplay.editableQuantity($0.quantity, locale: locale) } ?? "100"
        }
        failure = nil
    }

    private func servingPreview(_ food: NutritionFoodDetail, portion: NutritionFoodPortion?) -> NutritionServingPreview? {
        guard let count = parsedQuantity else { return nil }
        return NutritionServingPreview(food: food, quantity: count, unit: portion?.unit ?? servingAmount.measure, portion: portion)
    }

    private func add(_ food: NutritionFoodDetail, portion: NutritionFoodPortion?, preview: NutritionServingPreview?) {
        guard !submitted else { return }
        do {
            guard let count = try NutritionServingPreview.parseQuantity(servingAmount.quantity, locale: locale) else {
                throw NutritionInputError.invalidNumber
            }
            var item = NutritionDraftItem(name: displayName, inputMethod: inputMethod,
                                          selection: NutritionMealSelection(foodId: food.id, quantity: count,
                                                                            unit: portion?.unit ?? servingAmount.measure,
                                                                            portionId: portion?.id,
                                                                            language: food.mealInputLanguage(language)),
                                          portionLabel: portion?.displayLabel(language: language), weightG: preview?.weightG,
                                          volumeMl: portion?.volumeMl == nil ? nil : preview?.volumeMl)
            item.previewEnergy(preview?.amounts[.energy])
            item.logContext = entryPoint.map { NutritionLogContext($0, lastUsed: food.lastUsedSelection) }
            addFailure = NutritionServingAddition.submit(item, online: model.online, choice: chosenMealType,
                                                         mealType: mealTypeDisabled ? nil : mealChoice,
                                                         selected: selected, onAdded: onAdded)
            if addFailure == nil { submitted = true }
        } catch {
            failure = error.localizedDescription
        }
    }

    private func load() async {
        guard !loading else { return }
        loading = true
        failure = nil
        defer { loading = false }
        do {
            try model.needsCurrentAccount()
            let result = try await model.foodDetail(food.id, language: language)
            try model.needsCurrentAccount()
            apply(result)
        } catch {
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func reportIssue() async {
        guard !reporting, !reported, let api = model.api, let report = food.catalogIssueReport else { return }
        reporting = true
        defer { reporting = false }
        do {
            try model.needsCurrentAccount()
            try await api.postFeedback(report)
            try model.needsCurrentAccount()
            reported = true
        } catch {
            if !error.isCancellation { failure = String(localized: "Could not send the food report. Try again.") }
        }
    }
}

extension NutritionFoodPortion {
    func replacing(_ previous: Self, quantity current: Double) -> Double? {
        guard let multiplier = NutritionServingPreview.householdMultipliers.first(where: { $0 * previous.quantity == current }) else { return nil }
        let count = quantity * multiplier
        return NutritionServingPreview.isValidQuantity(count) ? count : nil
    }

    /// Keep a provider's qualifier unless it repeats exactly the measure shown underneath.
    func detailLabel(language: String, locale: Locale) -> (title: String, measure: String?) {
        let title = chipLabel(language: language).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let amount = volumeMl ?? weightG else { return (title, nil) }
        let value = NutritionDisplay.number(amount, locale: locale) + (volumeMl == nil ? " g" : " mL")
        func compact(_ text: String) -> String { text.filter { !$0.isWhitespace }.lowercased() }
        if compact(title) == compact(value) { return (title, nil) }
        if let start = title.lastIndex(of: "("), compact(String(title[start...])) == "(" + compact(value) + ")" {
            let name = title[..<start].trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return (name, value) }
        }
        return (title, value)
    }
}

#if DEBUG
extension NutritionFoodDetailView {
    static func specimen(drink: Bool = false, editing: Bool = false) -> Self {
        let id = UUID()
        let source = UUID()
        let name = drink ? "Haferdrink ungesüßt" : "Naturjoghurt"
        let food = NutritionFoodMatch(id: id, name: name, brand: "", type: "generic", quality: "verified",
                                      subtitle: drink ? nil : "Natur, Vollmilch")
        let cups: [(String, Double)] = [("Becher", 150), ("1 Becher (170 g)", 170), ("1 Becher (227 g)", 227),
                                        ("½ Becher", 113), ("1 US-Tasse", 245)]
        let portions = cups.map { label, grams in
            NutritionFoodPortion(id: UUID(), sourceId: source, label: label, labels: nil, quantity: 1, unit: "portion",
                                 weightG: grams, volumeMl: nil, estimated: false)
        }
        let amounts: [Double] = drink ? [60, 1.2] : [61, 3.46, 4.65, 3.25]
        let nutrients = zip(NutritionServingPreview.displayedNutrients, amounts).map { nutrient, value in
            NutritionFoodNutrient(code: nutrient.rawValue, amount: value, unit: nutrient.unit, referenceAmount: 100,
                                  referenceUnit: drink ? "ml" : "g", sourceId: source, method: "measured", quality: "verified")
        }
        let detail = NutritionFoodDetail(id: id, name: name, brand: "", type: "generic", quality: "verified", densityGMl: nil,
                                         qualityProfile: nil, names: [], sources: [], portions: drink ? [] : portions,
                                         nutrients: nutrients, defaultPortion: drink ? .init(quantity: 250, unit: "ml") : nil, favorited: drink)
        let selection = NutritionMealSelection(foodId: id, quantity: 250, unit: drink ? "ml" : "g")
        return Self(model: NutritionDiaryModel(preview: nil), food: food, inputMethod: drink ? "barcode" : "manual_search",
                    startingSelection: editing ? selection : nil, mealType: .constant(.breakfast),
                    onBack: {}, onAdded: {}, selected: { _ in true }, sample: detail)
    }
}

#Preview("Food · Yogurt") {
    NutritionFoodDetailView.specimen().environment(\.locale, Locale(identifier: "de_DE"))
}

#Preview("Food · Barcode") {
    NutritionFoodDetailView.specimen(drink: true, editing: true).environment(\.locale, Locale(identifier: "en_US"))
}
#endif
