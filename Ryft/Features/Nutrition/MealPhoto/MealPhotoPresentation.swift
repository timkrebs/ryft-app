import SwiftUI
import UIKit

@MainActor
struct MealPhotoMessagePresentation {
    typealias Message = MealPhotoFlowModel.Message
    let message: Message

    init(_ message: Message) { self.message = message }

    var actions: [Message.Action] { message.actions }
    var requestID: String? { message.requestID }

    var sentence: LocalizedStringResource { message.text }

    var glyph: String {
        switch message.kind {
        case .offline: "wifi.exclamationmark"
        case .noFood, .declined: "camera"
        default: "exclamationmark.circle"
        }
    }
}

struct MealPhotoMessageView: View {
    typealias Action = MealPhotoFlowModel.Message.Action
    let presentation: MealPhotoMessagePresentation
    var identifier = "nutrition.photoOutcome"
    let perform: (Action) async -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        let actions = presentation.actions
        // InlineMessage has two action slots and draws the retry slot first.
        let first = actions.first
        let retry = actions.count > 1 || first == .tryAgain ? first : nil
        let plain = actions.dropFirst(retry == nil ? 0 : 1).first
        let action: (title: String, perform: () -> Void)? = plain.map { action in
            (action.title.localized(in: locale), {
                let _: Task<Void, Never> = Task { await perform(action) }
            })
        }
        InlineMessage(message: presentation.sentence.localized(in: locale), systemImage: presentation.glyph,
                      details: mealPhotoRequestDetails(presentation.requestID, locale: locale),
                      retry: retry.map { action in { await perform(action) } },
                      identifier: identifier, action: action, retryLabel: retry.map { Text($0.title) })
    }
}

extension LocalizedStringResource {
    func localized(in locale: Locale) -> String {
        var resource = self
        resource.locale = locale
        return String(localized: resource)
    }
}

func mealPhotoRequestDetails(_ id: String?, locale: Locale) -> String? {
    id.map { String(localized: LocalizedStringResource("Request ID \($0)", locale: locale)) }
}

/// The original catalog previews. Edits to the review amount must never change these values.
struct MealPhotoCandidatePortions {
    private struct Key: Hashable {
        let item: UUID
        let food: UUID
    }

    private var portions: [Key: NutritionCatalogSelection] = [:]

    init(_ draft: NutritionRecognitionDraft? = nil) {
        guard let draft, draft.state == .ready else { return }
        for item in draft.items {
            for candidate in item.candidates {
                portions[Key(item: item.id, food: candidate.foodId)] = candidate.proposedPortion
            }
        }
    }

    subscript(item: UUID, food: UUID) -> NutritionCatalogSelection? {
        portions[Key(item: item, food: food)]
    }
}

struct MealPhotoImage: View {
    let image: UIImage
    var thumbnail = true

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Metrics.neutralTileRadius, style: .continuous)
        Group {
            if thumbnail {
                Image(uiImage: image).resizable().scaledToFill().frame(width: 88, height: 88)
            } else {
                Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 320)
            }
        }
        .clipShape(shape)
        .overlay { shape.strokeBorder(Theme.separator, lineWidth: Theme.Metrics.hairline) }
        .frame(maxWidth: thumbnail ? nil : .infinity)
        .accessibilityHidden(true)
    }
}

struct MealPhotoButtonPair<Leading: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        if size.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Theme.Metrics.itemSpacing) {
                    leading()
                    trailing()
                }
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(spacing: Theme.Metrics.itemSpacing) {
            leading()
            trailing()
        }
    }
}
