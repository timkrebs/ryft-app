import SwiftUI

/// A proposal is a reference amount, never an implicit per-100 g value. Do not mix units,
/// portion identities or incomplete macros. A missing value stays unknown for the whole nutrient.
enum DirectionScanNutrition {
    typealias Values = [NutritionNutrient: Double]

    static func scale(_ portion: NutritionCatalogSelection?, by amount: NutritionMealSelection?) -> Values {
        guard let portion, portion.isSupported, let amount, let quantity = amount.quantity,
              NutritionServingPreview.isValidQuantity(quantity), portion.unit == amount.unit,
              portion.portionId == amount.portionId else { return [:] }
        let nutrients: [NutritionNutrient: Double?] = [
            .energy: portion.kcal, .protein: portion.proteinG, .carbs: portion.carbsG, .fat: portion.fatG
        ]
        return nutrients.compactMapValues { value in
            guard let value else { return nil }
            let scaled = value * quantity / portion.quantity
            return scaled.isFinite && scaled >= 0 ? scaled : nil
        }
    }

    static func total(_ rows: [Values]) -> Values {
        guard let first = rows.first else { return [:] }
        return rows.dropFirst().reduce(first) { subtotal, next in
            var sums = Values()
            for (key, value) in subtotal {
                if let other = next[key], (value + other).isFinite { sums[key] = value + other }
            }
            return sums
        }
    }

    static func adjusted(_ amount: NutritionMealSelection?, increase: Bool) -> NutritionMealSelection? {
        guard var amount, let quantity = amount.quantity, let unit = amount.unit,
              NutritionCatalogSelection(portionId: amount.portionId, quantity: quantity, unit: unit).isSupported else { return nil }
        let step = amount.portionId == nil ? 10.0 : 0.25
        let result = quantity + (increase ? step : -step)
        guard NutritionServingPreview.isValidQuantity(result) else { return nil }
        amount.quantity = result
        return amount
    }
}

struct DirectionScanReview: View {
    let model: MealPhotoReviewModel
    let photo: PreparedMealPhoto?
    let portions: MealPhotoCandidatePortions
    let search: NutritionPhotoSearchSource?
    let allowsMealTypeChanges: Bool
    let now: () -> Date
    let directionExit: (Bool) -> Void

    private enum Target: Hashable { case add, replace(UUID) }
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @State private var target: Target?
    @State private var confirmsDiscard = false
    @State private var expired = false
    @State private var shown = false
    @AccessibilityFocusState private var focused: Bool
    private var motion = DirectionInteractionMotion()

    private func reference(_ row: MealPhotoReviewModel.Row) -> NutritionCatalogSelection? {
        guard let id = row.chosenCandidate?.id, row.foodID == id else { return nil }
        return portions[row.id, id]
    }

