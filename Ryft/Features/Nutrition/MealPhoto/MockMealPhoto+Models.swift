import CoreGraphics
import Foundation
import ImageIO

@MainActor
extension MockMealPhoto {
    static func consent(state: MealPhotoConsentModel.State = .idle) -> MealPhotoConsentModel {
        MealPhotoConsentModel(session: MealPhotoSession(api: API(choice: nil)), privacyPolicyVersion: "2027-01-15",
                              appVersion: "1.3.0 (58)", initialState: state)
    }

    static func flow(state: MealPhotoFlowModel.State = .idle) -> MealPhotoFlowModel {
        MealPhotoFlowModel(session: MealPhotoSession(api: API()), connectivity: .preview(online: true),
                           consumedAt: ready.consumedAt ?? ready.createdAt, timezone: ready.timezone ?? "Europe/Berlin",
                           mealType: ready.mealType ?? "dinner", catalogLocale: NutritionCatalogLocale(appLanguage: "de"),
                           upload: { _, _ in .draft(ready) }, initialState: state)
    }

    static func review(state: MealPhotoReviewModel.State = .editing) -> MealPhotoReviewModel {
        MealPhotoReviewModel(draft: ready, session: MealPhotoSession(api: API()),
                             connectivity: .preview(online: true), initialState: state)
    }

    /// An illustrated plate for the analysing state and thumbnails.
    static func photo() throws -> PreparedMealPhoto {
        let width = 1176, height = 1568
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw MealPhotoPreparer.PreparationError.encodingFailed
        }
        context.setFillColor(red: 0.42, green: 0.28, blue: 0.21, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let plate = CGRect(x: 128, y: 324, width: 920, height: 920)
        context.setFillColor(red: 0.94, green: 0.90, blue: 0.81, alpha: 1)
        context.fillEllipse(in: plate)
        context.setStrokeColor(red: 0.78, green: 0.73, blue: 0.65, alpha: 1)
        context.setLineWidth(12)
        context.strokeEllipse(in: plate.insetBy(dx: 42, dy: 42))

        context.setFillColor(red: 0.75, green: 0.26, blue: 0.18, alpha: 1)
        context.fillEllipse(in: CGRect(x: 311, y: 800, width: 410, height: 286))
        context.setFillColor(red: 0.31, green: 0.45, blue: 0.21, alpha: 1)
        context.addPath(CGPath(roundedRect: CGRect(x: 498, y: 491, width: 350, height: 244),
                               cornerWidth: 62, cornerHeight: 62, transform: nil))
        context.fillPath()

        guard let image = context.makeImage() else { throw MealPhotoPreparer.PreparationError.encodingFailed }
        return try MealPhotoPreparer.prepare(image, orientation: .up)
    }

    final class API: MealPhotoAPI {
        private var choice: AIConsentChoice?
        private var revision = "sample-revision"
        private var discarded = false
        private var savedMeal: NutritionMeal?

        init(choice: AIConsentChoice? = .granted) {
            self.choice = choice
        }

        func me() async throws -> User {
            var user = MockData.user
            user.aiConsents = [AIConsentPurpose.mealPhoto.rawValue: .init(
                choice: choice.map { AIConsentState(rawValue: $0.rawValue) }, policyVersion: "2027-01-15",
                decidedAt: nil, revision: revision)]
            return user
        }

        func postAIConsent(_ post: AIConsentPost) async throws {
            if post.choice == .granted && post.revision != revision {
                throw APIError.http(409, "", code: .consentChanged)
            }
            choice = post.choice
            revision = UUID().uuidString
        }

        func mealRecognitionDraft(id: UUID) async throws -> NutritionRecognitionDraft {
            guard id == ready.id else { throw APIError.http(404, "") }
            guard discarded || savedMeal != nil else { return ready }
            return .init(id: id, state: savedMeal == nil ? .discarded : .confirmed,
                         failureReason: nil, inputMethod: nil, consumedAt: nil,
                         timezone: nil, mealType: nil, language: nil, items: [], clarifications: [], generatedBy: nil,
                         model: nil, generatedAt: nil, createdAt: ready.createdAt, expiresAt: ready.expiresAt,
                         mealId: savedMeal?.id)
        }

        func nutritionMeal(_ id: UUID) async throws -> NutritionMeal {
            guard let savedMeal, savedMeal.id == id else { throw APIError.http(404, "") }
            return savedMeal
        }

        func confirmMealRecognition(id: UUID, encodedBody: Data) async throws -> NutritionMeal {
            guard id == ready.id else { throw APIError.http(404, "") }
            guard !discarded else { throw APIError.http(409, "", code: .recognitionNotOpen) }
            let meal = NutritionMeal(id: savedMealID, clientRequestId: id, consumedAt: ready.consumedAt ?? ready.createdAt,
                                     timezone: "Europe/Berlin", localDate: "2026-12-07", mealType: "dinner",
                                     inputMethod: "photo_capture", name: "", notes: "", revision: 1, items: [])
            savedMeal = meal
            return meal
        }

        func discardMealRecognition(id: UUID) async throws {
            if id == ready.id, savedMeal == nil { discarded = true }
        }

        func nutritionFood(id: UUID, language: String) async throws -> NutritionFoodDetail {
            guard let candidate = ready.items.lazy.flatMap(\.candidates).first(where: { $0.foodId == id }) else {
                throw APIError.http(404, "")
            }
            return .init(id: id, name: candidate.name, brand: candidate.brand, type: "generic", quality: "generic",
                         densityGMl: candidate.proposedPortion?.volumeMl == nil && candidate.proposedPortion != nil ? nil : 1,
                         qualityProfile: nil, names: [], sources: [], portions: [], nutrients: [])
        }

        func nutritionFoodPortions(id: UUID, language: String) async throws -> [NutritionFoodPortion] {
            guard id == ready.items.first?.candidates.first?.foodId else { return [] }
            return [.init(id: smallApplePortionID, sourceId: savedMealID, label: "1 kleiner Apfel", labels: nil,
                          quantity: 1, unit: "portion", weightG: 149, volumeMl: nil, estimated: false)]
        }

        private let savedMealID = UUID(uuid: (0xD4, 0xF6, 0xA8, 0xB0, 0x2C, 0x3E, 0x4F, 0x50,
                                              0x9A, 0x1B, 0x2C, 0x3D, 0x4E, 0x5F, 0x6A, 0x70))
        private let smallApplePortionID = UUID(uuid: (0x5D, 0x0B, 0x8C, 0x1E, 0x2F, 0x47, 0x4A, 0x6B,
                                                      0x8E, 0x13, 0x91, 0xC2, 0xD4, 0xE5, 0xF6, 0x02))
    }
}
