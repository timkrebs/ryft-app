#if DEBUG
import SwiftUI

struct PantryRecipe: View {
    let model: SummitModel
    let slot: Int
    private var flow: PantryFlow { model.pantry }
    private var draft: PantryDraft { flow.draft }
    @AccessibilityFocusState private var titleFocus: Bool

    var body: some View {
        let recipe = draft.recipe(flow.phase, flow.day, slot)
        VStack(alignment: .leading, spacing: 9) {
            if recipe >= 0 {
                PantryPlate(recipe: recipe, entrance: model.reduced ? 0 : 0.6)
                    .frame(width: 164, height: 164)
                    .frame(maxWidth: .infinity, minHeight: 182)
                    .background(PantryPlate.tone(recipe), in: RoundedRectangle(cornerRadius: 23))
                    .clipShape(RoundedRectangle(cornerRadius: 23))
                instructions(recipe)
                PantryMenuReply(model: model, message: summit("pantry_menu_change"))
                alternatives
            } else {
                Text(verbatim: summit("pantry_menu_unavailable")).font(.headline).summitCard()
            }
        }
        .onAppear { titleFocus = true }
    }

    private func instructions(_ recipe: Int) -> some View {
        let date = draft.date(flow.phase, flow.day)
        let time = summit("pantry_menu_clock", draft.time(flow.day, slot))
        let duration = summit("pantry_menu_minutes", PantryDraft.minutes(recipe))
        let ingredients = PantryDraft.ingredients(recipe).map { PantryDraft.ingredient($0) }
        let link = draft.link(flow.phase, flow.day, slot)
        return VStack(alignment: .leading, spacing: 9) {
            Text(verbatim: [date, time, duration].joined(separator: " · ")).font(.caption).foregroundStyle(DirectionColor.muted)
            Text(verbatim: PantryDraft.name(recipe)).font(.title2.bold())
                .accessibilityAddTraits(.isHeader).accessibilityFocused($titleFocus)
                .accessibilityIdentifier("pantry.recipe.title")
            Text(verbatim: [summit("pantry_menu_slot_\(slot)"), link].filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.footnote.weight(.semibold))
            Text(verbatim: ingredients.joined(separator: ", ")).font(.subheadline)
            Text(verbatim: PantryDraft.instructions(recipe)).font(.subheadline)
        }
        .fixedSize(horizontal: false, vertical: true).summitCard()
    }

    private var alternatives: some View {
        let choices = draft.alternatives(flow.phase, flow.day, slot)
        return VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: summit("pantry_menu_swap")).font(.headline).accessibilityAddTraits(.isHeader)
            if choices.isEmpty {
                Text(verbatim: summit("pantry_menu_no_swap")).font(.footnote)
            } else if !flow.ready {
                Text(verbatim: summit("pantry_menu_locked")).font(.footnote)
            } else {
                ForEach(choices, id: \.self) { option in
                    Button { flow.swap(slot, option) } label: {
                        HStack(spacing: 7) {
                            RaceWeekPair {
                                Text(verbatim: PantryDraft.name(option)).font(.subheadline.bold())
                            } trailing: {
                                Text(verbatim: summit("pantry_menu_minutes", PantryDraft.minutes(option)))
                                    .font(.caption).foregroundStyle(DirectionColor.scoreTrack)
                            }
                            DirectionIconView(.right, size: 14).accessibilityHidden(true)
                        }
                        .multilineTextAlignment(.leading).padding(.horizontal, 12).padding(.vertical, 7)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(DirectionColor.cloud, in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(SummitPress()).accessibilityIdentifier("pantry.swap.\(option)")
                }
            }
        }.summitCard()
    }
}

struct PantryMenuReply: View {
    let model: SummitModel
    let message: String
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 7)) : AnyLayout(HStackLayout(alignment: .top, spacing: 7))
        layout {
            if model.kind != nil {
                SummitAvatar(model: model, pose: .review, size: 35)
                    .frame(width: 38, height: 35)
                    .background(SummitInk.lavender, in: RoundedRectangle(cornerRadius: 14))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: model.kind == nil ? summit("pantry_chat_ai") : summit("pantry_chat_name", model.name))
                    .font(.caption2.bold())
                Text(verbatim: message).font(.footnote).fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 13).padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DirectionColor.pure, in: UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 18,
                                                                        bottomTrailingRadius: 18, topTrailingRadius: 18))
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ScrollView { PantryRecipe(model: SummitModel(), slot: 3).padding(14) }.background(DirectionColor.cloud).directionPresented()
}
#endif
