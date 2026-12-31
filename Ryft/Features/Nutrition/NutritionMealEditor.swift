import SwiftUI

enum NutritionMealType: String, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack, other

    var id: Self { self }
    var title: String {
        switch self {
        case .breakfast: String(localized: "Breakfast")
        case .lunch: String(localized: "Lunch")
        case .dinner: String(localized: "Dinner")
        case .snack: String(localized: "Snack")
        case .other: String(localized: "Other")
        }
    }

    @MainActor static func picker(selection: Binding<Self>) -> some View {
        Picker("Meal type", selection: selection) {
            ForEach(allCases) { entry in Text(verbatim: entry.title).tag(entry) }
        }
    }
}

struct NutritionMealEditor: View {
    nonisolated static let maximumItems = 50

    let model: NutritionDiaryModel
    let api: APIClient
    let onBack: () -> Void
    let finished: () -> Void
    private let startsWithBarcode: Bool
    private let startsWithManual: Bool
    private let startsWithScan: Bool
    @Environment(\.directionDiary) private var direction
    @State private var leaveDraft = false
    @State private var scanNext = false
    @State private var searchMemory = FuelSearchMemory()

    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env
    @State private var suggestion: NutritionFoodMatch?
    /// `nutrition_diary_reopened` went out for this editor (once, however often its page reappears).
    @State private var reportedReopen = false
    @State private var saved: NutritionMeal?
    @State private var consumedAt: Date
    @State private var type: NutritionMealType
    @State private var name: String
    @State private var notes: String
    @State private var items: [NutritionDraftItem]
    @State private var isAdding: Bool
    @State private var hasReviewed: Bool
    @State private var busy = false
    @State private var failure: String?
    @State private var conflict = false
    @State private var patchNotFound = false
    @State private var requestConflict = false
    @State private var deleting = false
    @State private var request: NutritionMealWrite?

    init(model: NutritionDiaryModel, api: APIClient, meal: NutritionMeal?, suggested: NutritionFoodMatch? = nil,
         startsWithBarcode: Bool = false, mealType: NutritionMealType? = nil, startsWithScan: Bool = false,
         startsWithManual: Bool = false,
         onBack: @escaping () -> Void, finished: @escaping () -> Void) {
        self.model = model
        self.api = api
        self.onBack = onBack
        self.startsWithBarcode = startsWithBarcode
        self.startsWithScan = startsWithScan
        self.startsWithManual = startsWithManual
        _suggestion = State(initialValue: suggested)
        self.finished = finished
        _saved = State(initialValue: meal)
        _consumedAt = State(initialValue: meal?.consumedAt ?? model.date)
        _type = State(initialValue: meal.flatMap { NutritionMealType(rawValue: $0.mealType) }
                      ?? (meal == nil ? mealType : nil) ?? .other)
        _name = State(initialValue: meal?.name ?? "")
        _notes = State(initialValue: meal?.notes ?? "")
        _items = State(initialValue: meal?.items.map(NutritionDraftItem.init) ?? [])
        _isAdding = State(initialValue: meal == nil)
        _hasReviewed = State(initialValue: meal != nil)
    }

    #if DEBUG
    init(previewing draft: NutritionMealWrite, items: [NutritionDraftItem], model: NutritionDiaryModel, api: APIClient) {
        self.init(model: model, api: api, meal: nil, mealType: NutritionMealType(rawValue: draft.mealType), onBack: {}, finished: {})
        _request = State(initialValue: draft)
        _items = State(initialValue: items)
        _consumedAt = State(initialValue: draft.consumedAt)
        _isAdding = State(initialValue: false)
        _hasReviewed = State(initialValue: true)
    }
    #endif

