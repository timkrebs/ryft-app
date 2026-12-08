import CoreGraphics
import Foundation
import ImageIO
import Observation

@MainActor
@Observable
final class MealPhotoFlowModel {
    enum State {
        case idle, preparing
        case analysing(PreparedMealPhoto)
        case review(MealPhotoReviewModel)
        case message(Message)
        case route(Route)
    }

    enum Route: Equatable {
        case sourceChoice, sourceChoiceAfterConsentChange
        case aiConsent, healthConsent, plus, featureOff

        var message: LocalizedStringResource? {
            guard self == .sourceChoiceAfterConsentChange else { return nil }
            return "Take or choose the photo again."
        }
    }

    struct Message {
        enum Kind: Equatable {
            case noFood, failed, failedRetryable, offline, unavailable, quotaUsedUp
            case imageUnsupported, expired, unknownDraft, declined, freshPhotoRequired
        }

        enum Action: Equatable {
            case tryAgain, tryAnotherPhoto, searchInstead

            var title: LocalizedStringResource {
                switch self {
                case .tryAgain: "Try again"
                case .tryAnotherPhoto: "Try another photo"
                case .searchInstead: "Search instead"
                }
            }
        }

        let kind: Kind
        let requestID: String?
        let actions: [Action]

        var text: LocalizedStringResource {
            switch kind {
            case .noFood: "No food found in this photo."
            case .failed where actions.contains(.tryAnotherPhoto): "We couldn't tell what's in this photo."
            case .failed, .failedRetryable: "The photo couldn't be read this time."
            case .offline: "No connection. Check it and try again."
            case .unavailable: "Photo logging isn't available right now."
            case .quotaUsedUp: "Today's photo logs are used up."
            case .imageUnsupported: "This photo can't be used. Try another one."
            case .expired: "This suggestion has expired."
            case .unknownDraft: "Nothing could be recognised. You can log it by hand."
            case .declined: "Meal photos are turned off. You can turn them on in Profile → Privacy and data."
            case .freshPhotoRequired: "Take or choose the photo again."
            }
        }
    }

    private let session: MealPhotoSession
    private let connectivity: ConnectivityMonitor
    private let consumedAt: Date
    private let timezone: String
    private let mealType: String
    private let language: String
    typealias SendGate = @MainActor @Sendable () -> Bool
    private let canSend: SendGate
    private let upload: (Data, @escaping SendGate) async -> MealPhotoUploadOutcome
    private let pendingDeletion: MealPhotoPendingDeletion?
    private let analytics: Analytics?
    private let onDiscardStarted: () -> Void
    private let onSaved: (NutritionMeal) -> Void
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var operationID: UUID?
    @ObservationIgnored private var sourceAuthorization: (id: UUID, revision: String)?
    @ObservationIgnored private var tracksPhotoFlow = false
    @ObservationIgnored private var analyticsSource: AnalyticsMealPhotoSource?
    private var captured: CapturedPhoto?
    private(set) var state: State
    private(set) var hidesEntry = false

    private struct CapturedPhoto {
        let photo: PreparedMealPhoto
        let method: NutritionRecognitionInputMethod
        let revision: String
    }

    var photo: PreparedMealPhoto? {
        if case .analysing(let photo) = state { return photo }
        return captured?.photo
    }

    init(session: MealPhotoSession, connectivity: ConnectivityMonitor, consumedAt: Date, timezone: String,
         mealType: String, catalogLocale: NutritionCatalogLocale, pendingDeletion: MealPhotoPendingDeletion? = nil,
         analytics: Analytics? = nil,
         canSend: @escaping SendGate = { true }, upload: @escaping (Data, @escaping SendGate) async -> MealPhotoUploadOutcome,
         onDiscardStarted: @escaping () -> Void = {},
         onSaved: @escaping (NutritionMeal) -> Void = { _ in }, initialState: State = .idle) {
        self.session = session
        self.connectivity = connectivity
        self.consumedAt = consumedAt
        self.timezone = timezone
        self.mealType = mealType
        language = catalogLocale.language
        self.pendingDeletion = pendingDeletion
        self.analytics = analytics
        self.canSend = canSend
        self.upload = upload
        self.onDiscardStarted = onDiscardStarted
        self.onSaved = onSaved
        state = initialState
        if case .route(.featureOff) = initialState { hidesEntry = true }
    }

