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
    var newPhoto: (MealPhotoSourceImage, UUID) -> Void = { _, _ in }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var announcedDraft: UUID?
    @State private var choosesAnotherPhoto = false
    @State private var cameraFailure: String?

    private var photo: PreparedMealPhoto? { flow.photo ?? samplePhoto }

    static func showsPrivacyCover(in phase: ScenePhase) -> Bool { phase != .active }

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
        .analyticsScreen(.mealPhoto)
        .modifier(MealPhotoPrivacyCover())
        .onDisappear {
            switch flow.state {
            case .preparing, .analysing: flow.cancel()
            case .review(let review): Task { await review.leave() }
            default: break
            }
        }
    }

    @ViewBuilder private func reviewPage(_ review: MealPhotoReviewModel) -> some View {
        reviewContent(review)
            .onChange(of: review.state) { _, state in
                if state == .discarded { close() }
            }
    }

    @ViewBuilder private func reviewContent(_ review: MealPhotoReviewModel) -> some View {
        switch review.state {
        case .discardPending:
            SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Close"), .perform(close))) {
                InlineMessage(message: LocalizedStringResource("mealPhoto.discard.pending").localized(in: locale),
                              systemImage: "exclamationmark.circle",
                              details: mealPhotoRequestDetails(review.discardRequestID, locale: locale))
            }
        case .closed(let reason, let requestID):
            SubpageScaffold(Text("Your photo"), navigation: .close(label: Text("Close"), .perform(close))) {
                VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                    if let image = photo.flatMap({ UIImage(data: $0.jpeg) }) { MealPhotoImage(image: image) }
                    InlineMessage(message: reason.message.localized(in: locale),
                                  systemImage: "exclamationmark.circle",
                                  details: mealPhotoRequestDetails(requestID, locale: locale),
                                  action: (MealPhotoFlowModel.Message.Action.searchInstead.title.localized(in: locale),
                                           searchInstead))
                }
            }
        default:
            NutritionPhotoReviewView(model: review, photo: photo, portions: portions, search: search,
                                     showsMealType: showsMealType, allowsMealTypeChanges: allowsMealTypeChanges)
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
                        flow.sourcePickerOpened()
                        choosesAnotherPhoto = true
                    case .searchInstead:
                        flow.searchInstead()
                        searchInstead()
                    }
                }
            }
        }
        .modifier(MealPhotoSourcePresenter(isPresented: $choosesAnotherPhoto, authorize: flow.authorizeSource,
                                           selected: { image, source in
            cameraFailure = nil
            newPhoto(image, source)
        }, cameraRefused: { cameraFailure = MealPhotoSourcePresenter.cameraFailure }))
    }
}

struct MealPhotoPrivacyCover: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let covered = NutritionPhotoFlowView.showsPrivacyCover(in: scenePhase)
        content
            .accessibilityHidden(covered)
            .allowsHitTesting(!covered)
            .overlay {
                if covered {
                    Theme.background.ignoresSafeArea().accessibilityHidden(true)
                }
            }
            .transaction(value: covered) {
                $0.animation = nil
                $0.disablesAnimations = true
            }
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
