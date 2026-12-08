import SwiftUI

struct NutritionPhotoReviewItemCard: View {
    private struct Unit: Hashable {
        let code: String
        var portionID: UUID?
    }

    let model: MealPhotoReviewModel
    let row: MealPhotoReviewModel.Row
    let portions: MealPhotoCandidatePortions
    let search: () -> Void
    let remove: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var enteredQuantity: String?
    @State private var showsAllMatches = false
    @State private var choices: MealPhotoReviewModel.UnitChoices?
    @State private var loadsUnits = false
    @State private var unitError: String?
    @FocusState private var editingAmount: Bool

    private var label: String {
        row.draftItemID == nil ? row.foodName ?? row.label : row.label
    }

    var body: some View {
        GroupedCard(nil) {
            header
            matchRows
            if row.foodID != nil { amountRows }
        } footer: {
            if let unitError {
                InlineMessage(message: String(localized: "Couldn't load food details. Try again."),
                              systemImage: "exclamationmark.circle", details: unitError,
                              retry: { await loadUnits() })
            }
            if row.foodID != nil && row.amount?.quantity == nil {
                GroupFooter(Text("Enter an amount above 0."))
            }
        }
        .onChange(of: row.foodID) {
            enteredQuantity = nil
            choices = nil
            unitError = nil
        }
        .onChange(of: editingAmount) {
            if editingAmount { Task { await loadUnits() } }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: GroupedListSpec.rowSpacing) {
            VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
                    Text(verbatim: label).font(.ryft(.headline)).foregroundStyle(Theme.textPrimary)
                    if row.kind == .drink || row.needsCheck {
                        FlowLayout(spacing: GroupedListSpec.titleGap) {
                            if row.kind == .drink { OutlineTag(word("Drink")) }
                            if row.needsCheck { OutlineTag(word("Check this")) }
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                if let recognition = row.recognitionConfidence, let amount = row.portionConfidence {
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: GroupedListSpec.detailGap))
                        : AnyLayout(HStackLayout(spacing: Theme.Metrics.itemSpacing))
                    layout {
                        Text("Recognition: \(confidence(recognition))")
                        Text("Amount: \(confidence(amount))")
                    }
                    .font(.ryft(.caption))
                    .foregroundStyle(Theme.textSecondary)
                } else {
                    Text("Added by you").font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                }

                if !row.assumptions.isEmpty {
                    Text("Assumed: \(Text(verbatim: row.assumptions))")
                        .font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                }
                if !row.alternatives.isEmpty {
                    Text("Could also be: \(Text(verbatim: row.alternatives.joined(separator: " · ")))")
                        .font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                }
                if row.chosenCandidate.flatMap({ portions[row.id, $0.id] }) == nil, let estimate = row.estimate {
                    Text("Estimated: \(displayEstimate(estimate))").font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: remove) {
                Image(systemName: "minus.circle")
                    .foregroundStyle(Theme.alert)
                    .frame(width: Theme.Metrics.minHitTarget, height: Theme.Metrics.minHitTarget)
                    .contentShape(Rectangle())
                    .accessibilityHidden(true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Remove \(Text(verbatim: label))"))
            .accessibilitySortPriority(-1)
            .disabled(!model.canEdit)
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .padding(.vertical, GroupedListSpec.textPadding)
        .frame(minHeight: GroupedListSpec.rowMinHeight)
    }

    @ViewBuilder private var matchRows: some View {
        if row.draftItemID != nil, row.chosenCandidate == nil, let name = row.foodName {
            GroupedRow.select(Text(verbatim: name), detail: brand(row.foodBrand), isSelected: true) {}
                .allowsHitTesting(false)
        }
        if row.candidates.count > 1 {
            rowNote(Text("Choose the closest match"), style: .label, ink: Theme.textTertiary)
        }
        ForEach(row.candidates.prefix(showsAllMatches ? row.candidates.count : 3)) { candidate in
            candidateRow(candidate).disabled(!model.canEdit)
        }
        if row.candidates.count > 3 && !showsAllMatches {
            GroupedRow.action(Text("Show more matches"), systemImage: "chevron.down") { showsAllMatches = true }
        }
        if row.candidates.isEmpty && row.foodID == nil {
            rowNote(Text("No match in the catalog"), style: .callout, ink: Theme.textSecondary)
        }
        GroupedRow.action(row.foodID == nil ? Text("Search") : Text("Search for another food"),
                          systemImage: "magnifyingglass", action: search)
            .disabled(!model.canEdit)
    }

    private func rowNote(_ title: Text, style: RyftTextStyle, ink: Color) -> some View {
        title.font(.ryft(style))
            .foregroundStyle(ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.textPadding)
            .frame(maxWidth: .infinity, minHeight: GroupedListSpec.rowMinHeight, alignment: .leading)
            .groupedRowHairline()
    }

    @ViewBuilder private func candidateRow(_ candidate: MealPhotoReviewModel.Candidate) -> some View {
        let portion = portions[row.id, candidate.id]
        let details = [candidate.brand, kcalDetail(portion) ?? ""].filter { !$0.isEmpty }
        let spoken = [candidate.brand, kcalDetail(portion, spoken: true) ?? ""].filter { !$0.isEmpty }
        let detail = details.isEmpty ? nil : Text(verbatim: details.joined(separator: " · "))
        let selected = row.chosenCandidate?.id == candidate.id
        let personalBadge = candidate.isPersonal ? word("Your usual") : nil
        if candidate.needsCheck || personalBadge != nil {
            Button { choose(candidate) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    GroupedRowLabel(Text(verbatim: candidate.name), detail: detail,
                                    accessory: .checkmark(selected))
                        .environment(\.groupedRowDetailParts, details)
                    FlowLayout(spacing: GroupedListSpec.titleGap) {
                        if let personalBadge { OutlineTag(personalBadge) }
                        if candidate.needsCheck { OutlineTag(word("Check this")) }
                    }
                    .padding(.horizontal, GroupedListSpec.rowInset)
                    .padding(.bottom, GroupedListSpec.textPadding)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: ([candidate.name] + [personalBadge].compactMap { $0 }).joined(separator: ", ")))
            .accessibilityValue(Text(verbatim: (spoken + (candidate.needsCheck ? [word("Check this")] : [])).joined(separator: ", ")))
            .accessibilityAddTraits(selected ? .isSelected : [])
            .groupedRowHairline()
        } else {
            GroupedRow.select(Text(verbatim: candidate.name), detail: detail, isSelected: selected) { choose(candidate) }
                .detailParts(details)
                .spokenValue(spoken.isEmpty ? nil : Text(verbatim: spoken.joined(separator: ", ")))
        }
    }

    private func choose(_ candidate: MealPhotoReviewModel.Candidate) {
        guard row.chosenCandidate?.id != candidate.id else { return }
        enteredQuantity = nil
        model.chooseCandidate(candidate.id, for: row.id)
    }

    @ViewBuilder private var amountRows: some View {
        NutritionInputRow(title: Text("Estimated amount"), value: quantity, numeric: true)
            .focused($editingAmount)
            .disabled(!model.canEdit)
        if let choices {
            GroupedRow.menu(Text("Unit"), value: unitTitle) {
                Picker("Unit", selection: Binding(get: { currentUnit }, set: setUnit)) {
                    if currentUnit == nil { Text("Choose a unit").tag(nil as Unit?) }
                    ForEach(choices.metricUnits, id: \.self) { code in
                        metricTitle(code).tag(Optional(Unit(code: code)))
                    }
                    ForEach(choices.portions) { portion in
                        Text(verbatim: portion.displayLabel(language: model.language ?? locale.identifier))
                            .tag(Optional(Unit(code: portion.unit, portionID: portion.id)))
                    }
                }
            }
            .disabled(!model.canEdit)
        } else {
            GroupedRow.action(Text("Unit"), detail: unitTitle, systemImage: "chevron.up.chevron.down", busy: loadsUnits) {
                Task { await loadUnits() }
            }
            .disabled(!model.canEdit)
        }
    }

    private var quantity: Binding<String> {
        Binding {
            enteredQuantity ?? row.amount?.quantity.map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? ""
        } set: { text in
            enteredQuantity = text
            let quantity = try? NutritionServingPreview.parseQuantity(text, locale: locale)
            model.setAmount(.init(foodId: row.foodID, quantity: quantity, unit: currentUnit?.code,
                                  portionId: currentUnit?.portionID), for: row.id)
        }
    }

    private var currentUnit: Unit? {
        row.amount?.unit.map { Unit(code: $0, portionID: row.amount?.portionId) }
    }

    private var unitTitle: Text {
        guard let currentUnit else { return Text("Choose a unit") }
        guard let id = currentUnit.portionID else { return metricTitle(currentUnit.code) }
        if let option = choices?.portions.first(where: { $0.id == id }) {
            return Text(verbatim: option.displayLabel(language: model.language ?? locale.identifier))
        }
        if let candidate = row.chosenCandidate,
           let portion = portions[row.id, candidate.id], portion.portionId == id,
           let label = portion.label ?? portion.shortLabel {
            return Text(verbatim: label)
        }
        return Text("Portion")
    }

    private func setUnit(_ unit: Unit?) {
        guard let unit else { return }
        model.setAmount(.init(foodId: row.foodID, quantity: row.amount?.quantity, unit: unit.code,
                              portionId: unit.portionID), for: row.id)
    }

    private func loadUnits() async {
        guard choices == nil, !loadsUnits, row.foodID != nil, model.canEdit else { return }
        let id = row.foodID
        loadsUnits = true
        unitError = nil
        defer { loadsUnits = false }
        do {
            choices = try await model.loadUnitChoices(for: row.id)
        } catch {
            if !error.isCancellation, model.rows.first(where: { $0.id == row.id })?.foodID == id {
                unitError = error.diagnosticDetails ?? ""
            }
        }
    }

    private func brand(_ brand: String?) -> Text? {
        guard let brand, !brand.isEmpty else { return nil }
        return Text(verbatim: brand)
    }

    private func metricTitle(_ code: String) -> Text {
        code == "ml" ? Text("Milliliters") : Text("Grams")
    }

    private func displayEstimate(_ estimate: MealPhotoReviewModel.Estimate) -> Text {
        let amount = NutritionDisplay.number(estimate.quantity, locale: locale)
        switch estimate.unit {
        case .g: return Text(verbatim: "\(amount) g")
        case .ml: return Text(verbatim: "\(amount) mL")
        case .l: return Text(verbatim: "\(amount) L")
        case .glass: return Text("\(amount) glass")
        case .cup: return Text("\(amount) cup")
        case .piece: return Text("\(amount) piece")
        case .slice: return Text("\(amount) slice")
        case .tbsp: return Text("\(amount) tbsp")
        case .tsp: return Text("\(amount) tsp")
        case .bowl: return Text("\(amount) bowl")
        case .plate: return Text("\(amount) plate")
        default: return Text("\(amount) portion")
        }
    }

    private func kcalDetail(_ portion: NutritionCatalogSelection?, spoken: Bool = false) -> String? {
        guard let portion, let kcal = portion.kcal else { return nil }
        let amount = if portion.unit != "g", let volume = portion.volumeForDisplay {
            spoken ? Measurement(value: volume, unit: UnitVolume.milliliters)
                .formatted(.measurement(width: .wide, usage: .asProvided).locale(locale))
                : "\(NutritionDisplay.number(volume, locale: locale)) mL"
        } else if let grams = portion.weightForDisplay {
            spoken ? Measurement(value: grams, unit: UnitMass.grams)
                .formatted(.measurement(width: .wide, usage: .asProvided).locale(locale))
                : "\(NutritionDisplay.number(grams, locale: locale)) g"
        } else {
            portion.label ?? portion.shortLabel ?? ""
        }
        guard !amount.isEmpty else { return nil }
        if spoken {
            let energy = Measurement(value: kcal, unit: UnitEnergy.kilocalories)
                .formatted(.measurement(width: .wide, usage: .asProvided).locale(locale))
            return String(localized: LocalizedStringResource("\(energy) for \(amount)", locale: locale))
        }
        let energy = NutritionDisplay.number(kcal, locale: locale)
        return String(localized: LocalizedStringResource("\(energy) kcal for \(amount)", locale: locale))
    }

    private func confidence(_ confidence: NutritionRecognitionConfidence) -> String {
        switch confidence {
        case .high: word("high")
        case .medium: word("medium")
        default: word("low")
        }
    }

    private func word(_ key: String.LocalizationValue) -> String {
        String(localized: LocalizedStringResource(key, locale: locale))
    }
}
