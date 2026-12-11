import Foundation

extension APIClient {
    /// Catalog entry points use either the diary flag or the full Nutrition pilot before calling the API.
    func searchNutritionFoods(_ query: NutritionFoodSearch) async throws -> NutritionFoodSearchPage {
        try await Self.$singleAttempt.withValue(true) {
            try Task.checkCancellation()
            return try await send("POST", path: "/v1/nutrition/foods/search", body: query)
        }
    }

    func lookupNutritionBarcode(_ query: NutritionBarcodeQuery) async throws -> NutritionBarcodeResult {
        try await send("POST", path: "/v1/nutrition/foods/barcode", body: query)
    }

    func nutritionFood(id: UUID, language: String = APIClient.acceptLanguage) async throws -> NutritionFoodDetail {
        try await send("GET", path: nutritionFoodPath(id) + "?language=\(Self.languageCode(language))",
                       body: Optional<Int>.none)
    }

    func nutritionFoodPortions(id: UUID, language: String = APIClient.acceptLanguage) async throws -> [NutritionFoodPortion] {
        try await send("GET", path: nutritionFoodPath(id) + "/portions?language=\(Self.languageCode(language))",
                       body: Optional<Int>.none)
    }

    func setNutritionFoodFavorite(id: UUID, favorite: Bool) async throws {
        _ = try await data(favorite ? "PUT" : "DELETE", path: nutritionFoodPath(id) + "/favorite",
                           body: Optional<Int>.none)
    }

    private func nutritionFoodPath(_ id: UUID) -> String { "/v1/nutrition/foods/\(id.uuidString.lowercased())" }
}

extension APIClient {
    static let recognitionMemoryPath = "/v1/nutrition/recognition/memory"

    func deleteRecognitionMemory() async throws {
        let answer = try await exchange("DELETE", path: Self.recognitionMemoryPath, encodedBody: nil,
                                        unavailableRetries: 0, retriesRateLimit: false)
        guard answer.status == 204 else {
            throw APIError.http(answer.status, "", requestID: answer.requestID)
        }
    }

    /// Access to the account's saved meal diary, including after health consent is withdrawn.
    func nutritionMealExport(after cursor: UUID?) async throws -> NutritionMealExportPage {
        try await nutritionMealExport(after: cursor, beforeAttempt: nil)
    }

    func nutritionMealExport(after cursor: UUID?, beforeAttempt: (@Sendable () async throws -> Void)?) async throws -> NutritionMealExportPage {
        let limit = NutritionMealExportPage.pageSize
        let after = cursor.map { "&after=\($0.uuidString.lowercased())" } ?? ""
        let answer = try await exchange("GET", path: "/v1/me/nutrition-export?limit=\(limit)\(after)", encodedBody: nil, beforeAttempt: beforeAttempt)
        return try Self.decode(NutritionMealExportPage.self, from: answer)
    }

    func createNutritionFood(_ food: NutritionCustomFood) async throws -> NutritionFoodDetail {
        try await send("POST", path: "/v1/nutrition/foods/custom", body: food)
    }

    func submitNutritionFood(_ food: NutritionFoodSubmission) async throws -> NutritionFoodSubmission {
        try await send("POST", path: "/v1/nutrition/foods/submissions", body: food)
    }

    func nutritionMeals(day: String, offset: Int = 0) async throws -> NutritionMealPage {
        try await send("GET", path: "/v1/nutrition/meals?from=\(day)&to=\(day)&limit=30&offset=\(offset)", body: Optional<Int>.none)
    }

    func nutritionMeal(_ id: UUID) async throws -> NutritionMeal {
        try await send("GET", path: nutritionMealPath(id), body: Optional<Int>.none)
    }

    func createNutritionMeal(_ meal: NutritionMealWrite, beforeAttempt: (@Sendable () async throws -> Void)? = nil) async throws -> NutritionMeal {
        let answer = try await exchange("POST", path: "/v1/nutrition/meals", encodedBody: Self.jsonEncoder.encode(meal),
                                        beforeAttempt: beforeAttempt)
        return try Self.decode(NutritionMeal.self, from: answer)
    }

    func updateNutritionMeal(_ id: UUID, _ patch: NutritionMealPatch) async throws -> NutritionMeal {
        try await send("PATCH", path: nutritionMealPath(id), body: patch)
    }