    func sourcePickerOpened() {
        tracksPhotoFlow = true
        track(.pickerOpened)
    }

    /// Records a departure while the picker or analysis still owns the terminal event.
    func trackAbandonment() {
        guard tracksPhotoFlow else { return }
        tracksPhotoFlow = false
        let source = analyticsSource
        analyticsSource = nil
        track(.discarded(source))
    }

    func libraryPickerFinished(hasSelection: Bool) {
        if !hasSelection { trackAbandonment() }
    }

    /// One source presentation, with the revision read before the camera or library opens.
    func authorizeSource() async -> UUID? {
        guard operation == nil, !hidesEntry else { return nil }
        let next: Message.Action?
        switch state {
        case .idle, .route(.sourceChoice), .route(.sourceChoiceAfterConsentChange): next = nil
        case .message(let message) where message.actions.contains(.tryAnotherPhoto): next = .tryAnotherPhoto
        default: return nil
        }
        dropPhoto()
        guard canSend(), session.isCurrent else { close(); return nil }
        guard connectivity.isOnline else { show(.offline, next: next); return nil }
        await run {
            do {
                let consent = try await self.readConsent()
                guard self.canSend(), self.session.isCurrent else { self.close(); return }
                guard consent?.choice == .granted, let revision = consent?.revision, !revision.isEmpty else {
                    self.routeToConsent(consent?.choice)
                    return
                }
                self.sourceAuthorization = (UUID(), revision)
            } catch {
                self.handleReadFailure(error, next: next)
            }
        }
        return sourceAuthorization?.id
    }

    func photoTaken(_ image: CGImage, orientation: CGImagePropertyOrientation = .up,
                    method: NutritionRecognitionInputMethod = .photoCapture, source: UUID? = nil) async {
        await prepare(method: method, source: source) { try await Self.prepareImage(image, orientation: orientation) }
    }

    func photoChosen(_ data: Data, method: NutritionRecognitionInputMethod = .photoImport, source: UUID? = nil) async {
        await prepare(method: method, source: source) { try await Self.prepareData(data) }
    }

    func consentFinished(_ outcome: MealPhotoConsentModel.Outcome) {
        switch state {
        case .idle, .route(.aiConsent): break
        default: return
        }
        switch outcome {
        case .choice(.granted): route(.sourceChoice)
        case .choice(.declined): show(.declined)
        case .noUsableGrant, .notAvailableYet: show(.unavailable)
        case .featureOff:
            hidesEntry = true
            route(.featureOff)
        }
    }

    func tryAgain() async {
        guard operation == nil, case .message(let message) = state, message.actions.contains(.tryAgain),
              captured != nil else { return }
        await run { await self.sendPreparedPhoto() }
    }

    func tryAnotherPhoto() {
        guard case .message(let message) = state, message.actions.contains(.tryAnotherPhoto) else { return }
        route(.sourceChoice)
    }

    func searchInstead() {
        guard case .message(let message) = state, message.actions.contains(.searchInstead) else { return }
        cancel()
    }

    func cancel() {
        operation?.cancel()
        operation = nil
        operationID = nil
        if case .review(let review) = state {
            Task { await review.leave() }
        } else {
            trackAbandonment()
        }
        close()
    }

    private func prepare(method: NutritionRecognitionInputMethod, source: UUID?,
                         work: @escaping () async throws -> PreparedMealPhoto) async {
        guard operation == nil, !hidesEntry else { return }
        switch state {
        case .idle, .route(.sourceChoice), .route(.sourceChoiceAfterConsentChange): break
        case .message where captured == nil: break
        default: return
        }
        let authorization = sourceAuthorization
        dropPhoto()
        guard canSend(), session.isCurrent else { close(); return }
        if let authorization, authorization.id == source {
            let photoSource = AnalyticsMealPhotoSource(method)
            tracksPhotoFlow = true
            analyticsSource = photoSource
            track(.photoTaken(photoSource))
        }
        state = .preparing
        await run {
            do {
                let photo = try await work()
                try Task.checkCancellation()
                guard let authorization, authorization.id == source else {
                    self.show(.freshPhotoRequired, next: .tryAnotherPhoto)
                    return
                }
                self.captured = CapturedPhoto(photo: photo, method: method, revision: authorization.revision)
            } catch {
                guard !Task.isCancelled else { return }
                if let authorization, authorization.id == source {
                    self.track(.analysisFinished(AnalyticsMealPhotoSource(method), .failed))
                }
                self.show(.imageUnsupported, next: .tryAnotherPhoto)
                return
            }
            await self.sendPreparedPhoto()
        }
    }