    private var totals: DirectionScanNutrition.Values {
        DirectionScanNutrition.total(model.rows.map { DirectionScanNutrition.scale(reference($0), by: $0.validSelection) })
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if model.state == .discarding || model.state == .discarded {
                Text("mealPhoto.discard.progress").padding()
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if let photo, let image = UIImage(data: photo.jpeg) {
                            Color.clear.frame(height: type.isAccessibilitySize ? 130 : 174)
                                .overlay { Image(uiImage: image).resizable().scaledToFill() }
                                .clipShape(RoundedRectangle(cornerRadius: 23)).accessibilityHidden(true)
                        }
                        FuelServingTotals(values: totals)
                            .fuelGroup(0, visible: shown, reduceMotion: motion.reduceMotion)
                        if totals.count < 4 {
                            Text("scan_incomplete", tableName: "Direction").directionText(.labelMedium)
                        }
                        ingredients
                        context
                    }.padding(.horizontal, 14).padding(.bottom, 16)
                }.scrollDismissesKeyboard(.interactively)
                save
            }
        }
        .foregroundStyle(DirectionColor.carbon)
        .background(DirectionColor.cloud.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .directionEscape { requestExit(close: false) }
        .navigationDestination(item: $target) { requested in
            if let search {
                NutritionPhotoFoodSearch(source: search) { food, amount in
                    let id: UUID?
                    switch requested {
                    case .add: id = model.addFood(food)
                    case .replace(let row):
                        model.replaceFood(for: row, with: food)
                        id = row
                    }
                    if let id, let amount { model.setAmount(amount, for: id) }
                    target = nil
                }
            }
        }
        .confirmationDialog("Discard this suggestion?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { Task { await model.discard() } }
            Button("Keep editing", role: .cancel) {}
        } message: { Text("Your changes won't be saved.") }
        .onAppear { shown = true; focused = true }
        .task(id: model.draftID) {
            let delay = model.expiresAt.timeIntervalSince(now())
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            if !Task.isCancelled { expired = now() >= model.expiresAt }
        }
    }

    private var header: some View {
        HStack {
            DirectionCircleButton(.left, label: "back", backdrop: DirectionColor.cloud) { requestExit(close: false) }
            Spacer(minLength: 0)
            Text("scan_review", tableName: "Direction").directionText(.cardTitle)
                .multilineTextAlignment(.center).accessibilityAddTraits(.isHeader).accessibilityFocused($focused)
            Spacer(minLength: 0)
            Button { requestExit(close: true) } label: {
                Image(systemName: "xmark").font(.body.bold()).frame(width: 44, height: 44)
                    .background(DirectionColor.pure, in: Circle())
            }.accessibilityLabel(Text("Close"))
        }
        .disabled(!model.canDiscard)
        .padding(.horizontal, 14).padding(.vertical, 6)
    }

    private var ingredients: some View {
        VStack(alignment: .leading, spacing: 6) {
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text("scan_ingredients", tableName: "Direction").directionText(.cardTitle).accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("scan_estimate", tableName: "Direction").directionText(.captionStrong).foregroundStyle(DirectionColor.muted)
            }
            ForEach(Array(model.clarifications.enumerated()), id: \.offset) { _, note in
                Text(verbatim: note).directionText(.bodyM)
            }
            ForEach(model.rows) { row in
                DirectionScanIngredient(model: model, row: row, portions: portions, reference: reference(row),
                                        search: { target = .replace(row.id) })
            }
            Button { target = .add } label: {
                Label("Add food", systemImage: "plus").directionText(.bodyMStrong).frame(minHeight: 44)
            }.disabled(!model.canEdit || model.rows.count >= NutritionMealEditor.maximumItems || search == nil)
        }
        .fuelGroup(1, visible: shown, reduceMotion: motion.reduceMotion)
    }

    private var context: some View {
        VStack(alignment: .leading, spacing: 8) {
            let chosen = NutritionMealType(rawValue: model.mealType ?? "") ?? .other
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Text("Meal type").directionText(.cardTitle).frame(maxWidth: .infinity, alignment: .leading)
                NutritionMealType.picker(selection: Binding(get: { chosen }, set: {
                    model.updateLogContext(mealType: $0.rawValue)
                }))
                .pickerStyle(.menu).labelsHidden().frame(minHeight: 44)
                .background(DirectionColor.pure, in: Capsule())
            }
            .disabled(!model.canEdit || !allowsMealTypeChanges)
            if let date = model.consumedAt, let zone = model.timezone.flatMap(TimeZone.init(identifier:)) {
                let binding = Binding(get: { model.consumedAt ?? date }, set: { model.updateLogContext(consumedAt: $0) })
                VStack {
                    DatePicker(selection: binding, displayedComponents: .date) { Text("scan_date", tableName: "Direction") }
                    DatePicker(selection: binding, displayedComponents: .hourAndMinute) { Text("scan_time", tableName: "Direction") }
                }.environment(\.timeZone, zone).disabled(!model.canEdit)
            }
            Text("scan_hint", tableName: "Direction").directionText(.labelMedium).foregroundStyle(DirectionColor.muted)
            if case .saveFailed(let requestID) = model.state {
                Text(model.saveFailureMessage).directionText(.bodyMStrong)
                if let requestID { Text(verbatim: requestID).directionText(.caption) }
            }
            if expired && model.canEdit {
                Text(MealPhotoReviewModel.ClosureReason.expired.message).directionText(.bodyMStrong)
            } else if let problem = model.saveBlocker {
                Text(problem.message).directionText(.bodyMStrong)
            }
        }.fuelGroup(2, visible: shown, reduceMotion: motion.reduceMotion)
    }

    private var save: some View {
        let title: Text
        if let kcal = totals[.energy] {
            title = Text(verbatim: DirectionDetailFormat.text("scan_log_kcal", locale: locale, NutritionDisplay.number(kcal, locale: locale)))
        } else {
            title = Text("scan_log", tableName: "Direction")
        }
        return DirectionActionButton(text: title, fill: DirectionColor.volt, ink: DirectionColor.carbon, busy: model.state == .saving) {
            Task {
                guard model.permitsDirectionSave(at: now()) else { expired = now() >= model.expiresAt; return }
                await model.save()
            }
        }
        .disabled(!model.permitsDirectionSave(at: now()) || (expired && model.canEdit))
        .padding(.horizontal, 14).padding(.vertical, 8)
    }

    private func requestExit(close: Bool) {
        guard model.canDiscard else { return }
        directionExit(close)
        if model.hasEdits || !model.canEdit { confirmsDiscard = true }
        else { Task { await model.discard() } }
    }
}

