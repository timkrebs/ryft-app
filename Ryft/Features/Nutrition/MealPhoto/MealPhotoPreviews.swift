#if DEBUG
import SwiftUI

@MainActor
enum MealPhotoPreview {
    private static let photo = try? MockMealPhoto.photo()

    static func screen(_ name: String) -> some View {
        Board(name: name)
    }

    static func dark(_ name: String) -> some View {
        screen(name).environment(\.colorScheme, .dark).preferredColorScheme(.dark).tint(Theme.textPrimary)
    }

    private struct Board: View {
        let name: String
        @Environment(\.locale) private var locale

        var body: some View {
            switch name {
            case "entry":
                SubpageScaffold(Text("Add food"), navigation: .back(.perform({}))) {
                    GroupedCard {
                        MealPhotoEntryRow(online: true) {}
                        GroupedRow.push(Text("Create private food"), icon: "plus") {}
                    }
                }
            case "review", "review-ready", "review-personal":
                ReviewBoard(draft: reviewDraft(german: locale.language.languageCode?.identifier == "de",
                                               saveReady: name == "review-ready", personal: name == "review-personal"))
                    .id(locale.identifier)
            case "consent":
                MealPhotoConsentView(model: MockMealPhoto.consent(state: .ask), policy: .privacy)
            case "profile", "profile-declined":
                SubpageScaffold(Text("Privacy and data")) {
                    MealPhotoPrivacyCard(choice: name == "profile" ? .granted : .declined,
                                         policy: .privacy, makeModel: { MockMealPhoto.consent() })
                }
            case "analysing":
                if let photo {
                    NutritionPhotoFlowView(flow: MockMealPhoto.flow(state: .analysing(photo)), portions: .init())
                }
            case "discarding", "discard-pending":
                let review = MockMealPhoto.review(state: name == "discarding" ? .discarding : .discardPending)
                NutritionPhotoFlowView(flow: MockMealPhoto.flow(state: .review(review)), portions: .init())
            case "declined":
                SubpageScaffold(Text("Add food")) {
                    MealPhotoPickerNotice(presentation: declined()) {}
                }
            case "search":
                NavigationStack {
                    NutritionPhotoFoodSearch(source: searchSource) { _, _ in }
                }
            default:
                NutritionPhotoFlowView(flow: MockMealPhoto.flow(state: .message(message(name))),
                                       portions: .init(), samplePhoto: photo)
            }
        }
    }

    private struct ReviewBoard: View {
        let draft: NutritionRecognitionDraft
        @State var review: MealPhotoReviewModel

        init(draft: NutritionRecognitionDraft) {
            self.draft = draft
            _review = State(initialValue: reviewModel(draft: draft))
        }

        var body: some View {
            NavigationStack {
                NutritionPhotoReviewView(model: review, photo: photo, portions: .init(draft), search: searchSource)
            }
        }
    }

    private static let searchSource = NutritionPhotoSearchSource { _ in
        .init(foods: [walnuts(german: false)], nextOffset: nil)
    }

    private static func walnuts(german: Bool) -> NutritionFoodMatch {
        .init(id: UUID(uuidString: "9d4e6f80-1b2c-4d3e-8f50-7a8b9c0d1e09")!,
              name: german ? "Walnüsse" : "Walnuts", brand: "", type: "generic", quality: "generic")
    }

    static func reviewModel(draft: NutritionRecognitionDraft? = nil) -> MealPhotoReviewModel {
        let draft = draft ?? reviewDraft(german: false)
        let model = MealPhotoReviewModel(draft: draft, session: MealPhotoSession(api: MockMealPhoto.API()),
                                         connectivity: .preview(online: true))
        let food = walnuts(german: draft.language == "de-DE")
        if let row = model.addFood(food) {
            model.setAmount(.init(foodId: food.id, quantity: 30, unit: "g"), for: row)
        }
        return model
    }

    private static func reviewDraft(german: Bool, saveReady: Bool = false, personal: Bool = false) -> NutritionRecognitionDraft {
        let original = saveReady ? MockMealPhoto.saveReady : MockMealPhoto.ready
        let labels = ["Apple", "Red wine", "Herbed quark"]
        let assumptions = [["estimated as medium"], ["one glass, about 150 mL"], ["served as a dip"]]
        let alternatives = [[], ["Grape juice"], ["Yogurt dip"]]
        let names = [["Apple, raw, with skin", "Apple juice"], ["Red wine"], []]
        let items = original.items.enumerated().map { index, item in
            var candidates = item.candidates.enumerated().map { offset, candidate in
                var portion = candidate.proposedPortion
                var matchBasis = candidate.matchBasis
                if !german, index == 0, offset == 0 {
                    portion?.label = "1 medium apple"
                    portion?.shortLabel = "Medium"
                }
                if personal, candidate.foodId == MockData.rememberedFood.foodId {
                    let grams = MockData.rememberedFood.quantity
                    matchBasis.insert(.personal, at: 0)
                    portion = .init(quantity: grams, unit: "g", gramWeight: grams, kcal: 72.8)
                }
                return NutritionRecognitionCandidate(foodId: candidate.foodId,
                                                      name: german ? candidate.name : names[index][offset],
                                                      brand: candidate.brand, matchConfidence: candidate.matchConfidence,
                                                      matchBasis: matchBasis, proposedPortion: portion)
            }
            if index == 0 {
                candidates.append(.init(foodId: UUID(uuidString: "b2e9f63c-0a1d-4c8f-a41b-22e0a57b90e3")!,
                                        name: german ? "Birne, roh" : "Pear, raw", brand: "",
                                        matchConfidence: .low, matchBasis: [.name], proposedPortion: nil))
            }
            return NutritionRecognitionItem(id: item.id, label: german ? item.label : labels[index], kind: item.kind,
                                             quantity: item.quantity, unit: item.unit,
                                             assumptions: german ? item.assumptions : assumptions[index],
                                             alternatives: german ? item.alternatives : alternatives[index],
                                             recognitionConfidence: item.recognitionConfidence,
                                             portionConfidence: item.portionConfidence, candidates: candidates)
        }
        return .init(id: original.id, state: original.state, failureReason: nil, inputMethod: original.inputMethod,
                     consumedAt: original.consumedAt, timezone: original.timezone, mealType: original.mealType,
                     language: german ? original.language : "en", items: items,
                     clarifications: german ? original.clarifications : ["Sharing the table? Keep only the food you ate."],
                     generatedBy: original.generatedBy, model: original.model, generatedAt: original.generatedAt,
                     createdAt: original.createdAt, expiresAt: original.expiresAt, mealId: nil)
    }

