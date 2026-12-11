import Foundation
import Testing
@testable import Ryft

@MainActor
struct MealPhotoConsentModelTests {
    @Test func f6_aNewerDeclineControlsCompletionCaptureAndProfile() async throws {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "sample-opened")),
                     .success(Self.user(.declined, revision: "sample-newer"))]
        let model = makeModel(api)
        await model.open()
        await model.grant()

        #expect(api.posts.map(\.choice) == [.granted])
        #expect(model.currentChoice == .declined)
        guard case .finished(let outcome) = model.state else {
            Issue.record("Expected an authoritative consent outcome")
            return
        }
        #expect(outcome == .choice(.declined))
        #expect(MealPhotoPrivacyCard.choice(after: outcome) == .declined)
        let flow = MockMealPhoto.flow(state: .route(.aiConsent))
        flow.consentFinished(outcome)
        guard case .message(let message) = flow.state else {
            Issue.record("Expected the current choice instead of source choice")
            return
        }
        #expect(message.kind == .declined)
    }

    @Test(arguments: [
        ("en", "Your choice couldn't be loaded. Try again.", "Your choice couldn't be saved. Try again."),
        ("de", "Deine Auswahl konnte nicht geladen werden. Versuche es erneut.",
         "Deine Auswahl konnte nicht gespeichert werden. Versuche es erneut."),
    ])
    func consentFailuresUseTheRequestedLocale(language: String, read: String, save: String) async throws {
        let api = MealPhotoModelAPI()
        let error = APIError.transport(URLError(.networkConnectionLost))
        api.users = [.failure(error), .success(Self.user(revision: "opened"))]
        api.postError = error
        let model = makeModel(api)
        let locale = Locale(identifier: language)

        await model.open()
        let readFailure = try #require(model.failure)
        #expect(readFailure.localized(in: locale) == read)

        await model.retryRead()
        await model.grant()
        let saveFailure = try #require(model.failure)
        #expect(saveFailure.localized(in: locale) == save)
    }

    @Test(arguments: [AIConsentChoice.granted, .declined])
    func postsThePurposeAndOnlyGrantsCarryTheRevision(choice: AIConsentChoice) async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "opened")), .success(Self.user(choice, revision: "after-choice"))]
        let model = makeModel(api)
        await model.open()

        switch choice {
        case .granted: await model.grant()
        case .declined: await model.decline()
        }

        #expect(api.calls == ["me", "choice", "me"])
        #expect(api.posts.first?.purpose == .mealPhoto)
        #expect(api.posts.first?.choice == choice)
        #expect(api.posts.first?.revision == (choice == .granted ? "opened" : nil))
        #expect(api.posts.first?.policyVersion == "2027-01-15")
        #expect(api.posts.first?.appVersion == "1.3.0 (58)")
        #expect(model.state == .finished(.choice(choice)))
    }

    @Test(arguments: [404, 422])
    func terminalResponsesDropTheChoice(status: Int) async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "opened"))]
        api.postError = .http(status, "")
        let model = makeModel(api)
        await model.open()
        await model.grant()
        await model.grant()

        #expect(model.state == .finished(status == 404 ? .featureOff : .notAvailableYet))
        #expect(api.calls == ["me", "choice"])
    }

    @Test(arguments: [nil, .granted, .declined] as [AIConsentChoice?])
    func conflictReadsTheCurrentChoiceAndRevision(choice: AIConsentChoice?) async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "opened")), .success(Self.user(choice, revision: "refreshed")),
                     .success(Self.user(.granted, revision: "after-choice"))]
        api.postError = .http(409, "", code: .consentChanged)
        let model = makeModel(api)
        await model.open()
        await model.grant()

        #expect(api.calls == ["me", "choice", "me"])
        if let choice {
            #expect(model.state == .finished(.choice(choice)))
        } else {
            #expect(model.state == .ask)
            api.postError = nil
            await model.grant()
            #expect(api.posts.map(\.revision) == ["opened", "refreshed"])
        }
    }

    @Test(arguments: ["entry", "revision", "policy"])
    func missingInputNeverOffersGrant(missing: String) async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: missing == "entry" ? nil : missing == "revision" ? "" : "opened"))]
        let model = makeModel(api, policyVersion: missing == "policy" ? nil : "2027-01-15")
        await model.open()
        await model.grant()

        #expect(model.state == .unavailable)
        #expect(api.calls == ["me"])
    }

    @Test(arguments: [nil, "2027-01-15"] as [String?])
    func declineWorksWithoutARevisionAndUsesThePolicyVersionIfKnown(policyVersion: String?) async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: nil)), .success(Self.user(.declined, revision: "after-choice"))]
        let model = makeModel(api, policyVersion: policyVersion)
        await model.open()
        await model.decline()

        #expect(api.calls == ["me", "choice", "me"])
        #expect(api.posts.first?.choice == .declined)
        #expect(api.posts.first?.purpose == .mealPhoto)
        #expect(api.posts.first?.revision == nil)
        #expect(api.posts.first?.policyVersion == (policyVersion ?? ""))
        #expect(model.state == .finished(.choice(.declined)))
    }

    @Test func aStoredPhotoGrantCanBeWithdrawnWithRecognitionOff() async throws {
        let env = AppEnvironment.test()
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(.declined, revision: "after"))]
        let model = MealPhotoConsentModel(session: MealPhotoSession(api: api, env: env), privacyPolicyVersion: nil)
        #expect(MealPhotoPrivacyCard.isVisible(choice: .granted, canGrant: false))
        #expect(!MealPhotoPrivacyCard.isVisible(choice: .declined, canGrant: false))
        #expect(!MealPhotoPrivacyCard.isVisible(choice: nil, canGrant: false))
        await model.decline()
        #expect(api.posts.map(\.choice) == [.declined])
        #expect(model.state == .finished(.choice(.declined)))
    }

    @Test func declineCanBeTheFirstRequestWithoutConfig() async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(.declined, revision: "after-choice"))]
        let model = makeModel(api, policyVersion: nil)

        await model.decline()

        #expect(api.calls == ["choice", "me"])
        #expect(model.state == .finished(.choice(.declined)))
    }

    @Test func aTransportFailureNeedsAnotherTapAndDoubleTapPostsOnce() async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "opened")), .success(Self.user(.granted, revision: "after-choice"))]
        api.postError = .transport(URLError(.networkConnectionLost))
        let model = makeModel(api)
        await model.open()
        await model.grant()

        #expect(model.state == .ask)
        #expect(model.failure != nil)
        #expect(api.calls == ["me", "choice"])

        api.postError = nil
        api.onPost = { await model.decline() }
        await model.grant()
        #expect(api.posts.map(\.choice) == [.granted, .granted])
        #expect(model.state == .finished(.choice(.granted)))
    }

    @Test func retryingTheReadAfter204NeverPostsTheChoiceAgain() async {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(revision: "opened")), .failure(.transport(URLError(.networkConnectionLost))),
                     .success(Self.user(.granted, revision: "after-choice"))]
        let model = makeModel(api)
        await model.open()
        await model.grant()
        #expect(model.state == .refreshFailed)
        await model.grant()
        await model.retryRead()

        #expect(model.state == .finished(.choice(.granted)))
        #expect(api.calls == ["me", "choice", "me", "me"])
    }

    @Test func explicitWithdrawalAfterARegrantPostsAgainAndRetryReusesTheOperation() async throws {
        let api = MealPhotoModelAPI()
        api.users = [.success(Self.user(.declined, revision: "first-withdrawal")),
                     .success(Self.user(.granted, revision: "remote-grant")),
                     .failure(.transport(URLError(.networkConnectionLost))),
                     .success(Self.user(.declined, revision: "second-withdrawal"))]
        let retained = makeModel(api)
        await retained.decline()
        #expect(retained.state == .finished(.choice(.declined)))
        let refreshed = try await api.me()
        #expect(refreshed.mealPhotoConsent?.choice == .granted)

        let next = try #require(MealPhotoPrivacyCard.declineModel(retrying: false, retained: retained) { makeModel(api) })
        await next.decline()
        #expect(api.posts.map(\.choice) == [.declined, .declined])
        #expect(next.state == .refreshFailed)
        let retry = try #require(MealPhotoPrivacyCard.declineModel(retrying: true, retained: next) { makeModel(api) })
        #expect(retry === next)
        await retry.retryRead()
        #expect(retry.state == .finished(.choice(.declined)))
        #expect(api.posts.map(\.choice) == [.declined, .declined])
    }

    private func makeModel(_ api: MealPhotoModelAPI, policyVersion: String? = "2027-01-15") -> MealPhotoConsentModel {
        MealPhotoConsentModel(session: MealPhotoSession(api: api), privacyPolicyVersion: policyVersion,
                              appVersion: "1.3.0 (58)")
    }

    static func user(_ choice: AIConsentChoice? = nil, revision: String?) -> User {
        let consents = revision.map {
            [AIConsentPurpose.mealPhoto.rawValue: AIConsentPurposeState(
                choice: choice.map { AIConsentState(rawValue: $0.rawValue) }, policyVersion: nil, decidedAt: nil, revision: $0)]
        }
        return User(id: UUID(), name: "Sample User", tz: "Europe/Berlin", maxHr: 190, sleepBaseMin: 480,
                    aiConsents: consents)
    }
}

