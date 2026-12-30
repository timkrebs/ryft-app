import AVFoundation
import SwiftUI
import VisionKit
import Vision

struct NutritionFoodPicker: View {
    private enum Lookup: Hashable {
        case name(String), barcode(String)

        var inputMethod: String { if case .barcode = self { "barcode" } else { "manual_search" } }

        /// `nutrition_food_logged` → `entry_point`: anything added from a barcode's result is `barcode`.
        func entryPoint(quickAdd: Bool) -> AnalyticsNutritionEntryPoint {
            if case .barcode = self { return .barcode }
            return quickAdd ? .quickAddButton : .detailSheet
        }

        /// `nutrition_search_completed`'s lookup and length bucket: the length only, never the text.
        var searchTokens: (AnalyticsSearchLookup, AnalyticsQueryLength) {
            switch self {
            case .name(let name): return (.name, AnalyticsQueryLength(characters: name.count))
            case .barcode(let code): return (.barcode, AnalyticsQueryLength(characters: code.count))
            }
        }
    }

    private struct SearchTask: Hashable {
        let lookup: Lookup?
        let retry: Int
        let language: String
        let market: String?
    }

    private struct FoodRoute: Hashable {
        let food: NutritionFoodMatch
        let inputMethod: String
        /// Where an Add to meal from this detail counts as added (an Edit amount keeps the quick add's).
        let entryPoint: AnalyticsNutritionEntryPoint
        var editingID: UUID?
    }

    private struct QuickAddition {
        let itemID: UUID
        let route: FoodRoute
    }

    private static let debounce: Duration = .milliseconds(300)
    private static let queryLength = 2...100
    private static let pageSize = 20
    private static let quickAdditionNoticeDuration: Duration = .seconds(10)

    let model: NutritionDiaryModel
    let api: APIClient
    @Binding var initialFood: NutritionFoodMatch?
    @Binding var items: [NutritionDraftItem]
    private let mealType: Binding<NutritionMealType>?
    private let mealTypeDisabled: Bool
    let onBack: () -> Void
    let review: () -> Void

    @State private var query = ""
    @State private var barcode = ""
    @State private var searchesBarcode: Bool
    @Environment(\.directionDiary) private var direction
    private let opensScanner: Bool
    private let startsWithBarcode: Bool
    private let scanSaved: (() -> Void)?
    private let searchMemory: FuelSearchMemory?
    @State private var didPresent = false
    @State private var scanFeedback = 0
    @State private var cameraCode: String?
    @State private var barcodeMode = false
    @State private var copying = false
    @State private var scanner = false
    @State private var detail: FoodRoute?
    @State private var quickAddition: QuickAddition?
    @State private var quickAddFeedback = 0
    @State private var createsFood = false
    @State private var matches: [NutritionFoodMatch] = []
    @State private var nextOffset: Int?
    @State private var barcodeResult: NutritionBarcodeResult?
    @State private var resultFor: Lookup?
    @State private var requestID = UUID()
    @State private var loadingMore = false
    @State private var offlineRows: [FuelOfflineFood] = []
    @State private var offlineOwner: NutritionDiaryCache.Scope?
    @State private var failure: String?
    @State private var cameraFailure: String?
    @State private var mealPhoto = MealPhotoPickerPresentation()
    @State private var retry = 0
    /// The search last reported as `nutrition_search_completed`: the page's `.task(id:)` restarts the same search when it
    /// reappears (Back, Add to meal, Edit amount, Create private food), and that isn't a new one. A Retry is (`retry`).
    @State private var reportedSearch: SearchTask?
    @FocusState private var editing: Bool
    @Environment(\.locale) private var locale
    @Environment(\.appEnvironment) private var env

    init(model: NutritionDiaryModel, api: APIClient, initialFood: Binding<NutritionFoodMatch?>,
         items: Binding<[NutritionDraftItem]>, mealType: Binding<NutritionMealType>? = nil, mealTypeDisabled: Bool = false,
         startsWithBarcode: Bool = false, opensScanner: Bool = false, scanSaved: (() -> Void)? = nil,
         searchMemory: FuelSearchMemory? = nil, onBack: @escaping () -> Void, review: @escaping () -> Void) {
        self.model = model
        self.api = api
        _initialFood = initialFood
        _items = items
        self.mealType = mealType
        self.mealTypeDisabled = mealTypeDisabled
        self.opensScanner = opensScanner
        self.startsWithBarcode = startsWithBarcode
        self.scanSaved = scanSaved
        self.searchMemory = searchMemory
        if !opensScanner && !startsWithBarcode { _query = State(initialValue: searchMemory?.query ?? "") }
        _searchesBarcode = State(initialValue: startsWithBarcode)
        self.onBack = onBack
        self.review = review
    }

    private var catalogLocale: NutritionCatalogLocale { NutritionCatalogLocale(locale: locale) }

    private var selectedIDs: Set<UUID> { Set(items.compactMap(\.selection.foodId)) }
    private var typedName: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canAdd: Bool { !model.isReadOnly && items.count < NutritionMealEditor.maximumItems && model.online }
    private var lookup: Lookup? {
        guard model.online, !direction || !scanner else { return nil }
        if searchesBarcode {
            guard FuelBarcodeCheck.valid(barcode) else { return nil }
            return .barcode(barcode)
        }
        guard Self.queryLength.contains(typedName.unicodeScalars.count) else { return nil }
        return .name(typedName)
    }

    var body: some View {
        if let food = initialFood {
            NutritionFoodDetailView(model: model, food: food, inputMethod: "manual_search", entryPoint: .suggestion,
                                    mealType: mealType, mealTypeDisabled: mealTypeDisabled,
                                    onBack: onBack, onAdded: { initialFood = nil }, selected: append)
        } else if direction {
            directionSearch
        } else {
            searchPage
        }
    }

    private var directionSearch: some View {
        let task = SearchTask(lookup: lookup, retry: retry, language: catalogLocale.language, market: catalogLocale.market)
        let photoContext = MealPhotoPickerPresentation.Context(
            diary: model, mealType: mealType?.wrappedValue, mealTypeDisabled: mealTypeDisabled, locale: catalogLocale,
            saved: {
                if items.isEmpty && !mealTypeDisabled { (scanSaved ?? onBack)() } else { review() }
            })
        return ScrollViewReader { reader in
            directionPage(photoContext: photoContext, task: task)
                .onChange(of: resultFor) { _, result in
                    guard case .name = result, let anchor = searchMemory?.anchor,
                          matches.contains(where: { $0.id == anchor }) else { return }
                    reader.scrollTo(anchor, anchor: .center)
                }
        }
    }