    private func run(_ work: @escaping @MainActor () async -> Void) async {
        let id = UUID()
        operationID = id
        let task = Task { await work() }
        operation = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
        guard operationID == id else { return }
        operationID = nil
        operation = nil
        if task.isCancelled { close() }
    }

    private func sendPreparedPhoto() async {
        guard !Task.isCancelled else { return }
        guard canSend(), session.isCurrent else { close(); return }
        guard let captured else { show(.freshPhotoRequired, next: .tryAnotherPhoto); return }
        let source = AnalyticsMealPhotoSource(captured.method)
        guard connectivity.isOnline else {
            track(.analysisFinished(source, .offline))
            show(.offline, next: .tryAgain)
            return
        }
        do {
            let outcome = try await uploadCapturedPhoto()
            try Task.checkCancellation()
            if let result = analyticsOutcome(outcome) { track(.analysisFinished(source, result)) }
            await show(outcome, source: source)
        } catch {
            if !Task.isCancelled, !error.isCancellation {
                track(.analysisFinished(source, analysisFailure(error)))
            }
            handleReadFailure(error)
        }
    }

    private func analyticsOutcome(_ outcome: MealPhotoUploadOutcome) -> AnalyticsMealPhotoOutcome? {
        switch outcome {
        case .draft(let draft):
            switch draft.state {
            case .ready: return draft.items.isEmpty ? .nothingRecognized : .recognized
            case .noFood: return .nothingRecognized
            default: return .failed
            }
        case .quotaUsedUp: return .quotaReached
        case .offline: return .offline
        case .unavailable(.abandoned, _) where !connectivity.isOnline: return .offline
        case .failed(let error): return analysisFailure(error)
        case .gate, .featureOff, .signedOut, .cancelled: return nil
        default: return .failed
        }
    }

    private func analysisFailure(_ error: Error) -> AnalyticsMealPhotoOutcome {
        if case APIError.transport(let inner) = error { return analysisFailure(inner) }
        if (error as? APIError)?.code == .recognitionQuota { return .quotaReached }
        if (error as? URLError)?.code == .notConnectedToInternet || !connectivity.isOnline { return .offline }
        return .failed
    }

    private func track(_ step: AnalyticsMealPhotoStep) {
        guard session.isCurrent else { return }
        analytics?.track(.mealPhoto(step))
    }

    private func uploadCapturedPhoto() async throws -> MealPhotoUploadOutcome {
        guard let captured else { return .cancelled }
        state = .analysing(captured.photo)
        let context = MealPhotoLogContext(inputMethod: captured.method, consumedAt: consumedAt, timezone: timezone,
                                          mealType: mealType, language: language)
        let body = try await encodeMealPhotoBody(captured.photo, revision: captured.revision, context: context)
        try Task.checkCancellation()
        guard connectivity.isOnline else { return .offline }
        return try await session.perform { _ in
            await upload(body) { [session, canSend] in session.isCurrent && canSend() }
        }
    }

