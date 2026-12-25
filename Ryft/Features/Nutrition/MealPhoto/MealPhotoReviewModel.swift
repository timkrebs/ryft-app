import Foundation
import Observation

@MainActor
@Observable
final class MealPhotoReviewModel {
    enum State: Equatable {
        case editing, saving, discarding, discardPending, discarded, saved
        case saveFailed(requestID: String?)
        case closed(ClosureReason, requestID: String?)
    }

    enum ClosureReason: Equatable {
        case expired, discarded, gone, noLongerOpen

        var message: LocalizedStringResource {
            switch self {
            case .expired: "This suggestion has expired."
            case .discarded: "This suggestion was discarded."
            case .gone: "This suggestion is gone."
            case .noLongerOpen: "This suggestion is no longer open."
            }
        }
    }

    enum SaveBlocker {
        case empty, tooManyRows, missingFood, invalidAmount, offline

        var message: LocalizedStringResource {
            switch self {
            case .empty: "Add a food to save a meal."
            case .tooManyRows: "Keep at most 50 foods in this meal."
            case .missingFood: "Choose a food for each item, or remove it."
            case .invalidAmount: "Check the amounts."
            case .offline: "Connect to the internet to save."
            }
        }
    }

    struct Estimate {
        let quantity: Double
        let unit: NutritionRecognitionUnit
    }

    struct Candidate: Identifiable {
        var id: UUID { foodID }
        let foodID: UUID
        let name: String
        let brand: String
        let matchConfidence: NutritionRecognitionConfidence
        let isPersonal: Bool
        let kcal: Double?
        fileprivate let proposedAmount: NutritionMealSelection?

        var needsCheck: Bool { matchConfidence == .low }

        fileprivate init(_ candidate: NutritionRecognitionCandidate) {
            foodID = candidate.foodId
            name = candidate.name
            brand = candidate.brand
            matchConfidence = candidate.matchConfidence.forReview
            isPersonal = candidate.matchBasis.contains(.personal)
            kcal = candidate.proposedPortion?.kcal
            proposedAmount = candidate.proposedPortion.map {
                .init(foodId: candidate.foodId, quantity: $0.quantity, unit: $0.unit, portionId: $0.portionId)
            }
        }
    }

    struct Row: Identifiable {
        let id: UUID
        let draftItemID: UUID?
        let label: String
        let kind: NutritionItemKind
        let estimate: Estimate?
        let assumptions: String
        let alternatives: [String]
        let candidates: [Candidate]
        let recognitionConfidence: NutritionRecognitionConfidence?
        let portionConfidence: NutritionRecognitionConfidence?
        fileprivate(set) var chosenCandidate: Candidate?
        fileprivate(set) var foodID: UUID?
        fileprivate(set) var foodName: String?
        fileprivate(set) var foodBrand: String?
        fileprivate(set) var amount: NutritionMealSelection?

        var needsCheck: Bool { recognitionConfidence == .low || portionConfidence == .low }
        var needsAmount: Bool { foodID != nil && amount?.quantity == nil }
        var amountPrompt: LocalizedStringResource? { needsAmount ? "Set the amount" : nil }

        fileprivate init(_ item: NutritionRecognitionItem) {
            id = item.id
            draftItemID = item.id
            label = item.label
            kind = item.kind == .drink ? .drink : .food
            estimate = Self.estimate(quantity: item.quantity, unit: item.unit)
            assumptions = item.assumptions.joined(separator: " · ")
            alternatives = item.alternatives
            recognitionConfidence = item.recognitionConfidence.forReview
            portionConfidence = item.portionConfidence.forReview
            candidates = item.candidates.map(Candidate.init)
            if let candidate = candidates.first { choose(candidate) }
        }

        fileprivate init(food: NutritionFoodMatch) {
            id = UUID()
            draftItemID = nil
            label = food.name
            kind = .food
            estimate = nil
            assumptions = ""
            alternatives = []
            recognitionConfidence = nil
            portionConfidence = nil
            candidates = []
            replace(with: food)
        }

        fileprivate mutating func choose(_ candidate: Candidate) {
            chosenCandidate = candidate
            foodID = candidate.foodID
            foodName = candidate.name
            foodBrand = candidate.brand
            amount = candidate.proposedAmount
        }

        fileprivate mutating func replace(with food: NutritionFoodMatch) {
            chosenCandidate = nil
            foodID = food.id
            foodName = food.name
            foodBrand = food.brand
            amount = nil
        }

