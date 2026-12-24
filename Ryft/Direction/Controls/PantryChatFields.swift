#if DEBUG
import SwiftUI

extension PantryDraft {
    var pantryChatGoal: String { summit("pantry_chat_goal_\(race)") }
}

struct PantryChatFields: View {
    let flow: PantryFlow
    private var draft: PantryDraft { flow.draft }
    private var motion = DirectionInteractionMotion()
    private var reduceMotion: Bool { motion.reduceMotion }
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        VStack(spacing: 9) {
            switch flow.step {
            case 0:
                VStack(alignment: .leading, spacing: 10) {
                    choices("race", selection: draft.race, count: 3) { $0.race = $1 }
                    choices("focus", selection: draft.focus, count: 3) { $0.focus = $1 }
                }.summitCard()
            case 1:
                VStack(alignment: .leading, spacing: 10) {
                    choices("diet", selection: draft.diet, count: 3) { $0.diet = $1 }
                    choices("quick", selection: draft.quick ? 1 : 0) { $0.quick = $1 == 1 }
                    choices("meals", selection: draft.snack ? 1 : 0) { $0.snack = $1 == 1 }
                    if draft.diet == 0 {
                        choices("fish", selection: draft.fish ? 0 : 1) { $0.fish = $1 == 0 }
                    }
                }.summitCard()
            case 2:
                VStack(alignment: .leading, spacing: 8) {
                    choices("clock", selection: draft.morning ? 0 : 1) { $0.morning = $1 == 0 }
                    Text(verbatim: summit("pantry_chat_sunday", draft.start(6))).font(.caption)
                }.summitCard()
                training
            default:
                overview
            }
            row {
                ForEach(0 ..< 3, id: \.self) { i in
                    let label = suggestion(i)
                    Button { flow.ask(label) } label: {
                        option(label, fill: i == 0 ? SummitInk.lavender : DirectionColor.pure)
                    }
                    .accessibilityIdentifier("pantry.ask.\(i)")
                }
            }
        }
        .buttonStyle(SummitPress())
    }

    private func suggestion(_ i: Int) -> String {
        switch i {
        case 0: summit(draft.diet == 2 ? "pantry_chat_vegetarian" : "pantry_chat_vegan")
        case 1: summit(draft.morning ? "pantry_chat_evening" : "pantry_chat_morning")
        default: summit(flow.step < 2 ? "pantry_chat_quick" : "pantry_chat_why")
        }
    }

    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        let layout = size >= .xxLarge ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout { content() }
    }

    private func choices(_ key: String, selection: Int, count: Int = 2,
                         write: @escaping (inout PantryDraft, Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: summit("pantry_chat_\(key)_label")).font(.subheadline.bold()).accessibilityAddTraits(.isHeader)
            row {
                ForEach(0 ..< count, id: \.self) { index in
                    let selected = selection == index
                    Button {
                        var next = draft
                        write(&next, index)
                        flow.edit(next)
                    } label: {
                        option(summit("pantry_chat_\(key)_\(index)"), fill: selected ? DirectionColor.volt : DirectionColor.cloud)
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(DirectionColor.scoreSurface, lineWidth: selected ? 1.5 : 0))
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: selected)
                    }
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("pantry.\(key).\(index)")
                }
            }
        }
    }

    private func option(_ title: String, fill: Color) -> some View {
        Text(verbatim: title).font(.caption.bold()).multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(fill, in: RoundedRectangle(cornerRadius: 16))
    }

    private var training: some View {
        VStack(alignment: .leading, spacing: 7) {
            row {
                Text(verbatim: summit("pantry_chat_tuesday", draft.start(1))).font(.subheadline.bold())
                Text(verbatim: draft.training(flow.phase, 1)).font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .foregroundStyle(DirectionColor.scoreSurface).background(DirectionColor.volt, in: Capsule())
            }
            ForEach(draft.slots, id: \.self) { slot in
                let link = draft.link(flow.phase, 1, slot)
                if !link.isEmpty {
                    let recipe = draft.recipe(flow.phase, 1, slot)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: summit("pantry_chat_meal", draft.time(1, slot), PantryDraft.name(recipe))).font(.subheadline)
                        Text(verbatim: link).font(.caption).foregroundStyle(DirectionColor.scoreSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .summitCard(dark: true)
    }

    private var overview: some View {
        VStack(spacing: 9) {
            VStack(alignment: .leading, spacing: 7) {
                Text(verbatim: summit("pantry_chat_race_day", draft.pantryChatGoal)).font(.subheadline.bold())
                Text(verbatim: preferences).font(.subheadline)
                Text(verbatim: summit("pantry_chat_schedule", summit("pantry_chat_focus_\(draft.focus)"), draft.start(1), draft.start(6)))
                    .font(.caption).foregroundStyle(DirectionColor.scoreSecondary)
            }
            .summitCard(dark: true)
            row {
                ForEach(1 ... 2, id: \.self) { tab in
                    Button { flow.go(tab) } label: {
                        option(summit("pantry_chat_tab_\(tab)"), fill: DirectionColor.pure)
                    }
                    .accessibilityIdentifier("pantry.chat.tab.\(tab)")
                }
            }
        }
    }

    private var preferences: String {
        var items = [summit("pantry_chat_diet_\(draft.diet)")]
        if draft.diet == 0 && !draft.fish { items.append(summit("pantry_chat_fish_1")) }
        items.append(summit(draft.quick ? "pantry_chat_quick_1" : "pantry_chat_flexible"))
        items.append(summit(draft.snack ? "pantry_chat_meals_1" : "pantry_chat_meals_0"))
        return items.joined(separator: " · ")
    }
}

#Preview {
    let flow = PantryFlow()
    flow.step = 1
    return ScrollView { PantryChatFields(flow: flow).padding(14) }
        .background(DirectionColor.cloud).preferredColorScheme(.light)
}
#endif