private struct DirectionScanIngredient: View {
    let model: MealPhotoReviewModel
    let row: MealPhotoReviewModel.Row
    let portions: MealPhotoCandidatePortions
    let reference: NutritionCatalogSelection?
    let search: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var type
    @State private var expanded = false
    private var motion = DirectionInteractionMotion()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            let layout = type >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                Button(action: toggle) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: row.foodName ?? row.label).directionText(.bodyMStrong)
                        if row.needsCheck || row.chosenCandidate?.needsCheck == true {
                            Text("scan_check", tableName: "Direction").directionText(.labelStrong)
                        }
                        if let kcal = DirectionScanNutrition.scale(reference, by: row.validSelection)[.energy] {
                            NutritionDisplay.amount(kcal, unit: "kcal", locale: locale).directionText(.caption)
                        }
                    }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }.accessibilityHint(Text("scan_edit", tableName: "Direction"))
                if row.validSelection != nil {
                    HStack(spacing: 0) {
                        step(false)
                        Button(action: toggle) {
                            Text(verbatim: quantity).directionText(.bodyMStrong).monospacedDigit()
                                .frame(minWidth: 44, minHeight: 44)
                        }.accessibilityHint(Text("scan_edit", tableName: "Direction"))
                        step(true)
                    }
                }
            }
            if row.validSelection == nil {
                Button(action: toggle) {
                    Text(row.foodID == nil ? "scan_choose" : "scan_amount", tableName: "Direction")
                        .directionText(.labelStrong).frame(minHeight: 44)
                }
            }
            if expanded {
                NutritionPhotoReviewItemCard(model: model, row: row, portions: portions,
                                             search: search, remove: { model.removeRow(row.id) })
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 7).padding(.horizontal, 14)
        .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
    }

    private var quantity: String {
        formatted(row.validSelection)
    }

    private func formatted(_ selection: NutritionMealSelection?) -> String {
        guard let amount = selection, let value = amount.quantity, let unit = amount.unit else { return "—" }
        let label = amount.portionId == nil ? unit : (reference?.portionId == amount.portionId ? reference?.shortLabel : nil)
        return NutritionDisplay.editableQuantity(value, locale: locale) + " " + (label ?? String(localized: "Portion"))
    }

    private func step(_ increase: Bool) -> some View {
        let result = DirectionScanNutrition.adjusted(row.validSelection, increase: increase)
        return Button {
            guard let result else { return }
            expanded = false
            model.setAmount(result, for: row.id)
            AccessibilityNotification.Announcement(formatted(result)).post()
        } label: {
            Image(systemName: increase ? "plus" : "minus").font(.body.bold()).frame(width: 44, height: 44)
        }
        .accessibilityLabel(Text(increase ? "scan_more" : "scan_less", tableName: "Direction"))
        .accessibilityValue(Text(verbatim: (row.foodName ?? row.label) + ", " + quantity))
        .disabled(!model.canEdit || result == nil)
    }

    private func toggle() {
        let reduceMotion = motion.reduceMotion
        withAnimation(reduceMotion ? nil : DirectionMotion.select) { expanded.toggle() }
    }
}
