import Foundation
import Testing
@testable import Ryft

@MainActor
struct MealPhotoPresentationTests {
    private typealias Message = MealPhotoFlowModel.Message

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
        #expect(unclear.sentence(locale: en) == "We couldn't tell what's in this photo.")
        #expect(unclear.sentence(locale: de) == "Wir konnten nicht erkennen, was auf diesem Foto ist.")
        #expect(unreadable.sentence(locale: en) == "The photo couldn't be read this time.")
        #expect(retryable.sentence(locale: en) == "The photo couldn't be read this time.")
        #expect(unknown.sentence(locale: en) == "Nothing could be recognised. You can log it by hand.")
        #expect(unknown.sentence(locale: de) == "Es konnte nichts erkannt werden. Du kannst sie von Hand erfassen.")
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
}