    var body: some View {
        Group {
            if isAdding && startsWithManual && !hasReviewed {
                FuelManualFood(model: model, api: api, close: goBack) { item in
                    guard model.hasCurrentAccount, items.isEmpty else { return }
                    items.append(item)
                    hasReviewed = true
                    isAdding = false
                }
            } else if isAdding {
                NutritionFoodPicker(model: model, api: api, initialFood: $suggestion, items: $items,
                                    mealType: $type, mealTypeDisabled: mealDetailsLocked,
                                    startsWithBarcode: scanNext || (startsWithBarcode && !hasReviewed),
                                    opensScanner: scanNext || (startsWithScan && !hasReviewed),
                                    scanSaved: finished, searchMemory: searchMemory,
                                    onBack: hasReviewed ? { scanNext = false; isAdding = false } : goBack) {
                    scanNext = false
                    hasReviewed = true
                    isAdding = false
                }
            } else if direction {
                directionReview
            } else {
                reviewPage
            }
        }
        // Add food from a reviewed meal is a step inside this page, not a page of its own: the back swipe would pop
        // the whole editor and drop the draft, so it's off there (BackSwipeRule), and the header's Back returns to the review.
        // A direct label entry has its own draft before a meal exists. Use the same guarded back action there.
        .navigationBarBackButtonHidden(Self.blocksBackSwipe(isAdding: isAdding, hasReviewed: hasReviewed,
                                                           startsWithManual: startsWithManual))
        .onAppear(perform: reportReopen)
        .confirmationDialog(Text("fuel_leave_question", tableName: "Direction"), isPresented: $leaveDraft, titleVisibility: .visible) {
            Button(role: .destructive, action: onBack) { Text("fuel_leave", tableName: "Direction") }
            Button(role: .cancel) {} label: { Text("cancel", tableName: "Direction") }
        }
    }

    /// Only promise to keep a draft after reading back this exact account-bound request.
    private var hasLocalDraft: Bool {
        guard let request, !model.discardFailed else { return false }
        return model.pending == request
    }

    private var keepDraft: Bool { hasLocalDraft && (model.isReadOnly || model.pendingNeedsConsent) }

    private var draftNotice: String? {
        guard keepDraft else { return nil }
        return DirectionDetailFormat.text(model.isReadOnly ? "fuel_read_only_pending" : "fuel_pending_consent", locale: locale)
    }

    private func goBack() {
        guard direction else { onBack(); return }
        guard !busy else { return }
        if hasLocalDraft { onBack(); return }
        if patchNotFound || (!model.isReadOnly && (!items.isEmpty || saved != nil)) { leaveDraft = true } else { onBack() }
    }