        var validSelection: NutritionMealSelection? {
            guard let foodID, let amount, amount.foodId == foodID, let quantity = amount.quantity, let unit = amount.unit,
                  NutritionCatalogSelection(portionId: amount.portionId, quantity: quantity, unit: unit).isSupported
            else { return nil }
            return amount
        }

        private static func estimate(quantity: Double?, unit: NutritionRecognitionUnit?) -> Estimate? {
            guard let quantity, let unit else { return nil }
            switch unit {
            case .g, .ml, .l, .glass, .cup, .piece, .slice, .tbsp, .tsp, .bowl, .plate, .portion:
                return Estimate(quantity: quantity, unit: unit)
            default: return nil
            }
        }
    }

    struct UnitChoices {
        let metricUnits: [String]
        let portions: [NutritionFoodPortion]
    }

    private let session: MealPhotoSession
    private let connectivity: ConnectivityMonitor
    private let pendingDeletion: MealPhotoPendingDeletion?
    private let onDiscardStarted: () -> Void
    private let onSaved: (NutritionMeal) -> Void
    private let analytics: Analytics?
    private let analyticsSource: AnalyticsMealPhotoSource?
    private var originalContext: (consumedAt: Date?, timezone: String?, mealType: String?)
    @ObservationIgnored private var unitChoices: [UUID: UnitChoices] = [:]
    private var replayBody: Data?
    @ObservationIgnored private var leaveRequested = false
    @ObservationIgnored private var editedRows: Set<UUID> = []
    @ObservationIgnored private var submission: Submission?

    private struct Submission {
        let items: AnalyticsSmallCount
        let edits: AnalyticsSmallCount
        let analyticsPeriod: UUID?
    }

    let draftID: UUID
    let expiresAt: Date
    private(set) var language: String?
    private(set) var discardRequestID: String?
    private(set) var state: State
    private(set) var rows: [Row]
    private(set) var clarifications: [String]
    private(set) var consumedAt: Date?
    private(set) var timezone: String?
    private(set) var mealType: String?
    private(set) var hasEdits = false

    init(draft: NutritionRecognitionDraft, session: MealPhotoSession, connectivity: ConnectivityMonitor,
         pendingDeletion: MealPhotoPendingDeletion? = nil, onDiscardStarted: @escaping () -> Void = {},
         onSaved: @escaping (NutritionMeal) -> Void = { _ in },
         analytics: Analytics? = nil, analyticsSource: AnalyticsMealPhotoSource? = nil, initialState: State = .editing) {
        self.session = session
        self.connectivity = connectivity
        self.pendingDeletion = pendingDeletion
        self.onDiscardStarted = onDiscardStarted
        self.onSaved = onSaved
        self.analytics = analytics
        self.analyticsSource = analyticsSource
        draftID = draft.id
        expiresAt = draft.expiresAt
        language = draft.language
        originalContext = (draft.consumedAt, draft.timezone, draft.mealType)
        consumedAt = draft.consumedAt
        timezone = draft.timezone
        mealType = draft.mealType
        rows = draft.items.map(Row.init)
        clarifications = draft.clarifications
        state = initialState
        if initialState == .saved || initialState == .discarded || offersSearchInstead { clearSuggestion() }
    }

    var canEdit: Bool {
        switch state {
        case .editing, .saveFailed: replayBody == nil
        default: false
        }
    }

    var offersSearchInstead: Bool {
        if case .closed = state { return true }
        return false
    }

    var saveBlocker: SaveBlocker? {
        if rows.isEmpty { return .empty }
        if rows.count > 50 { return .tooManyRows }
        if rows.contains(where: { $0.foodID == nil }) { return .missingFood }
        if rows.contains(where: { $0.validSelection == nil }) { return .invalidAmount }
        if !connectivity.isOnline { return .offline }
        return nil
    }

    var canSave: Bool {
        switch state {
        case .editing, .saveFailed: saveBlocker == nil
        default: false
        }
    }

    /// A retry of an uncertain submission must keep its original bytes and draft ID.
    func permitsDirectionSave(at now: Date) -> Bool {
        canSave && (now < expiresAt || replayBody != nil)
    }

    var canDiscard: Bool {
        switch state {
        case .editing, .saveFailed: true
        default: false
        }
    }

    var saveFailureMessage: LocalizedStringResource {
        LocalizedStringResource("Couldn't save this meal. Your list is still here.", defaultValue: "Couldn’t save your meal. You still have your list.")
    }

