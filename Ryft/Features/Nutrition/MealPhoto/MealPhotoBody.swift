import Foundation

struct MealPhotoLogContext: Sendable {
    let inputMethod: NutritionRecognitionInputMethod
    let consumedAt: Date
    let timezone: String
    let mealType: String
    let language: String
}

/// Build once for each photo or explicit Try again. Every automatic resend uses these bytes.
@concurrent
func encodeMealPhotoBody(_ photo: PreparedMealPhoto, revision: String, context: MealPhotoLogContext) async throws -> Data {
    // Foundation generates a version 4 UUID, which cannot be the zero UUID.
    let post = NutritionRecognitionImagePost(clientRequestId: UUID(), inputMethod: context.inputMethod,
                                             consumedAt: context.consumedAt, timezone: context.timezone,
                                             mealType: context.mealType, language: context.language,
                                             aiConsentRevision: revision, image: photo.jpeg)
    return try APIClient.encodeMealRecognitionImage(post)
}