@MainActor
final class MealPhotoModelAPI: MealPhotoAPI {
    var users: [Result<User, APIError>] = []
    var postError: APIError?
    var onPost: (() async -> Void)?
    var onConfirm: (() async -> Void)?
    var onDiscard: (() -> Void)?
    var confirmResults: [Result<NutritionMeal, APIError>] = []
    var draftResult: Result<NutritionRecognitionDraft, APIError>?
    var mealResult: Result<NutritionMeal, APIError>?
    var discardError: APIError?
    var foodDetail: NutritionFoodDetail?
    var portions: [NutritionFoodPortion] = []
    private(set) var calls: [String] = []
    private(set) var posts: [AIConsentPost] = []
    private(set) var confirms: [Data] = []
    private(set) var confirmedIDs: [UUID] = []
    private(set) var discardedIDs: [UUID] = []
    private(set) var readMealIDs: [UUID] = []
    private(set) var portionFoodIDs: [UUID] = []

    func clearRecordedCalls() { calls.removeAll() }

    func me() async throws -> User {
        calls.append("me")
        guard !users.isEmpty else { throw APIError.notConfigured }
        return try users.removeFirst().get()
    }

    func postAIConsent(_ post: AIConsentPost) async throws {
        calls.append("choice")
        posts.append(post)
        await onPost?()
        if let postError { throw postError }
    }