    func chooseCandidate(_ foodID: UUID, for rowID: UUID) {
        guard canEdit, let index = rowIndex(rowID),
              let candidate = rows[index].candidates.first(where: { $0.foodID == foodID }),
              rows[index].chosenCandidate?.foodID != foodID else { return }
        rows[index].choose(candidate)
        markEdited(rowID)
    }

    func setAmount(_ amount: NutritionMealSelection?, for rowID: UUID) {
        guard canEdit, let index = rowIndex(rowID), let foodID = rows[index].foodID,
              amount?.foodId == nil || amount?.foodId == foodID else { return }
        let selection = amount.map {
            NutritionMealSelection(foodId: foodID, quantity: $0.quantity, unit: $0.unit, portionId: $0.portionId)
        }
        guard rows[index].amount != selection else { return }
        rows[index].amount = selection
        markEdited(rowID)
    }

    func removeRow(_ rowID: UUID) {
        guard canEdit, let index = rowIndex(rowID) else { return }
        rows.remove(at: index)
        markEdited(rowID)
    }

    func replaceFood(for rowID: UUID, with food: NutritionFoodMatch) {
        guard canEdit, let index = rowIndex(rowID) else { return }
        rows[index].replace(with: food)
        markEdited(rowID)
    }

    @discardableResult
    func addFood(_ food: NutritionFoodMatch) -> UUID? {
        guard canEdit, rows.count < 50 else { return nil }
        let row = Row(food: food)
        rows.append(row)
        markEdited(row.id)
        return row.id
    }

    func updateLogContext(consumedAt: Date? = nil, timezone: String? = nil, mealType: String? = nil) {
        guard canEdit else { return }
        let next = (consumedAt ?? self.consumedAt, timezone ?? self.timezone, mealType ?? self.mealType)
        guard next != (self.consumedAt, self.timezone, self.mealType) else { return }
        (self.consumedAt, self.timezone, self.mealType) = next
        hasEdits = true
    }

    /// Called when editing an amount. Applying a suggestion or switching candidate needs no catalog request.
    func loadUnitChoices(for rowID: UUID) async throws -> UnitChoices? {
        guard canEdit, let index = rowIndex(rowID), let foodID = rows[index].foodID else { return nil }
        if let choices = unitChoices[foodID] { return choices }
        let language = language ?? APIClient.acceptLanguage
        let choices = try await session.perform { api in
            let portions = try await api.nutritionFoodPortions(id: foodID, language: language)
            let food = try await api.nutritionFood(id: foodID, language: language)
            return UnitChoices(metricUnits: food.supportsVolume ? ["g", "ml"] : ["g"], portions: portions
                .filter(\.isSelectable).sorted { ($0.sortOrder ?? .max) < ($1.sortOrder ?? .max) })
        }
        try Task.checkCancellation()
        guard canEdit, let current = rowIndex(rowID), rows[current].foodID == foodID else { return nil }
        unitChoices[foodID] = choices
        return choices
    }

    func save() async {
        guard canSave else { return }
        state = .saving
        var attemptedBody: Data?
        let attempted = submission ?? Submission(
            items: AnalyticsSmallCount(rows.count), edits: AnalyticsSmallCount(editedRows.count),
            analyticsPeriod: analytics?.deferredPeriod(for: .mealPhoto(.discarded(analyticsSource))))
        do {
            let body: Data
            if let replayBody {
                body = replayBody
            } else {
                body = try await Self.encode(confirm())
            }
            attemptedBody = body
            let meal = try await session.perform { try await $0.confirmMealRecognition(id: draftID, encodedBody: body) }
            state = .saved
            submission = nil
            if let analyticsSource {
                let items = AnalyticsSmallCount(meal.items.count)
                analytics?.track(.mealPhoto(.saved(analyticsSource, items: items, edits: attempted.edits)),
                                 deferredFrom: attempted.analyticsPeriod)
            }
            clearSuggestion()
            onSaved(meal)
        } catch {
            if attemptedBody != nil, submission == nil, Self.mayHaveConfirmed(error) {
                submission = attempted
            }
            await handleSaveFailure(error, attemptedBody: attemptedBody)
        }
        if leaveRequested { await discard() }
    }

    func leave() async { await discard() }

