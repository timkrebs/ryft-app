import Foundation

protocol MealPhotoTransport: Sendable {
    func post(encodedBody: Data, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws
        -> NutritionRecognitionDraft
    func discard(id: UUID) async throws
    func epoch() async -> Int
}

// APIClient is already used concurrently throughout the app, and this wrapper adds no mutable state.
struct LiveMealPhotoTransport: MealPhotoTransport, @unchecked Sendable {
    let api: APIClient
    private let epochSource: @Sendable () async -> Int

    init(api: APIClient, epochSource: @escaping @Sendable () async -> Int = { @MainActor in APIStatus.shared.epoch }) {
        self.api = api
        self.epochSource = epochSource
    }

    func epoch() async -> Int {
        await epochSource()
    }

    func post(encodedBody: Data, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws
        -> NutritionRecognitionDraft {
        try await api.postMealRecognitionImage(encodedBody: encodedBody, beforeAttempt: beforeAttempt)
    }

    func discard(id: UUID) async throws {
        try await api.discardMealRecognition(id: id)
    }
}

extension AppEnvironment {
    var mealPhotoTransport: (any MealPhotoTransport)? {
        if let transport = api as? any MealPhotoTransport { return transport }
        return (api as? APIClient).map { LiveMealPhotoTransport(api: $0) }
    }
}