    func confirmMealRecognition(id: UUID, encodedBody: Data) async throws -> NutritionMeal {
        calls.append("confirm")
        confirms.append(encodedBody)
        confirmedIDs.append(id)
        await onConfirm?()
        guard !confirmResults.isEmpty else { throw APIError.notConfigured }
        return try confirmResults.removeFirst().get()
    }

    func mealRecognitionDraft(id: UUID) async throws -> NutritionRecognitionDraft {
        calls.append("draft")
        guard let draftResult else { throw APIError.notConfigured }
        return try draftResult.get()
    }

    func nutritionMeal(_ id: UUID) async throws -> NutritionMeal {
        calls.append("meal")
        readMealIDs.append(id)
        guard let mealResult else { throw APIError.notConfigured }
        return try mealResult.get()
    }

    func discardMealRecognition(id: UUID) async throws {
        calls.append("discard")
        discardedIDs.append(id)
        onDiscard?()
        if let discardError { throw discardError }
    }

    func nutritionFood(id: UUID, language: String) async throws -> NutritionFoodDetail {
        calls.append("food")
        guard let foodDetail else { throw APIError.notConfigured }
        return foodDetail
    }

    func nutritionFoodPortions(id: UUID, language: String) async throws -> [NutritionFoodPortion] {
        calls.append("portions")
        portionFoodIDs.append(id)
        return portions
    }
}