    func discard() async {
        switch state {
        case .saving:
            leaveRequested = true
            return
        case .saved, .discarded, .discarding, .discardPending: return
        default: break
        }
        let submission = submission
        let reconcile = submission != nil
        self.submission = nil
        state = .discarding
        clearSuggestion()
        onDiscardStarted()
        let session = session, id = draftID
        let didFinish = { [weak self, analytics, analyticsSource, onSaved] (outcome: MealPhotoPendingDeletion.Resolution) in
            guard session.isCurrent else { return }
            self?.discardRequestID = nil
            switch outcome {
            case .saved(let meal):
                self?.state = .saved
                if let submission, let analyticsSource {
                    let items = meal.map { AnalyticsSmallCount($0.items.count) } ?? submission.items
                    analytics?.track(.mealPhoto(.saved(analyticsSource, items: items, edits: submission.edits)),
                                     deferredFrom: submission.analyticsPeriod)
                }
                if let meal { onSaved(meal) }
            case .discarded:
                self?.state = .discarded
                if reconcile {
                    analytics?.track(.mealPhoto(.discarded(analyticsSource)), deferredFrom: submission?.analyticsPeriod)
                }
            }
        }
        if !reconcile, session.isCurrent { analytics?.track(.mealPhoto(.discarded(analyticsSource))) }
        // Cleanup still runs when leaving cancelled the view's task.
        await Task { [self] in
            do {
                guard connectivity.isOnline else { throw URLError(.notConnectedToInternet) }
                didFinish(try await MealPhotoPendingDeletion.finish(id, session: session, reconcile: reconcile))
            } catch {
                discardRequestID = (error as? APIError)?.requestID
                state = .discardPending
                pendingDeletion?.enqueue(id, session: session, reconcile: reconcile, after: error, didFinish: didFinish)
            }
        }.value
    }

    private func confirm() -> NutritionRecognitionConfirm {
        let items = rows.compactMap { row -> NutritionRecognitionConfirmItem? in
            guard let selection = row.validSelection, let foodID = selection.foodId,
                  let quantity = selection.quantity, let unit = selection.unit else { return nil }
            return .init(draftItemId: row.draftItemID, foodId: foodID, quantity: quantity, unit: unit,
                         portionId: selection.portionId, language: language)
        }
        return .init(items: items, consumedAt: consumedAt == originalContext.consumedAt ? nil : consumedAt,
                     timezone: timezone == originalContext.timezone ? nil : timezone,
                     mealType: mealType == originalContext.mealType ? nil : mealType)
    }

    private static func mayHaveConfirmed(_ error: Error) -> Bool {
        guard let status = (error as? APIError)?.status else { return true }
        return status == 408 || (500..<600).contains(status)
    }

    private func handleSaveFailure(_ error: Error, attemptedBody: Data?) async {
        let response = error as? APIError
        switch (response?.status, response?.code) {
        case (409?, .recognitionNotOpen?):
            let reason = await closureReason()
            state = .closed(reason, requestID: response?.requestID)
            clearSuggestion()
        case (404?, _):
            state = .closed(.gone, requestID: response?.requestID)
            clearSuggestion()
        default:
            switch error {
            case APIError.transport, is URLError, is CancellationError:
                replayBody = attemptedBody ?? replayBody
            default:
                replayBody = nil
            }
            state = error.isCancellation ? .editing : .saveFailed(requestID: response?.requestID)
        }
    }

    private func closureReason() async -> ClosureReason {
        do {
            let state = try await session.perform { try await $0.mealRecognitionDraft(id: draftID).state }
            switch state {
            case .expired: return .expired
            case .discarded: return .discarded
            default: return .noLongerOpen
            }
        } catch {
            return (error as? APIError)?.status == 404 ? .gone : .noLongerOpen
        }
    }

    private func rowIndex(_ rowID: UUID) -> Int? { rows.firstIndex { $0.id == rowID } }

    private func markEdited(_ rowID: UUID) {
        editedRows.insert(rowID)
        hasEdits = true
    }

    private func clearSuggestion() {
        rows = []
        clarifications = []
        language = nil
        (consumedAt, timezone, mealType) = (nil, nil, nil)
        originalContext = (nil, nil, nil)
        replayBody = nil
        unitChoices = [:]
        editedRows = []
    }

    @concurrent
    private static func encode(_ confirm: NutritionRecognitionConfirm) async throws -> Data {
        try APIClient.jsonEncoder.encode(confirm)
    }
}

private extension NutritionRecognitionConfidence {
    var forReview: Self { self == .medium || self == .high ? self : .low }
}