    private var directionReview: some View {
        FuelEditorPage(title: saved == nil ? Text("Log meal") : Text("Edit meal"), back: goBack) {
            FuelMealFields(items: $items, name: $name, consumedAt: $consumedAt, type: $type, notes: $notes,
                           canReuseOffline: saved == nil && model.offlineFoodScope != nil,
                           zone: NutritionDay.calendar(saved?.timezone ?? model.timezone).timeZone,
                           online: model.online, quantity: itemQuantity, add: { scanNext = false; isAdding = true },
                           scan: { scanNext = true; isAdding = true })
                .disabled(mealDetailsLocked)
            if patchNotFound && env.mealPatchTargetMissing {
                FuelMealProblem(message: DirectionDetailFormat.text("fuel_edit_missing", locale: locale))
            } else if requestConflict {
                FuelMealProblem(message: DirectionDetailFormat.text("fuel_request_conflict", locale: locale))
            } else if let draftNotice {
                DirectionCard {
                    HStack(alignment: .top, spacing: 8) {
                        DirectionIconView(.info).accessibilityHidden(true)
                        Text(verbatim: draftNotice).directionText(.bodyM)
                            .accessibilityIdentifier("nutrition.meal.held")
                    }.padding(DirectionSpacing.cardPadding)
                }
                .directionIssueAnchor()
            } else if model.isReadOnly {
                Text("fuel_read_only_meals", tableName: "Direction").directionText(.bodyM)
            } else if hasLocalDraft && model.pendingNeedsResubmission {
                Text("fuel_live_resubmit", tableName: "Direction").directionText(.bodyM)
            } else if hasLocalDraft && !model.online {
                Text("Saved on this device. RYFT will retry when you’re online.").directionText(.bodyM)
                    .accessibilityIdentifier("fuel.offline.pending")
            } else if let failure {
                FuelMealProblem(message: failure)
            } else if saved != nil && !model.online {
                Text("Check your connection to save changes to an existing meal.").directionText(.bodyM)
            }
            if conflict {
                DirectionSecondaryButton("fuel_reload") { Task { await reload() } }.disabled(busy)
            }
            if saved != nil {
                Button(role: .destructive) { deleting = true } label: { Text("Delete meal").frame(minHeight: 44) }
                    .disabled(busy || !model.online).accessibilityIdentifier("nutrition.meal.delete")
            }
        }
        .directionRevealIssue(draftNotice)
        .safeAreaInset(edge: .bottom) {
            Group {
                if keepDraft {
                    DirectionPrimaryButton("fuel_keep_draft", action: goBack)
                        .disabled(busy).accessibilityIdentifier("nutrition.meal.keep")
                } else {
                    DirectionPrimaryButton(request == nil || model.pendingNeedsResubmission ? "fuel_save" : "workout_try_again") {
                        Task { await save() }
                    }
                    .disabled(model.isReadOnly || items.isEmpty || busy || conflict || ((saved != nil || request != nil) && !model.online))
                    .accessibilityIdentifier("nutrition.meal.save")
                }
            }
            .padding(14).background(DirectionColor.cloud)
        }
        .confirmationDialog("Delete this meal?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete meal", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        }
    }

    /// An existing meal opened for editing: once per editor, with whether any of its rows keeps a portion label.
    private func reportReopen() {
        guard saved != nil, !reportedReopen else { return }
        reportedReopen = true
        env.analytics.track(.nutritionDiaryReopened(hasPreservedPortionLabel: items.contains { $0.portionLabel != nil }))
    }

    nonisolated static func blocksBackSwipe(isAdding: Bool, hasReviewed: Bool, startsWithManual: Bool = false) -> Bool {
        isAdding && (hasReviewed || startsWithManual)
    }

    /// After a failed create, the request "Retry save" resends with the same `client_request_id`, or nil when RYFT refused
    /// it for good (a 4xx other than auth, conflict and rate limit: the payload itself is wrong, so the rows edit again).
    /// Offline, timeouts, 5xx and the excluded 4xx may have reached RYFT, so they keep it.
    /// Every quantity a write would send meets the platform's six-decimal rule (`NutritionServingPreview.isValidQuantity`).
    nonisolated static func writableQuantities(_ selections: [NutritionMealSelection]) -> Bool {
        selections.allSatisfy { $0.quantity.map(NutritionServingPreview.isValidQuantity) ?? true }
    }

    nonisolated static func retainedRequest(_ draft: NutritionMealWrite, after error: any Error) -> NutritionMealWrite? {
        guard let code = (error as? APIError)?.status, (400..<500).contains(code), ![401, 403, 409, 429].contains(code)
        else { return draft }
        return nil
    }