    private static func declined() -> MealPhotoPickerPresentation {
        let presentation = MealPhotoPickerPresentation()
        presentation.notice = message("declined")
        return presentation
    }

    private static func message(_ name: String) -> MealPhotoFlowModel.Message {
        switch name {
        case "nothing-found": .init(kind: .noFood, requestID: nil, actions: [.tryAnotherPhoto, .searchInstead])
        case "failed": .init(kind: .failedRetryable, requestID: nil, actions: [.tryAgain, .searchInstead])
        case "unclear": .init(kind: .failed, requestID: nil, actions: [.tryAnotherPhoto, .searchInstead])
        case "no-connection": .init(kind: .offline, requestID: nil, actions: [.tryAgain, .searchInstead])
        case "unavailable": .init(kind: .unavailable, requestID: "sample-request", actions: [.tryAgain, .searchInstead])
        case "used-up": .init(kind: .quotaUsedUp, requestID: "sample-quota", actions: [.searchInstead])
        case "unsupported": .init(kind: .imageUnsupported, requestID: "sample-image", actions: [.tryAnotherPhoto, .searchInstead])
        case "expired": .init(kind: .expired, requestID: nil, actions: [.tryAnotherPhoto, .searchInstead])
        case "unknown": .init(kind: .unknownDraft, requestID: nil, actions: [.searchInstead])
        default: .init(kind: .declined, requestID: nil, actions: [.searchInstead])
        }
    }
}

#Preview("Meal photo · entry") { MealPhotoPreview.dark("entry") }
#Preview("Meal photo · analysing") { MealPhotoPreview.dark("analysing") }
#Preview("Meal photo · privacy cover") {
    MealPhotoPreview.dark("analysing").environment(\.scenePhase, .inactive)
}
#Preview("Meal photo · discarding") { MealPhotoPreview.dark("discarding") }
#Preview("Meal photo · discard pending") { MealPhotoPreview.dark("discard-pending") }
#Preview("Meal photo · review") { MealPhotoPreview.dark("review") }
#Preview("Meal photo · review · ready to save") { MealPhotoPreview.dark("review-ready") }
#Preview("Meal photo · review · your usual") { MealPhotoPreview.dark("review-personal") }
#Preview("Meal photo · nothing found") { MealPhotoPreview.dark("nothing-found") }
#Preview("Meal photo · failed, retryable") { MealPhotoPreview.dark("failed") }
#Preview("Meal photo · unclear") { MealPhotoPreview.dark("unclear") }
#Preview("Meal photo · no connection") { MealPhotoPreview.dark("no-connection") }
#Preview("Meal photo · used up") { MealPhotoPreview.dark("used-up") }
#Preview("Meal photo · unavailable") { MealPhotoPreview.dark("unavailable") }
#Preview("Meal photo · unsupported") { MealPhotoPreview.dark("unsupported") }
#Preview("Meal photo · expired") { MealPhotoPreview.dark("expired") }
#Preview("Meal photo · unknown draft") { MealPhotoPreview.dark("unknown") }
#Preview("Meal photo · consent") { MealPhotoPreview.dark("consent") }
#Preview("Meal photo · declined") { MealPhotoPreview.dark("declined") }
#Preview("Meal photo · Profile allowed") { MealPhotoPreview.dark("profile") }
#Preview("Meal photo · Profile declined") { MealPhotoPreview.dark("profile-declined") }
#Preview("Meal photo · search") { MealPhotoPreview.dark("search") }
#Preview("Meal photo · review · German") {
    MealPhotoPreview.dark("review").environment(\.locale, Locale(identifier: "de"))
}
#Preview("Meal photo · review · AX5") {
    MealPhotoPreview.dark("review").dynamicTypeSize(.accessibility5)
}
#Preview("Meal photo · consent · German") {
    MealPhotoPreview.dark("consent").environment(\.locale, Locale(identifier: "de"))
}
#Preview("Meal photo · consent · AX5") {
    MealPhotoPreview.dark("consent").dynamicTypeSize(.accessibility5)
}
#endif
