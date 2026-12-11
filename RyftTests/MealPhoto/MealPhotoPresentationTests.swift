import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
@testable import Ryft

@MainActor
struct MealPhotoPresentationTests {
    private typealias Message = MealPhotoFlowModel.Message

    @Test(arguments: [true, false])
    func closingRecognitionDismissesReviewAndPreservesTheDraft(online: Bool) async throws {
        let env = AppEnvironment.test(clock: TestClock(now: MockData.today), flags: [.nutritionDiaryEnabled: true, .nutritionRecognition: true])
        let flags = try #require(env.flags as? StaticFlags)
        flags.plus = PlusConfig(productIds: [], subscriptionGroupId: nil, features: ["nutrition.photo": false])
        env.mealPhotoGate = { nil }
        let account = try #require(env.auth.accountID)
        let id = try #require(UUID(uuidString: account))
        var user = User(id: id, name: "Sample", tz: "UTC", maxHr: 190, sleepBaseMin: 480,
                        aiConsents: MealPhotoConsentModelTests.user(.granted, revision: "sample-revision").aiConsents)
        user.birthYear = 1990
        let diary = NutritionDiaryModel(env: env, api: APIClient(tokens: FakeTokens()), account: account, timezone: "UTC")
        let context = MealPhotoPickerPresentation.Context(diary: diary, mealType: nil, mealTypeDisabled: false,
                                                          locale: NutritionCatalogLocale(), saved: {})
        let presentation = MealPhotoPickerPresentation()
        presentation.begin(.ready, context: context, env: env, currentUser: { [user] in user })
        let source = try #require(await presentation.authorizeSource(env: env))
        presentation.receive(.library(try MockMealPhoto.photo().jpeg), source: source, env: env)
        try #require(await eventually {
            if case .review = presentation.flow?.state { return true }
            return false
        })
        let flow = try #require(presentation.flow)
        guard case .review(let review) = flow.state else { return }
        env.connectivityMonitor.update(online)
        flags.overrides[.nutritionRecognition] = false
        presentation.reset()
        guard case .idle = flow.state else {
            Issue.record("A dismissed cover could still discard its review on disappearance")
            return
        }
        presentation.coverDismissed(env: env, context: context)
        await Task { @MainActor in
            env.connectivityMonitor.update(true)
            await env.mealPhotoPendingDeletion.retry()
        }.value
        #expect(!presentation.cover && presentation.flow == nil)
        #expect(review.state == .editing && !review.rows.isEmpty)
    }

    @Test func f3_privacyCoverAppearsBeforeBackgrounding() {
        #expect(!NutritionPhotoFlowView.showsPrivacyCover(in: .active))
        #expect(NutritionPhotoFlowView.showsPrivacyCover(in: .inactive))
        #expect(NutritionPhotoFlowView.showsPrivacyCover(in: .background))
    }

    @Test func cameraPresentationCoversItsContentWhenTheSceneIsInactiveOrBackgrounded() throws {
        let background = try #require(RenderedBitmap(Theme.background.frame(width: 8, height: 8), scale: 1))
        for phase in [ScenePhase.active, .inactive, .background] {
            let camera = MealPhotoSourcePresenter.cameraContent(Color.red)
                .frame(width: 8, height: 8)
                .environment(\.scenePhase, phase)
            let rendered = try #require(RenderedBitmap(camera, scale: 1))
            #expect((rendered.bytes == background.bytes) == (phase != .active))
        }
    }

    @Test(arguments: DynamicTypeSize.allCases)
    func d3_saveBarIsCompactAtAccessibilitySizes(size: DynamicTypeSize) {
        #expect(NutritionPhotoReviewView.saveBarLayout(for: size) == (size.isAccessibilitySize ? .compact : .regular))
    }

    @Test func outcomeUsesModelActionOrderAndRequestID() {
        let message = Message(kind: .expired, requestID: "sample-expired",
                              actions: [.searchInstead, .tryAnotherPhoto])
        let presentation = MealPhotoMessagePresentation(message)
        #expect(presentation.actions == message.actions)
        #expect(presentation.requestID == message.requestID)
    }

    @Test func failureCopyDistinguishesUnclearDraftsFromUnreadableResponses() {
        let unclear = MealPhotoMessagePresentation(
            Message(kind: .failed, requestID: nil, actions: [.tryAnotherPhoto, .searchInstead]))
        let unreadable = MealPhotoMessagePresentation(
            Message(kind: .failed, requestID: "sample-failure", actions: [.searchInstead]))
        let retryable = MealPhotoMessagePresentation(
            Message(kind: .failedRetryable, requestID: nil, actions: [.tryAgain, .searchInstead]))
        let unknown = MealPhotoMessagePresentation(
            Message(kind: .unknownDraft, requestID: nil, actions: [.searchInstead]))
        let en = Locale(identifier: "en")
        let de = Locale(identifier: "de")
        #expect(unclear.sentence.localized(in: en) == "We couldn't tell what's in this photo.")
        #expect(unclear.sentence.localized(in: de) == "Wir konnten nicht erkennen, was auf diesem Foto ist.")
        #expect(unreadable.sentence.localized(in: en) == "The photo couldn't be read this time.")
        #expect(retryable.sentence.localized(in: en) == "The photo couldn't be read this time.")
        #expect(unknown.sentence.localized(in: en) == "Nothing could be recognised. You can log it by hand.")
        #expect(unknown.sentence.localized(in: de) == "Es konnte nichts erkannt werden. Du kannst sie von Hand erfassen.")
    }

    @Test(arguments: [
        ("en", "Choose a food for each item, or remove it.", "Try another photo", "This suggestion was discarded."),
        ("de", "Wähle für jeden Eintrag ein Lebensmittel oder entferne ihn.", "Anderes Foto versuchen",
         "Dieser Vorschlag wurde verworfen."),
    ])
    func reviewMessagesAndOutcomeActionsUseTheRequestedLocale(
        language: String, blocker: String, action: String, closure: String
    ) throws {
        let locale = Locale(identifier: language)
        let reason = try #require(MockMealPhoto.review().saveBlocker)
        #expect(reason.message.localized(in: locale) == blocker)
        #expect(Message.Action.tryAnotherPhoto.title.localized(in: locale) == action)
        #expect(MealPhotoReviewModel.ClosureReason.discarded.message.localized(in: locale) == closure)
    }

    @Test func reviewSampleCoversMatchesUnmatchedDrinkAndUserAddition() throws {
        let review = MealPhotoPreview.reviewModel()
        let apple = try #require(review.rows.first)
        #expect(apple.candidates.count == 3)
        #expect(apple.chosenCandidate?.id == apple.candidates.first?.id)
        #expect(apple.recognitionConfidence == .high)
        #expect(apple.portionConfidence == .medium)
        #expect(apple.candidates.contains { $0.needsCheck })
        #expect(review.rows.contains { $0.kind == .drink && $0.needsCheck })
        #expect(review.rows.contains { $0.draftItemID != nil && $0.candidates.isEmpty })
        #expect(review.rows.contains { $0.draftItemID == nil && $0.recognitionConfidence == nil })
        #expect(!review.clarifications.isEmpty)
    }

    @Test func candidateDetailsKeepTheOriginalPortionAfterAnEdit() throws {
        let draft = MockMealPhoto.ready
        let item = try #require(draft.items.first)
        let candidate = try #require(item.candidates.first)
        let portions = MealPhotoCandidatePortions(draft)
        let review = MockMealPhoto.review()
        review.setAmount(.init(foodId: candidate.foodId, quantity: 50, unit: "g", portionId: nil), for: item.id)
        let proposed = portions[item.id, candidate.foodId]
        #expect(proposed?.gramWeight == 182)
        #expect(proposed?.kcal == candidate.proposedPortion?.kcal)
        #expect(review.rows.first?.amount?.quantity == 50)
    }

    @Test func saveReadyReviewSampleCanSaveImmediately() {
        let draft = MockMealPhoto.saveReady
        let review = MealPhotoPreview.reviewModel(draft: draft)
        #expect(!draft.items.isEmpty)
        #expect(review.rows.allSatisfy { $0.foodID != nil && $0.amount != nil })
        #expect(review.saveBlocker == nil)
        #expect(review.canSave)
    }

    @Test func samplePhotoIsPortraitAndHasDistinctColours() throws {
        let photo = try MockMealPhoto.photo()
        let source = try #require(CGImageSourceCreateWithData(photo.jpeg as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(image.width == 1176)
        #expect(image.height == 1568)

        let context = try #require(CGContext(data: nil, width: 3, height: 4, bitsPerComponent: 8, bytesPerRow: 12,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: 3, height: 4))
        let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        let colours = Set(stride(from: 0, to: 48, by: 4).map { offset in
            // Group close shades so JPEG variation in a flat background cannot supply the colours.
            [bytes[offset] / 32, bytes[offset + 1] / 32, bytes[offset + 2] / 32]
        })
        #expect(colours.count >= 4)
    }
}