    private var reviewPage: some View {
        SubpageScaffold(saved == nil ? Text("Log meal") : Text("Edit meal"), navigation: .back(.perform(onBack))) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                foods
                if let failure { InlineMessage(message: failure, systemImage: "exclamationmark.circle") }
                if conflict {
                    PillButton(Text("Load latest meal"), style: .secondary, busy: busy) { await reload() }
                }
                if !items.isEmpty {
                    PillButton(request == nil ? Text("Save meal") : Text("Retry save"), busy: busy) { await save() }
                        .disabled(conflict || (saved != nil && !model.online))
                        .accessibilityIdentifier("nutrition.meal.save")
                }
                DisclosureGroup {
                    metadata
                } label: {
                    Text("Meal details").font(.ryft(.callout))
                }
                if saved != nil {
                    PillButton(Text("Delete meal"), style: .destructive) { deleting = true }
                        .disabled(busy || !model.online)
                }
            }
        }
        .confirmationDialog("Delete this meal?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete meal", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var metadata: some View {
        GroupedCard {
            NutritionInputRow(title: Text("Name"), value: $name)
            DatePicker("Eaten at", selection: $consumedAt)
                .environment(\.timeZone, NutritionDay.calendar(saved?.timezone ?? model.timezone).timeZone)
                .nutritionField()
            NutritionMealType.picker(selection: $type)
                .nutritionField()
            NutritionInputRow(title: Text("Notes"), value: $notes)
        }
        .disabled(mealDetailsLocked)
    }

    private var mealDetailsLocked: Bool { model.isReadOnly || busy || request != nil }

    private var foods: some View {
        GroupedCard(Text("Foods")) {
            ForEach($items) { $item in
                HStack {
                    if item.selection.foodId != nil {
                        NavigationLink {
                            NutritionDraftQuantityView(item: $item)
                        } label: {
                            GroupedRowLabel(Text(verbatim: item.name), detail: itemQuantity(item), accessory: .chevron)
                        }
                        .buttonStyle(.plain)
                    } else {
                        GroupedRowLabel(Text(verbatim: item.name), detail: itemQuantity(item))
                    }
                    Button(role: .destructive) { items.removeAll { $0.id == item.id } } label: {
                        Image(systemName: "minus.circle")
                            .frame(minWidth: 44, minHeight: 44)
                            .foregroundStyle(Theme.alert)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove \(item.name)"))
                    .padding(.trailing, GroupedListSpec.rowInset)
                }
                .groupedRowHairline()
            }
            GroupedRow.action(Text("Add food"), systemImage: "plus", identifier: "nutrition.addFood") { isAdding = true }
                .disabled(items.count >= Self.maximumItems || !model.online)
        }
        .disabled(mealDetailsLocked)
    }

    private func itemQuantity(_ item: NutritionDraftItem) -> Text {
        let quantity = item.selection.quantity ?? 0
        let household = "\(NutritionDisplay.number(quantity, locale: locale)) \(item.displayUnit)"
        if let millilitersPerUnit = item.millilitersPerUnit {
            let volume = NutritionDisplay.number(quantity * millilitersPerUnit, locale: locale)
            return Text(verbatim: "\(household) · \(volume) mL")
        }
        if let gramsPerUnit = item.gramsPerUnit {
            let weight = NutritionDisplay.number(quantity * gramsPerUnit, locale: locale)
            return Text(verbatim: "\(household) · \(weight) g")
        }
        return Text(verbatim: household)
    }

    private func save() async {
        guard !busy else { return }
        busy = true
        failure = nil
        requestConflict = false
        defer { busy = false }
        do {
            try model.requireMealWrite()
            // What goes out: an untouched saved row is only its `item_id`, so a stored quantity never blocks a save.
            guard Self.writableQuantities(items.map(\.request)) else { throw NutritionInputError.invalidNumber }
            if let saved {
                let patch = NutritionMealPatch(revision: saved.revision, consumedAt: consumedAt, mealType: type.rawValue,
                                               name: name, notes: notes, items: items.map(\.request))
                _ = try await api.updateNutritionMeal(saved.id, patch)
                model.catalogUsageChanged()
            } else {
                let draft = request ?? Self.mealWrite(consumedAt: consumedAt, timezone: model.timezone, mealType: type,
                                                      name: name, notes: notes, items: items)
                do {
                    _ = try await model.create(draft)
                } catch {
                    if model.pending == draft {
                        // A definitive rejection unfreezes the rows (a later save is a new request); only an ambiguous
                        // failure keeps the request ID and payload for Retry save.
                        request = model.pendingNeedsResubmission ? draft : Self.retainedRequest(draft, after: error)
                        if request == nil { model.discardRejected(draft) }
                    }
                    throw error
                }
            }
            try model.needsCurrentAccount()
            // `nutrition_food_logged`, deduplicated per save (rows of the saved meal have no context).
            for event in NutritionLogContext.loggedEvents(items) { env.analytics.track(event) }
            finished()
        } catch {
            let status = (error as? APIError)?.status
            patchNotFound = status == 404 && saved != nil
            requestConflict = status == 409 && saved == nil
            if status == 409, saved != nil {
                conflict = true
                failure = String(localized: "This meal changed elsewhere. Load the latest version to review your edits.")
            } else if !error.isCancellation {
                failure = error.localizedDescription
            }
        }
    }

    nonisolated static func mealWrite(consumedAt: Date, timezone: String, mealType: NutritionMealType,
                                     name: String, notes: String, items: [NutritionDraftItem]) -> NutritionMealWrite {
        NutritionMealWrite(clientRequestId: UUID(), consumedAt: consumedAt, timezone: timezone, mealType: mealType.rawValue,
                           inputMethod: items.first?.inputMethod ?? "manual_entry", name: name, notes: notes, items: items.map(\.request))
    }

    private func reload() async {
        guard let current = saved, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            let latest = try await model.reconcileMeal(current)
            saved = latest
            consumedAt = latest.consumedAt
            type = NutritionMealType(rawValue: latest.mealType) ?? .other
            name = latest.name
            notes = latest.notes
            items = latest.items.map(NutritionDraftItem.init)
            conflict = false
            failure = nil
        } catch {
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func delete() async {
        guard let saved, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try model.needsCurrentAccount()
            try await api.deleteNutritionMeal(saved.id)
            try model.needsCurrentAccount()
            model.catalogUsageChanged()
            finished()
        } catch {
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }
}

extension NutritionDraftItem {
    mutating func applyQuantity(_ quantity: String, locale: Locale) throws {
        guard let value = try NutritionServingPreview.parseQuantity(quantity, locale: locale) else {
            throw NutritionInputError.invalidNumber
        }
        if value != selection.quantity {
            if selection.itemId != nil, portionLabel != nil {
                selection.language = NutritionCatalogLocale(locale: locale).language
            }
            selection.itemId = nil
            selection.quantity = value
        }
    }
}

private struct NutritionDraftQuantityView: View {
    @Binding var item: NutritionDraftItem
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var quantity = ""
    @State private var failure: String?

    var body: some View {
        SubpageScaffold(Text(verbatim: item.name)) {
            VStack(spacing: GroupedListSpec.groupSpacing) {
                GroupedCard {
                    NutritionInputRow(title: Text("Quantity"), value: $quantity, numeric: true)
                    GroupedRow.value(Text("Unit"), value: Text(verbatim: item.displayUnit))
                }
                if let failure { InlineMessage(message: failure, systemImage: "exclamationmark.circle") }
                PillButton(Text("Apply quantity")) {
                    do {
                        try item.applyQuantity(quantity, locale: locale)
                        dismiss()
                    } catch {
                        failure = error.localizedDescription
                    }
                }
            }
        }
        .onAppear { quantity = item.selection.quantity.map { NutritionDisplay.editableQuantity($0, locale: locale) } ?? "" }
    }
}

struct NutritionInputRow: View {
    let title: Text
    @Binding var value: String
    var numeric = false
    var time = false

    var body: some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.detailGap) {
            title.font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
            TextField("", text: $value)
                .font(.ryft(.callout))
                .foregroundStyle(Theme.textPrimary)
                .keyboardType(time ? .numbersAndPunctuation : numeric ? .decimalPad : .default)
                .accessibilityLabel(title)
        }
        .nutritionField()
    }
}

extension View {
    func nutritionField() -> some View {
        padding(.horizontal, GroupedListSpec.rowInset)
            .padding(.vertical, GroupedListSpec.detailGap)
            .frame(minHeight: GroupedListSpec.rowMinHeight)
            .groupedRowHairline()
    }
}