    func deleteNutritionMeal(_ id: UUID, beforeAttempt: (@Sendable () async throws -> Void)? = nil) async throws {
        _ = try await exchange("DELETE", path: nutritionMealPath(id), encodedBody: nil, beforeAttempt: beforeAttempt)
    }

    private func nutritionMealPath(_ id: UUID) -> String { "/v1/nutrition/meals/\(id.uuidString.lowercased())" }

    func nutritionDay(_ day: String) async throws -> NutritionDaily {
        try await send("GET", path: "/v1/nutrition/daily?date=\(day)&chrononutrition=true", body: Optional<Int>.none)
    }

    func nutritionSummary(from: String, to: String) async throws -> [NutritionDaily] {
        try await send("GET", path: "/v1/nutrition/summary?from=\(from)&to=\(to)&chrononutrition=true", body: Optional<Int>.none)
    }

    func nutritionGoals() async throws -> NutritionGoals {
        try await send("GET", path: "/v1/nutrition/goals", body: Optional<Int>.none)
    }

    func saveNutritionGoals(_ goals: NutritionGoals) async throws -> NutritionGoals {
        try await send("PUT", path: "/v1/nutrition/goals", body: goals)
    }

    func nutritionRecoveryProfile() async throws -> NutritionRecoveryProfile? {
        try await send("GET", path: "/v1/nutrition/n2r/profile", body: Optional<Int>.none)
    }

    func saveNutritionRecoveryProfile(_ profile: NutritionRecoveryProfile) async throws -> NutritionRecoveryProfile {
        try await send("PUT", path: "/v1/nutrition/n2r/profile", body: profile)
    }

    func deleteNutritionRecoveryProfile() async throws {
        try await deleteNutritionRecoveryProfile(beforeAttempt: nil)
    }

    func deleteNutritionRecoveryProfile(beforeAttempt: (@Sendable () async throws -> Void)?) async throws {
        _ = try await exchange("DELETE", path: "/v1/nutrition/n2r/profile", encodedBody: nil, beforeAttempt: beforeAttempt)
    }

    func nutritionGuidance() async throws -> NutritionGuidance {
        try await send("GET", path: "/v1/nutrition/guidance/current", body: Optional<Int>.none)
    }

    func nutritionBriefing() async throws -> NutritionBriefing {
        try await send("GET", path: "/v1/coaching/daily-briefing", body: Optional<Int>.none)
    }

    static let goalProfilePath = "/v1/users/goal-profile"

    func nutritionGoalProfile() async throws -> NutritionGoalProfile? {
        try await send("GET", path: Self.goalProfilePath, body: Optional<Int>.none)
    }

    func saveNutritionGoalProfile(_ profile: NutritionGoalProfile,
                                  precondition: GoalProfilePrecondition) async throws -> NutritionGoalProfile {
        let answer = try await exchange("PUT", path: Self.goalProfilePath, body: profile, headers: precondition.headers)
        return try Self.decode(NutritionGoalProfile.self, from: answer)
    }

    func deleteNutritionGoalProfile(ifMatch version: String?) async throws {
        if let version {
            let precondition = GoalProfilePrecondition.ifMatch(version)
            _ = try await exchange("DELETE", path: Self.goalProfilePath, body: Optional<Int>.none, headers: precondition.headers)
        } else {
            // A retry could erase a profile created after the user confirmed removal.
            _ = try await Self.$singleAttempt.withValue(true) {
                try await exchange("DELETE", path: Self.goalProfilePath, body: Optional<Int>.none)
            }
        }
    }

    func saveNutritionFeedback(_ feedback: NutritionCoachingFeedback, day: String) async throws {
        _ = try await data("PUT", path: "/v1/coaching/feedback/\(day)", body: feedback)
    }

    func uploadNutritionGlucose(_ batch: NutritionGlucoseBatch,
                                beforeAttempt: @escaping @Sendable () async throws -> Void) async throws {
        let body = try Self.jsonEncoder.encode(batch)
        _ = try await exchange("PUT", path: "/v1/nutrition/glucose", encodedBody: body, beforeAttempt: beforeAttempt)
    }

    func deleteNutritionGlucose() async throws {
        _ = try await data("DELETE", path: "/v1/nutrition/glucose", body: Optional<Int>.none)
    }
}

private extension GoalProfilePrecondition {
    var headers: [String: String] {
        switch self {
        case .unconditional: [:]
        case .ifMatch(let version): ["If-Match": "\"\(version)\""]
        case .ifAbsent: ["If-None-Match": "*"]
        }
    }
}
