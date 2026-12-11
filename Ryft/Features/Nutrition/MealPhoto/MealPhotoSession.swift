import Foundation

@MainActor
protocol MealPhotoAPI {
    func me() async throws -> User
    func postAIConsent(_ post: AIConsentPost) async throws
    func mealRecognitionDraft(id: UUID) async throws -> NutritionRecognitionDraft
    func nutritionMeal(_ id: UUID) async throws -> NutritionMeal
    func confirmMealRecognition(id: UUID, encodedBody: Data) async throws -> NutritionMeal
    func discardMealRecognition(id: UUID) async throws
    func nutritionFood(id: UUID, language: String) async throws -> NutritionFoodDetail
    func nutritionFoodPortions(id: UUID, language: String) async throws -> [NutritionFoodPortion]
}

extension APIClient: MealPhotoAPI {}

/// Bind the whole flow to the same account that opened it, including follow-up reads and retries.
@MainActor
struct MealPhotoSession {
    private let api: any MealPhotoAPI
    private weak var env: AppEnvironment?
    private let binding: AccountBinding?

    init(api: any MealPhotoAPI, env: AppEnvironment? = nil) {
        self.api = api
        self.env = env
        binding = env.map(AccountBinding.init)
    }

    var featureAvailable: Bool {
        guard let env else { return binding == nil }
        return env.mealPhotoEnabled
    }

    var isCurrent: Bool {
        guard let binding else { return true }
        guard let env else { return false }
        return binding.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    init?(env: AppEnvironment) {
        if let api = env.api as? any MealPhotoAPI {
            self.api = api
        } else if env.api is MockPlatformAPI {
            api = MockMealPhoto.API()
        } else {
            return nil
        }
        self.env = env
        binding = AccountBinding(env)
    }

    func perform<Result>(forErasure: Bool = false, _ operation: (any MealPhotoAPI) async throws -> Result) async throws -> Result {
        try Task.checkCancellation()
        guard let binding else { return try await operation(api) }
        guard let env, isCurrent, forErasure || featureAvailable else { throw CancellationError() }
        let result = if binding.demo || api is MockMealPhoto.API {
            try await operation(api)
        } else {
            try await env.auth.withBoundAccount(binding) {
                try await APIClient.$reconcilingPhoto.withValue(forErasure) { try await operation(api) }
            }
        }
        try Task.checkCancellation()
        guard isCurrent, forErasure || featureAvailable else { throw CancellationError() }
        return result
    }
}
