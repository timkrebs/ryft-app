import SwiftUI
import UIKit

struct NutritionPhotoFlowView: View {
    let flow: MealPhotoFlowModel
    let portions: MealPhotoCandidatePortions
    var samplePhoto: PreparedMealPhoto?
    var search: NutritionPhotoSearchSource?
    var showsMealType = true
    var allowsMealTypeChanges = true
    var close: () -> Void = {}
    var searchInstead: () -> Void = {}
    var newPhoto: (MealPhotoSourceImage) -> Void = { _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var announcedDraft: UUID?
    @State private var choosesAnotherPhoto = false
    @State private var cameraFailure: String?

    private var photo: PreparedMealPhoto? { flow.photo ?? samplePhoto }

    private var isAnalysing: Bool {
        switch flow.state {
        case .preparing, .analysing: true
        default: false
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch flow.state {
                case .preparing, .analysing, .idle, .route:
                    MealPhotoAnalysingView(photo: photo, close: close)
                case .message(let message):
                    outcome(message)
                case .review(let review):
                    reviewPage(review)
                }
            }
            .animation(Theme.Motion.respecting(reduceMotion), value: isAnalysing)
        }
        .onDisappear {
            switch flow.state {
            case .preparing, .analysing: flow.cancel()
            case .review(let review): Task { await review.leave() }
            default: break
            }
        }
    }

    @ViewBuilder private func reviewPage(_ review: MealPhotoReviewModel) -> some View {
        switch review.state {
        case .closed(let reason, let requestID):
            SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Close"), .perform(close))) {
                VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                    if let image = photo.flatMap({ UIImage(data: $0.jpeg) }) { MealPhotoImage(image: image) }
                    InlineMessage(message: reason == .expired
                                  ? String(localized: LocalizedStringResource("This suggestion has expired.", locale: locale)) : reason.message,
                                  systemImage: "exclamationmark.circle",
                                  details: mealPhotoRequestDetails(requestID, locale: locale),
                                  action: (String(localized: LocalizedStringResource("Search instead", locale: locale)), searchInstead))
                }
            }
        default:
            NutritionPhotoReviewView(model: review, photo: photo, portions: portions, search: search,
                                     showsMealType: showsMealType, allowsMealTypeChanges: allowsMealTypeChanges, close: close)
                .task(id: review.draftID) {
                    guard announcedDraft != review.draftID else { return }
                    announcedDraft = review.draftID
                    let count = review.rows.count
                    let announcement = String(localized: LocalizedStringResource("Suggestion ready: \(count) foods",
                                                                                 locale: locale))
                    AccessibilityNotification.Announcement(announcement).post()
                }
        }
    }

    private func outcome(_ message: MealPhotoFlowModel.Message) -> some View {
        SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Close"), .perform(close))) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                if let image = photo.flatMap({ UIImage(data: $0.jpeg) }) { MealPhotoImage(image: image) }
                if let cameraFailure {
                    InlineMessage(message: cameraFailure, systemImage: "exclamationmark.circle")
                }
                MealPhotoMessageView(presentation: MealPhotoMessagePresentation(message)) { action in
                    switch action {
                    case .tryAgain: await flow.tryAgain()
                    case .tryAnotherPhoto:
                        cameraFailure = nil
                        choosesAnotherPhoto = true
                    case .searchInstead:
                        flow.searchInstead()
                        searchInstead()
                    }
                }
            }
        }
        .modifier(MealPhotoSourcePresenter(isPresented: $choosesAnotherPhoto, selected: { image in
            cameraFailure = nil
            newPhoto(image)
        }, cameraRefused: { cameraFailure = MealPhotoSourcePresenter.cameraFailure }))
    }
}

private struct MealPhotoAnalysingView: View {
    let photo: PreparedMealPhoto?
    let close: () -> Void

    @State private var takesAMoment = false
    @AccessibilityFocusState private var progressFocused: Bool

    var body: some View {
        SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Cancel"), .perform(close))) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                if let photo, let image = UIImage(data: photo.jpeg) {
                    MealPhotoImage(image: image, thumbnail: false)
                }
                PlaceholderRow(height: Theme.Metrics.listRowHeight) {
                    Text("Looking for foods in your photo")
                        .font(.ryft(.callout))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityFocused($progressFocused)
                }
                if takesAMoment { GroupFooter(Text("This can take a moment.")) }
            }
        }
        .task {
            progressFocused = true
            guard (try? await Task.sleep(for: .seconds(12))) != nil else { return }
            takesAMoment = true
        }
    }
}
