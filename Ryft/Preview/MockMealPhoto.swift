import Foundation

/// Synthetic contract examples for demo mode and meal-photo previews.
enum MockMealPhoto {
    static let ready = draft(#"""
    {
      "id": "3e8f1c2a-5b7d-4a90-8c1e-6d2f4b9a7e10",
      "state": "ready",
      "failure_reason": null,
      "input_method": "photo_capture",
      "consumed_at": "2026-12-07T19:30:00+01:00",
      "timezone": "Europe/Berlin",
      "meal_type": "dinner",
      "language": "de-DE",
      "items": [
        {
          "id": "b1c2d3e4-f5a6-4b7c-8d9e-0f1a2b3c4d51",
          "label": "Apfel",
          "kind": "food",
          "quantity": 1,
          "unit": "piece",
          "assumptions": ["mittelgroß geschätzt"],
          "alternatives": [],
          "recognition_confidence": "high",
          "portion_confidence": "medium",
          "candidates": [
            {
              "food_id": "0f3c9a52-6a1e-4d0b-9c61-6d3f0a1b2c01",
              "name": "Apfel, roh, mit Schale",
              "brand": "",
              "match_confidence": "high",
              "match_basis": ["name", "language"],
              "proposed_portion": {"portion_id": "a7e40c6e-bfb4-47eb-ad64-aea61136db04", "quantity": 1, "unit": "portion", "label": "1 mittelgroßer Apfel", "short_label": "Mittel", "gram_weight": 182, "kcal": 94.64, "protein_g": 0.4732, "carbs_g": 25.1342, "fat_g": 0.3094}
            },
            {
              "food_id": "6b2e7d14-3c58-4f9a-a0b2-7e8f9a0b1c03",
              "name": "Apfelsaft",
              "brand": "",
              "match_confidence": "low",
              "match_basis": ["name"],
              "proposed_portion": null
            }
          ]
        },
        {
          "id": "b1c2d3e4-f5a6-4b7c-8d9e-0f1a2b3c4d52",
          "label": "Rotwein",
          "kind": "drink",
          "quantity": 1,
          "unit": "glass",
          "assumptions": ["ein Glas, etwa 150 ml"],
          "alternatives": ["Traubensaft"],
          "recognition_confidence": "medium",
          "portion_confidence": "low",
          "candidates": [
            {
              "food_id": "7c1d3e5f-9a2b-4c4d-8e6f-1a2b3c4d5e07",
              "name": "Rotwein",
              "brand": "",
              "match_confidence": "medium",
              "match_basis": ["name", "language", "market"],
              "proposed_portion": {"quantity": 150, "unit": "ml", "volume_ml": 150, "kcal": 124.5, "protein_g": 0.15, "carbs_g": 3.9}
            }
          ]
        },
        {
          "id": "b1c2d3e4-f5a6-4b7c-8d9e-0f1a2b3c4d53",
          "label": "Kräuterquark",
          "kind": "food",
          "quantity": 2,
          "unit": "tbsp",
          "assumptions": ["als Dip neben dem Teller"],
          "alternatives": ["Joghurt-Dip"],
          "recognition_confidence": "medium",
          "portion_confidence": "low",
          "candidates": []
        }
      ],
      "clarifications": ["Teilen Sie den Tisch? Dann nur das eigene Essen übernehmen."],
      "generated_by": "ai",
      "model": "claude-haiku-5-5",
      "generated_at": "2026-12-07T18:41:19Z",
      "created_at": "2026-12-07T18:41:12Z",
      "expires_at": "2026-12-08T18:41:12Z",
      "meal_id": null
    }
    """#)

    static let saveReady: NutritionRecognitionDraft = {
        let draft = ready
        let matchedItems = draft.items.filter { $0.candidates.first?.proposedPortion?.isSupported == true }
        return .init(id: draft.id, state: draft.state, failureReason: draft.failureReason, inputMethod: draft.inputMethod,
                     consumedAt: draft.consumedAt, timezone: draft.timezone, mealType: draft.mealType, language: draft.language,
                     items: matchedItems, clarifications: draft.clarifications, generatedBy: draft.generatedBy, model: draft.model,
                     generatedAt: draft.generatedAt, createdAt: draft.createdAt, expiresAt: draft.expiresAt, mealId: draft.mealId)
    }()

    static let noFood = draft(#"""
    {
      "id": "4b5c6d7e-8f90-4a1b-9c2d-3e4f5a6b7c81",
      "state": "no_food",
      "failure_reason": null,
      "input_method": "photo_import",
      "consumed_at": "2026-12-07T12:10:00+01:00",
      "timezone": "Europe/Berlin",
      "meal_type": "lunch",
      "language": "de-DE",
      "items": [],
      "clarifications": [],
      "generated_by": "ai",
      "model": "claude-haiku-5-5",
      "generated_at": "2026-12-07T11:12:05Z",
      "created_at": "2026-12-07T11:11:59Z",
      "expires_at": "2026-12-08T11:11:59Z",
      "meal_id": null
    }
    """#)

    static let failed = draft(#"""
    {
      "id": "5a6b7c8d-9e0f-4a1b-8c2d-3e4f5a6b7c82",
      "state": "failed",
      "failure_reason": "timeout",
      "input_method": "photo_capture",
      "consumed_at": "2026-12-07T19:30:00+01:00",
      "timezone": "Europe/Berlin",
      "meal_type": "dinner",
      "language": "de-DE",
      "items": [],
      "clarifications": [],
      "generated_by": null,
      "model": null,
      "generated_at": null,
      "created_at": "2026-12-07T18:35:40Z",
      "expires_at": "2026-12-08T18:35:40Z",
      "meal_id": null
    }
    """#)

    private static func draft(_ json: String) -> NutritionRecognitionDraft {
        guard let draft = try? APIClient.jsonDecoder.decode(NutritionRecognitionDraft.self, from: Data(json.utf8)) else {
            preconditionFailure("Invalid meal-photo sample")
        }
        return draft
    }
}

extension MockPlatformAPI: MealPhotoTransport {
    func epoch() async -> Int { 0 }
    func discard(id: UUID) async throws {}

    func post(encodedBody: Data, beforeAttempt: @escaping @Sendable () async throws -> Void) async throws
        -> NutritionRecognitionDraft {
        try await beforeAttempt()
        return MockMealPhoto.ready
    }
}
