import SwiftUI
import UIKit

struct NutritionPhotoReviewView: View {
    let model: MealPhotoReviewModel
    let photo: PreparedMealPhoto?
    let portions: MealPhotoCandidatePortions
    var search: NutritionPhotoSearchSource?
    var showsMealType = true
    var allowsMealTypeChanges = true

    private enum SearchTarget: Hashable {
        case add, replace(UUID)
    }

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var searchTarget: SearchTarget?
    @State private var confirmsDiscard = false

    private var canAdd: Bool { model.canEdit && model.rows.count < NutritionMealEditor.maximumItems }
    private var footnote: Text { Text("Nothing is saved until you tap Save.") }

    enum SaveBarLayout { case regular, compact }

    static func saveBarLayout(for size: DynamicTypeSize) -> SaveBarLayout {
        size.isAccessibilitySize ? .compact : .regular
    }

    var body: some View {
        let discarding = model.state == .discarding
        let blocker = discarding ? nil : model.saveBlocker.map { Text($0.message) }
        let compact = Self.saveBarLayout(for: typeSize) == .compact
        SubpageScaffold(Text("Check your meal"), navigation: discarding ? .none
                        : .close(label: Text("Discard"), .perform(requestDiscard))) {
            if !discarding {
                CircleButton(systemImage: "plus", accessibilityLabel: Text("Add food")) { searchTarget = .add }
                    .disabled(!canAdd)
            }
        } content: {
            if discarding {
                GroupFooter(Text("mealPhoto.discard.progress"))
            } else {
                reviewContent(compact: compact, blocker: blocker)
            }
        }
        .pinnedBar(caption: compact ? nil : blocker, footnote: compact || discarding ? nil : footnote) {
            if compact {
                VStack(spacing: Theme.Metrics.itemSpacing) {
                    discardButton.accessibilityShowsLargeContentViewer()
                    saveButton(blocker).accessibilityShowsLargeContentViewer()
                }
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            } else {
                MealPhotoButtonPair { discardButton } trailing: { saveButton(blocker) }
            }
        }
        .navigationDestination(item: $searchTarget) { target in
            if let search {
                NutritionPhotoFoodSearch(source: search) { food, amount in
                    select(food, amount: amount, target: target)
                }
            }
        }
        .confirmationDialog("Discard this suggestion?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive, action: discard)
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text("Your changes won't be saved.")
        }
    }

    private func reviewContent(compact: Bool, blocker: Text?) -> some View {
        VStack(alignment: .leading, spacing: GroupedListSpec.groupSpacing) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                photoCredit
                ForEach(Array(model.clarifications.enumerated()), id: \.offset) { _, clarification in
                    MealPhotoHint(clarification: clarification)
                }
            }
            ForEach(model.rows) { row in
                NutritionPhotoReviewItemCard(model: model, row: row, portions: portions,
                                             search: { searchTarget = .replace(row.id) }, remove: {
                    withAnimation(Theme.Motion.respecting(reduceMotion)) { model.removeRow(row.id) }
                })
                .transition(.opacity)
            }
            addFood
            if showsMealType { mealTypeRow }
            if case .saveFailed(let requestID) = model.state {
                InlineMessage(message: model.saveFailureMessage.localized(in: locale), systemImage: "exclamationmark.circle",
                              details: mealPhotoRequestDetails(requestID, locale: locale), retry: { await model.save() })
            }
            if compact {
                if let blocker { GroupFooter(blocker) }
                GroupFooter(footnote)
            }
        }
    }

    private var discardButton: some View {
        PillButton(Text("Discard"), style: .secondary, action: requestDiscard)
            .disabled(!model.canDiscard)
    }

    private func saveButton(_ blocker: Text?) -> some View {
        PillButton(Text("Save"), style: .secondary, busy: model.state == .saving) { await model.save() }
            .disabled(!model.canSave && model.state != .saving)
            .accessibilityHint(blocker ?? Text(verbatim: ""))
    }

    private var photoCredit: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Metrics.itemSpacing))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.Metrics.itemSpacing))
        return layout {
            if let photo, let image = UIImage(data: photo.jpeg) { MealPhotoImage(image: image) }
            VStack(alignment: .leading, spacing: NoteBlock.labelGap) {
                Rectangle().fill(Theme.textTertiary)
                    .frame(width: NoteBlock.ruleWidth, height: Theme.Metrics.hairline)
                    .accessibilityHidden(true)
                Text("Suggested by AI from your photo").font(.ryft(.label)).foregroundStyle(Theme.textTertiary)
                Text("Check before saving. Amounts are estimates.")
                    .font(.ryft(.callout)).foregroundStyle(Theme.textSecondary)
                    .padding(.top, NoteBlock.paragraphGap - NoteBlock.labelGap)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var addFood: some View {
        GroupedCard(footer: Text("Foods at the edge of a photo can be missed. Add anything that's missing.")) {
            GroupedRow.action(Text("Add food"), systemImage: "plus", identifier: "nutrition.photoAddFood") {
                searchTarget = .add
            }
            .disabled(!canAdd)
        }
    }

    private var mealTypeRow: some View {
        let chosen = NutritionMealType(rawValue: model.mealType ?? "") ?? .other
        return GroupedCard {
            GroupedRow.menu(Text("Meal type"), value: mealTypeTitle(chosen)) {
                NutritionMealType.picker(selection: Binding(get: { chosen }, set: {
                    model.updateLogContext(mealType: $0.rawValue)
                }))
            }
            .disabled(!model.canEdit || !allowsMealTypeChanges)
        }
    }

    private func mealTypeTitle(_ type: NutritionMealType) -> Text {
        switch type {
        case .breakfast: Text("Breakfast")
        case .lunch: Text("Lunch")
        case .dinner: Text("Dinner")
        case .snack: Text("Snack")
        case .other: Text("Other")
        }
    }

    private func requestDiscard() {
        guard model.canDiscard else { return }
        if model.hasEdits { confirmsDiscard = true }
        else { discard() }
    }

    private func discard() {
        Task { await model.discard() }
    }

    private func select(_ food: NutritionFoodMatch, amount: NutritionMealSelection?, target: SearchTarget) {
        let row: UUID?
        switch target {
        case .add: row = model.addFood(food)
        case .replace(let id):
            model.replaceFood(for: id, with: food)
            row = id
        }
        if let row, let amount { model.setAmount(amount, for: row) }
        searchTarget = nil
    }
}

/// A clarification has the InlineMessage layout, while its supplied text stays explicitly verbatim.
private struct MealPhotoHint: View {
    let clarification: String
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .callout) private var iconSize = InlineMessageSpec.glyphSize
    @ScaledMetric(relativeTo: .callout) private var iconColumn = InlineMessageSpec.glyphColumn

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: InlineMessageSpec.glyphGapAbove))
            : AnyLayout(HStackLayout(alignment: .top, spacing: InlineMessageSpec.glyphGap))
        layout {
            Image(systemName: "info.circle")
                .font(.system(size: iconSize))
                .frame(width: iconColumn, alignment: typeSize.isAccessibilitySize ? .leading : .center)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: InlineMessageSpec.captionGap) {
                Text(verbatim: clarification).font(.ryft(.callout)).foregroundStyle(Theme.textPrimary)
                Text("Note from the AI").font(.ryft(.caption)).foregroundStyle(Theme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, InlineMessageSpec.horizontalPadding)
        .padding(.top, InlineMessageSpec.topPadding)
        .padding(.bottom, InlineMessageSpec.bottomPadding)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: InlineMessageSpec.radius))
        .accessibilityElement(children: .combine)
    }
}