    private func directionPage(photoContext: MealPhotoPickerPresentation.Context, task: SearchTask) -> some View {
        FuelEditorPage(title: Text("Search foods"), back: onBack) {
            if let mealType {
                HStack(spacing: 8) {
                    Text("Meal type").directionText(.bodyMStrong).accessibilityHidden(true)
                    Spacer(minLength: 0)
                    Picker("Meal type", selection: mealType) {
                        ForEach(NutritionMealType.allCases) { slot in
                            Text((FuelSlot(rawValue: slot.rawValue) ?? .other).title, tableName: "Direction").tag(slot)
                        }
                    }
                    .labelsHidden().pickerStyle(.menu).disabled(mealTypeDisabled)
                    .tint(DirectionColor.carbon).frame(minHeight: 44)
                }
                .padding(.horizontal, 16).frame(minHeight: 52)
                .background(DirectionColor.pure, in: RoundedRectangle(cornerRadius: 18))
            }
            directionSearchControls
            if model.isReadOnly {
                Text("fuel_read_only_meals", tableName: "Direction").directionText(.bodyM)
                    .accessibilityIdentifier("fuel.search.readOnly")
            }
            if !searchesBarcode, typedName.isEmpty, canAdd {
                Button {
                    editing = false
                    copying = true
                } label: {
                    Label("Copy from diary", systemImage: "doc.on.doc")
                        .directionText(.bodyMStrong).frame(maxWidth: .infinity, minHeight: 44)
                        .background(DirectionColor.pure, in: Capsule())
                }
                .buttonStyle(DirectionPressStyle())
                .foregroundStyle(DirectionColor.carbon)
                .accessibilityIdentifier("fuel.copy.open")
            }
            if items.count >= NutritionMealEditor.maximumItems {
                GroupFooter(Text("A meal can contain up to \(NutritionMealEditor.maximumItems) foods."))
            }
            if !searchesBarcode, typedName.isEmpty, model.online, model.hasCurrentAccount {
                FuelShelfView(recent: model.recentFoods, known: model.sessionFoods, selectedIDs: selectedIDs,
                              open: openShelfFood, add: addShelfFood)
                    .disabled(!canAdd)
            }
            searchResults
            Button { editing = false; createsFood = true } label: {
                HStack {
                    DirectionIconView(.plus).accessibilityHidden(true)
                    Text("fuel_diary_private", tableName: "Direction").directionText(.bodyMStrong)
                }.frame(minHeight: 48)
            }.disabled(!canAdd)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !items.isEmpty {
                VStack(spacing: 0) {
                    if let addition = quickAddition {
                        quickControls(addition)
                    }
                    FuelDraftBar(items: items) { editing = false; review() }
                }
                .background(DirectionColor.pure)
            }
        }
        .onChange(of: query) { _, value in searchMemory?.update(value) }
        .navigationDestination(isPresented: $copying) {
            FuelCopyMeal(model: model, api: api, room: NutritionMealEditor.maximumItems - items.count,
                         close: { copying = false }) { copied in
                guard canAdd, model.hasCurrentAccount, items.count + copied.count <= NutritionMealEditor.maximumItems else { return }
                items.append(contentsOf: copied)
                copying = false
                review()
            }
        }
        .modifier(DirectionNutritionScanner(isPresented: $scanner, context: photoContext, api: api,
                                             startsWithBarcode: barcodeMode, onBarcode: receiveCode, manual: {
            searchesBarcode = true
            barcode = ""
            editing = true
        }, search: focusPhotoSearch, cancel: {
            if opensScanner && !editing && query.isEmpty && barcode.isEmpty { onBack() }
        }))
        .sensoryFeedback(.success, trigger: scanFeedback)
        .task(id: model.offlineFoodScope) {
            offlineOwner = model.offlineFoodScope
            offlineRows = model.offlineDiaryFoods()
        }
        .onAppear {
            guard opensScanner, !didPresent, model.hasCurrentAccount else { return }
            didPresent = true
            barcodeMode = startsWithBarcode
            scanner = true
        }
        .task(id: task) {
            if task.lookup != nil, task.lookup == resultFor, failure == nil { return }
            await search(task)
        }
        .task(id: quickAddition?.itemID) {
            guard let id = quickAddition?.itemID,
                  (try? await Task.sleep(for: Self.quickAdditionNoticeDuration)) != nil else { return }
            if quickAddition?.itemID == id { quickAddition = nil }
        }
        .sensoryFeedback(.selection, trigger: quickAddFeedback)
        .navigationDestination(item: $detail) { entry in
            let starting = items.first { $0.id == entry.editingID }?.selection
            NutritionFoodDetailView(model: model, food: entry.food, inputMethod: entry.inputMethod,
                                    entryPoint: entry.entryPoint, startingSelection: starting,
                                    mealType: mealType, mealTypeDisabled: mealTypeDisabled,
                                    onBack: { detail = nil }, onAdded: {
                detail = nil
                if entry.inputMethod == "barcode" { review() }
            }) { item in
                guard let id = entry.editingID else { return append(item) }
                guard model.hasCurrentAccount, let index = items.firstIndex(where: { $0.id == id }) else { return false }
                var replacement = item
                replacement.id = id
                items[index] = replacement
                return true
            }
        }
        .navigationDestination(isPresented: $createsFood) {
            FuelManualFood(model: model, api: api, close: { createsFood = false }) { item in
                if append(item) {
                    createsFood = false
                    review()
                }
            }
        }
    }

    private func openShelfFood(_ food: NutritionFoodMatch) {
        guard model.hasCurrentAccount, canAdd else { return }
        editing = false
        detail = FoodRoute(food: food, inputMethod: "manual_search", entryPoint: .suggestion)
    }

    private func addShelfFood(_ food: NutritionFoodMatch) {
        guard let choice = food.quickSelection, canAdd, model.hasCurrentAccount else { return }
        editing = false
        var item = choice.draft(food: food, inputMethod: "manual_search", language: catalogLocale.language)
        item.logContext = NutritionLogContext(.quickAddButton, lastUsed: food.lastUsedPortion)
        guard append(item) else { return }
        let route = FoodRoute(food: food, inputMethod: "manual_search", entryPoint: .quickAddButton, editingID: item.id)
        quickAddition = QuickAddition(itemID: item.id, route: route)
        quickAddFeedback += 1
    }

    private func barcodeChoice(_ result: NutritionBarcodeResult) -> FuelBarcodeChoice {
        FuelBarcodeChoice(result: result, selected: Set(items.compactMap(\.selection.foodId)))
    }

