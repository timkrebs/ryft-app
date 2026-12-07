import Foundation

extension APIClient {
    static let mealRecognitionImagePath = "/v1/nutrition/recognition/image"

    static func encodeMealRecognitionImage(_ post: NutritionRecognitionImagePost) throws -> Data {
        try jsonEncoder.encode(post)
    }

    func postMealRecognitionImage(
        encodedBody: Data,
        beforeAttempt: @escaping @Sendable () async throws -> Void
    ) async throws -> NutritionRecognitionDraft {
        // The caller owns the upload window. The hook also runs after an App Attest renewal.
        let answer = try await exchange("POST", path: Self.mealRecognitionImagePath, encodedBody: encodedBody,
                                        unavailableRetries: 0, retriesRateLimit: false, reportsGates: false,
                                        beforeAttempt: beforeAttempt)
        guard answer.status == 200 || answer.status == 201 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
        return try Self.decode(NutritionRecognitionDraft.self, from: answer)
    }

    func mealRecognitionDraft(id: UUID) async throws -> NutritionRecognitionDraft {
        let answer = try await exchange("GET", path: mealRecognitionPath(id), encodedBody: nil,
                                        unavailableRetries: 0, retriesRateLimit: false)
        return try Self.decode(NutritionRecognitionDraft.self, from: answer)
    }

    func confirmMealRecognition(id: UUID, _ confirm: NutritionRecognitionConfirm) async throws -> NutritionMeal {
        try await confirmMealRecognition(id: id, encodedBody: Self.jsonEncoder.encode(confirm))
    }

    @concurrent
    func confirmMealRecognition(id: UUID, encodedBody: Data) async throws -> NutritionMeal {
        let answer = try await exchange("POST", path: mealRecognitionPath(id) + "/confirm", encodedBody: encodedBody,
                                        unavailableRetries: 0, retriesRateLimit: false)
        guard answer.status == 200 || answer.status == 201 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
        return try Self.decode(NutritionMeal.self, from: answer)
    }

    func discardMealRecognition(id: UUID) async throws {
        let answer = try await exchange("DELETE", path: mealRecognitionPath(id), encodedBody: nil,
                                        unavailableRetries: 0, retriesRateLimit: false, allowedBehindInviteGate: true)
        guard answer.status == 204 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
    }

    @concurrent
    func postAIConsent(_ post: AIConsentPost) async throws {
        let body = try Self.jsonEncoder.encode(post)
        let answer = try await exchange("POST", path: "/v1/me/ai-consent", encodedBody: body,
                                        unavailableRetries: 0, retriesRateLimit: false,
                                        allowedBehindInviteGate: post.choice == .declined)
        guard answer.status == 204 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
    }

    private func mealRecognitionPath(_ id: UUID) -> String {
        "/v1/nutrition/recognition/\(id.uuidString.lowercased())"
    }
}