    private func show(_ outcome: MealPhotoUploadOutcome, source: AnalyticsMealPhotoSource) async {
        switch outcome {
        case .draft(let draft):
            switch draft.state {
            case .ready:
                // Review owns the terminal event, including when a save finishes after the cover closes.
                tracksPhotoFlow = false
                analyticsSource = nil
                state = .review(MealPhotoReviewModel(draft: draft, session: session, connectivity: connectivity,
                                                    pendingDeletion: pendingDeletion, onDiscardStarted: { [weak self] in
                    self?.dropPhoto()
                    self?.onDiscardStarted()
                }, onSaved: onSaved, onSavedCounts: { [analytics, session] items, edits in
                    if session.isCurrent { analytics?.track(.mealPhoto(.saved(source, items: items, edits: edits))) }
                }, onDiscarded: { [analytics, session] in
                    if session.isCurrent { analytics?.track(.mealPhoto(.discarded(source))) }
                }))
            case .noFood: show(.noFood, next: .tryAnotherPhoto)
            case .failed:
                if draft.failureReason == .unclear || draft.failureReason == .invalidAnswer {
                    show(.failed, next: .tryAnotherPhoto)
                } else {
                    show(.failedRetryable, next: .tryAgain)
                }
            case .expired: show(.expired, next: .tryAnotherPhoto)
            default: show(.unknownDraft)
            }
        case .unavailable(let reason, let id):
            show(reason == .abandoned && !connectivity.isOnline ? .offline : .unavailable, next: .tryAgain, requestID: id)
        case .quotaUsedUp(_, let id): show(.quotaUsedUp, requestID: id)
        case .imageUnsupported(let id): show(.imageUnsupported, next: .tryAnotherPhoto, requestID: id)
        case .gate(.aiConsent, let id): await refreshConsent(changed: false, requestID: id)
        case .gate(.consentChanged, let id): await refreshConsent(changed: true, requestID: id)
        case .gate(.healthConsent, _): route(.healthConsent)
        case .gate(.plus, _): route(.plus)
        case .featureOff:
            hidesEntry = true
            route(.featureOff)
        case .gate(.invite, _), .signedOut, .cancelled: close()
        case .offline: show(.offline, next: .tryAgain)
        case .failed(let error): show(.failed, requestID: error.requestID)
        }
    }

    private func readConsent() async throws -> AIConsentPurposeState? {
        let consent = try await session.perform { try await $0.me().mealPhotoConsent }
        try Task.checkCancellation()
        return consent
    }

    private func refreshConsent(changed: Bool, requestID: String?) async {
        dropPhoto()
        state = .preparing
        do {
            let consent = try await readConsent()
            if changed && consent?.choice == .granted && consent?.revision.isEmpty == false {
                route(.sourceChoiceAfterConsentChange)
            } else {
                routeToConsent(consent?.choice, requestID: requestID)
            }
        } catch {
            guard !Task.isCancelled else { return }
            if changed { handleReadFailure(error, next: .tryAnotherPhoto) }
            else if error.isCancellation || FailureKind.of(error) == .signedOut { close() }
            else { route(.aiConsent) }
        }
    }

    private func routeToConsent(_ choice: AIConsentState?, requestID: String? = nil) {
        if choice != nil && choice != .granted {
            dropPhoto()
            show(.declined, requestID: requestID)
        } else {
            route(.aiConsent)
        }
    }

    private func handleReadFailure(_ error: Error, next: Message.Action? = nil) {
        guard !Task.isCancelled else { return }
        let response = error as? APIError
        switch error {
        case APIError.signedOut, APIError.http(401, _, _, _, _): close()
        default:
            if error.isCancellation || response?.gate == .inviteRequired { close() }
            else if response?.gate == .consentRequired { route(.healthConsent) }
            else if !connectivity.isOnline { show(.offline, next: captured == nil ? next : .tryAgain) }
            else { show(.failed, next: next, requestID: response?.requestID) }
        }
    }

    private func show(_ kind: Message.Kind, next: Message.Action? = nil, requestID: String? = nil) {
        state = .message(Message(kind: kind, requestID: requestID, actions: [next, .searchInstead].compactMap { $0 }))
    }

    private func dropPhoto() {
        captured = nil
        sourceAuthorization = nil
    }

    private func route(_ route: Route) {
        dropPhoto()
        state = .route(route)
    }

    private func close() {
        dropPhoto()
        state = .idle
    }

    @concurrent
    private static func prepareImage(_ image: CGImage, orientation: CGImagePropertyOrientation) async throws
        -> PreparedMealPhoto {
        try MealPhotoPreparer.prepare(image, orientation: orientation)
    }

    @concurrent
    private static func prepareData(_ data: Data) async throws -> PreparedMealPhoto {
        try MealPhotoPreparer.prepare(data)
    }
}