    private func receiveCode(_ value: String) {
        guard model.hasCurrentAccount, FuelMeasure.isCode(value) else { return }
        searchesBarcode = true
        editing = false
        cameraCode = value
        barcode = value
        resultFor = nil
        retry += 1
    }

    private var directionSearchControls: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: searchesBarcode ? "barcode" : "magnifyingglass").accessibilityHidden(true)
                if searchesBarcode {
                    TextField("Barcode digits", text: $barcode, prompt: Text("Barcode digits").foregroundColor(DirectionColor.muted))
                        .keyboardType(.numberPad).focused($editing)
                        .accessibilityIdentifier("nutrition.barcodeDigits")
                        .toolbar {
                            ToolbarItemGroup(placement: .keyboard) {
                                Spacer()
                                Button("Done") { editing = false }
                            }
                        }
                } else {
                    TextField("Search foods", text: $query, prompt: Text("Search foods").foregroundColor(DirectionColor.muted))
                        .focused($editing).autocorrectionDisabled().submitLabel(.search)
                        .accessibilityIdentifier("nutrition.foodQuery")
                }
                if !searchesBarcode, !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").frame(width: 44, height: 44)
                    }.accessibilityLabel(Text("Clear search"))
                }
                Button {
                    cameraCode = nil
                    searchesBarcode.toggle()
                } label: {
                    Image(systemName: searchesBarcode ? "magnifyingglass" : "barcode").frame(width: 44, height: 44)
                }
                .accessibilityLabel(searchesBarcode ? Text("Search foods") : Text("Barcode"))
                .accessibilityIdentifier("nutrition.barcodeMode")
            }
            .padding(.horizontal, 12).frame(minHeight: 52)
            .background(DirectionColor.pure, in: Capsule())
            Button {
                editing = false
                barcodeMode = searchesBarcode
                scanner = true
            } label: {
                Label {
                    Text("fuel_scan_action", tableName: "Direction")
                } icon: { Image(systemName: "viewfinder") }
                .directionText(.bodyMStrong).frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(DirectionColor.pure).background(DirectionColor.scoreSurface, in: Capsule())
            }
            .accessibilityIdentifier("direction.food.scan")
        }
        .buttonStyle(.plain)
        .foregroundStyle(DirectionColor.carbon)
    }

    private var searchPage: some View {
        let task = SearchTask(lookup: lookup, retry: retry, language: catalogLocale.language, market: catalogLocale.market)
        let photoContext = MealPhotoPickerPresentation.Context(
            diary: model, mealType: mealType?.wrappedValue, mealTypeDisabled: mealTypeDisabled, locale: catalogLocale,
            saved: {
                if items.isEmpty && !mealTypeDisabled { onBack() }
            })
        return SubpageScaffold(Text("Add food"), navigation: .back(.perform({
            editing = false
            onBack()
        }))) {
            if !items.isEmpty {
                PillButton(Text("Review"), style: .secondary, size: .compact) {
                    editing = false
                    review()
                }
                .accessibilityIdentifier("nutrition.reviewMeal")
            }
        } content: {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                searchControls
                MealPhotoPickerNotice(presentation: mealPhoto, search: focusPhotoSearch)
                if !items.isEmpty {
                    Text("Foods in meal: \(items.count)")
                        .font(.ryft(.caption))
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityIdentifier("nutrition.selectionCount")
                }
                if let quickAddition { addedNotice(quickAddition) }
                if items.count >= NutritionMealEditor.maximumItems {
                    GroupFooter(Text("A meal can contain up to \(NutritionMealEditor.maximumItems) foods."))
                }
                if let cameraFailure { InlineMessage(message: cameraFailure, systemImage: "exclamationmark.circle") }
                searchResults
                if lookup == nil || (resultFor == lookup && matches.isEmpty) {
                    GroupedCard {
                        MealPhotoPickerEntry(presentation: mealPhoto, context: photoContext) {
                            editing = false
                            cameraFailure = nil
                        }
                        GroupedRow.push(Text("Create private food"), icon: "plus") {
                            editing = false
                            createsFood = true
                        }
                    }
                    .disabled(!canAdd)
                }
            }
        }
        .modifier(MealPhotoPickerPresenter(presentation: mealPhoto, context: photoContext, api: api,
                                            onSearch: focusPhotoSearch, onCameraFailure: { cameraFailure = $0 }))
        .onChange(of: query) { mealPhoto.clearNotice() }
        .onChange(of: barcode) { mealPhoto.clearNotice() }
        .defaultFocus($editing, true)
        .task(id: task) { await search(task) }
        .task(id: quickAddition?.itemID) {
            guard let id = quickAddition?.itemID,
                  (try? await Task.sleep(for: Self.quickAdditionNoticeDuration)) != nil else { return }
            if quickAddition?.itemID == id { quickAddition = nil }
        }
        .sensoryFeedback(.selection, trigger: quickAddFeedback)
        .navigationDestination(item: $detail) { entry in
            let starting = items.first { $0.id == entry.editingID }?.selection
            let close = { detail = nil }
            NutritionFoodDetailView(model: model, food: entry.food, inputMethod: entry.inputMethod,
                                    entryPoint: entry.entryPoint, startingSelection: starting,
                                    mealType: mealType, mealTypeDisabled: mealTypeDisabled,
                                    onBack: close, onAdded: close) { item in
                guard let id = entry.editingID else { return append(item) }
                guard model.hasCurrentAccount, let index = items.firstIndex(where: { $0.id == id }) else { return false }
                var replacement = item
                replacement.id = id
                items[index] = replacement
                return true
            }
        }
        .navigationDestination(isPresented: $createsFood) {
            NutritionCustomFoodView(model: model, api: api) { item in
                append(item)
                createsFood = false
            }
        }
        .sheet(isPresented: $scanner) {
            scannerContent.presentedRoot()
        }
    }

    private func focusPhotoSearch() {
        searchesBarcode = false
        editing = true
    }

    private var searchControls: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
            HStack(spacing: Theme.Metrics.itemSpacing) {
                if searchesBarcode {
                    GroupedCard {
                        NutritionInputRow(title: Text("Barcode digits"), value: $barcode, numeric: true)
                            .focused($editing)
                    }
                } else {
                    SearchField(text: $query, prompt: Text("Search foods"), identifier: "nutrition.foodQuery", focus: $editing)
                        .onSubmit { editing = false }
                }
                CircleButton(systemImage: searchesBarcode ? "magnifyingglass" : "barcode",
                             accessibilityLabel: searchesBarcode ? Text("Search foods") : Text("Barcode")) {
                    cameraFailure = nil
                    searchesBarcode.toggle()
                }
                .accessibilityIdentifier("nutrition.barcodeMode")
            }
            if searchesBarcode && DataScannerViewController.isSupported {
                GroupedCard {
                    GroupedRow.action(Text("Scan barcode"), systemImage: "barcode.viewfinder") {
                        Task { await beginScanner() }
                    }
                }
            }
        }
    }

    @ViewBuilder private var searchResults: some View {
        if direction && searchesBarcode && !barcode.isEmpty && !FuelBarcodeCheck.valid(barcode) {
            if !editing || barcode.count >= 14 {
                Text("Check the barcode digits.").directionText(.bodyM)
            }
        } else if direction && searchesBarcode && !model.online,
                  let match = model.offlineBarcodeSummary(code: barcode, locale: catalogLocale),
                  model.isReadOnly || mealTypeDisabled || FuelOfflineFood(match) == nil {
            FuelCachedBarcode(match: match)
        } else if direction && !model.online, let owner = model.offlineFoodScope, offlineOwner == owner, !mealTypeDisabled {
            let cached = model.offlineCatalogFoods(code: searchesBarcode ? barcode : nil, locale: catalogLocale)
            let choices = FuelOfflineFood.filtered(searchesBarcode ? cached : offlineRows + cached,
                                                  query: searchesBarcode ? "" : typedName, locale: locale)
            FuelOfflineFoods(foods: choices) { food in
                guard model.offlineFoodScope == owner, items.count < NutritionMealEditor.maximumItems else { return }
                if searchesBarcode {
                    guard model.offlineCatalogFoods(code: barcode, locale: catalogLocale).contains(food) else { return }
                } else {
                    guard model.offlineDiaryFoods().contains(food)
                        || model.offlineCatalogFoods(code: nil, locale: catalogLocale).contains(food) else { return }
                }
                editing = false
                items.append(food.draft(barcode: searchesBarcode))
                // Keep the list available for the next food. The existing Review action shows the count.
                quickAddFeedback += 1
            }
            .disabled(model.isReadOnly || items.count >= NutritionMealEditor.maximumItems)
        } else if direction && !model.online && searchesBarcode && !barcode.isEmpty {
            Text("You’re offline. Keep this screen open to look up the barcode when you reconnect.")
                .directionText(.bodyM)
                .accessibilityIdentifier("fuel.barcode.offline")
        } else if !model.online {
            GroupFooter(Text("Connect to the internet to search the food catalog."))
        } else if !searchesBarcode && typedName.unicodeScalars.count > Self.queryLength.upperBound {
            GroupFooter(Text("Use up to \(Self.queryLength.upperBound) characters to search."))
        } else if let lookup {
            if resultFor != lookup {
                ProgressView().accessibilityLabel(Text("Searching foods"))
            } else {
                if direction, searchesBarcode, let barcodeResult, failure == nil {
                    FuelBarcodeMatches(choice: barcodeChoice(barcodeResult), open: { food in
                        guard canAdd, model.hasCurrentAccount else { return }
                        editing = false
                        open(food, lookup: lookup)
                    }, search: focusPhotoSearch, rescan: {
                        editing = false
                        barcodeMode = true
                        scanner = true
                    }, canAdd: canAdd)
                } else if !matches.isEmpty {
                    GroupedCard(footer: barcodeFooter) {
                        ForEach(matches) { food in resultRow(food, lookup: lookup).id(food.id) }
                        if nextOffset != nil && failure == nil {
                            GroupedRow.action(Text("Load more foods"), systemImage: "chevron.down", busy: loadingMore) {
                                Task { await loadMore(lookup) }
                            }
                        }
                    }
                } else if failure == nil {
                    GroupFooter(Text("No matches"))
                }
                if let failure {
                    InlineMessage(message: failure, systemImage: "exclamationmark.circle", retry: {
                        if nextOffset != nil {
                            await loadMore(lookup)
                        } else {
                            resultFor = nil
                            retry += 1
                        }
                    })
                }
            }
        }
    }

    private func resultRow(_ food: NutritionFoodMatch, lookup: Lookup) -> some View {
        let inputMethod = lookup.inputMethod
        let choice = direction && inputMethod == "barcode" ? nil : food.quickSelection
        let amount = food.describedSelection?.summary(locale: locale) ?? ""
        let descriptions = [food.productDescription(), amount].filter { !$0.isEmpty }
        return HStack(spacing: 0) {
            Button {
                editing = false
                if direction, case .name = lookup { searchMemory?.anchor = food.id }
                open(food, lookup: lookup)
            } label: {
                if direction {
                    FuelProductLabel(food: food, selected: selectedIDs.contains(food.id))
                        .padding(.vertical, 8)
                } else {
                    GroupedRowLabel(Text(verbatim: food.name),
                                    detail: descriptions.isEmpty ? nil : Text(verbatim: descriptions.joined(separator: " · ")))
                }
            }
            .buttonStyle(.plain)
            .disabled(!model.online || (!model.isReadOnly && !canAdd))
            .accessibilityIdentifier("nutrition.food.\(food.id.uuidString.lowercased())")
            Button {
                guard canAdd, model.hasCurrentAccount else { return }
                if direction, case .name = lookup { searchMemory?.anchor = food.id }
                guard let choice else {
                    editing = false
                    open(food, lookup: lookup)
                    return
                }
                let entryPoint = lookup.entryPoint(quickAdd: true)
                var item = choice.draft(food: food, inputMethod: inputMethod, language: catalogLocale.language)
                item.logContext = NutritionLogContext(entryPoint, lastUsed: food.lastUsedPortion)
                append(item)
                quickAddition = QuickAddition(itemID: item.id,
                                              route: FoodRoute(food: food, inputMethod: inputMethod, entryPoint: entryPoint,
                                                               editingID: item.id))
                quickAddFeedback += 1
            } label: {
                Image(systemName: choice == nil ? "chevron.right" : "plus")
                    .frame(width: 44, height: 44)
                    .foregroundStyle(DirectionColor.carbon)
                    .background(DirectionColor.cloud, in: Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.textPrimary)
            .disabled(!canAdd)
            .accessibilityLabel(choice == nil ? Text("Choose an amount for \(food.name)") : Text("Add \(food.name)"))
            .accessibilityValue(Text(verbatim: amount))
            .accessibilityIdentifier("nutrition.quickAdd.\(food.id.uuidString.lowercased())")
            .padding(.trailing, GroupedListSpec.rowInset)
        }
        .groupedRowHairline()
    }

    private func quickControls(_ addition: QuickAddition) -> some View {
        HStack(spacing: 12) {
            Button {
                items.removeAll { $0.id == addition.itemID }
                quickAddition = nil
            } label: { Text("Undo").frame(minHeight: 44) }
            .accessibilityIdentifier("nutrition.undoQuickAdd")
            Button {
                editing = false
                detail = addition.route
                quickAddition = nil
            } label: { Text("Edit amount").frame(minHeight: 44) }
            .accessibilityIdentifier("nutrition.editQuickAdd")
        }
        .buttonStyle(DirectionPressStyle())
        .directionText(.bodyMStrong)
        .foregroundStyle(DirectionColor.carbon)
        .frame(maxWidth: .infinity, minHeight: 44)
        .onChange(of: addition.itemID, initial: true) {
            AccessibilityNotification.Announcement(String(localized: "Added \(addition.route.food.name) to meal. Undo available.")).post()
        }
    }

    private func addedNotice(_ addition: QuickAddition) -> some View {
        let name = addition.route.food.name
        return VStack(alignment: .trailing, spacing: ValueChipSpec.spacing) {
            UndoToast(message: String(localized: "Added \(name) to meal"),
                      announcement: String(localized: "Added \(name) to meal. Undo available."),
                      onUndo: {
                          items.removeAll { $0.id == addition.itemID }
                          quickAddition = nil
                      },
                      onDismiss: { quickAddition = nil },
                      undoIdentifier: "nutrition.undoQuickAdd")
            Button("Edit amount") {
                editing = false
                detail = addition.route
                quickAddition = nil
            }
            .ryftLink()
            .accessibilityIdentifier("nutrition.editQuickAdd")
        }
        .id(addition.itemID)
    }

    /// A search result opens its detail (the row, or "+" without a quick selection): `nutrition_food_opened` with its
    /// 1-based place in the list (plan, decision 9; not for Edit amount, nor the suggestion).
    /// A food that isn't in `matches` (any more) opens without the event: its rank is unknown, not 1.
    private func open(_ food: NutritionFoodMatch, lookup: Lookup) {
        if let index = matches.firstIndex(where: { $0.id == food.id }) {
            env.analytics.track(food.openedEvent(rank: index + 1))
        }
        detail = FoodRoute(food: food, inputMethod: lookup.inputMethod, entryPoint: lookup.entryPoint(quickAdd: false))
    }

    @discardableResult
    private func append(_ item: NutritionDraftItem) -> Bool {
        guard canAdd, model.hasCurrentAccount else { return false }
        items.append(item)
        return true
    }

    private var barcodeFooter: Text? {
        guard let barcodeResult else { return nil }
        if barcodeResult.truncated { return Text("Showing up to 20 matches. Check the brand and name before selecting.") }
        if barcodeResult.conflicted { return Text("Several foods share this barcode. Check the brand and name before selecting.") }
        return nil
    }

    @ViewBuilder private var scannerContent: some View {
        if DataScannerViewController.isAvailable {
            NutritionBarcodeScanner { value in
                editing = false
                barcode = value
                scanner = false
            } failed: {
                scanner = false
                cameraFailure = String(localized: "Camera scanning is unavailable. You can enter the barcode digits.")
            }
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) {
                Button("Close") { scanner = false }
                    .padding()
                    .background(.regularMaterial, in: Capsule())
            }
        } else {
            SubpageScaffold(Text("Barcode scanner"), navigation: .close(), isSheet: true) {
                GroupFooter(Text("Allow camera access in Settings or enter the barcode digits."))
            }
        }
    }

    private func beginScanner() async {
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        guard model.hasCurrentAccount, searchesBarcode else { return }
        if granted {
            editing = false
            scanner = true
        } else {
            cameraFailure = String(localized: "Allow camera access in Settings or enter the barcode digits.")
        }
    }

    private func search(_ task: SearchTask) async {
        let requested = task.lookup
        guard requested == lookup, !Task.isCancelled else { return }
        let id = UUID()
        requestID = id
        resultFor = nil
        matches = []
        nextOffset = nil
        barcodeResult = nil
        loadingMore = false
        failure = nil
        guard let requested else { return }
        do {
            if case .name = requested { try await Task.sleep(for: Self.debounce) }
            if case .barcode(let code) = requested, cameraCode != code { try await Task.sleep(for: Self.debounce) }
            try model.needsCurrentAccount()
            // `latency_ms`: from after the debounce to the result, what the person waits for.
            let clock = env.clock
            let started = clock.uptime()
            let count: Int
            switch requested {
            case .name(let name):
                let page = try await foodPage(name)
                try model.needsCurrentAccount()
                guard id == requestID, lookup == requested, !Task.isCancelled else { return }
                matches = page.foods
                nextOffset = page.nextOffset
                count = page.foods.count
            case .barcode(let code):
                let result = try await model.barcode(.init(barcode: code, market: catalogLocale.market))
                try model.needsCurrentAccount()
                guard id == requestID, lookup == requested, !Task.isCancelled else { return }
                barcodeResult = result
                matches = result.matches
                count = result.matches.count
                if direction, cameraCode == code, !scanner, !Task.isCancelled {
                    cameraCode = nil
                    if count > 0 { scanFeedback += 1 }
                    if canAdd, let hit = barcodeChoice(result).single {
                        open(hit, lookup: requested)
                    }
                }
            }
            resultFor = requested
            // The first page or the barcode's result only: a failure isn't completed, Load more isn't a new search,
            // and the same search restarted by the page reappearing was reported already.
            guard task != reportedSearch else { return }
            reportedSearch = task
            let (kind, length) = requested.searchTokens
            env.analytics.track(.nutritionSearchCompleted(lookup: kind, queryLength: length,
                                                          results: AnalyticsResultCount(count),
                                                          latency: AnalyticsLatency(clock.uptime() - started)))
        } catch {
            guard id == requestID, lookup == requested, !Task.isCancelled, !error.isCancellation else { return }
            failure = error.localizedDescription
            resultFor = requested
        }
    }

    private func loadMore(_ requested: Lookup) async {
        guard case .name(let name) = requested, lookup == requested, resultFor == requested,
              let nextOffset, !loadingMore else { return }
        let id = requestID
        loadingMore = true
        failure = nil
        defer { if id == requestID { loadingMore = false } }
        do {
            try model.needsCurrentAccount()
            let page = try await foodPage(name, offset: nextOffset)
            try model.needsCurrentAccount()
            guard id == requestID, lookup == requested, !Task.isCancelled else { return }
            let seen = Set(matches.map(\.id))
            matches += page.foods.filter { !seen.contains($0.id) }
            self.nextOffset = page.nextOffset
        } catch {
            if id == requestID, lookup == requested, !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func foodPage(_ name: String, offset: Int? = nil) async throws -> NutritionFoodSearchPage {
        try await model.searchFoods(.init(query: name, language: catalogLocale.language,
                                         market: catalogLocale.market, limit: Self.pageSize, offset: offset))
    }
}

private struct NutritionBarcodeScanner: UIViewControllerRepresentable {
    let found: (String) -> Void
    let failed: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(found: found) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean8, .ean13, .itf14])],
                                                   qualityLevel: .balanced, recognizesMultipleItems: false)
        controller.delegate = context.coordinator
        do { try controller.startScanning() } catch { Task { @MainActor in failed() } }
        return controller
    }

    func updateUIViewController(_: DataScannerViewController, context _: Context) {}

    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator _: Coordinator) {
        controller.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let found: (String) -> Void
        private var handled = false
        init(found: @escaping (String) -> Void) { self.found = found }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems _: [RecognizedItem]) {
            guard !handled, let label = addedItems.compactMap({ item -> String? in
                if case .barcode(let value) = item { return value.payloadStringValue }
                return nil
            }).first else { return }
            handled = true
            scanner.stopScanning()
            found(label)
        }
    }
}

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

    var body: some View {
        portionPage {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if loading { ProgressView() }
                if let failure {
                    InlineMessage(message: failure, systemImage: "exclamationmark.circle")
                    if detail == nil { PillButton(Text("Try again"), style: .secondary, busy: loading) { await load() } }
                }
                if let detail {
                    if direction {
                        HStack(spacing: 12) {
                            Image(systemName: inputMethod == "barcode" ? "barcode" : "fork.knife")
                                .font(.title2).frame(width: 56, height: 56)
                                .background(DirectionColor.nightDuration, in: RoundedRectangle(cornerRadius: 16))
                                .accessibilityHidden(true)
                            Text(displayName).directionText(.titleSection)
                        }
                    }
                    foodSummary(detail)
                    let portion = chosenPortion(detail)
                    let preview = servingPreview(detail, portion: portion)
                    if direction {
                        FuelServingTotals(values: preview?.amounts ?? [:])
                        if inputMethod == "barcode" {
                            Text("fuel_check_pack", tableName: "Direction").directionText(.captionMedium)
                        }
                    }
                    GroupedCard(Text("Amount")) {
                        amountControls(detail, portion: portion)
                        if let preview, portion?.volumeMl != nil, let volume = preview.volumeMl {
                            GroupedRow.value(Text("Volume"), value: NutritionDisplay.amount(volume, unit: "mL", locale: locale))
                        } else if let preview, portion != nil, let weight = preview.weightG {
                            GroupedRow.value(Text("Weight"), value: NutritionDisplay.amount(weight, unit: "g", locale: locale))
                        }
                    }
                    if let preview, !direction {
                        GroupedCard(Text("For this amount"), footer: Text("Estimated from the food catalog.")) {
                            ForEach(NutritionServingPreview.displayedNutrients) { nutrient in
                                GroupedRow.value(Text(verbatim: nutrient.title),
                                                 value: preview.amounts[nutrient].map {
                                                     NutritionDisplay.amount($0, unit: nutrient.unit, locale: locale)
                                                 } ?? Text("Unknown"))
                            }
                        }
                    } else if preview == nil {
                        GroupFooter(Text("Enter a quantity with an available measure."))
                    }
                    if let choice = Binding($chosenMealType) {
                        NutritionServingMealRow(mealType: choice)
                            .disabled(mealTypeDisabled)
                    }
                    if let addFailure {
                        InlineMessage(message: addFailure, systemImage: "exclamationmark.circle")
                    }
                    if !direction {
                        PillButton(startingSelection == nil ? Text("Add to meal") : Text("Apply amount")) {
                            add(detail, portion: portion, preview: preview)
                        }
                        .disabled(preview == nil)
                    }
                    if !detail.nutrients.isEmpty {
                        GroupedCard(Text("Catalog nutrients"), footer: Text("Values include their reference amount and unit.")) {
                            ForEach(Array(detail.nutrients.enumerated()), id: \.offset) { _, value in
                                let name = NutritionNutrient(catalogCode: value.code)?.title ?? value.code.replacingOccurrences(of: "_", with: " ").capitalized
                                GroupedRow.value(Text(verbatim: name),
                                                 value: Text(verbatim: "\(NutritionDisplay.number(value.amount)) \(value.unit) / " +
                                                             "\(NutritionDisplay.number(value.referenceAmount)) \(value.referenceUnit)"))
                            }
                        }
                    }
                    if !detail.sources.isEmpty {
                        GroupedCard(Text("Food data sources")) {
                            ForEach(detail.sources) { source in
                                GroupedRow.value(Text(verbatim: source.provider), value: Text(verbatim: source.licenseIdentifier),
                                                 detail: source.attribution.map { Text(verbatim: $0) })
                            }
                        }
                    }
                    if food.catalogIssueReport != nil {
                        PillButton(reported ? Text("Food issue reported") : Text("Report food issue"),
                                   style: .secondary, busy: reporting) { confirmsReport = true }
                            .disabled(reported)
                    }
                }
            }
        }
        .onAppear {
            if chosenMealType == nil { chosenMealType = mealChoice?.wrappedValue }
        }
        .task { await load() }
        .confirmationDialog("Report a catalog issue?", isPresented: $confirmsReport, titleVisibility: .visible) {
            Button("Send report") { Task { await reportIssue() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The report includes only the catalog item's identifier with your account. Your meal and search stay private.")
        }
    }

    @ViewBuilder private func portionPage<Content: View>(@ViewBuilder content: @escaping () -> Content) -> some View {
        if direction {
            FuelEditorPage(title: Text(inputMethod == "barcode" ? "fuel_product" : "fuel_portion", tableName: "Direction"),
                           back: onBack, content: content)
                .safeAreaInset(edge: .bottom) {
                    if let detail {
                        let portion = chosenPortion(detail)
                        let preview = servingPreview(detail, portion: portion)
                        if model.isReadOnly {
                            Text("fuel_read_only_meals", tableName: "Direction").directionText(.bodyM)
                                .padding(14).background(DirectionColor.cloud)
                        } else {
                            DirectionPrimaryButton(startingSelection == nil ? "fuel_add_food" : "fuel_apply_food") {
                                guard let preview, !model.isReadOnly, model.hasCurrentAccount else { return }
                                add(detail, portion: portion, preview: preview)
                            }
                            .disabled(preview == nil || !model.online).accessibilityIdentifier("direction.food.confirm")
                            .padding(14).background(DirectionColor.cloud)
                        }
                    }
                }
        } else {
            SubpageScaffold(Text(verbatim: displayName), navigation: .back(.perform(onBack))) { content() }
        }
    }

    @ViewBuilder private func foodSummary(_ detail: NutritionFoodDetail) -> some View {
        let subtitle = food.productDescription(detail: detail)
        if !subtitle.isEmpty || favorite != nil {
            HStack {
                if !subtitle.isEmpty {
                    Text(verbatim: subtitle)
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 0)
                if let favorite {
                    CircleButton(systemImage: favorite ? "star.fill" : "star",
                                 accessibilityLabel: favorite ? Text("Remove from favorites") : Text("Add to favorites")) {
                        Task { await changeFavorite(!favorite) }
                    }
                    .disabled(updatingFavorite || (!favorite && model.isReadOnly))
                    .accessibilityIdentifier("nutrition.food.favorite")
                }
            }
        }
    }

    private func amountControls(_ detail: NutritionFoodDetail, portion: NutritionFoodPortion?) -> some View {
        let grid = [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 240 : 90), spacing: ValueChipSpec.spacing)]
        return VStack(alignment: .leading, spacing: ValueChipSpec.spacing) {
            if !detail.sortedPortions.isEmpty {
                LazyVGrid(columns: grid, alignment: .leading, spacing: ValueChipSpec.spacing) {
                    ForEach(detail.sortedPortions) { option in
                        let id = option.id.uuidString
                        amountChip(Text(verbatim: option.chipLabel(language: language)), value: id, detail: detail,
                                   amount: catalogAmount(option))
                            .accessibilityIdentifier("nutrition.portion.\(option.portionKey ?? id.lowercased())")
                    }
                }
            }
            ValueChipGroup {
                if !direction || detail.nutrients.isEmpty || detail.densityGMl != nil || detail.nutrients.contains(where: { $0.referenceUnit == "g" }) {
                    amountChip(Text("Grams"), value: "g", detail: detail)
                        .accessibilityIdentifier("nutrition.measure.grams")
                }
                if detail.supportsVolume {
                    amountChip(Text("Milliliters"), value: "ml", detail: detail)
                        .accessibilityIdentifier("nutrition.measure.milliliters")
                }
            }
            if let portion { multiplierChips(for: portion) }
            quantityControl(household: portion != nil)
            if direction, portion == nil {
                FuelAmountScale(current: parsedQuantity, original: originalMetricAmount(detail)) { value in
                    servingAmount.quantity = NutritionDisplay.editableQuantity(value, locale: locale)
                    failure = nil
                }
            }
            if direction, portion == nil, ["g", "ml"].contains(servingAmount.measure) {
                FuelAmountChoices(unit: servingAmount.measure, quantity: parsedQuantity) { value in
                    servingAmount.quantity = NutritionDisplay.editableQuantity(value, locale: locale)
                    failure = nil
                }
            }
        }
        .padding(.horizontal, GroupedListSpec.rowInset)
        .padding(.vertical, GroupedListSpec.rowSpacing)
        .groupedRowHairline()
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

    private func amountChip(_ title: Text, value: String, detail: NutritionFoodDetail, amount: Text? = nil) -> some View {
        selectionChip(title, isSelected: servingAmount.measure == value, amount: amount) { choose(value, from: detail) }
    }

    private func multiplierChips(for portion: NutritionFoodPortion) -> some View {
        let columns = [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 120 : 62), spacing: ValueChipSpec.spacing)]
        return LazyVGrid(columns: columns, spacing: ValueChipSpec.spacing) {
            ForEach(NutritionServingPreview.householdMultipliers, id: \.self) { multiplier in
                let count = portion.quantity * multiplier
                let label = NutritionDisplay.number(multiplier, locale: locale)
                selectionChip(Text(verbatim: "\(label)×"), isSelected: parsedQuantity == count) {
                    servingAmount.quantity = NutritionDisplay.editableQuantity(count, locale: locale)
                    failure = nil
                }
                .disabled(!NutritionServingPreview.isValidQuantity(count))
                .accessibilityIdentifier("nutrition.quantity.multiplier.\(multiplier)")
            }
        }
    }

    private func selectionChip(_ title: Text, isSelected: Bool, amount: Text? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                title.font(.ryft(.callout)).fixedSize(horizontal: false, vertical: true)
                if let amount { amount.font(.ryft(.caption)).monospacedDigit() }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, ValueChipSpec.horizontalPadding)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, minHeight: Theme.Metrics.minHitTarget)
            .foregroundStyle(direction ? DirectionColor.carbon : (isSelected ? Theme.background : Theme.textPrimary))
            .background(direction ? (isSelected ? DirectionColor.volt : DirectionColor.cloud) : (isSelected ? Theme.textPrimary : Theme.surfaceRaised),
                        in: RoundedRectangle(cornerRadius: ValueChipSpec.height / 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func catalogAmount(_ portion: NutritionFoodPortion) -> Text? {
        if let ml = portion.volumeMl { return NutritionDisplay.amount(ml, unit: "mL", locale: locale) }
        if let grams = portion.weightG { return NutritionDisplay.amount(grams, unit: "g", locale: locale) }
        return nil
    }

    private func quantityControl(household: Bool) -> some View {
        let step = household ? NutritionServingPreview.householdStep
            : direction && inputMethod == "barcode" ? 25 : NutritionServingPreview.metricStep
        let current = parsedQuantity
        return HStack(spacing: ValueChipSpec.spacing) {
            CircleButton(systemImage: "minus", accessibilityLabel: Text("Decrease quantity")) { adjustQuantity(-step) }
                .disabled(current.map { $0 <= step } ?? true)
                .accessibilityIdentifier("nutrition.quantity.decrease")
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Quantity").font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
                    if direction, !household { Text(servingAmount.measure).directionText(.captionStrong) }
                }
                TextField("", text: $servingAmount.quantity)
                    .font(direction ? .title2.weight(.semibold) : .ryft(.callout))
                    .monospacedDigit()
                    .foregroundStyle(direction ? DirectionColor.carbon : Theme.textPrimary)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel(Text("Quantity"))
                    .accessibilityIdentifier("nutrition.quantity")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CircleButton(systemImage: "plus", accessibilityLabel: Text("Increase quantity")) { adjustQuantity(step) }
                .disabled(current.map { $0 > NutritionServingPreview.quantityLimits.upperBound - step } ?? true)
                .accessibilityIdentifier("nutrition.quantity.increase")
        }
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
        updatingFavorite = true
        failure = nil
        defer { updatingFavorite = false }
        do {
            try await model.setFavorite(enabled, foodID: food.id)
            favorite = enabled
            if let detail { model.recordFavorite(enabled, for: detail) }
        } catch {
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func chosenPortion(_ food: NutritionFoodDetail) -> NutritionFoodPortion? {
        food.sortedPortions.first { $0.id.uuidString == servingAmount.measure }
    }

    private func choose(_ choice: String, from food: NutritionFoodDetail) {
        guard choice != servingAmount.measure else { return }
        let before = servingPreview(food, portion: chosenPortion(food))
        servingAmount.measure = choice
        let portion = chosenPortion(food)
        if direction {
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
            if direction && addFailure == nil { submitted = true }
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
            servingAmount.load(result, editing: startingSelection, locale: locale)
            detail = result
            favorite = result.favorited ?? food.favorited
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

private struct NutritionServingMealRow: View {
    @Binding var mealType: NutritionMealType

    var body: some View {
        GroupedCard {
            GroupedRow.menu(Text("Meal type"), value: Text(verbatim: mealType.title), identifier: "nutrition.mealType") {
                NutritionMealType.picker(selection: $mealType)
            }
        }
    }
}

struct NutritionCustomFoodView: View {
    let model: NutritionDiaryModel
    let api: APIClient
    let selected: (NutritionDraftItem) -> Void

    @State private var name = ""
    @State private var brand = ""
    @State private var quantity = "100"
    @State private var nutrients: [NutritionNutrient: String] = [:]
    @State private var vegetables = ""
    @State private var fruit = ""
    @State private var nuts = ""
    @State private var meat = ""
    @State private var drink = 0
    @State private var busy = false
    @State private var failure: String?
    @State private var requestId = UUID()
    @State private var created: NutritionFoodDetail?
    @State private var submitting = false
    @State private var submitted = false

    var body: some View {
        SubpageScaffold(Text("Create private food")) {
            VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
                if let created {
                    GroupedCard(Text(verbatim: created.name)) {
                        NutritionInputRow(title: Text("Grams to log"), value: $quantity, numeric: true)
                        GroupedRow.action(submitted ? Text("Submitted for review") : Text("Submit to catalog for review"),
                                          systemImage: "paperplane", busy: busy) { submitting = true }
                            .disabled(submitted)
                    }
                    PillButton(Text("Add to meal")) { add(created) }
                } else {
                    fields
                    PillButton(Text("Save private food"), busy: busy) { await create() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                if let failure { InlineMessage(message: failure, systemImage: "exclamationmark.circle") }
            }
        }
        .confirmationDialog("Submit this food for review?", isPresented: $submitting, titleVisibility: .visible) {
            Button("Submit for review") { Task { await submit() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This sends the food record for catalog review. Your meal log stays private.")
        }
    }

    private var fields: some View {
        VStack(spacing: GroupedListSpec.groupSpacing) {
            GroupedCard(Text("Food details")) {
                NutritionInputRow(title: Text("Food name"), value: $name)
                NutritionInputRow(title: Text("Brand"), value: $brand)
            }
            GroupedCard(Text("Nutrients per 100 g"), footer: Text("Leave an amount blank when it is unknown.")) {
                ForEach(NutritionNutrient.allCases) { key in
                    NutritionInputRow(title: Text(verbatim: "\(key.title) (\(key.unit))"),
                                      value: Binding(get: { nutrients[key, default: ""] }, set: { nutrients[key] = $0 }), numeric: true)
                }
            }
            GroupedCard(Text("Food quality categories"), footer: Text("Enter the percentage of edible weight for each category you know.")) {
                NutritionInputRow(title: Text("Non-starchy vegetables (%)"), value: $vegetables, numeric: true)
                NutritionInputRow(title: Text("Whole fruit (%)"), value: $fruit, numeric: true)
                NutritionInputRow(title: Text("Nuts and legumes (%)"), value: $nuts, numeric: true)
                NutritionInputRow(title: Text("Red and processed meat (%)"), value: $meat, numeric: true)
                Picker("Sugary drink or juice", selection: $drink) {
                    Text("Unknown").tag(0)
                    Text("Yes").tag(1)
                    Text("No").tag(2)
                }
                .nutritionField()
            }
        }
        .disabled(busy)
    }

    private func create() async {
        guard !busy else { return }
        busy = true
        failure = nil
        defer { busy = false }
        do {
            try model.needsCurrentAccount()
            let values = try NutritionNutrient.allCases.compactMap { nutrient -> NutritionNutrientWrite? in
                guard let amount = try NutritionNumbers.parse(nutrients[nutrient, default: ""], in: 0...100_000) else { return nil }
                return .init(code: nutrient.rawValue, amount: amount, unit: nutrient.unit, referenceAmount: 100, referenceUnit: "g")
            }
            let weights = try [vegetables, fruit, nuts, meat].map { try NutritionNumbers.parse($0, in: 0...100).map { $0 / 100 } }
            guard weights.compactMap({ $0 }).reduce(0, +) <= 1.000_000_1 else { throw NutritionInputError.invalidNumber }
            let classification = NutritionQualityProfile(nonStarchyVegetableFraction: weights[0], wholeFruitFraction: weights[1],
                                                         nutsLegumesFraction: weights[2], redProcessedMeatFraction: weights[3],
                                                         sugaryDrink: drink == 0 ? nil : drink == 1)
            let request = NutritionCustomFood(clientRequestId: requestId, name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                                              brand: brand.trimmingCharacters(in: .whitespacesAndNewlines), nutrients: values,
                                              qualityProfile: weights.contains(where: { $0 != nil }) || drink != 0 ? classification : nil)
            let result = try await api.createNutritionFood(request)
            try model.needsCurrentAccount()
            model.addedFood(result)
            created = result
        } catch {
            if let status = (error as? APIError)?.status, status == 409 {
                requestId = UUID()
            }
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func submit() async {
        guard let created, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try model.needsCurrentAccount()
            let response = try await api.submitNutritionFood(.init(foodId: created.id, status: "submitted"))
            try model.needsCurrentAccount()
            submitted = response.status == "submitted"
            failure = nil
        } catch {
            if !error.isCancellation { failure = error.localizedDescription }
        }
    }

    private func add(_ created: NutritionFoodDetail) {
        do {
            guard let value = try NutritionServingPreview.parseQuantity(quantity, locale: .current) else {
                throw NutritionInputError.invalidNumber
            }
            var item = NutritionDraftItem(name: created.name, inputMethod: "manual_entry",
                                          selection: .init(foodId: created.id, quantity: value, unit: "g"))
            item.logContext = NutritionLogContext(.privateFood)
            selected(item)
        } catch {
            failure = error.localizedDescription
        }
    }
}
