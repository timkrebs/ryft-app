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

        var message: String? {
            guard self == .sourceChoiceAfterConsentChange else { return nil }
            return String(localized: "Take or choose the photo again.")
        }
    }

    struct Message {
        enum Kind: Equatable {
            case noFood, failed, failedRetryable, offline, unavailable, quotaUsedUp
            case imageUnsupported, expired, unknownDraft, declined
        }

        enum Action: Equatable {
            case tryAgain, tryAnotherPhoto, searchInstead

            var title: String {
                switch self {
                case .tryAgain: String(localized: "Try again")
                case .tryAnotherPhoto: String(localized: "Try another photo")
                case .searchInstead: String(localized: "Search instead")
                }
            }
        }

        let kind: Kind
        let requestID: String?
        let actions: [Action]

        var text: String {
            switch kind {
            case .noFood: String(localized: "No food found in this photo.")
            case .failed, .failedRetryable: String(localized: "The photo couldn't be read this time.")
            case .offline: String(localized: "No connection. Check it and try again.")
            case .unavailable: String(localized: "Photo logging isn't available right now.")
            case .quotaUsedUp: String(localized: "Today's photo logs are used up.")
            case .imageUnsupported: String(localized: "This photo can't be used. Try another one.")
            case .expired: String(localized: "This suggestion has expired.")
            case .unknownDraft: String(localized: "This suggestion couldn't be read. You can log the meal by hand.")
            case .declined:
                String(localized: "Meal photos are turned off. You can turn them on in Profile → Privacy and data.")
            }
        }
    }

    private let session: MealPhotoSession
    private let connectivity: ConnectivityMonitor
    private let consumedAt: Date
    private let timezone: String
    private let mealType: String
    private let language: String
    private let upload: (Data) async -> MealPhotoUploadOutcome
    private let onSaved: (NutritionMeal) -> Void
    @ObservationIgnored private var operation: Task<Void, Never>?
    @ObservationIgnored private var operationID: UUID?
    @ObservationIgnored private var method: NutritionRecognitionInputMethod?
    @ObservationIgnored private var revision: String?
    private(set) var state: State
    private(set) var photo: PreparedMealPhoto?
    private(set) var hidesEntry = false

    init(session: MealPhotoSession, connectivity: ConnectivityMonitor, consumedAt: Date, timezone: String,
         mealType: String, catalogLocale: NutritionCatalogLocale, upload: @escaping (Data) async -> MealPhotoUploadOutcome,
         onSaved: @escaping (NutritionMeal) -> Void = { _ in }, initialState: State = .idle) {
        self.session = session
        self.connectivity = connectivity
        self.consumedAt = consumedAt
        self.timezone = timezone
        self.mealType = mealType
        language = catalogLocale.language
        self.upload = upload
        self.onSaved = onSaved
        state = initialState
        if case .analysing(let photo) = initialState { self.photo = photo }
        if case .route(.featureOff) = initialState { hidesEntry = true }
    }

    convenience init?(env: AppEnvironment, diary: NutritionDiaryModel, consumedAt: Date, mealType: String,
                      catalogLocale: NutritionCatalogLocale, onSaved: @escaping (NutritionMeal) -> Void) {
        guard let session = MealPhotoSession(env: env), let transport = env.mealPhotoTransport else { return nil }
        let upload = MealPhotoUpload(transport: transport, clock: env.clock)
        self.init(session: session, connectivity: env.connectivityMonitor, consumedAt: consumedAt, timezone: diary.timezone,
                  mealType: mealType, catalogLocale: catalogLocale, upload: { await upload.run(body: $0) },
                  onSaved: { meal in
                      diary.catalogUsageChanged()
                      onSaved(meal)
                  })
    }

    func photoTaken(_ image: CGImage, orientation: CGImagePropertyOrientation = .up,
                    method: NutritionRecognitionInputMethod = .photoCapture) async {
        await prepare(method: method) { try await Self.prepareImage(image, orientation: orientation) }
    }

    func photoChosen(_ data: Data, method: NutritionRecognitionInputMethod = .photoImport) async {
        await prepare(method: method) { try await Self.prepareData(data) }
    }

    func consentFinished(_ outcome: MealPhotoConsentModel.Outcome) {
        switch state {
        case .idle, .route(.aiConsent): break
        default: return
        }
        switch outcome {
        case .choice(.granted): route(.sourceChoice)
        case .choice(.declined), .notAvailableYet: close()
        case .featureOff:
            hidesEntry = true
            route(.featureOff)
        }
    }

    func tryAgain() async {
        guard operation == nil, case .message(let message) = state, message.actions.contains(.tryAgain),
              let photo, let method else { return }
        await run { await self.sendPreparedPhoto(photo, method: method) }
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
        if case .review(let review) = state { Task { await review.leave() } }
        close()
    }

    private func prepare(method: NutritionRecognitionInputMethod, work: @escaping () async throws -> PreparedMealPhoto) async {
        guard operation == nil, !hidesEntry else { return }
        switch state {
        case .idle, .route(.sourceChoice), .route(.sourceChoiceAfterConsentChange): break
        default: return
        }
        state = .preparing
        await run {
            do {
                let photo = try await work()
                try Task.checkCancellation()
                self.photo = photo
                self.method = method
                await self.sendPreparedPhoto(photo, method: method)
            } catch {
                guard !Task.isCancelled else { return }
                self.show(.imageUnsupported, next: .tryAnotherPhoto)
            }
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

    private func sendPreparedPhoto(_ photo: PreparedMealPhoto, method: NutritionRecognitionInputMethod) async {
        guard !Task.isCancelled else { return }
        guard connectivity.isOnline else { show(.offline, next: .tryAgain); return }
        state = .analysing(photo)
        let revision: String
        if let stored = self.revision {
            revision = stored
        } else {
            // Read once before the first send. An offline precheck may have prevented that first read.
            do {
                let consent = try await readConsent()
                guard consent?.choice == .granted, let fresh = consent?.revision, !fresh.isEmpty else {
                    routeToConsent(consent?.choice)
                    return
                }
                revision = fresh
                self.revision = fresh
            } catch {
                guard !Task.isCancelled else { return }
                dropPhoto()
                handleReadFailure(error)
                return
            }
        }
        do {
            let context = MealPhotoLogContext(inputMethod: method, consumedAt: consumedAt, timezone: timezone,
                                              mealType: mealType, language: language)
            let body = try await encodeMealPhotoBody(photo, revision: revision, context: context)
            try Task.checkCancellation()
            guard connectivity.isOnline else { show(.offline, next: .tryAgain); return }
            let outcome = try await session.perform { _ in await upload(body) }
            try Task.checkCancellation()
            await show(outcome)
        } catch {
            handleReadFailure(error)
        }
    }

    private func show(_ outcome: MealPhotoUploadOutcome) async {
        switch outcome {
        case .draft(let draft):
            switch draft.state {
            case .ready:
                state = .review(MealPhotoReviewModel(draft: draft, session: session, connectivity: connectivity,
                                                    onSaved: onSaved))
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
        do {
            let consent = try await readConsent()
            if changed && consent?.choice == .granted && consent?.revision.isEmpty == false {
                route(.sourceChoiceAfterConsentChange)
            } else {
                routeToConsent(consent?.choice, requestID: requestID)
            }
        } catch {
            guard !Task.isCancelled else { return }
            if changed { handleReadFailure(error) }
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

    private func handleReadFailure(_ error: Error) {
        guard !Task.isCancelled else { return }
        let response = error as? APIError
        switch error {
        case APIError.signedOut, APIError.http(401, _, _, _, _): close()
        default:
            if error.isCancellation || response?.gate == .inviteRequired { close() }
            else if response?.gate == .consentRequired { route(.healthConsent) }
            else if !connectivity.isOnline { show(.offline, next: photo == nil ? nil : .tryAgain) }
            else { show(.failed, requestID: response?.requestID) }
        }
    }

    private func show(_ kind: Message.Kind, next: Message.Action? = nil, requestID: String? = nil) {
        state = .message(Message(kind: kind, requestID: requestID, actions: [next, .searchInstead].compactMap { $0 }))
    }

    private func dropPhoto() {
        photo = nil
        method = nil
        revision = nil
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
